extends CanvasLayer

const GameAudio = preload("res://scripts/game_audio.gd")

const MAIN_MENU := "res://scenes/main/main_menu.tscn"
const CREAM := Color("#E9E3C6")
const GREEN := Color("#B9DDA6")
const BORDER := Color("#91A78A")
const GLYPHS := {
 "A":"01110/10001/10001/11111/10001/10001/10001",
 "B":"11110/10001/10001/11110/10001/10001/11110",
 "C":"01111/10000/10000/10000/10000/10000/01111",
 "D":"11110/10001/10001/10001/10001/10001/11110",
 "E":"11111/10000/10000/11110/10000/10000/11111",
 "F":"11111/10000/10000/11110/10000/10000/10000",
 "G":"01111/10000/10000/10111/10001/10001/01111",
 "H":"10001/10001/10001/11111/10001/10001/10001",
 "I":"11111/00100/00100/00100/00100/00100/11111",
 "J":"00111/00010/00010/00010/10010/10010/01100",
 "K":"10001/10010/10100/11000/10100/10010/10001",
 "L":"10000/10000/10000/10000/10000/10000/11111",
 "M":"10001/11011/10101/10101/10001/10001/10001",
 "N":"10001/11001/10101/10011/10001/10001/10001",
 "O":"01110/10001/10001/10001/10001/10001/01110",
 "P":"11110/10001/10001/11110/10000/10000/10000",
 "Q":"01110/10001/10001/10001/10101/10010/01101",
 "R":"11110/10001/10001/11110/10100/10010/10001",
 "S":"01111/10000/10000/01110/00001/00001/11110",
 "T":"11111/00100/00100/00100/00100/00100/00100",
 "U":"10001/10001/10001/10001/10001/10001/01110",
 "V":"10001/10001/10001/10001/10001/01010/00100",
 "W":"10001/10001/10001/10101/10101/11011/10001",
 "X":"10001/10001/01010/00100/01010/10001/10001",
 "Y":"10001/10001/01010/00100/00100/00100/00100",
 "Z":"11111/00001/00010/00100/01000/10000/11111",
 "0":"01110/10001/10011/10101/11001/10001/01110",
 "1":"00100/01100/00100/00100/00100/00100/01110",
 "2":"01110/10001/00001/00010/00100/01000/11111",
 "3":"11110/00001/00001/01110/00001/00001/11110",
 "4":"00010/00110/01010/10010/11111/00010/00010",
 "5":"11111/10000/10000/11110/00001/00001/11110",
 "6":"01110/10000/10000/11110/10001/10001/01110",
 "7":"11111/00001/00010/00100/01000/01000/01000",
 "8":"01110/10001/10001/01110/10001/10001/01110",
 "9":"01110/10001/10001/01111/00001/00001/01110",
 ".":"00000/00000/00000/00000/00000/00110/00110",
 "/":"00001/00001/00010/00100/01000/10000/10000",
 "?":"01110/10001/00001/00010/00100/00000/00100",
 "(":"00010/00100/01000/01000/01000/00100/00010",
 ")":"01000/00100/00010/00010/00010/00100/01000",
 "-":"00000/00000/00000/11111/00000/00000/00000",
 ":":"00000/00100/00100/00000/00100/00100/00000"
}


var overlay: ColorRect
var normal_menu: Control
var confirmation: Control
var settings_menu: Control
var settings_status: Label
var subtitle: Label
var audio_sliders: Dictionary = {}
var audio_value_labels: Dictionary = {}
var settings_button: Button
var touch_pause_button: Button
var confirm_text: Label
var error_label: Label
var resume_button: Button
var cancel_button: Button
var pending_action: String = ""
var owns_pause: bool = false
var transitioning: bool = false
var opening_tween: Tween

@onready var shift = get_parent().get_node("ShiftManager")
@onready var interaction = get_parent().get_node("CheckoutInteraction")

func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	build_pause_menu()
	build_touch_pause_button()


# A pointer-friendly pause control for Android, Web and desktop.
# Uses the existing pause flow and shares its guard conditions.
func build_touch_pause_button() -> void:
	touch_pause_button = Button.new()
	touch_pause_button.name = "OnScreenPause"
	touch_pause_button.tooltip_text = "Pause shift"
	touch_pause_button.focus_mode = Control.FOCUS_NONE
	touch_pause_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	touch_pause_button.add_theme_stylebox_override("normal", button_style(Color("#30483B")))
	touch_pause_button.add_theme_stylebox_override("hover", button_style(Color("#587D58")))
	touch_pause_button.add_theme_stylebox_override("pressed", button_style(Color("#23392C")))
	add_child(touch_pause_button)
	touch_pause_button.position = Vector2(600, 1)
	touch_pause_button.size = Vector2(38, 25)
	# Two crisp pixel-art bars, with mouse events passed to the Button.
	make_rect(touch_pause_button, Vector2(13, 6), Vector2(4, 13), CREAM)
	make_rect(touch_pause_button, Vector2(21, 6), Vector2(4, 13), CREAM)
	touch_pause_button.pressed.connect(on_touch_pause_pressed)
	update_touch_pause_button()


func _process(_delta: float) -> void:
	update_touch_pause_button()


func update_touch_pause_button() -> void:
	if not is_instance_valid(touch_pause_button):
		return
	var available: bool = not transitioning and not owns_pause and not get_tree().paused and not shift.closing and not shift.shift_finished
	touch_pause_button.visible = available


func on_touch_pause_pressed() -> void:
	if transitioning or owns_pause or get_tree().paused or shift.closing or shift.shift_finished:
		return
	pause_shift()


func _input(event: InputEvent) -> void:
	if transitioning or not event.is_action_pressed("ui_cancel") or event.is_echo():
		return
	if shift.closing or shift.shift_finished:
		return
	if get_tree().paused and not owns_pause:
		return
	get_viewport().set_input_as_handled()
	if owns_pause:
		if settings_menu.visible:
			close_settings()
		elif confirmation.visible:
			show_normal_menu()
		else:
			resume_shift()
	else:
		pause_shift()

func pause_shift() -> void:
	# A mouse release during pause would otherwise leave a dragged item stuck.
	if interaction.checkout_busy and is_instance_valid(interaction.checkout):
		var items = interaction.checkout.get_node_or_null("GroceryItems")
		if items != null and is_instance_valid(items.dragged_item):
			var item: Sprite2D = items.dragged_item
			items.return_to_home(item)
			item.z_index = 0
			items.dragged_item = null
			items.drag_offset = Vector2.ZERO
	owns_pause = true
	get_tree().paused = true
	update_touch_pause_button()
	overlay.show()
	show_normal_menu()
	if opening_tween != null and opening_tween.is_valid():
		opening_tween.kill()
	overlay.modulate.a = 0.0
	opening_tween = create_tween()
	opening_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	opening_tween.tween_property(overlay, "modulate:a", 1.0, 0.15)

func resume_shift() -> void:
	if not owns_pause:
		return
	if opening_tween != null and opening_tween.is_valid():
		opening_tween.kill()
	overlay.hide()
	owns_pause = false
	get_tree().paused = false
	update_touch_pause_button()

func show_normal_menu() -> void:
	pending_action = ""
	confirmation.hide()
	settings_menu.hide()
	subtitle.text = "Your shift is on hold."
	normal_menu.show()
	error_label.text = ""
	resume_button.grab_focus()

func ask_confirmation(action: String) -> void:
	pending_action = action
	normal_menu.hide()
	settings_menu.hide()
	confirmation.show()
	confirm_text.text = "Restart this shift?" if action == "restart" else "Return to the main menu?"
	cancel_button.grab_focus()

func confirm_action() -> void:
	if pending_action.is_empty() or transitioning:
		return
	transitioning = true
	var tree := get_tree()
	tree.paused = false
	var error: Error
	if pending_action == "restart":
		error = tree.reload_current_scene()
	else:
		error = tree.change_scene_to_file(MAIN_MENU)
	if error != OK:
		transitioning = false
		tree.paused = true
		show_normal_menu()
		error_label.text = "Could not change scene."
		push_error("Pause menu scene change failed: " + str(error))

func build_pause_menu() -> void:
	overlay = make_rect(self, Vector2.ZERO, Vector2(640, 360), Color(0.04, 0.09, 0.07, 0.82))
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	var frame := make_rect(overlay, Vector2(150, 41), Vector2(340, 278), BORDER)
	var panel := make_rect(frame, Vector2(2, 2), Vector2(336, 274), Color("#30483B"))
	center_pixel_text(panel, "CASHIER CHAOS", Vector2(10, 12), Vector2(316, 16), 1, GREEN)
	center_pixel_text(panel, "PAUSED", Vector2(10, 35), Vector2(316, 30), 3, CREAM)
	subtitle = make_label(panel, "Your shift is on hold.", Vector2(10, 67), Vector2(316, 18), 11, CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	make_rect(panel, Vector2(20, 93), Vector2(296, 1), BORDER)
	normal_menu = Control.new()
	normal_menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(normal_menu)
	resume_button = make_button(normal_menu, "RESUME SHIFT", Vector2(48, 103), Vector2(240, 26), resume_shift, true)
	make_button(normal_menu, "RESTART SHIFT", Vector2(48, 135), Vector2(240, 26), ask_confirmation.bind("restart"))
	settings_button = make_button(normal_menu, "SETTINGS", Vector2(48, 167), Vector2(240, 26), show_settings)
	make_button(normal_menu, "MAIN MENU", Vector2(48, 199), Vector2(240, 26), ask_confirmation.bind("menu"))
	error_label = make_label(normal_menu, "", Vector2(12, 228), Vector2(312, 15), 9, Color("#E8A29A"), HORIZONTAL_ALIGNMENT_CENTER)
	center_pixel_text(normal_menu, "TAP RESUME TO CONTINUE" if OS.has_feature("mobile") else "ESC TO RESUME", Vector2(10, 248), Vector2(316, 18), 1, GREEN)
	confirmation = Control.new()
	confirmation.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(confirmation)
	confirm_text = make_label(confirmation, "", Vector2(10, 108), Vector2(316, 24), 15, CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	make_label(confirmation, "Current shift progress will be lost.", Vector2(10, 137), Vector2(316, 20), 11, Color("#E8A29A"), HORIZONTAL_ALIGNMENT_CENTER)
	cancel_button = make_button(confirmation, "BACK", Vector2(35, 182), Vector2(126, 30), show_normal_menu, true)
	make_button(confirmation, "CONFIRM", Vector2(175, 182), Vector2(126, 30), confirm_action)
	center_pixel_text(confirmation, "ESC TO GO BACK", Vector2(10, 239), Vector2(316, 18), 1, GREEN)
	confirmation.hide()
	build_audio_settings(panel)
	overlay.hide()

# Shared audio settings. These controls inherit PROCESS_MODE_ALWAYS
# from the pause layer, so they remain interactive while the tree is paused.
func build_audio_settings(panel: Control) -> void:
	settings_menu = Control.new()
	settings_menu.name = "AudioSettings"
	settings_menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(settings_menu)
	for i in range(GameAudio.BUS_NAMES.size()):
		var bus_name: String = GameAudio.BUS_NAMES[i]
		var y := 101 + i * 39
		pixel_text(settings_menu, bus_name.to_upper(), Vector2(34, y + 3), 1, CREAM)
		var value_label := make_label(settings_menu, "100%", Vector2(240, y), Vector2(62, 14), 11, GREEN, HORIZONTAL_ALIGNMENT_RIGHT)
		var slider := HSlider.new()
		slider.name = bus_name + "Volume"
		slider.min_value = 0.0
		slider.max_value = 100.0
		slider.step = 1.0
		slider.tooltip_text = bus_name + " volume"
		configure_volume_slider(slider)
		settings_menu.add_child(slider)
		slider.position = Vector2(34, y + 16)
		slider.size = Vector2(268, 17)
		slider.value_changed.connect(on_audio_changed.bind(bus_name, value_label))
		audio_sliders[bus_name] = slider
		audio_value_labels[bus_name] = value_label
	make_button(settings_menu, "BACK", Vector2(98, 223), Vector2(140, 25), close_settings, true)
	settings_status = make_label(settings_menu, "Saved automatically", Vector2(10, 250), Vector2(316, 16), 9, GREEN, HORIZONTAL_ALIGNMENT_CENTER)
	settings_menu.hide()


func configure_volume_slider(slider: HSlider) -> void:
	var track := StyleBoxFlat.new()
	track.bg_color = Color("#20372F")
	track.border_color = BORDER
	track.set_border_width_all(1)
	track.set_content_margin(SIDE_TOP, 3)
	track.set_content_margin(SIDE_BOTTOM, 3)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("#82A77A")
	fill.set_content_margin(SIDE_TOP, 3)
	fill.set_content_margin(SIDE_BOTTOM, 3)
	slider.add_theme_stylebox_override("slider", track)
	slider.add_theme_stylebox_override("grabber_area", fill)
	slider.add_theme_stylebox_override("grabber_area_highlight", fill)
	# Small original pixel-art handles, with brighter hover/keyboard focus.
	var handle := Image.create(10, 14, false, Image.FORMAT_RGBA8)
	handle.fill(Color("#20372F"))
	handle.fill_rect(Rect2i(1, 1, 8, 12), CREAM)
	handle.fill_rect(Rect2i(3, 3, 4, 8), Color("#91A78A"))
	slider.add_theme_icon_override("grabber", ImageTexture.create_from_image(handle))
	var highlighted := Image.create(10, 14, false, Image.FORMAT_RGBA8)
	highlighted.copy_from(handle)
	highlighted.fill_rect(Rect2i(1, 1, 8, 12), GREEN)
	slider.add_theme_icon_override("grabber_highlight", ImageTexture.create_from_image(highlighted))
	slider.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func show_settings() -> void:
	if not owns_pause or transitioning:
		return
	GameAudio.ensure_buses()
	var values := GameAudio.load_settings()
	for bus_name in GameAudio.BUS_NAMES:
		var slider := audio_sliders[bus_name] as HSlider
		var value_label := audio_value_labels[bus_name] as Label
		var value := float(values[bus_name])
		slider.set_value_no_signal(value)
		value_label.text = "%d%%" % roundi(value)
	normal_menu.hide()
	confirmation.hide()
	subtitle.text = "Audio settings / shift on hold"
	settings_status.text = "Saved automatically"
	settings_status.add_theme_color_override("font_color", GREEN)
	settings_menu.show()
	(audio_sliders["Master"] as HSlider).grab_focus()


func on_audio_changed(value: float, bus_name: String, value_label: Label) -> void:
	var saved := GameAudio.save_volume(bus_name, value)
	value_label.text = "%d%%" % roundi(value)
	settings_status.text = "Saved automatically" if saved else "Could not save settings"
	settings_status.add_theme_color_override("font_color", GREEN if saved else Color("#E8A29A"))


func close_settings() -> void:
	show_normal_menu()
	settings_button.grab_focus()


func make_rect(parent: Node, at: Vector2, dimensions: Vector2, tint: Color) -> ColorRect:
	var rect := ColorRect.new()
	rect.color = tint
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(rect)
	rect.position = at
	rect.size = dimensions
	return rect


func make_label(parent: Node, value: String, at: Vector2, dimensions: Vector2, font_size: int, tint: Color, alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := Label.new()
	label.text = value
	label.horizontal_alignment = alignment
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", tint)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	label.position = at
	label.size = dimensions
	return label


func make_button(parent: Node, caption: String, at: Vector2, dimensions: Vector2, callback: Callable, primary: bool = false) -> Button:
	var button := Button.new()
	button.text = caption
	button.add_theme_font_size_override("font_size", 12)
	for color_name in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(color_name, CREAM)
	button.add_theme_color_override("font_disabled_color", Color("#A3AEA0"))
	button.add_theme_stylebox_override("normal", button_style(Color("#587D58") if primary else Color("#30483B")))
	button.add_theme_stylebox_override("hover", button_style(Color("#71946A")))
	button.add_theme_stylebox_override("pressed", button_style(Color("#23392C")))
	button.add_theme_stylebox_override("disabled", button_style(Color("#2C3D33")))
	var focus := button_style(Color.TRANSPARENT)
	focus.border_color = GREEN
	focus.set_border_width_all(2)
	button.add_theme_stylebox_override("focus", focus)
	parent.add_child(button)
	button.reset_size()
	button.position = at
	button.size = dimensions
	button.pressed.connect(callback)
	# Keep the real Button (keyboard focus and accessible text), but draw
	# our original bitmap lettering over the standard label.
	for color_name in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color"]:
		button.add_theme_color_override(color_name, Color.TRANSPARENT)
	var visible_caption := "SCORES (SOON)" if caption.contains("SOON") else caption
	var pixel_scale := 2
	if (visible_caption.length() * 6 - 1) * pixel_scale > dimensions.x - 8:
		pixel_scale = 1
	var ink := CREAM
	if caption.contains("SOON") or (caption == "QUIT" and OS.has_feature("web")):
		ink = Color("#A3AEA0")
	center_pixel_text(button, visible_caption, Vector2.ZERO, dimensions, pixel_scale, ink)
	return button


func button_style(tint: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = tint
	style.border_color = BORDER
	style.set_border_width_all(1)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		style.set_content_margin(side, 2)
	return style


# Original 5 x 7 bitmap lettering, generated without external font files.
func bitmap_text(value: String, ink: Color) -> ImageTexture:
	var upper := value.to_upper()
	var img := Image.create(maxi(1, upper.length() * 6 - 1), 7, false, Image.FORMAT_RGBA8)
	img.fill(Color.TRANSPARENT)
	for i in range(upper.length()):
		var letter := upper.substr(i, 1)
		if not GLYPHS.has(letter):
			continue
		var pattern: String = GLYPHS[letter]
		var rows := pattern.split("/")
		for y in range(7):
			for x in range(5):
				if rows[y].substr(x, 1) == "1":
					img.set_pixel(i * 6 + x, y, ink)
	return ImageTexture.create_from_image(img)


func pixel_text(parent: Node, value: String, at: Vector2, pixel_scale: int, ink: Color) -> TextureRect:
	var label := TextureRect.new()
	label.texture = bitmap_text(value, ink)
	label.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	label.stretch_mode = TextureRect.STRETCH_SCALE
	label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	label.position = at.round()
	label.size = label.texture.get_size() * pixel_scale
	return label


func center_pixel_text(parent: Node, value: String, at: Vector2, area: Vector2, pixel_scale: int, ink: Color) -> TextureRect:
	var extent := Vector2(maxi(1, value.length() * 6 - 1), 7) * pixel_scale
	return pixel_text(parent, value, at + (area - extent) * 0.5, pixel_scale, ink)
