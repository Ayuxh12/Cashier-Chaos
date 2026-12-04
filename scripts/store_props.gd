
extends Node2D


func _ready() -> void:
	# Enable depth sorting for the supermarket.
	get_parent().y_sort_enabled = true
	y_sort_enabled = true

	# Configure every existing store prop.
	for child in get_children():
		if child is Sprite2D:
			setup_prop(child)


func setup_prop(prop: Sprite2D) -> void:
	# Mats should render underneath customers.
	if prop.name.contains("Mat"):
		prop.z_index = -1
		return

	# Doors must remain accessible to customers.
	if prop.name.contains("Door"):
		return

	# Get the dimensions of the selected sprite region.
	var sprite_rect := prop.get_rect()

	var width := sprite_rect.size.x * prop.scale.x
	var height := sprite_rect.size.y * prop.scale.y

	# Move the sorting origin to the bottom of the sprite
	# without changing its visible location.
	var bottom := sprite_rect.end.y

	prop.position.y += bottom * prop.scale.y
	prop.offset.y -= bottom

	# Create a physical obstacle.
	var body := StaticBody2D.new()
	body.name = str(prop.name) + "_Collider"
	body.collision_layer = 1
	body.collision_mask = 0

	add_child(body)

	# Use the lower part of tall props as their footprint.
	var collision_depth := height

	if height >= 64.0:
		collision_depth = height * 0.5

	body.position = Vector2(
		prop.position.x + sprite_rect.get_center().x * prop.scale.x,
		prop.position.y - collision_depth / 2.0
	)

	# Create the rectangular collision shape.
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()

	shape.size = Vector2(
		maxf(width - 4.0, 4.0),
		collision_depth
	)

	collision.shape = shape
	body.add_child(collision)
