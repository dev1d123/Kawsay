class_name SillarButton
extends Button
## Botón con fondo de sillar arequipeño en mosaico teñido.
## Los colores se configuran desde el inspector; el estilo vacío, los colores de
## texto y el contorno se definen en la escena.

const SILLAR_TEXTURE: Texture2D = preload("res://Sprites/Prueba/sillar.png")

@export var tint_normal: Color = Color(0.92, 0.90, 0.85)
@export var tint_hover: Color = Color(0.98, 0.96, 0.92)
## Escala del mosaico de sillar (la textura original es muy grande).
@export var tile_scale: float = 0.06

var _solid_bg: ColorRect
var _sillar_bg: TextureRect

func _ready() -> void:
	_solid_bg = ColorRect.new()
	_solid_bg.name = "SolidBG"
	_solid_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_solid_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_solid_bg.show_behind_parent = true
	add_child(_solid_bg, false, Node.INTERNAL_MODE_FRONT)

	_sillar_bg = TextureRect.new()
	_sillar_bg.name = "SillarBG"
	_sillar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sillar_bg.texture = SILLAR_TEXTURE
	_sillar_bg.stretch_mode = TextureRect.STRETCH_TILE
	_sillar_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sillar_bg.show_behind_parent = true
	_sillar_bg.scale = Vector2(tile_scale, tile_scale)
	add_child(_sillar_bg, false, Node.INTERNAL_MODE_FRONT)

	_set_tint(tint_normal)
	_fit_tiles()
	resized.connect(_fit_tiles)
	mouse_entered.connect(_set_tint.bind(tint_hover))
	mouse_exited.connect(_set_tint.bind(tint_normal))

## El mosaico escalado necesita un tamaño inverso a su escala para cubrir el botón.
func _fit_tiles() -> void:
	_sillar_bg.size = size / tile_scale

func _set_tint(color: Color) -> void:
	_solid_bg.color = color
	_sillar_bg.self_modulate = color
