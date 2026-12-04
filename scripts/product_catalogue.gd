
extends Node2D

const GROCERY_PATH := "res://assets/sprites/groceries/"

# Loose produce information.
const PRODUCE_PRODUCTS := [
	{
		"name": "BANANA",
		"file": "banana.png",
		"code": "4261",
		"price": 30
	},
	{
		"name": "CABBAGE",
		"file": "cabbage.png",
		"code": "4079",
		"price": 40
	}
]

# Catalogue colors.
const TEXT_COLOR := Color("#514D3D")
const CODE_COLOR := Color("#354D3D")
const SECONDARY_COLOR := Color("#776E56")


func _ready() -> void:

	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	create_catalogue()


# Generate the contents of both catalogue pages.
func create_catalogue() -> void:

	# Left page title.
	create_label(
		"PRODUCE",
		Vector2(446, 230),
		Vector2(76, 14),
		10,
		CODE_COLOR,
		HORIZONTAL_ALIGNMENT_CENTER
	)

	# Right page title.
	create_label(
		"CODE ENTRY",
		Vector2(538, 230),
		Vector2(76, 14),
		10,
		CODE_COLOR,
		HORIZONTAL_ALIGNMENT_CENTER
	)

	# Generate the product entries.
	for i in range(PRODUCE_PRODUCTS.size()):

		var product: Dictionary = PRODUCE_PRODUCTS[i]

		var entry_position := Vector2(
			450,
			252 + i * 42
		)

		create_product_entry(
			product,
			entry_position
		)

	create_instructions()


# Create a single catalogue entry.
func create_product_entry(
	product: Dictionary,
	entry_position: Vector2
) -> void:

	var texture_path: String = (
		GROCERY_PATH + product["file"]
	)

	# Display the grocery sprite.
	if ResourceLoader.exists(texture_path):

		var sprite := Sprite2D.new()

		sprite.texture = load(texture_path) as Texture2D

		var texture_size := sprite.texture.get_size()

		var scale_factor := 23.0 / maxf(
			texture_size.x,
			texture_size.y
		)

		sprite.scale = Vector2.ONE * scale_factor

		sprite.position = entry_position + Vector2(10, 15)

		add_child(sprite)

	# Product name.
	create_label(
		product["name"],
		entry_position + Vector2(25, 0),
		Vector2(49, 12),
		8,
		TEXT_COLOR
	)

	# Four-digit product code.
	create_label(
		product["code"],
		entry_position + Vector2(25, 12),
		Vector2(49, 14),
		12,
		CODE_COLOR
	)

	# Product price.
	create_label(
		"₹ %d" % product["price"],
		entry_position + Vector2(25, 26),
		Vector2(49, 10),
		8,
		SECONDARY_COLOR
	)


# Display instructions on the right page.
func create_instructions() -> void:

	var instructions := [
		"1. Place produce",
		"   on scanner.",
		"2. Find its code.",
		"3. Enter digits.",
		"4. Press ENT.",
		"5. Bag product."
	]

	for i in range(instructions.size()):

		create_label(
			instructions[i],
			Vector2(540, 251 + i * 12),
			Vector2(77, 12),
			8,
			TEXT_COLOR
		)


# Reusable function for creating catalogue labels.
func create_label(
	label_text: String,
	label_position: Vector2,
	label_size: Vector2,
	font_size: int,
	font_color: Color,
	alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT
) -> void:

	var label := Label.new()

	label.text = label_text

	label.horizontal_alignment = alignment
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	label.add_theme_font_size_override(
		"font_size",
		font_size
	)

	label.add_theme_color_override(
		"font_color",
		font_color
	)

	# Labels must not interfere with mouse input.
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE

	add_child(label)

	label.position = label_position
	label.size = label_size
