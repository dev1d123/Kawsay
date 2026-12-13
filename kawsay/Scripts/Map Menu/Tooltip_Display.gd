extends CanvasLayer
## Tooltip global que sigue al ratón (usado por los marcadores del mapa).
## El estilo del panel y la etiqueta se definen en tooltip_display.tscn.

@onready var panel: PanelContainer = $Panel
@onready var label: Label = $Panel/MarginContainer/Label

func _process(_delta: float) -> void:
	if panel.visible:
		_follow_mouse()

func show_tooltip(text: String) -> void:
	label.text = text
	panel.visible = true
	await get_tree().process_frame
	if panel.visible:
		_follow_mouse()

func hide_tooltip() -> void:
	panel.visible = false

func _follow_mouse() -> void:
	var mouse_pos: Vector2 = get_tree().root.get_mouse_position()
	panel.global_position = mouse_pos - Vector2(panel.size.x / 2.0, panel.size.y + 20)
