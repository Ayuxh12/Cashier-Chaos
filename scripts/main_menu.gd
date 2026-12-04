extends Control

const GameAudio = preload("res://scripts/game_audio.gd")
var game_audio: GameAudio
var settings_status: Label

const HighScores = preload("res://scripts/high_scores.gd")

const GAMEPLAY_SCENE := "res://scenes/main/gameplay.tscn"
const CHECKOUT_ART := "res://assets/sprites/ui/checkout_base.png"
const GROCERY_PATH := "res://assets/sprites/groceries/"
const CREAM := Color("#E9E3C6")
const GREEN := Color("#B9DDA6")
const DARK := Color("#20372F")
const BORDER := Color("#91A78A")

var menu_panel: Control
var dialog: Control
var play_button: Button
var starting: bool = false

var preview_clock: float = 0.0
var demo_items: Array[Sprite2D] = []
var demo_people: Array[AnimatedSprite2D] = []
var demo_prices: Array[int] = []
var demo_flash: ColorRect
var demo_register: TextureRect
var demo_register_value: String = ""
var open_light: ColorRect

const CHARACTER_PATH := "res://assets/sprites/characters/PixelTownsfolk/sheets/"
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


func _ready() -> void:
	game_audio = GameAudio.new()
	add_child(game_audio)
	game_audio.start_audio(true)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	build_menu()
	play_button.grab_focus()


# The project uses a 640 x 360 logical canvas.
func build_menu() -> void:
	make_rect(self, Vector2.ZERO, Vector2(640, 360), DARK)
	make_rect(self, Vector2(0, 0), Vector2(640, 24), Color("#304B40"))
	make_rect(self, Vector2(0, 24), Vector2(640, 2), BORDER)
	pixel_text(self, "CASHIER CHAOS / SUPERMARKET SIM", Vector2(16, 8), 1, CREAM)
	pixel_text(self, "V0.1", Vector2(600, 8), 1, GREEN)

	menu_panel = Control.new()
	menu_panel.name = "MenuPanel"
	menu_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(menu_panel)

	pixel_text(menu_panel, "CASHIER", Vector2(26, 42), 4, Color("#101E19"))
	pixel_text(menu_panel, "CASHIER", Vector2(24, 39), 4, CREAM)
	pixel_text(menu_panel, "CHAOS", Vector2(26, 77), 4, Color("#101E19"))
	pixel_text(menu_panel, "CHAOS", Vector2(24, 74), 4, GREEN)
	make_label(menu_panel, "Scan. Bag. Pay. Repeat.", Vector2(25, 105), Vector2(215, 18), 11, CREAM)
	play_button = make_button(menu_panel, "PLAY", Vector2(24, 135), Vector2(212, 27), start_game, true)
	make_button(menu_panel, "HOW TO PLAY", Vector2(24, 165), Vector2(212, 27), show_instructions)
	make_button(menu_panel, "HIGH SCORES", Vector2(24, 195), Vector2(212, 27), show_high_scores)
	make_button(menu_panel, "SETTINGS", Vector2(24, 225), Vector2(212, 27), show_settings)
	make_button(menu_panel, "CREDITS", Vector2(24, 255), Vector2(212, 27), show_credits)
	var quit_button := make_button(menu_panel, "QUIT", Vector2(24, 285), Vector2(212, 27), quit_game)
	quit_button.disabled = OS.has_feature("web")

	# A framed preview reuses the original checkout artwork.
	make_rect(menu_panel, Vector2(254, 36), Vector2(370, 280), Color("#162820"))
	make_rect(menu_panel, Vector2(257, 39), Vector2(364, 274), Color("#415E4C"))
	center_pixel_text(menu_panel, "READY FOR YOUR SHIFT?", Vector2(264, 45), Vector2(350, 28), 2, CREAM)
	make_rect(menu_panel, Vector2(270, 79), Vector2(338, 192), Color("#111D18"))

	build_animated_preview()
	open_light = make_rect(menu_panel, Vector2(275, 291), Vector2(5, 5), GREEN)

	center_pixel_text(menu_panel, "LIVE CHECKOUT DEMO", Vector2(280, 280), Vector2(320, 22), 2, CREAM)
	make_rect(self, Vector2(16, 329), Vector2(608, 1), BORDER)
	make_label(self, "3-minute shifts   /   Cash & card payments   /   Rush hour", Vector2(16, 332), Vector2(608, 20), 10, GREEN, HORIZONTAL_ALIGNMENT_CENTER)


func start_game() -> void:
	if starting:
		return
	starting = true
	play_button.disabled = true
	get_tree().paused = false
	var error := get_tree().change_scene_to_file(GAMEPLAY_SCENE)
	if error != OK:
		starting = false
		play_button.disabled = false
		show_dialog("COULD NOT START", "Check that gameplay.tscn exists at:\n" + GAMEPLAY_SCENE)


func quit_game() -> void:
	if not OS.has_feature("web"):
		get_tree().quit()


func show_instructions() -> void:
	show_dialog("HOW TO PLAY", "1. Wait for a customer and click the register.\n2. Drag groceries onto the scanner.\n3. Click scanned groceries to bag them.\n4. Press PAY and select cash or card.\n5. Cash: select exact change, then press OK.\n6. Card: enter the fictional code, then ENT.\n7. If declined, return the groceries.\n\nServe as many customers as possible before time runs out!")


func show_high_scores() -> void:
	var panel := show_dialog("HIGH SCORES", "")
	var scores := HighScores.load_scores()
	make_label(panel, "TOP 5 / STANDARD SHIFTS", Vector2(20, 52), Vector2(320, 18), 10, CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	var headings := ["RANK", "SCORE", "SERVED", "REVENUE"]
	var xs := [24, 85, 165, 235]
	var widths := [50, 72, 64, 100]
	for i in range(headings.size()):
		center_pixel_text(panel, headings[i], Vector2(xs[i], 78), Vector2(widths[i], 14), 1, GREEN)
	make_rect(panel, Vector2(20, 95), Vector2(320, 1), BORDER)
	for i in range(5):
		var y := 99 + i * 25
		make_rect(panel, Vector2(20, y), Vector2(320, 23), Color("#365144") if i % 2 == 0 else Color("#30483B"))
		var values := ["%02d" % (i + 1), "-", "-", "-"]
		if i < scores.size():
			var entry := scores[i]
			values = ["%02d" % (i + 1), str(entry["score"]), str(entry["served"]), "₹%d" % int(entry["revenue"])]
		for column in range(values.size()):
			var ink := GREEN if column == 1 else CREAM
			make_label(panel, values[column], Vector2(xs[column], y), Vector2(widths[column], 23), 12, ink, HORIZONTAL_ALIGNMENT_CENTER)
	var hint := "Complete a standard shift to set a record." if scores.is_empty() else "Saved locally / Score, then revenue"
	make_label(panel, hint, Vector2(20, 225), Vector2(320, 17), 10, CREAM, HORIZONTAL_ALIGNMENT_CENTER)


func show_credits() -> void:
	var panel := show_dialog("CREDITS", "")
	make_label(panel, "GAME DESIGN & DEVELOPMENT", Vector2(22, 56), Vector2(316, 12), 9, GREEN)
	make_label(panel, "Ayush Shaharkar", Vector2(22, 69), Vector2(316, 18), 14, CREAM)
	make_label(panel, "ART & ASSETS", Vector2(22, 91), Vector2(316, 12), 9, GREEN)
	make_label(panel, "Modern Shops & Stores - Art by Gridwright", Vector2(22, 104), Vector2(316, 15), 11, CREAM)
	make_credit_link(panel, "gridwright.store", "https://gridwright.store", Vector2(22, 119))
	make_label(panel, "Pixel Townsfolk - Anemon Creative", Vector2(22, 133), Vector2(316, 15), 11, CREAM)
	make_label(panel, "Pixel Mart - ghostpixxells (CC0 1.0)", Vector2(22, 149), Vector2(316, 15), 11, CREAM)
	make_label(panel, "AI-assisted artwork, audio and development", Vector2(22, 167), Vector2(316, 14), 10, CREAM)
	make_label(panel, "GAME ENGINE", Vector2(22, 185), Vector2(316, 12), 9, GREEN)
	make_label(panel, "Godot Engine 4 / GDScript", Vector2(22, 198), Vector2(316, 15), 11, CREAM)
	make_credit_link(panel, "godotengine.org/license", "https://godotengine.org/license/", Vector2(22, 213))
	make_label(panel, "© 2026 Ayush Shaharkar", Vector2(22, 229), Vector2(316, 13), 10, GREEN)


func make_credit_link(parent: Node, caption: String, url: String, at: Vector2) -> void:
	var link := LinkButton.new()
	link.text = caption
	link.uri = url
	link.add_theme_font_size_override("font_size", 10)
	link.add_theme_color_override("font_color", GREEN)
	link.add_theme_color_override("font_hover_color", CREAM)
	link.add_theme_color_override("font_pressed_color", CREAM)
	parent.add_child(link)
	link.position = at
	link.size = Vector2(316, 14)


func show_settings() -> void:
	var panel := show_dialog("SETTINGS", "")
	var values := GameAudio.load_settings()
	var first_slider: HSlider
	for i in range(GameAudio.BUS_NAMES.size()):
		var bus_name: String = GameAudio.BUS_NAMES[i]
		var y := 57 + i * 51
		make_label(panel, bus_name.to_upper(), Vector2(26, y), Vector2(210, 16), 11, CREAM)
		var value_label := make_label(panel, "%d%%" % roundi(float(values[bus_name])), Vector2(270, y), Vector2(64, 16), 11, GREEN, HORIZONTAL_ALIGNMENT_RIGHT)
		var slider := HSlider.new()
		slider.min_value = 0
		slider.max_value = 100
		slider.step = 1
		slider.value = float(values[bus_name])
		panel.add_child(slider)
		slider.position = Vector2(26, y + 18)
		slider.size = Vector2(308, 20)
		slider.value_changed.connect(on_audio_changed.bind(bus_name, value_label))
		if i == 0:
			first_slider = slider
	settings_status = make_label(panel, "Saved automatically / Master controls all audio", Vector2(20, 215), Vector2(320, 20), 9, GREEN, HORIZONTAL_ALIGNMENT_CENTER)
	if is_instance_valid(first_slider):
		first_slider.grab_focus()


func on_audio_changed(value: float, bus_name: String, value_label: Label) -> void:
	var saved := GameAudio.save_volume(bus_name, value)
	value_label.text = "%d%%" % roundi(value)
	if is_instance_valid(settings_status):
		settings_status.text = "Settings saved" if saved else "Could not save settings"


func show_dialog(title_text: String, body_text: String) -> Control:
	if is_instance_valid(dialog):
		dialog.queue_free()
	menu_panel.hide()
	dialog = Control.new()
	dialog.name = "MenuDialog"
	add_child(dialog)
	dialog.position = Vector2.ZERO
	dialog.size = Vector2(640, 360)
	var shade := make_rect(dialog, Vector2.ZERO, Vector2(640, 360), Color("#15281F"))
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	make_rect(dialog, Vector2(138, 33), Vector2(364, 294), BORDER)
	var panel := make_rect(dialog, Vector2(140, 35), Vector2(360, 290), Color("#2B4437"))
	center_pixel_text(panel, title_text, Vector2(18, 12), Vector2(324, 30), 2, GREEN)
	make_rect(panel, Vector2(20, 48), Vector2(320, 1), BORDER)
	var body := make_label(panel, body_text, Vector2(22, 60), Vector2(316, 182), 11, CREAM)
	body.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var back := make_button(panel, "BACK", Vector2(100, 247), Vector2(160, 28), close_dialog, true)
	back.grab_focus()
	return panel


func close_dialog() -> void:
	if is_instance_valid(dialog):
		dialog.queue_free()
	dialog = null
	menu_panel.show()
	play_button.grab_focus()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and is_instance_valid(dialog):
		close_dialog()
		get_viewport().set_input_as_handled()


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
	button.button_down.connect(game_audio.play_click)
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


# The entire preview is decorative. It never runs the real checkout scene.
func build_animated_preview() -> void:
	if not ResourceLoader.exists(CHECKOUT_ART):
		make_label(menu_panel, "CHECKOUT ART NOT FOUND", Vector2(272, 145), Vector2(334, 30), 14, CREAM, HORIZONTAL_ALIGNMENT_CENTER)
		return

	var preview := Node2D.new()
	preview.name = "AnimatedCheckoutPreview"
	preview.position = Vector2(279, 85)
	preview.scale = Vector2(0.5, 0.5)
	preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	menu_panel.add_child(preview)

	var background := Sprite2D.new()
	background.texture = load(CHECKOUT_ART) as Texture2D
	background.centered = false
	preview.add_child(background)

	var files := ["Woman.png", "Teen.png", "Grandma.png", "Businessman.png"]
	for i in range(files.size()):
		var path: String = CHARACTER_PATH + files[i]
		if not ResourceLoader.exists(path):
			continue
		var sheet := load(path) as Texture2D
		if sheet == null:
			continue
		var frames := SpriteFrames.new()
		frames.remove_animation("default")
		frames.add_animation("idle")
		frames.set_animation_speed("idle", 2.0)
		frames.set_animation_loop("idle", true)
		for column in range(2):
			var atlas := AtlasTexture.new()
			atlas.atlas = sheet
			atlas.region = Rect2(column * 32, 0, 32, 32)
			frames.add_frame("idle", atlas)
		var person := AnimatedSprite2D.new()
		person.sprite_frames = frames
		person.position = Vector2(48, 76 + i * 75)
		person.scale = Vector2(2, 2)
		preview.add_child(person)
		person.play("idle")
		person.frame = i % 2
		person.speed_scale = 0.9 + i * 0.1
		demo_people.append(person)
		make_rect(preview, Vector2(24, 38 + i * 75), Vector2(48, 5), Color("#35453F"))
		make_rect(preview, Vector2(25, 39 + i * 75), Vector2(46 - i * 5, 3), GREEN)

	demo_flash = make_rect(preview, Vector2(216, 162), Vector2(84, 54), Color(0.35, 1.0, 0.5, 0.0))
	var products := ["banana.png", "bacon.png", "cabbage.png", "butter.png", "barbeque_sauce.png", "baking_powder.png"]
	var prices := [30, 120, 40, 55, 85, 45]
	for index in range(products.size()):
		var path: String = GROCERY_PATH + products[index]
		if not ResourceLoader.exists(path):
			continue
		var sprite := Sprite2D.new()
		sprite.texture = load(path) as Texture2D
		if sprite.texture == null:
			sprite.free()
			continue
		preview.add_child(sprite)
		demo_items.append(sprite)
		demo_prices.append(prices[index])

	demo_register = pixel_text(preview, "0.00", Vector2(455, 65), 2, GREEN)
	center_pixel_text(preview, "LIVE DEMO", Vector2(0, 0), Vector2(190, 24), 2, CREAM)
	update_demo(0.0)


func _process(delta: float) -> void:
	if not is_instance_valid(menu_panel) or not menu_panel.visible:
		return
	preview_clock = fmod(preview_clock + delta, 15.0)
	if is_instance_valid(open_light):
		open_light.color = GREEN if fmod(preview_clock, 1.2) < 0.8 else Color("#72936F")
	if is_instance_valid(demo_register):
		update_demo(floorf(preview_clock * 12.0) / 12.0)


func update_demo(t: float) -> void:
	var total := 0
	var flash := 0.0
	for i in range(demo_items.size()):
		var item := demo_items[i]
		var start := Vector2(240 + (i % 3) * 67, 65 + floori(float(i) / 3.0) * 46)
		var scanned := Vector2(335 + (i % 3) * 30, 174 + floori(float(i) / 3.0) * 32)
		var bag := Vector2(240 + (i % 3) * 67, 270 + floori(float(i) / 3.0) * 42)
		var elapsed := t - (0.7 + i * 1.8)
		var target_size := 38.0
		if elapsed < 0.0:
			item.position = start
		elif elapsed < 0.65:
			item.position = start.lerp(Vector2(258, 188), elapsed / 0.65).round()
		elif elapsed < 1.05:
			item.position = Vector2(258, 188).lerp(scanned, (elapsed - 0.65) / 0.4).round()
			flash = maxf(flash, 1.0 - (elapsed - 0.65) / 0.4)
			target_size = 26.0
		elif elapsed < 1.35:
			item.position = scanned
			target_size = 26.0
		elif elapsed < 1.7:
			item.position = scanned.lerp(bag, (elapsed - 1.35) / 0.35).round()
			target_size = 34.0
		else:
			item.position = bag
			target_size = 34.0
		if elapsed >= 0.65:
			total += demo_prices[i]
		var tex_size := item.texture.get_size()
		item.scale = Vector2.ONE * (target_size / maxf(tex_size.x, tex_size.y))
	if is_instance_valid(demo_flash):
		demo_flash.color = Color(0.35, 1.0, 0.5, flash * 0.55)
	var value := "%d.00" % total
	if value != demo_register_value:
		demo_register_value = value
		demo_register.texture = bitmap_text(value, GREEN)
		demo_register.size = demo_register.texture.get_size() * 2
		demo_register.position = Vector2(610 - demo_register.size.x, 67)
