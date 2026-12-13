extends Node
## Estado global de la partida: progreso de niveles y nivel seleccionado.

const GAME_SCENE_PATH: String = "res://Scene/Game/game.tscn"
const MAIN_MENU_PATH: String = "res://Scene/MenuPrincipal/main_menu.tscn"
const LEVEL_PATH_FORMAT: String = "res://Data/level_%d.tres"
const TOTAL_LEVELS: int = 15

var max_unlocked_level: int = 1
var selected_level_num: int = 1
var selected_level_config: LevelConfig

func _ready() -> void:
	_load_config_for_level(1)

func get_level_config(level_num: int) -> LevelConfig:
	var path := LEVEL_PATH_FORMAT % level_num
	if not ResourceLoader.exists(path):
		return null
	return load(path) as LevelConfig

func get_level_name(level_num: int) -> String:
	var cfg := get_level_config(level_num)
	if cfg and not cfg.level_name.is_empty():
		return cfg.level_name
	return "Nivel %d" % level_num

func is_level_unlocked(level_num: int) -> bool:
	return level_num <= max_unlocked_level

func _load_config_for_level(level_num: int) -> void:
	selected_level_num = level_num
	var cfg := get_level_config(level_num)
	if cfg:
		selected_level_config = cfg
	else:
		push_error("No se pudo cargar: " + LEVEL_PATH_FORMAT % level_num)

func select_and_start_level(level_num: int) -> void:
	_load_config_for_level(level_num)
	get_tree().change_scene_to_file(GAME_SCENE_PATH)

## Marca el nivel como completado. Devuelve true si desbloqueó uno nuevo.
func complete_level(level_num: int) -> bool:
	if level_num == max_unlocked_level and max_unlocked_level < TOTAL_LEVELS:
		max_unlocked_level += 1
		return true
	return false

func return_to_level_selector() -> void:
	get_tree().change_scene_to_file(MAIN_MENU_PATH)
