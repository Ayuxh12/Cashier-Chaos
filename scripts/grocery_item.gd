
extends Area2D
class_name GroceryItem

@export var product_name: String = "Banana"
@export var price: int = 30
@export var product_texture: Texture2D

var is_scanned: bool = false
var is_dragging: bool = false

var drag_offset: Vector2 = Vector2.ZERO
var original_z_index: int = 0

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	if product_texture != null:
		sprite.texture = product_texture

	input_pickable = true
	original_z_index = z_index


func _input_event(
	_viewport: Viewport,
	event: InputEvent,
	_shape_idx: int
) -> void:

	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed and not is_scanned:
				start_drag()


func _process(_delta: float) -> void:
	if is_dragging:
		global_position = get_global_mouse_position() + drag_offset


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if not event.pressed and is_dragging:
				stop_drag()


func start_drag() -> void:
	is_dragging = true
	drag_offset = global_position - get_global_mouse_position()
	z_index = 10


func stop_drag() -> void:
	is_dragging = false
	z_index = original_z_index
