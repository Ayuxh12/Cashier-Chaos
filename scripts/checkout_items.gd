extends Node2D

const GROCERY_PATH := "res://assets/sprites/groceries/"
const SCANNER_AREA := Rect2(216, 162, 84, 54)
const BAG_AREA := Rect2(216, 244, 184, 96)
const BELT_POSITIONS := [
	Vector2(240, 65), Vector2(307, 65), Vector2(374, 65),
	Vector2(240, 111), Vector2(307, 111), Vector2(374, 111)
]
const SCANNED_POSITIONS := [
	Vector2(335, 174), Vector2(365, 174), Vector2(395, 174),
	Vector2(335, 206), Vector2(365, 206), Vector2(395, 206)
]
const BAG_POSITIONS := [
	Vector2(240, 270), Vector2(307, 270), Vector2(374, 270),
	Vector2(240, 312), Vector2(307, 312), Vector2(374, 312)
]
# Each checkout chooses a fresh order from the available products.
@export_range(1, 6, 1) var min_order_items: int = 3
@export_range(1, 6, 1) var max_order_items: int = 6

const PRODUCTS := [
	{"name": "Banana", "file": "banana.png", "price": 30},
	{"name": "Bacon", "file": "bacon.png", "price": 120},
	{"name": "Butter", "file": "butter.png", "price": 55},
	{"name": "Cabbage", "file": "cabbage.png", "price": 40},
	{"name": "Barbecue Sauce", "file": "barbeque_sauce.png", "price": 85},
	{"name": "Baking Powder", "file": "baking_powder.png", "price": 45},
	{"name": "American Cheese", "file": "American_cheese_p.png", "price": 95},
	{"name": "Bell Pepper", "file": "bell_pepper.png", "price": 25},
	{"name": "Bubble Gum", "file": "bubble_gum.png", "price": 10}
]
var grocery_items: Array[Sprite2D] = []
var dragged_item: Sprite2D = null
var drag_offset := Vector2.ZERO
var scanned_count: int = 0
var bagged_count: int = 0
var bag_counter: Label
var scanner_audio: AudioStreamPlayer
var bag_audio: AudioStreamPlayer
var success_audio: AudioStreamPlayer
var scanner_flash: ColorRect
var scanner_tween: Tween
@onready var checkout = get_parent()

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spawn_groceries()
	create_bag_counter()
	update_bag_counter()
	create_sound_effects()
	create_scanner_flash()

func spawn_groceries() -> void:
	# Only include available, valid textures. Optional products may be absent.
	var available: Array[Dictionary] = []
	for product in PRODUCTS:
		var texture_path: String = GROCERY_PATH + product["file"]
		if not ResourceLoader.exists(texture_path):
			continue
		var texture := load(texture_path) as Texture2D
		if texture == null:
			continue
		available.append({"name": product["name"], "price": product["price"], "texture": texture})

	if available.is_empty():
		push_error("No valid grocery textures found in " + GROCERY_PATH)
		return

	# Keep the order within the six existing belt, scanned and bag slots.
	var capacity := mini(available.size(), BELT_POSITIONS.size())
	var lower := clampi(mini(min_order_items, max_order_items), 1, capacity)
	var upper := clampi(maxi(min_order_items, max_order_items), lower, capacity)
	var order_size := randi_range(lower, upper)
	available.shuffle()

	print("New grocery order: ", order_size, " items")
	for i in range(order_size):
		var product: Dictionary = available[i]
		var item := Sprite2D.new()
		item.name = "Grocery_" + str(i)
		item.texture = product["texture"] as Texture2D
		item.centered = true
		item.position = BELT_POSITIONS[i]
		fit_sprite(item, 38.0)
		item.set_meta("product_name", product["name"])
		item.set_meta("price", product["price"])
		item.set_meta("scanned", false)
		item.set_meta("bagged", false)
		item.set_meta("home_position", item.position)
		add_child(item)
		grocery_items.append(item)

func fit_sprite(item: Sprite2D, target_size: float) -> void:
	var texture_size := item.texture.get_size()
	var scale_factor := target_size / maxf(texture_size.x, texture_size.y)
	item.scale = Vector2.ONE * scale_factor

# Unscanned groceries use drag-and-drop. Scanned groceries use one click.
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventMouseButton:
		if event.button_index != MOUSE_BUTTON_LEFT:
			return
		if event.pressed:
			if dragged_item == null and pick_up_grocery():
				get_viewport().set_input_as_handled()
		elif dragged_item != null:
			drop_grocery()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and dragged_item != null:
		dragged_item.position = get_local_mouse_position() + drag_offset
		get_viewport().set_input_as_handled()

# Return true when an item consumes the click (including instant bagging).
func pick_up_grocery() -> bool:
	for i in range(grocery_items.size() - 1, -1, -1):
		var item := grocery_items[i]
		if item.get_meta("bagged"):
			continue
		var local_mouse := item.to_local(get_global_mouse_position())
		if not item.get_rect().has_point(local_mouse):
			continue
		if item.get_meta("scanned"):
			bag_grocery(item)
			return true
		dragged_item = item
		drag_offset = item.position - get_local_mouse_position()
		item.z_index = 10
		return true
	return false

func drop_grocery() -> void:
	var item := dragged_item
	dragged_item = null
	item.position = get_local_mouse_position() + drag_offset
	item.z_index = 0
	if not item.get_meta("scanned") and SCANNER_AREA.has_point(item.position):
		scan_grocery(item)
	else:
		if BAG_AREA.has_point(item.position):
			print("Scan the grocery before bagging!")
		return_to_home(item)

func return_to_home(item: Sprite2D) -> void:
	item.position = item.get_meta("home_position")

func scan_grocery(item: Sprite2D) -> void:
	if item.get_meta("scanned"):
		return
	if scanned_count >= SCANNED_POSITIONS.size():
		return_to_home(item)
		return
	item.set_meta("scanned", true)
	var product_name: String = item.get_meta("product_name")
	var price: int = item.get_meta("price")
	checkout.total_amount += price
	checkout.update_display()
	item.position = SCANNED_POSITIONS[scanned_count]
	fit_sprite(item, 26.0)
	item.set_meta("home_position", item.position)
	scanned_count += 1
	scanner_audio.play()
	flash_scanner()
	print("Scanned: ", product_name)
	print("Total bill: ", checkout.total_amount)
	print("Items scanned: ", scanned_count)

# The click calls this directly; scanning and billing remain separate.
func bag_grocery(item: Sprite2D) -> void:
	if not item.get_meta("scanned"):
		return_to_home(item)
		return
	if item.get_meta("bagged"):
		return
	if bagged_count >= BAG_POSITIONS.size():
		return_to_home(item)
		return
	item.set_meta("bagged", true)
	item.position = BAG_POSITIONS[bagged_count]
	fit_sprite(item, 34.0)
	item.set_meta("home_position", item.position)
	bagged_count += 1
	bag_audio.play()
	update_bag_counter()
	print("Bagged: ", item.get_meta("product_name"))
	print("Items bagged: ", bagged_count, "/", grocery_items.size())
	if bagged_count == grocery_items.size():
		success_audio.play()
		print("All groceries scanned and bagged!")
		print("Final bill: ", checkout.total_amount)
		print("Ready for payment!")

func create_bag_counter() -> void:
	bag_counter = Label.new()
	bag_counter.name = "BagCounter"
	bag_counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bag_counter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bag_counter.add_theme_font_size_override("font_size", 11)
	bag_counter.add_theme_color_override("font_color", Color("#E8E3C9"))
	bag_counter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bag_counter)
	bag_counter.position = Vector2(200, 3)
	bag_counter.size = Vector2(220, 20)

func update_bag_counter() -> void:
	bag_counter.text = "BAGGED: %d / %d" % [bagged_count, grocery_items.size()]
	if not grocery_items.is_empty() and bagged_count == grocery_items.size():
		bag_counter.add_theme_color_override("font_color", Color("#A8DDA0"))

func create_scanner_flash() -> void:
	scanner_flash = ColorRect.new()
	scanner_flash.name = "ScannerFlash"
	scanner_flash.position = SCANNER_AREA.position
	scanner_flash.size = SCANNER_AREA.size
	scanner_flash.color = Color(0.3, 1.0, 0.5, 0.5)
	scanner_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scanner_flash.z_index = 2
	scanner_flash.modulate.a = 0.0
	add_child(scanner_flash)

func flash_scanner() -> void:
	if scanner_tween != null and scanner_tween.is_valid():
		scanner_tween.kill()
	scanner_flash.modulate.a = 1.0
	scanner_tween = create_tween()
	scanner_tween.tween_property(scanner_flash, "modulate:a", 0.0, 0.25)

func create_sound_effects() -> void:
	scanner_audio = create_audio_player("ScannerAudio", generate_sound("scan", 0.12), -8.0)
	bag_audio = create_audio_player("BagAudio", generate_sound("bag", 0.22), -10.0)
	success_audio = create_audio_player("SuccessAudio", generate_sound("success", 0.45), -8.0)

func create_audio_player(player_name: String, sound: AudioStreamWAV, volume: float) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = player_name
	player.stream = sound
	player.volume_db = volume
	add_child(player)
	return player

func generate_sound(sound_type: String, duration: float) -> AudioStreamWAV:
	var sample_rate: int = 22050
	var sample_count: int = int(sample_rate * duration)
	var audio_data := PackedByteArray()
	audio_data.resize(sample_count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	var filtered_noise: float = 0.0
	for i in range(sample_count):
		var t: float = float(i) / float(sample_rate)
		var progress: float = t / duration
		var envelope: float = sin(PI * progress)
		var sample_value: float = 0.0
		match sound_type:
			"scan":
				sample_value = sin(TAU * 1650.0 * t) * envelope * 0.65
			"bag":
				filtered_noise = lerpf(filtered_noise, rng.randf_range(-1.0, 1.0), 0.35)
				sample_value = filtered_noise * envelope * 0.8
			"success":
				var frequency: float = 523.25
				if progress >= 0.66:
					frequency = 783.99
				elif progress >= 0.33:
					frequency = 659.25
				var note_progress: float = fmod(progress * 3.0, 1.0)
				var note_envelope: float = sin(PI * note_progress)
				sample_value = sin(TAU * frequency * t) * note_envelope * 0.55
		var pcm_sample: int = int(clampf(sample_value, -1.0, 1.0) * 32767.0)
		audio_data.encode_s16(i * 2, pcm_sample)
	var sound := AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate = sample_rate
	sound.stereo = false
	sound.data = audio_data
	return sound
