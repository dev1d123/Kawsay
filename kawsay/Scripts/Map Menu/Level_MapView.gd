extends Node2D
## Mapa de selección de niveles: coloca un marcador por nivel sobre el mapa dibujado.

signal level_chosen(level_num: int)

const LEVEL_MARKER_SCENE := preload("res://Scene/MenuPrincipal/level_marker.tscn")

@export var map_sprite: Sprite2D
@export var camera: Camera2D

## Posición de cada nivel sobre la imagen del mapa.
const LEVEL_POSITIONS: Dictionary = {
	1: Vector2(-360, 333),
	2: Vector2(-13, 278),
	3: Vector2(-282, 700),
	4: Vector2(-1056, 350),
	5: Vector2(-386, 22),
	6: Vector2(-555, -150),
	7: Vector2(-700, -371),
	8: Vector2(-230, -330),
	9: Vector2(49, -71),
	10: Vector2(400, 400),
	11: Vector2(640, 84),
	12: Vector2(840, -9),
	13: Vector2(1050, -150),
	14: Vector2(850, -450),
	15: Vector2(1110, -710),
}

func _ready() -> void:
	if camera and map_sprite:
		var map_size: Vector2 = map_sprite.texture.get_size() * map_sprite.scale
		camera.fit_to_map(map_size, get_viewport_rect().size)
		camera.setup_limits_rect(map_size / 2.0)

	for level_num in LEVEL_POSITIONS:
		_spawn_marker(level_num)

func _spawn_marker(level_num: int) -> void:
	var marker: LevelMarker = LEVEL_MARKER_SCENE.instantiate()
	add_child(marker)
	marker.position = LEVEL_POSITIONS[level_num]
	marker.setup(level_num, GameGlobals.get_level_name(level_num), GameGlobals.is_level_unlocked(level_num))
	marker.level_selected.connect(level_chosen.emit)
