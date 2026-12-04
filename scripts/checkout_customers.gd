extends Node2D

@export_range(1.0, 300.0, 1.0) var patience_seconds: float = 90.0
const CHARACTER_PATH := "res://assets/sprites/characters/PixelTownsfolk/sheets/"
const CUSTOMER_FILES := ["Businessman.png", "Grandma.png", "Teen.png", "Woman.png"]
# Front customer is at the bottom; the next three are above them.
const CUSTOMER_POSITIONS := [Vector2(48, 301), Vector2(48, 226), Vector2(48, 151), Vector2(48, 76)]

var customer_sprites: Array[AnimatedSprite2D] = []
var patience_bars: Array[ProgressBar] = []
var active_patience_fill: StyleBoxFlat
var patience_remaining: float = 0.0
var transaction_finished: bool = false
var service_label: Label
var header: Label
var queue_visuals: Node2D

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	patience_remaining = patience_seconds
	queue_visuals = Node2D.new()
	add_child(queue_visuals)
	header = make_label("CUSTOMERS: 0", Vector2(24, 3), Vector2(160, 20), 11)
	var background := ColorRect.new()
	background.color = Color("#345B46")
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	background.position = Vector2(9, 332)
	background.size = Vector2(78, 17)
	service_label = make_label("NOW SERVING", Vector2(9, 332), Vector2(78, 17), 9)
	get_parent().connect("payment_finished", on_payment_finished)

	# Standalone F6 testing still works with demo characters.
	var textures: Array[Texture2D] = []
	for file in CUSTOMER_FILES:
		var texture := load(CHARACTER_PATH + file) as Texture2D
		if texture != null:
			textures.append(texture)
	show_textures(textures)

# Called from the supermarket with its actual queue, front first.
func set_queue(customers: Array) -> void:
	if transaction_finished:
		return
	var textures: Array[Texture2D] = []
	for customer in customers:
		if is_instance_valid(customer):
			textures.append(customer.character_texture)
	show_textures(textures)

func show_textures(textures: Array[Texture2D]) -> void:
	for child in queue_visuals.get_children():
		queue_visuals.remove_child(child)
		child.queue_free()
	customer_sprites.clear()
	patience_bars.clear()
	active_patience_fill = null
	var count := mini(textures.size(), CUSTOMER_POSITIONS.size())
	header.text = "CUSTOMERS: %d" % count
	for i in range(count):
		var customer := AnimatedSprite2D.new()
		customer.sprite_frames = create_idle_animation(textures[i])
		customer.position = CUSTOMER_POSITIONS[i]
		customer.scale = Vector2(2, 2)
		queue_visuals.add_child(customer)
		customer.play("idle_down")
		customer.speed_scale = randf_range(0.85, 1.15)
		customer.frame = randi_range(0, 1)
		customer_sprites.append(customer)
		create_patience_bar(CUSTOMER_POSITIONS[i], i == 0)
	update_patience_bar()

func create_idle_animation(character_texture: Texture2D) -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	frames.add_animation("idle_down")
	frames.set_animation_speed("idle_down", 2.0)
	frames.set_animation_loop("idle_down", true)
	for column in range(2):
		var atlas := AtlasTexture.new()
		atlas.atlas = character_texture
		atlas.region = Rect2(column * 32, 0, 32, 32)
		frames.add_frame("idle_down", atlas)
	return frames

func create_patience_bar(customer_position: Vector2, active: bool) -> void:
	var bar := ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.value = 100.0
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var background := StyleBoxFlat.new()
	background.bg_color = Color("#35453F")
	background.border_color = Color("#26352F")
	background.set_border_width_all(1)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("#82C18B")
	bar.add_theme_stylebox_override("background", background)
	bar.add_theme_stylebox_override("fill", fill)
	queue_visuals.add_child(bar)
	bar.position = customer_position + Vector2(-24, -38)
	bar.size = Vector2(48, 6)
	patience_bars.append(bar)
	if active:
		active_patience_fill = fill

func _process(delta: float) -> void:
	if transaction_finished or patience_bars.is_empty():
		return
	if not get_parent().call("is_patience_running"):
		return
	patience_remaining = maxf(patience_remaining - delta, 0.0)
	update_patience_bar()
	if patience_remaining <= 0.0:
		get_parent().call("expire_customer")

func update_patience_bar() -> void:
	if patience_bars.is_empty() or active_patience_fill == null:
		return
	var percentage := patience_remaining / maxf(patience_seconds, 1.0) * 100.0
	patience_bars[0].value = percentage
	if percentage >= 60.0:
		active_patience_fill.bg_color = Color("#82C18B")
	elif percentage >= 25.0:
		active_patience_fill.bg_color = Color("#E5BC62")
	else:
		active_patience_fill.bg_color = Color("#D96860")

func make_label(value: String, at: Vector2, dimensions: Vector2, font_size: int) -> Label:
	var label := Label.new()
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color("#E8E3C9"))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	label.position = at
	label.size = dimensions
	return label

func on_payment_finished(paid: bool, _amount: float) -> void:
	transaction_finished = true
	if paid:
		service_label.text = "THANK YOU!"
		service_label.add_theme_color_override("font_color", Color("#A8DDA0"))
	else:
		service_label.text = "TIME OUT!" if get_parent().get("timed_out") else "CANCELLED"
		service_label.add_theme_color_override("font_color", Color("#E8A29A"))
