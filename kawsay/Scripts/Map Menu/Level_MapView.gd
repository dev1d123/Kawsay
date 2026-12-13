extends Node2D
## Mapa de selección de niveles. Los marcadores se colocan en la escena
## (nodo Markers de LevelMapView.tscn); aquí solo se configuran y conectan.

signal level_chosen(level_num: int)

@export var map_sprite: Sprite2D
@export var camera: Camera2D

@onready var markers: Node2D = $Markers

func _ready() -> void:
	# El selector arranca oculto (viewport de 2x2): reajustar cuando cambie de tamaño.
	_fit_camera()
	get_viewport().size_changed.connect(_fit_camera)

	for marker: LevelMarker in markers.get_children():
		var level_num := marker.level_number
		marker.setup(GameGlobals.get_level_name(level_num), GameGlobals.is_level_unlocked(level_num))
		marker.level_selected.connect(level_chosen.emit)

func _fit_camera() -> void:
	if not camera or not map_sprite:
		return
	var map_size: Vector2 = map_sprite.texture.get_size() * map_sprite.scale
	camera.fit_to_map(map_size, get_viewport_rect().size)
	camera.setup_limits_rect(map_size / 2.0)
