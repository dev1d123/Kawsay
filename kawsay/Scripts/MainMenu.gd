extends Control
## Menú principal: navegación, ajustes de audio, créditos y selector de niveles (mapa).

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

	_play_intro_animation()

func _play_intro_animation() -> void:
	main_menu_container.modulate.a = 0.0
	main_menu_container.position.y += 20
	var tween := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(main_menu_container, "modulate:a", 1.0, 0.6)
	tween.tween_property(main_menu_container, "position:y", main_menu_container.position.y - 20, 0.6)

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
