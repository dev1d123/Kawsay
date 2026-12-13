class_name CardRoulette
extends ColorRect
## Ruleta que elige la carta del nivel al iniciar la partida.
## El diseño está en Scene/Game/UI/card_roulette.tscn.

signal finished(card_type: int)

const CARD_SCENE := preload("res://Scene/Game/UI/roulette_card.tscn")
const LAPS := 50       ## vueltas de la baraja dibujadas en la tira
const STOP_LAP := 10   ## vuelta en la que se detiene
const SPIN_TIME := 3.5
const REVEAL_TIME := 2.2

var selected_card: int = -1

@onready var strip: HBoxContainer = %Strip
@onready var description: CardInfoPanel = %Description
@onready var frame_width: float = $VBox/Frame/Clipper.custom_minimum_size.x

func _ready() -> void:
	var cards := GameContent.CARD_DETAILS
	selected_card = randi() % cards.size()
	for i in LAPS * cards.size():
		var card: PanelContainer = CARD_SCENE.instantiate()
		card.get_node("Texture").texture = cards[i % cards.size()]["texture"]
		strip.add_child(card)

	# Esperar un frame para que el layout calcule tamaños válidos
	await get_tree().process_frame
	if not is_inside_tree():
		return
	_spin()

func _spin() -> void:
	var stop_idx := STOP_LAP * GameContent.CARD_DETAILS.size() + selected_card
	var final_card: PanelContainer = strip.get_child(stop_idx)
	var step := final_card.custom_minimum_size.x + strip.get_theme_constant("separation")
	var target_x := frame_width / 2.0 - (stop_idx * step + final_card.custom_minimum_size.x / 2.0)
	strip.position.x = 0

	var tween := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(strip, "position:x", target_x, SPIN_TIME)
	tween.chain().tween_callback(_reveal.bind(final_card))

func _reveal(final_card: PanelContainer) -> void:
	var bounce := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	bounce.tween_property(final_card, "scale", Vector2(1.15, 1.15), 0.3)

	var highlight: StyleBoxFlat = final_card.get_theme_stylebox("panel").duplicate()
	highlight.border_color = Color.WHITE
	final_card.add_theme_stylebox_override("panel", highlight)

	description.setup(GameContent.CARD_DETAILS[selected_card])
	description.visible = true
	var fade := create_tween()
	fade.tween_property(description, "modulate:a", 1.0, 0.4)
	fade.chain().tween_interval(REVEAL_TIME)
	fade.chain().tween_property(self, "modulate:a", 0.0, 0.4)
	fade.chain().tween_callback(func():
		finished.emit(selected_card)
		queue_free())
