extends Control
## Menú principal: navegación, ajustes de audio, créditos y selector de niveles (mapa).

const SILLAR_TEXTURE: Texture2D = preload("res://Sprites/Prueba/sillar.png")
const SILLAR_TILE_SCALE := 0.06
const GOLD_TEXT := Color(0.96, 0.75, 0.28)
const SILLAR_TEXT := Color(0.12, 0.14, 0.20)

@onready var main_menu_container: Control = $MarginContainer/VBoxContainer
@onready var play_button: Button = $MarginContainer/VBoxContainer/ButtonsContainer/PlayButton
@onready var settings_button: Button = $MarginContainer/VBoxContainer/ButtonsContainer/SettingsButton
@onready var credits_button: Button = $MarginContainer/VBoxContainer/ButtonsContainer/CreditsButton
@onready var quit_button: Button = $MarginContainer/VBoxContainer/ButtonsContainer/QuitButton
@onready var help_button: Button = $HelpButton

@onready var credits_panel: PanelContainer = $CreditsOverlay
@onready var credits_back_button: Button = $CreditsOverlay/MarginContainer/VBoxContainer/BackButton

@onready var settings_panel: PanelContainer = $SettingsOverlay
@onready var settings_back_button: Button = $SettingsOverlay/MarginContainer/VBoxContainer/BackButton
@onready var music_slider: HSlider = $SettingsOverlay/MarginContainer/VBoxContainer/MusicBox/MusicSlider
@onready var sfx_slider: HSlider = $SettingsOverlay/MarginContainer/VBoxContainer/SfxBox/SfxSlider
@onready var music_val_label: Label = $SettingsOverlay/MarginContainer/VBoxContainer/MusicBox/HeaderHBox/MusicValLabel
@onready var sfx_val_label: Label = $SettingsOverlay/MarginContainer/VBoxContainer/SfxBox/HeaderHBox/SfxValLabel

@onready var log_banner: PanelContainer = $LogBanner
@onready var log_label: Label = $LogBanner/MarginContainer/LogLabel

@onready var level_select_overlay: Control = $LevelSelectOverlay
@onready var level_select_back_button: Button = $LevelSelectOverlay/MarginContainer/VBoxContainer/Footer/BackButton
@onready var level_map_view: Node2D = $LevelSelectOverlay/MarginContainer/VBoxContainer/LevelMapViewport/SubViewport/LevelMapView

var _log_tween: Tween

func _ready() -> void:
	AudioManager.play_music("menu")
	UIHelpers.enable_click_sfx(self)

	for panel: Control in [credits_panel, settings_panel]:
		panel.visible = false
		panel.modulate.a = 0.0
		panel.scale = Vector2(0.85, 0.85)
	level_select_overlay.visible = false
	level_select_overlay.modulate.a = 0.0
	log_banner.visible = false
	log_banner.modulate.a = 0.0

	UIHelpers.bind_volume_sliders(music_slider, sfx_slider, music_val_label, sfx_val_label)

	play_button.pressed.connect(_on_play_pressed)
	settings_button.pressed.connect(func(): UIHelpers.pop_in(settings_panel, 0.35))
	settings_back_button.pressed.connect(func(): UIHelpers.pop_out(settings_panel, 0.25))
	credits_button.pressed.connect(func(): UIHelpers.pop_in(credits_panel, 0.35))
	credits_back_button.pressed.connect(func(): UIHelpers.pop_out(credits_panel, 0.25))
	quit_button.pressed.connect(_on_quit_pressed)
	help_button.pressed.connect(_on_help_pressed)
	level_select_back_button.pressed.connect(_on_level_back_pressed)
	level_map_view.level_chosen.connect(_on_level_chosen)

	for btn: Button in [play_button, settings_button, credits_button, quit_button, help_button,
			credits_back_button, settings_back_button, level_select_back_button]:
		UIHelpers.add_hover_scale(btn, 1.06, true, 0.18)

	UIHelpers.apply_custom_fonts(self, _outline_color_for)
	_apply_sillar_tiling_styles()
	_play_intro_animation()

func _play_intro_animation() -> void:
	main_menu_container.modulate.a = 0.0
	main_menu_container.position.y += 20
	var tween := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(main_menu_container, "modulate:a", 1.0, 0.6)
	tween.tween_property(main_menu_container, "position:y", main_menu_container.position.y - 20, 0.6)

## Color del contorno que simula negrita: igual al color del texto.
func _outline_color_for(node: Control) -> Color:
	if node is Button:
		return SILLAR_TEXT
	if node is Label and node.has_theme_color_override("font_color"):
		return node.get_theme_color("font_color")
	return GOLD_TEXT

# --- ESTILO SILLAR DE LOS BOTONES ---
func _apply_sillar_tiling_styles() -> void:
	# JUGAR: pastel menta
	_apply_sillar_tiling_to_button(play_button, Color(0.68, 0.88, 0.78), Color(0.78, 0.95, 0.86), Color(0.08, 0.25, 0.18))

	# Generales: crema / sillar claro
	for btn: Button in [settings_button, credits_button, help_button, credits_back_button, settings_back_button, level_select_back_button]:
		_apply_sillar_tiling_to_button(btn, Color(0.92, 0.90, 0.85), Color(0.98, 0.96, 0.92), Color(0.16, 0.16, 0.22))

	# SALIR: pastel coral
	_apply_sillar_tiling_to_button(quit_button, Color(0.94, 0.72, 0.74), Color(0.98, 0.82, 0.84), Color(0.38, 0.12, 0.15))

func _apply_sillar_tiling_to_button(btn: Button, tint_normal: Color, tint_hover: Color, text_color: Color) -> void:
	var empty_style := StyleBoxEmpty.new()
	for state in ["normal", "hover", "pressed", "focus"]:
		btn.add_theme_stylebox_override(state, empty_style)

	# Fondo sólido detrás de todo
	var solid_bg := ColorRect.new()
	solid_bg.name = "SolidBG"
	solid_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	solid_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	solid_bg.show_behind_parent = true
	solid_bg.color = tint_normal
	btn.add_child(solid_bg)
	btn.move_child(solid_bg, 0)

	# Textura de sillar repetida encima del fondo y detrás del texto
	var sillar_rect := TextureRect.new()
	sillar_rect.name = "SillarBG"
	sillar_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sillar_rect.texture = SILLAR_TEXTURE
	sillar_rect.stretch_mode = TextureRect.STRETCH_TILE
	sillar_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sillar_rect.show_behind_parent = true
	sillar_rect.scale = Vector2(SILLAR_TILE_SCALE, SILLAR_TILE_SCALE)
	sillar_rect.self_modulate = tint_normal
	btn.add_child(sillar_rect)
	btn.move_child(sillar_rect, 1)

	for color_name in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		btn.add_theme_color_override(color_name, text_color)

	# SolidBG se ajusta solo por sus anchors; la textura escalada necesita su tamaño explícito.
	var update_size := func() -> void:
		sillar_rect.size = btn.size / SILLAR_TILE_SCALE
	update_size.call()
	btn.resized.connect(update_size)

	btn.mouse_entered.connect(func() -> void:
		solid_bg.color = tint_hover
		sillar_rect.self_modulate = tint_hover)
	btn.mouse_exited.connect(func() -> void:
		solid_bg.color = tint_normal
		sillar_rect.self_modulate = tint_normal)

# --- AYUDA ---
func _on_help_pressed() -> void:
	_show_log_banner("❓ Ayuda / Información (Próximamente)")
	help_button.pivot_offset = help_button.size / 2.0
	var bounce_tween := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	bounce_tween.tween_property(help_button, "scale", Vector2(1.2, 1.2), 0.12)
	bounce_tween.tween_property(help_button, "scale", Vector2.ONE, 0.15)

# --- SELECTOR DE NIVELES ---
func _on_play_pressed() -> void:
	var menu_tween := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	menu_tween.tween_property(main_menu_container, "modulate:a", 0.0, 0.25)
	menu_tween.tween_property(main_menu_container, "scale", Vector2(0.95, 0.95), 0.25)
	menu_tween.chain().tween_callback(func(): main_menu_container.visible = false)

	level_select_overlay.visible = true
	level_select_overlay.modulate.a = 0.0
	level_select_overlay.scale = Vector2(1.05, 1.05)
	level_select_overlay.pivot_offset = level_select_overlay.size / 2.0
	var overlay_tween := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	overlay_tween.tween_property(level_select_overlay, "modulate:a", 1.0, 0.35)
	overlay_tween.tween_property(level_select_overlay, "scale", Vector2.ONE, 0.35)

func _on_level_back_pressed() -> void:
	var overlay_tween := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	overlay_tween.tween_property(level_select_overlay, "modulate:a", 0.0, 0.25)
	overlay_tween.tween_property(level_select_overlay, "scale", Vector2(0.95, 0.95), 0.25)
	overlay_tween.chain().tween_callback(func(): level_select_overlay.visible = false)

	main_menu_container.visible = true
	main_menu_container.scale = Vector2(0.95, 0.95)
	main_menu_container.pivot_offset = main_menu_container.size / 2.0
	var menu_tween := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	menu_tween.tween_property(main_menu_container, "modulate:a", 1.0, 0.3)
	menu_tween.tween_property(main_menu_container, "scale", Vector2.ONE, 0.3)

func _on_level_chosen(level_num: int) -> void:
	if GameGlobals.is_level_unlocked(level_num):
		_show_log_banner("Iniciando Nivel %d: %s" % [level_num, GameGlobals.get_level_name(level_num)])
		GameGlobals.select_and_start_level(level_num)
	else:
		_show_log_banner("Completa el Nivel %d primero" % (level_num - 1))

func _show_log_banner(message: String) -> void:
	if _log_tween and _log_tween.is_running():
		_log_tween.kill()

	log_label.text = message
	log_banner.visible = true
	log_banner.modulate.a = 0.0
	log_banner.scale = Vector2(0.8, 0.8)
	log_banner.pivot_offset = log_banner.size / 2.0

	_log_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_log_tween.tween_property(log_banner, "modulate:a", 1.0, 0.3)
	_log_tween.tween_property(log_banner, "scale", Vector2.ONE, 0.3)

	var fade_tween := create_tween()
	fade_tween.tween_interval(2.5)
	fade_tween.tween_property(log_banner, "modulate:a", 0.0, 0.4)
	fade_tween.tween_callback(func(): log_banner.visible = false)

func _on_quit_pressed() -> void:
	var tween := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.tween_property(self, "modulate:a", 0.0, 0.3)
	tween.tween_callback(func(): get_tree().quit())
