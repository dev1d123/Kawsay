class_name BoardView
extends Node2D
## Escena de juego: dibuja el tablero, gestiona el HUD, la ruleta de cartas,
## los powerups (jugador e IA) y conecta las reglas de GameManager con la vista.

@export var tile_map_layer: TileMapLayer
@export var level_config: LevelConfig
@export var camera: Camera2D

@export var empty_atlas_coord: Vector2i = Vector2i(0, 0)
@export var player1_atlas_coord: Vector2i = Vector2i(1, 0)  # IA / lava / rojo
@export var player2_atlas_coord: Vector2i = Vector2i(2, 0)  # Tú / restaurado / amarillo
@export var empty_atlas_coords: Array[Vector2i] = []
@export var player1_atlas_coords: Array[Vector2i] = []
@export var player2_atlas_coords: Array[Vector2i] = []

const HEX_SIZE := 71.0
const SOURCE_ID := 0
const AI_PLAYER_ID := 1
const HUMAN_PLAYER_ID := 2
const EMPTY := -1
const AI_MOVE_DELAY := 0.5
const NO_CELL := Vector2i(-999, -999)
const SCREEN_SIZE := Vector2(1280, 720)

const TILES_ATLAS: Texture2D = preload("res://Sprites/Prueba/TilesMap.png")
const ATLAS_TILE_SIZE := Vector2(122, 142)
const POWERUP_ICON_SIZE := 48.0

const COLOR_GOLD := Color(0.96, 0.75, 0.28)
const COLOR_TEXT := Color(0.85, 0.88, 0.95)

const HEX_DIRECTIONS := [
	TileSet.CELL_NEIGHBOR_RIGHT_SIDE,
	TileSet.CELL_NEIGHBOR_TOP_RIGHT_SIDE,
	TileSet.CELL_NEIGHBOR_TOP_LEFT_SIDE,
	TileSet.CELL_NEIGHBOR_LEFT_SIDE,
	TileSet.CELL_NEIGHBOR_BOTTOM_LEFT_SIDE,
	TileSet.CELL_NEIGHBOR_BOTTOM_RIGHT_SIDE,
]

# --- Estado de la partida ---
var game: GameManager
var board: HexBoard
var ai: AIStrategy
var _board_coords: Array[Vector2i]
var _empty_tile_map: Dictionary = {}  # Vector2i -> atlas coord del tile vacío
var _invulnerable_cells: Dictionary = {}
var _animation_playing: bool = false

# --- Resaltado de celdas jugables ---
var _highlight_sprites: Dictionary = {}
var _highlight_tweens: Array[Tween] = []

# --- Ruleta y carta del nivel ---
var _selected_card_type: int = -1
var _roulette_active: bool = true
var _roulette_overlay: ColorRect = null
var _hover_info_panel: PanelContainer = null

# --- Powerups en el tablero ---
var _powerup_cells: Dictionary = {}    # Vector2i -> tipo
var _powerup_sprites: Dictionary = {}  # Vector2i -> Sprite2D
var _powerup_tweens: Array[Tween] = []
var _powerup_textures: Dictionary = {} # tipo -> AtlasTexture
var _powerup_popup: PanelContainer = null
var _powerup_popup_tween: Tween = null
var _hovered_board_cell: Vector2i = NO_CELL

# --- Inventarios ---
var _player_powerups: Array[String] = []
var _ai_powerups: Array[String] = []

# --- Arrastrar y soltar powerups ---
var _dragged_powerup_type: String = ""
var _dragged_powerup_index: int = -1
var _drag_preview: TextureRect = null

# --- HUD ---
@onready var hud: CanvasLayer = $HUD
@onready var level_name_label: Label = $HUD/TopCenterBanner/Margin/VBox/LevelNameLabel
@onready var objective_label: Label = $HUD/TopCenterBanner/Margin/VBox/ObjectiveLabel

@onready var selector_button: Button = $HUD/TopRightButtons/SelectorButton
@onready var restart_button: Button = $HUD/TopRightButtons/RestartButton
@onready var settings_button: Button = $HUD/TopRightButtons/SettingsButton

@onready var settings_overlay: PanelContainer = $HUD/SettingsOverlay
@onready var music_slider: HSlider = $HUD/SettingsOverlay/MarginContainer/VBoxContainer/MusicBox/MusicSlider
@onready var sfx_slider: HSlider = $HUD/SettingsOverlay/MarginContainer/VBoxContainer/SfxBox/SfxSlider
@onready var music_val_label: Label = $HUD/SettingsOverlay/MarginContainer/VBoxContainer/MusicBox/HeaderHBox/MusicValLabel
@onready var sfx_val_label: Label = $HUD/SettingsOverlay/MarginContainer/VBoxContainer/SfxBox/HeaderHBox/SfxValLabel
@onready var settings_back_button: Button = $HUD/SettingsOverlay/MarginContainer/VBoxContainer/BackButton

@onready var result_dialog: PanelContainer = $HUD/ResultDialog
@onready var result_title: Label = $HUD/ResultDialog/Margin/VBox/ResultTitle
@onready var result_message: Label = $HUD/ResultDialog/Margin/VBox/ResultMessage
@onready var unlock_info_label: Label = $HUD/ResultDialog/Margin/VBox/UnlockInfoLabel
@onready var retry_button: Button = $HUD/ResultDialog/Margin/VBox/ButtonsHBox/RetryButton
@onready var result_level_select_button: Button = $HUD/ResultDialog/Margin/VBox/ButtonsHBox/LevelSelectBtn

@onready var powerup_slots: HBoxContainer = $HUD/BottomCategoryBar/Margin/CategoriesHBox/PowerupsSection/Margin/VBox/SlotsHBox
@onready var cartas_section: Control = $HUD/BottomCategoryBar/Margin/CategoriesHBox/CartasSection
@onready var card_slot: Panel = $HUD/BottomCategoryBar/Margin/CategoriesHBox/CartasSection/Margin/VBox/SlotsHBox/Slot1

func _ready() -> void:
	if GameGlobals.selected_level_config:
		level_config = GameGlobals.selected_level_config

	_board_coords = level_config.generate_coords()
	_center_board(_board_coords)
	_draw_board(_board_coords)
	_distribute_powerups()
	_setup_game(_board_coords)

	if camera:
		camera.setup_limits(_board_coords, tile_map_layer, HEX_SIZE)

	get_tree().paused = false
	AudioManager.play_music("level")

	_setup_hud()
	_init_bottom_card_layout()
	_update_powerups_hud()
	UIHelpers.apply_custom_fonts(self)
	_run_card_roulette()
	UIHelpers.enable_click_sfx(self)

func _exit_tree() -> void:
	_kill_all_tweens()
	_clear_highlights()

# --- HUD ---
func _setup_hud() -> void:
	level_name_label.text = "%s (Nivel %d)" % [level_config.level_name, GameGlobals.selected_level_num]
	objective_label.text = "Objetivo: " + _build_objective_text()

	selector_button.pressed.connect(_on_selector_pressed)
	restart_button.pressed.connect(_on_restart_pressed)
	settings_button.pressed.connect(func(): UIHelpers.pop_in(settings_overlay, 0.3))
	settings_back_button.pressed.connect(func(): UIHelpers.pop_out(settings_overlay, 0.2))
	retry_button.pressed.connect(_on_restart_pressed)
	result_level_select_button.pressed.connect(_on_selector_pressed)

	for btn: Button in [selector_button, restart_button, settings_button, retry_button, result_level_select_button, settings_back_button]:
		UIHelpers.add_hover_scale(btn, 1.08)

	settings_overlay.visible = false
	result_dialog.visible = false
	UIHelpers.bind_volume_sliders(music_slider, sfx_slider, music_val_label, sfx_val_label)

func _build_objective_text() -> String:
	if level_config.win_conditions.is_empty():
		return "Conecta 4 fichas en línea para ganar"

	var parts: Array[String] = []
	for wc in level_config.win_conditions:
		if wc.required_count == 1:
			parts.append("1 línea de %d" % wc.required_length)
		else:
			parts.append("%d líneas de %d" % [wc.required_count, wc.required_length])
	return "Logra " + ", ".join(parts)

func _on_selector_pressed() -> void:
	_kill_all_tweens()
	get_tree().paused = false
	GameGlobals.return_to_level_selector()

func _on_restart_pressed() -> void:
	_kill_all_tweens()
	get_tree().paused = false
	get_tree().reload_current_scene()

# --- ENTRADA ---
func _input(event: InputEvent) -> void:
	if _animation_playing or _dragged_powerup_type == "":
		return
	if event is InputEventMouseMotion:
		_update_drag_preview_pos(event.position)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		_drop_dragged_powerup()
		get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if not _is_player_turn():
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()
		game.play_at(_cell_under_mouse())

func _process(_delta: float) -> void:
	var cell := NO_CELL
	if not _roulette_active and game and not game.game_over and not get_tree().paused:
		var mouse_cell := _cell_under_mouse()
		if _board_coords.has(mouse_cell):
			cell = mouse_cell

	if cell == _hovered_board_cell:
		return
	if _powerup_cells.has(_hovered_board_cell):
		_close_powerup_popup()
	_hovered_board_cell = cell
	if _powerup_cells.has(cell):
		_show_powerup_description(cell)

## True si el jugador humano puede actuar ahora mismo.
func _is_player_turn() -> bool:
	return game != null and not _roulette_active and not _animation_playing \
		and not game.game_over and not get_tree().paused \
		and game.current_player == HUMAN_PLAYER_ID

func _cell_under_mouse() -> Vector2i:
	return tile_map_layer.local_to_map(tile_map_layer.to_local(get_global_mouse_position()))

func _cell_position(cell: Vector2i) -> Vector2:
	return tile_map_layer.map_to_local(cell)

# --- TABLERO ---
func _build_neighbor_map(coords: Array[Vector2i]) -> Dictionary:
	var valid_set: Dictionary = {}
	for c in coords:
		valid_set[c] = true

	var map: Dictionary = {}
	for c in coords:
		var neighbors: Array = []
		for dir in HEX_DIRECTIONS:
			var n: Vector2i = tile_map_layer.get_neighbor_cell(c, dir)
			neighbors.append(n if valid_set.has(n) else HexBoard.INVALID)
		map[c] = neighbors
	return map

func _setup_game(coords: Array[Vector2i]) -> void:
	var win_length := level_config.get_max_required_length()
	board = HexBoard.new(coords, _build_neighbor_map(coords), win_length)
	game = GameManager.new(board, level_config.win_conditions)
	ai = AIFactory.create(level_config.ai_difficulty, board, AI_PLAYER_ID, HUMAN_PLAYER_ID, win_length)

	game.piece_placed.connect(_on_piece_placed)
	game.turn_changed.connect(_on_turn_changed)
	game.game_won.connect(_on_game_won)

	_on_turn_changed(game.current_player)

func _pick_tile(options: Array[Vector2i], fallback: Vector2i) -> Vector2i:
	return options.pick_random() if not options.is_empty() else fallback

func _get_empty_tile_at(coord: Vector2i) -> Vector2i:
	return _empty_tile_map.get(coord, empty_atlas_coord)

func _draw_board(coords: Array[Vector2i]) -> void:
	tile_map_layer.clear()
	_empty_tile_map.clear()
	for coord in coords:
		var empty_coord := _pick_tile(empty_atlas_coords, empty_atlas_coord)
		_empty_tile_map[coord] = empty_coord
		tile_map_layer.set_cell(coord, SOURCE_ID, empty_coord)

func _center_board(coords: Array[Vector2i]) -> void:
	if coords.is_empty():
		return
	var bounds := Rect2(_cell_position(coords[0]), Vector2.ZERO)
	for coord in coords:
		bounds = bounds.expand(_cell_position(coord))
	tile_map_layer.position = -bounds.get_center()

## Celdas del tablero que cumplen el predicado.
func _cells_where(predicate: Callable) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for coord in _board_coords:
		if predicate.call(coord):
			result.append(coord)
	return result

func _cells_owned_by(player_id: int, only_vulnerable: bool = false) -> Array[Vector2i]:
	return _cells_where(func(c): return board.get_piece_at(c) == player_id \
		and not (only_vulnerable and _invulnerable_cells.has(c)))

# --- TURNOS ---
func _on_piece_placed(coord: Vector2i, player_id: int) -> void:
	if _highlight_sprites.has(coord):
		var sprite = _highlight_sprites[coord]
		if is_instance_valid(sprite):
			sprite.queue_free()
		_highlight_sprites.erase(coord)

	if _powerup_cells.has(coord):
		_collect_powerup_at(coord, player_id)

	if player_id == HUMAN_PLAYER_ID:
		AudioManager.play_sfx("player_normal")
	var atlas_coord := _pick_tile(player1_atlas_coords, player1_atlas_coord) if player_id == AI_PLAYER_ID \
		else _pick_tile(player2_atlas_coords, player2_atlas_coord)
	tile_map_layer.set_cell(coord, SOURCE_ID, atlas_coord)

func _on_turn_changed(player_id: int) -> void:
	if player_id == HUMAN_PLAYER_ID:
		_highlight_available_cells()
	else:
		_clear_highlights()
	_maybe_trigger_ai_turn()

func _maybe_trigger_ai_turn() -> void:
	if _roulette_active or game.game_over or get_tree().paused or game.current_player != AI_PLAYER_ID:
		return
	_run_after(AI_MOVE_DELAY, _play_ai_turn)

func _play_ai_turn() -> void:
	if game.game_over or get_tree().paused:
		return
	# Si la IA tiene powerups, intenta usar uno como su jugada del turno.
	if _try_ai_use_powerup():
		return
	AudioManager.play_sfx("lava_normal")
	game.play_at(ai.choose_move(_board_coords))

## Ejecuta `action` tras `delay` segundos, solo si la escena sigue viva.
func _run_after(delay: float, action: Callable) -> void:
	var timer := Timer.new()
	timer.one_shot = true
	timer.wait_time = delay
	add_child(timer)
	timer.timeout.connect(func():
		timer.queue_free()
		action.call())
	timer.start()

## Bloquea la entrada durante una animación de powerup y luego aplica su efecto.
func _after_animation(delay: float, effect: Callable) -> void:
	_animation_playing = true
	_run_after(delay, func():
		_animation_playing = false
		if not game.game_over:
			effect.call())

# --- RESULTADO ---
func _on_game_won(player_id: int) -> void:
	_clear_highlights()

	var lvl_name: String = level_config.level_name
	var level_num: int = GameGlobals.selected_level_num
	unlock_info_label.visible = false

	match player_id:
		HUMAN_PLAYER_ID:
			AudioManager.play_music("win")
			_set_result_title("¡VICTORIA!", Color(0.960784, 0.745098, 0.278431))
			result_message.text = "¡Has conquistado el %s (Nivel %d)!" % [lvl_name, level_num]
			if GameGlobals.complete_level(level_num):
				unlock_info_label.visible = true
				unlock_info_label.text = "¡Felicidades! Se ha desbloqueado el Nivel %d" % (level_num + 1)
		AI_PLAYER_ID:
			AudioManager.play_music("lose")
			_set_result_title("DERROTA", Color(0.9, 0.3, 0.3))
			result_message.text = "La lava ha ganado esta batalla en el %s..." % lvl_name
		_:
			AudioManager.play_music("menu")
			_set_result_title("¡EMPATE!", Color(0.6, 0.7, 0.85))
			result_message.text = "No quedan movimientos disponibles en el %s." % lvl_name

	# Panel translúcido para ver el tablero detrás
	var style = result_dialog.get_theme_stylebox("panel").duplicate()
	if style is StyleBoxFlat:
		style.bg_color.a = 0.40
		result_dialog.add_theme_stylebox_override("panel", style)
	UIHelpers.pop_in(result_dialog, 0.35)

func _set_result_title(text: String, color: Color) -> void:
	result_title.text = text
	result_title.add_theme_color_override("font_color", color)

# --- RESALTADO DE CELDAS JUGABLES ---
func _highlight_available_cells() -> void:
	_clear_highlights()
	if not _is_player_turn():
		return

	var source := tile_map_layer.tile_set.get_source(SOURCE_ID) as TileSetAtlasSource
	if not source:
		return

	for coord in _board_coords:
		if not board.can_place_at(coord):
			continue
		# Se reemplaza el tile por un sprite para poder animarlo
		tile_map_layer.set_cell(coord, -1)

		var sprite := Sprite2D.new()
		sprite.texture = source.texture
		sprite.region_enabled = true
		sprite.region_rect = source.get_tile_texture_region(_get_empty_tile_at(coord))
		sprite.position = _cell_position(coord)
		tile_map_layer.add_child(sprite)
		_highlight_sprites[coord] = sprite

		# Pulso de tamaño y brillo
		var tween := create_tween().set_loops().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tween.tween_property(sprite, "scale", Vector2(1.08, 1.08), 0.6)
		tween.parallel().tween_property(sprite, "modulate", Color(1.6, 1.6, 1.6, 1.0), 0.6)
		tween.chain().tween_property(sprite, "scale", Vector2.ONE, 0.6)
		tween.parallel().tween_property(sprite, "modulate", Color.WHITE, 0.6)
		_highlight_tweens.append(tween)

func _clear_highlights() -> void:
	_kill_tweens(_highlight_tweens)
	for coord in _highlight_sprites:
		var sprite = _highlight_sprites[coord]
		if is_instance_valid(sprite):
			sprite.queue_free()
		if board and board.get_piece_at(coord) == EMPTY:
			tile_map_layer.set_cell(coord, SOURCE_ID, _get_empty_tile_at(coord))
	_highlight_sprites.clear()

# --- POWERUPS EN EL TABLERO ---
func _get_powerup_texture(type: String) -> Texture2D:
	if not _powerup_textures.has(type):
		var coord: Vector2i = GameContent.POWERUP_ATLAS_COORDS[type]
		var atlas_tex := AtlasTexture.new()
		atlas_tex.atlas = TILES_ATLAS
		atlas_tex.region = Rect2(Vector2(coord) * ATLAS_TILE_SIZE, ATLAS_TILE_SIZE)
		_powerup_textures[type] = atlas_tex
	return _powerup_textures[type]

func _distribute_powerups() -> void:
	_powerup_cells.clear()
	_kill_tweens(_powerup_tweens)
	for sprite in _powerup_sprites.values():
		if is_instance_valid(sprite):
			sprite.queue_free()
	_powerup_sprites.clear()

	var coords_pool := _board_coords.duplicate()
	coords_pool.shuffle()
	var base_scale := POWERUP_ICON_SIZE / ATLAS_TILE_SIZE.x

	for i in min(level_config.powerup_count, coords_pool.size()):
		var coord: Vector2i = coords_pool[i]
		var type: String = GameContent.POWERUP_TYPES.pick_random()
		_powerup_cells[coord] = type

		var icon := Sprite2D.new()
		icon.name = "Powerup_%d_%d" % [coord.x, coord.y]
		icon.texture = _get_powerup_texture(type)
		icon.position = _cell_position(coord)
		icon.z_index = 10
		icon.scale = Vector2(base_scale, base_scale)
		tile_map_layer.add_child(icon)
		_powerup_sprites[coord] = icon

		# Respiración y brillo leve en bucle
		var tween := icon.create_tween().bind_node(icon).set_loops().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tween.tween_property(icon, "scale", Vector2.ONE * base_scale * 1.25, 0.9)
		tween.parallel().tween_property(icon, "modulate", Color(1.4, 1.4, 1.0, 1.0), 0.9)
		tween.chain().tween_property(icon, "scale", Vector2.ONE * base_scale, 0.9)
		tween.parallel().tween_property(icon, "modulate", Color.WHITE, 0.9)
		_powerup_tweens.append(tween)

func _collect_powerup_at(coord: Vector2i, player_id: int) -> void:
	var type: String = _powerup_cells[coord]
	_powerup_cells.erase(coord)

	var icon = _powerup_sprites.get(coord)
	_powerup_sprites.erase(coord)
	if is_instance_valid(icon):
		icon.queue_free()
	ParticleEffects.spawn_powerup_pickup_particles(hud, tile_map_layer.to_global(_cell_position(coord)))

	if _hovered_board_cell == coord:
		_close_powerup_popup()
		_hovered_board_cell = NO_CELL

	if player_id == HUMAN_PLAYER_ID:
		_player_powerups.append(type)
		_update_powerups_hud()
	else:
		_ai_powerups.append(type)

# --- POWERUPS DEL JUGADOR ---
func _update_powerups_hud() -> void:
	var slots := powerup_slots.get_children()
	while slots.size() < _player_powerups.size():
		var new_slot := Panel.new()
		new_slot.custom_minimum_size = Vector2(50, 48)
		new_slot.add_theme_stylebox_override("panel", UIHelpers.make_panel_style(Color(0.12, 0.12, 0.12, 0.8), Color(1, 1, 1, 0.6), 1))
		powerup_slots.add_child(new_slot)
		slots.append(new_slot)

	for i in slots.size():
		var slot: Control = slots[i]
		for c in slot.get_children():
			c.queue_free()
		if i < _player_powerups.size():
			slot.add_child(_make_powerup_slot_icon(_player_powerups[i], i, slot))

func _make_powerup_slot_icon(type: String, index: int, slot: Control) -> TextureRect:
	var icon := TextureRect.new()
	icon.name = "PowerupIcon"
	icon.texture = _get_powerup_texture(type)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	icon.mouse_filter = Control.MOUSE_FILTER_STOP

	icon.mouse_entered.connect(func():
		_show_powerup_tooltip_at_pos(type, slot.get_global_transform_with_canvas().origin))
	icon.mouse_exited.connect(_close_powerup_popup)
	icon.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			if type == GameContent.POWERUP_SOBREPOBLACION:
				_use_sobrepoblacion(index)
			else:
				_start_drag_powerup(type, index, icon.texture))
	return icon

func _consume_player_powerup(index: int) -> void:
	if index >= 0 and index < _player_powerups.size():
		_player_powerups.remove_at(index)
		_update_powerups_hud()

func _start_drag_powerup(type: String, index: int, texture: Texture2D) -> void:
	if not _is_player_turn():
		return
	_dragged_powerup_type = type
	_dragged_powerup_index = index
	_close_powerup_popup()

	_drag_preview = TextureRect.new()
	_drag_preview.name = "DragPreview"
	_drag_preview.texture = texture
	_drag_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_drag_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_drag_preview.size = Vector2(POWERUP_ICON_SIZE, POWERUP_ICON_SIZE)
	_drag_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(_drag_preview)
	_update_drag_preview_pos(get_viewport().get_mouse_position())

func _update_drag_preview_pos(screen_pos: Vector2) -> void:
	if is_instance_valid(_drag_preview):
		_drag_preview.global_position = screen_pos - _drag_preview.size / 2.0

func _drop_dragged_powerup() -> void:
	var type := _dragged_powerup_type
	var index := _dragged_powerup_index
	_dragged_powerup_type = ""
	_dragged_powerup_index = -1
	if is_instance_valid(_drag_preview):
		_drag_preview.queue_free()
	_drag_preview = null

	var cell := _cell_under_mouse()
	if not _is_player_turn() or not _is_valid_powerup_target(type, cell):
		return
	_consume_player_powerup(index)
	_apply_player_powerup(type, cell)

func _is_valid_powerup_target(type: String, cell: Vector2i) -> bool:
	if not _board_coords.has(cell):
		return false
	var occupant := board.get_piece_at(cell)
	match type:
		GameContent.POWERUP_ASENTAMIENTO:
			return occupant == EMPTY
		GameContent.POWERUP_RESTAURACION:
			return occupant == AI_PLAYER_ID and board.has_occupied_neighbor(cell) and not _invulnerable_cells.has(cell)
		GameContent.POWERUP_BLOQUEO:
			return occupant == HUMAN_PLAYER_ID
		_:
			return board.can_place_at(cell)

func _apply_player_powerup(type: String, cell: Vector2i) -> void:
	var cell_pos := _cell_position(cell)
	match type:
		GameContent.POWERUP_ASENTAMIENTO:
			ParticleEffects.play_hammer_strike(tile_map_layer, cell_pos)
			_after_animation(0.65, func():
				game.force_piece(cell, HUMAN_PLAYER_ID)
				tile_map_layer.set_cell(cell, SOURCE_ID, GameContent.POWERUP_ATLAS_COORDS[type])
				game.end_turn(HUMAN_PLAYER_ID))
		GameContent.POWERUP_RESTAURACION:
			ParticleEffects.play_rain_effect(tile_map_layer, cell_pos)
			_after_animation(3.0, func():
				game.force_piece(cell, HUMAN_PLAYER_ID)
				tile_map_layer.set_cell(cell, SOURCE_ID, GameContent.POWERUP_ATLAS_COORDS[type])
				game.end_turn(HUMAN_PLAYER_ID))
		GameContent.POWERUP_BLOQUEO:
			ParticleEffects.play_hammer_strike(tile_map_layer, cell_pos)
			_after_animation(0.65, func():
				_invulnerable_cells[cell] = true
				tile_map_layer.set_cell(cell, SOURCE_ID, GameContent.TILE_PLAYER_BLOCKED)
				game.end_turn(HUMAN_PLAYER_ID))
		_:
			game.play_at(cell)

## Sobrepoblación: ocupa dos celdas vacías (adyacentes si es posible).
func _use_sobrepoblacion(index: int) -> void:
	if not _is_player_turn():
		return
	var empty_cells := _cells_owned_by(EMPTY)
	if empty_cells.size() < 2:
		return

	var adjacent_pairs: Array = []
	for cell in empty_cells:
		for n in board.get_neighbors(cell):
			if board.get_piece_at(n) == EMPTY and (cell.x < n.x or (cell.x == n.x and cell.y < n.y)):
				adjacent_pairs.append([cell, n])

	var pair: Array
	if not adjacent_pairs.is_empty():
		pair = adjacent_pairs.pick_random()
	else:
		empty_cells.shuffle()
		pair = [empty_cells[0], empty_cells[1]]

	_consume_player_powerup(index)
	AudioManager.play_sfx("cheers")
	for cell in pair:
		ParticleEffects.play_confetti_effect(tile_map_layer, _cell_position(cell))

	_after_animation(2.5, func():
		var player_tile := _pick_tile(player2_atlas_coords, player2_atlas_coord)
		for cell in pair:
			game.force_piece(cell, HUMAN_PLAYER_ID)
			tile_map_layer.set_cell(cell, SOURCE_ID, player_tile)
		game.end_turn(HUMAN_PLAYER_ID))

# --- POWERUPS DE LA IA ---
func _try_ai_use_powerup() -> bool:
	var candidates := _ai_powerups.duplicate()
	candidates.shuffle()
	for type in candidates:
		if _execute_ai_powerup(type):
			_ai_powerups.erase(type)
			return true
	return false

## Celda de origen de una bola de fuego: preferentemente una celda de lava.
func _random_volcano_origin(target: Vector2i) -> Vector2i:
	var volcano_cells := _cells_owned_by(AI_PLAYER_ID)
	if not volcano_cells.is_empty():
		return volcano_cells.pick_random()
	var start: Vector2i = _board_coords.pick_random()
	while start == target and _board_coords.size() > 1:
		start = _board_coords.pick_random()
	return start

func _launch_fireball_at(target: Vector2i) -> void:
	ParticleEffects.launch_fireball(tile_map_layer, _cell_position(_random_volcano_origin(target)), _cell_position(target))

func _execute_ai_powerup(type: String) -> bool:
	if game.game_over:
		return false

	match type:
		GameContent.POWERUP_ASENTAMIENTO:
			var targets := _cells_where(func(c): return board.get_piece_at(c) != AI_PLAYER_ID)
			if targets.is_empty():
				return false
			var target: Vector2i = targets.pick_random()
			AudioManager.play_sfx("eruption")
			_launch_fireball_at(target)
			_after_animation(1.0, func():
				_ai_convert_cells([target], GameContent.TILE_LAVA_FIREBALL))

		GameContent.POWERUP_RESTAURACION:
			var targets := _cells_owned_by(HUMAN_PLAYER_ID, true)
			if targets.is_empty():
				return false
			var target: Vector2i = targets.pick_random()
			AudioManager.play_sfx("magma")
			ParticleEffects.play_fire_effect(tile_map_layer, _cell_position(target))
			_after_animation(2.0, func():
				_ai_convert_cells([target], GameContent.TILE_LAVA_BURNED))

		GameContent.POWERUP_BLOQUEO:
			var targets := _cells_owned_by(AI_PLAYER_ID, true)
			if targets.is_empty():
				return false
			var target: Vector2i = targets.pick_random()
			AudioManager.play_sfx("fire")
			ParticleEffects.play_magma_expansion_effect(tile_map_layer, _cell_position(target))
			_after_animation(2.0, func():
				_invulnerable_cells[target] = true
				tile_map_layer.set_cell(target, SOURCE_ID, GameContent.TILE_LAVA_BLOCKED)
				game.end_turn(AI_PLAYER_ID))

		GameContent.POWERUP_SOBREPOBLACION:
			var targets := _cells_owned_by(HUMAN_PLAYER_ID, true)
			if targets.is_empty():
				return false
			targets.shuffle()
			var chosen := targets.slice(0, 3)
			AudioManager.play_sfx("eruption")
			for target in chosen:
				_launch_fireball_at(target)
			_after_animation(1.0, func():
				_ai_convert_cells(chosen, GameContent.TILE_LAVA_FIREBALL))

		_:
			return false
	return true

func _ai_convert_cells(cells: Array, tile: Vector2i) -> void:
	for cell in cells:
		game.force_piece(cell, AI_PLAYER_ID)
		tile_map_layer.set_cell(cell, SOURCE_ID, tile)
	game.end_turn(AI_PLAYER_ID)

# --- TOOLTIP DE POWERUPS ---
func _show_powerup_description(cell: Vector2i) -> void:
	var icon = _powerup_sprites.get(cell)
	var screen_pos := SCREEN_SIZE / 2.0
	if is_instance_valid(icon):
		screen_pos = icon.get_global_transform_with_canvas().origin
	_show_powerup_tooltip_at_pos(_powerup_cells[cell], screen_pos)

func _show_powerup_tooltip_at_pos(type: String, screen_pos: Vector2) -> void:
	if _powerup_popup_tween and _powerup_popup_tween.is_running():
		_powerup_popup_tween.kill()
	_powerup_popup_tween = null
	if is_instance_valid(_powerup_popup):
		_powerup_popup.queue_free()

	var details: Dictionary = GameContent.POWERUP_DETAILS[type]

	_powerup_popup = PanelContainer.new()
	_powerup_popup.name = "PowerupPopup"
	_powerup_popup.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_powerup_popup.add_theme_stylebox_override("panel", UIHelpers.make_panel_style(Color(0.08, 0.08, 0.08, 0.85), Color(1, 1, 1, 0.9), 2))

	var margin := UIHelpers.make_margin(10, 8)
	_powerup_popup.add_child(margin)
	var vbox := UIHelpers.make_vbox(6)
	margin.add_child(vbox)
	vbox.add_child(UIHelpers.make_label("⚡ PODER: %s ⚡" % details["title"], 10, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))

	var content := UIHelpers.make_vbox(5)
	vbox.add_child(content)
	content.add_child(_make_tooltip_section("🟢 JUGADOR (TÚ):", Color(0.3, 0.85, 0.45), details["player_desc"]))
	content.add_child(_make_tooltip_section("🔴 VOLCÁN (LAVA):", Color(0.95, 0.35, 0.35), details["volcan_desc"]))

	hud.add_child(_powerup_popup)

	var popup_size := _powerup_popup.get_combined_minimum_size()
	_powerup_popup.pivot_offset = popup_size / 2.0
	_powerup_popup.global_position = screen_pos - popup_size / 2.0
	_powerup_popup.scale = Vector2(0.1, 0.1)
	_powerup_popup.modulate.a = 0.0

	var target := Vector2(
		clamp(screen_pos.x - popup_size.x / 2.0, 30.0, SCREEN_SIZE.x - popup_size.x - 30.0),
		clamp(screen_pos.y - popup_size.y - 15.0, 30.0, SCREEN_SIZE.y - popup_size.y - 30.0))
	_powerup_popup_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_powerup_popup_tween.tween_property(_powerup_popup, "scale", Vector2.ONE, 0.22)
	_powerup_popup_tween.tween_property(_powerup_popup, "modulate:a", 0.85, 0.22)
	_powerup_popup_tween.tween_property(_powerup_popup, "global_position", target, 0.22)

func _make_tooltip_section(header: String, header_color: Color, desc: String) -> VBoxContainer:
	var section := UIHelpers.make_vbox(4)
	section.add_child(UIHelpers.make_label(header, 9, header_color))
	section.add_child(UIHelpers.make_label(desc, 8, COLOR_TEXT))
	return section

func _close_powerup_popup() -> void:
	if _powerup_popup_tween and _powerup_popup_tween.is_running():
		_powerup_popup_tween.kill()
	_powerup_popup_tween = null

	if is_instance_valid(_powerup_popup):
		var panel := _powerup_popup
		_powerup_popup = null
		var tween := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tween.tween_property(panel, "scale", Vector2(0.1, 0.1), 0.25)
		tween.tween_property(panel, "modulate:a", 0.0, 0.25)
		tween.chain().tween_callback(panel.queue_free)

# --- RULETA DE CARTAS Y CARTA DEL NIVEL ---
func _init_bottom_card_layout() -> void:
	var slots_hbox := card_slot.get_parent() as Control
	slots_hbox.get_node("Slot2").visible = false
	slots_hbox.get_node("Slot3").visible = false

	cartas_section.size_flags_stretch_ratio = 0.75
	# Sin recorte, para que la carta sobresalga de la barra
	for ctrl: Control in [cartas_section, cartas_section.get_node("Margin"), cartas_section.get_node("Margin/VBox"), slots_hbox, card_slot]:
		ctrl.clip_contents = false

	card_slot.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	card_slot.custom_minimum_size = Vector2(96, 132)
	var orig_label := card_slot.get_node_or_null("Label")
	if orig_label:
		orig_label.visible = false

func _run_card_roulette() -> void:
	_roulette_active = true

	_roulette_overlay = ColorRect.new()
	_roulette_overlay.name = "RouletteOverlay"
	_roulette_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_roulette_overlay.color = Color.BLACK
	_roulette_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	hud.add_child(_roulette_overlay)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	vbox.grow_horizontal = Control.GROW_DIRECTION_BOTH
	vbox.grow_vertical = Control.GROW_DIRECTION_BOTH
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 30)
	_roulette_overlay.add_child(vbox)

	vbox.add_child(UIHelpers.make_label("SELECCIONANDO CARTA DEL NIVEL...", 24, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))

	# Marco del carrusel con recorte
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(700, 240)
	frame.clip_contents = true
	frame.add_theme_stylebox_override("panel", UIHelpers.make_panel_style(Color(0.1, 0.1, 0.1, 0.8), Color(1, 1, 1, 0.8), 3))
	vbox.add_child(frame)

	# Control intermedio para que el HBox no agrande el marco y rompa el recorte
	var clipper := Control.new()
	clipper.custom_minimum_size = Vector2(700, 240)
	frame.add_child(clipper)

	var hbox := HBoxContainer.new()
	hbox.position.y = 20
	hbox.add_theme_constant_override("separation", 20)
	clipper.add_child(hbox)

	_selected_card_type = randi() % GameContent.CARD_DETAILS.size()
	var card_count := GameContent.CARD_DETAILS.size()
	var stop_idx := 10 * card_count + _selected_card_type  # se detiene en la décima vuelta

	var card_nodes: Array[PanelContainer] = []
	for i in 50 * card_count:
		var card_panel := PanelContainer.new()
		card_panel.custom_minimum_size = Vector2(140, 200)
		card_panel.pivot_offset = Vector2(70, 100)
		card_panel.add_theme_stylebox_override("panel", UIHelpers.make_panel_style(Color(0.15, 0.15, 0.15, 1.0), Color(1, 1, 1, 0.4), 2))

		var tex_rect := TextureRect.new()
		tex_rect.texture = GameContent.CARD_DETAILS[i % card_count]["texture"]
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		card_panel.add_child(tex_rect)

		hbox.add_child(card_panel)
		card_nodes.append(card_panel)

	# Esperar un frame para que el layout calcule tamaños válidos
	await get_tree().process_frame
	if not is_inside_tree():
		return

	# Carta de 140 px + separación 20; centro del marco en x = 350
	var step_width := 140 + 20
	var target_x := 350.0 - (stop_idx * step_width + 70.0)
	hbox.position.x = 0

	var roulette_tween := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	roulette_tween.tween_property(hbox, "position:x", target_x, 3.5)
	roulette_tween.chain().tween_callback(func():
		_reveal_selected_card(vbox, card_nodes[stop_idx]))

func _reveal_selected_card(vbox: VBoxContainer, final_card: PanelContainer) -> void:
	var bounce_tween := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	bounce_tween.tween_property(final_card, "scale", Vector2(1.15, 1.15), 0.3)

	var final_style: StyleBoxFlat = final_card.get_theme_stylebox("panel").duplicate()
	final_style.border_color = Color.WHITE
	final_card.add_theme_stylebox_override("panel", final_style)

	var card: Dictionary = GameContent.CARD_DETAILS[_selected_card_type]
	var desc_panel := PanelContainer.new()
	desc_panel.custom_minimum_size = Vector2(360, 80)
	desc_panel.modulate.a = 0.0
	desc_panel.add_theme_stylebox_override("panel", UIHelpers.make_panel_style(Color(0.12, 0.12, 0.12, 0.95), Color(1, 1, 1, 0.5), 1))

	var desc_margin := UIHelpers.make_margin(12, 8)
	desc_panel.add_child(desc_margin)
	var desc_vbox := VBoxContainer.new()
	desc_margin.add_child(desc_vbox)
	desc_vbox.add_child(UIHelpers.make_label(card["title"], 14, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var desc_text := UIHelpers.make_label(card["desc"], 11, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	desc_text.autowrap_mode = TextServer.AUTOWRAP_WORD
	desc_vbox.add_child(desc_text)
	vbox.add_child(desc_panel)

	var fade_desc_tween := create_tween()
	fade_desc_tween.tween_property(desc_panel, "modulate:a", 1.0, 0.4)
	fade_desc_tween.chain().tween_interval(2.2)
	fade_desc_tween.chain().tween_callback(_close_card_roulette)

func _close_card_roulette() -> void:
	if not _roulette_overlay:
		return
	var fade_out := create_tween()
	fade_out.tween_property(_roulette_overlay, "modulate:a", 0.0, 0.4)
	fade_out.chain().tween_callback(func():
		_roulette_overlay.queue_free()
		_roulette_overlay = null
		_roulette_active = false
		_setup_bottom_card_ui()
		# Comienzan los turnos
		_on_turn_changed(game.current_player))

func _setup_bottom_card_ui() -> void:
	# Mover la etiqueta "CARTAS" debajo de los slots
	var vbox := cartas_section.get_node("Margin/VBox")
	vbox.move_child(vbox.get_node("HeaderLabel"), 1)

	for child in card_slot.get_children():
		if child is TextureRect:
			child.queue_free()

	var tex_rect := TextureRect.new()
	tex_rect.name = "CardTexture"
	tex_rect.texture = GameContent.CARD_DETAILS[_selected_card_type]["texture"]
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex_rect.set_anchors_preset(Control.PRESET_TOP_LEFT)
	tex_rect.position = Vector2(-12, -72)
	tex_rect.size = Vector2(120, 171)
	card_slot.add_child(tex_rect)

	if not card_slot.mouse_entered.is_connected(_on_card_mouse_entered):
		card_slot.mouse_entered.connect(_on_card_mouse_entered)
	if not card_slot.mouse_exited.is_connected(_on_card_mouse_exited):
		card_slot.mouse_exited.connect(_on_card_mouse_exited)

func _on_card_mouse_entered() -> void:
	if _selected_card_type == -1 or _roulette_active:
		return
	if is_instance_valid(_hover_info_panel):
		_hover_info_panel.queue_free()

	var card: Dictionary = GameContent.CARD_DETAILS[_selected_card_type]
	const PANEL_WIDTH := 240.0

	_hover_info_panel = PanelContainer.new()
	_hover_info_panel.name = "CardHoverInfo"
	_hover_info_panel.custom_minimum_size = Vector2(PANEL_WIDTH, 110)
	_hover_info_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hover_info_panel.add_theme_stylebox_override("panel", UIHelpers.make_panel_style(Color(0.1, 0.1, 0.1, 0.96), Color(1, 1, 1, 0.8), 2))

	var margin := UIHelpers.make_margin(12, 8)
	_hover_info_panel.add_child(margin)
	var vbox := UIHelpers.make_vbox(4)
	margin.add_child(vbox)
	vbox.add_child(UIHelpers.make_label(card["title"], 12, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var desc_lbl := UIHelpers.make_label(card["desc"], 10, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	vbox.add_child(desc_lbl)

	hud.add_child(_hover_info_panel)

	var target_x := card_slot.global_position.x + card_slot.size.x / 2.0 - PANEL_WIDTH / 2.0
	var target_y := card_slot.global_position.y - 125.0
	_hover_info_panel.global_position = Vector2(target_x, target_y + 15.0)
	_hover_info_panel.modulate.a = 0.0

	var hover_tween := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	hover_tween.tween_property(_hover_info_panel, "global_position:y", target_y, 0.25)
	hover_tween.tween_property(_hover_info_panel, "modulate:a", 1.0, 0.25)

func _on_card_mouse_exited() -> void:
	if not is_instance_valid(_hover_info_panel):
		return
	var panel := _hover_info_panel
	_hover_info_panel = null
	var hover_tween := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	hover_tween.tween_property(panel, "global_position:y", panel.global_position.y + 10.0, 0.2)
	hover_tween.tween_property(panel, "modulate:a", 0.0, 0.2)
	hover_tween.chain().tween_callback(panel.queue_free)

# --- LIMPIEZA ---
func _kill_tweens(tweens: Array[Tween]) -> void:
	for tween in tweens:
		if tween and tween.is_running():
			tween.kill()
	tweens.clear()

func _kill_all_tweens() -> void:
	_kill_tweens(_highlight_tweens)
	_kill_tweens(_powerup_tweens)
	if _powerup_popup_tween and _powerup_popup_tween.is_running():
		_powerup_popup_tween.kill()
