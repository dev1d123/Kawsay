class_name UIHelpers
extends RefCounted
## Utilidades de interfaz compartidas por el menú principal y la escena de juego.

const FONT_REGULAR: FontFile = preload("res://Font/MoonlitFlow-Regular.ttf")
const FONT_ITALIC: FontFile = preload("res://Font/MoonlitFlow-Italic.ttf")

## Nodos cuyo nombre contiene alguna de estas palabras usan la fuente itálica.
const ITALIC_NAME_KEYWORDS: Array[String] = ["sub", "desc", "badge", "info", "objective"]

const CLICK_SFX_META := &"_click_sfx_connected"

## Aplica las fuentes del juego a todos los textos bajo `node`.
## Con `outline_color_fn`, además simula negrita con un contorno del color que devuelva.
static func apply_custom_fonts(node: Node, outline_color_fn: Callable = Callable()) -> void:
	if node is Label or node is Button or node is LineEdit or node is RichTextLabel:
		var node_name := String(node.name).to_lower()
		var use_italic := ITALIC_NAME_KEYWORDS.any(func(k): return k in node_name)
		node.add_theme_font_override("font", FONT_ITALIC if use_italic else FONT_REGULAR)

		if outline_color_fn.is_valid():
			var outline := 3 if node.get_theme_font_size("font_size") > 20 else 2
			node.add_theme_color_override("font_outline_color", outline_color_fn.call(node))
			node.add_theme_constant_override("outline_size", outline)

	for child in node.get_children():
		apply_custom_fonts(child, outline_color_fn)

## Reproduce el sonido de clic en todos los botones bajo `root`
## y en los que se creen mientras `root` esté en el árbol.
static func enable_click_sfx(root: Node) -> void:
	_connect_click_sfx_recursive(root)
	var tree := root.get_tree()
	var on_node_added := func(node: Node) -> void:
		if node is Button:
			_connect_click_sfx(node)
	tree.node_added.connect(on_node_added)
	root.tree_exiting.connect(func() -> void:
		if tree.node_added.is_connected(on_node_added):
			tree.node_added.disconnect(on_node_added)
	, CONNECT_ONE_SHOT)

static func _connect_click_sfx_recursive(node: Node) -> void:
	if node is Button:
		_connect_click_sfx(node)
	for child in node.get_children():
		_connect_click_sfx_recursive(child)

static func _connect_click_sfx(btn: Button) -> void:
	if btn.has_meta(CLICK_SFX_META):
		return
	btn.set_meta(CLICK_SFX_META, true)
	btn.pressed.connect(func() -> void: AudioManager.play_sfx("button_click"))

## Animación de escala al pasar el ratón (y opcionalmente al presionar).
static func add_hover_scale(btn: Button, hover_scale: float, animate_press: bool = false, duration: float = 0.15) -> void:
	btn.pivot_offset = btn.size / 2.0
	btn.resized.connect(func() -> void: btn.pivot_offset = btn.size / 2.0)
	btn.mouse_entered.connect(func() -> void:
		_tween_scale(btn, hover_scale, duration, Tween.TRANS_BACK))
	btn.mouse_exited.connect(func() -> void:
		_tween_scale(btn, 1.0, duration, Tween.TRANS_CUBIC))
	if animate_press:
		btn.button_down.connect(func() -> void:
			_tween_scale(btn, 0.95, 0.1, Tween.TRANS_CUBIC))
		btn.button_up.connect(func() -> void:
			_tween_scale(btn, hover_scale, 0.1, Tween.TRANS_CUBIC))

static func _tween_scale(ctrl: Control, target: float, duration: float, trans: Tween.TransitionType) -> void:
	var tween := ctrl.create_tween().set_trans(trans).set_ease(Tween.EASE_OUT)
	tween.tween_property(ctrl, "scale", Vector2(target, target), duration)

## Muestra un panel modal con fundido y escala.
static func pop_in(panel: Control, duration: float = 0.3) -> Tween:
	panel.visible = true
	panel.modulate.a = 0.0
	panel.scale = Vector2(0.85, 0.85)
	panel.pivot_offset = panel.size / 2.0
	var tween := panel.create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(panel, "modulate:a", 1.0, duration)
	tween.tween_property(panel, "scale", Vector2.ONE, duration)
	return tween

## Oculta un panel modal con fundido y escala.
static func pop_out(panel: Control, duration: float = 0.2) -> void:
	var tween := panel.create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(panel, "modulate:a", 0.0, duration)
	tween.tween_property(panel, "scale", Vector2(0.85, 0.85), duration)
	tween.chain().tween_callback(func() -> void: panel.visible = false)

## Conecta los sliders de volumen al AudioManager y mantiene sus etiquetas en %.
static func bind_volume_sliders(music_slider: HSlider, sfx_slider: HSlider, music_label: Label, sfx_label: Label) -> void:
	music_slider.value = AudioManager.get_music_volume()
	sfx_slider.value = AudioManager.get_sfx_volume()
	var refresh := func() -> void:
		music_label.text = "%d%%" % int(round(music_slider.value * 100))
		sfx_label.text = "%d%%" % int(round(sfx_slider.value * 100))
	music_slider.value_changed.connect(func(v: float) -> void:
		AudioManager.set_music_volume(v)
		refresh.call())
	sfx_slider.value_changed.connect(func(v: float) -> void:
		AudioManager.set_sfx_volume(v)
		refresh.call())
	refresh.call()

## Crea un StyleBoxFlat con fondo y borde uniforme.
static func make_panel_style(bg: Color, border: Color, border_width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(border_width)
	return style

## Crea un MarginContainer con márgenes horizontales y verticales.
static func make_margin(horizontal: int, vertical: int) -> MarginContainer:
	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", horizontal)
	margin.add_theme_constant_override("margin_right", horizontal)
	margin.add_theme_constant_override("margin_top", vertical)
	margin.add_theme_constant_override("margin_bottom", vertical)
	return margin

## Crea un VBoxContainer con la separación indicada.
static func make_vbox(separation: int) -> VBoxContainer:
	var vbox := VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override("separation", separation)
	return vbox

## Crea un Label que no intercepta el ratón.
static func make_label(text: String, font_size: int, color: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var lbl := Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.text = text
	lbl.horizontal_alignment = align
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	return lbl
