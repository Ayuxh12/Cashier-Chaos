
extends CharacterBody2D
class_name Customer

signal destination_reached

@export var character_texture: Texture2D = preload(
	"res://assets/sprites/characters/PixelTownsfolk/sheets/Businessman.png"
)

@export var movement_speed: float = 65.0
@export var test_walk: bool = false

const FRAME_SIZE := Vector2i(32, 32)
const DIRECTIONS := ["down", "left", "right", "up"]

var navigation: StoreNavigation

var current_path := PackedVector2Array()
var path_index: int = 0

var is_moving: bool = false
var current_direction: String = "down"

var test_started: bool = false
var test_returning: bool = false

var test_start: Vector2
var test_destination := Vector2(208, 180)

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING

	create_animations()

	# Explicitly start the initial idle animation.
	animated_sprite.play("idle_down")

	navigation = get_parent().get_node_or_null(
		"StoreNavigation"
	) as StoreNavigation

	test_start = global_position


# Automatically generate directional animations.
func create_animations() -> void:
	var frames := SpriteFrames.new()
	frames.remove_animation("default")

	for row in range(4):
		var direction: String = DIRECTIONS[row]

		add_animation(
			frames, "idle_" + direction,
			row, 0, 2, 2.0
		)

		add_animation(
			frames, "walk_" + direction,
			row, 2, 4, 8.0
		)

	animated_sprite.sprite_frames = frames


func add_animation(
	frames: SpriteFrames,
	animation_name: String,
	row: int,
	start_column: int,
	frame_count: int,
	fps: float
) -> void:

	frames.add_animation(animation_name)
	frames.set_animation_speed(animation_name, fps)
	frames.set_animation_loop(animation_name, true)

	for column in range(start_column, start_column + frame_count):
		var atlas := AtlasTexture.new()
		atlas.atlas = character_texture

		atlas.region = Rect2(
			column * FRAME_SIZE.x,
			row * FRAME_SIZE.y,
			FRAME_SIZE.x,
			FRAME_SIZE.y
		)

		frames.add_frame(animation_name, atlas)


func _physics_process(delta: float) -> void:

	if navigation == null:
		return

	if not navigation.is_ready:
		return

	if test_walk and not test_started:
		test_started = true
		move_to(test_destination)

	if not is_moving:
		return

	follow_path(delta)


# Calculate a route to a destination.
func move_to(destination: Vector2) -> bool:

	if navigation == null or not navigation.is_ready:
		return false

	current_path = navigation.find_path(
		global_position,
		destination
	)

	if current_path.is_empty():
		stop_movement()
		print("No valid path to: ", destination)
		return false

	path_index = 0
	is_moving = true

	return true


# Follow the calculated path.
func follow_path(delta: float) -> void:

	if path_index >= current_path.size():
		finish_path()
		return

	var target := current_path[path_index]
	var distance := global_position.distance_to(target)

	if distance <= 0.5:
		path_index += 1

		if path_index >= current_path.size():
			finish_path()
		else:
			follow_path(delta)

		return

	var direction := global_position.direction_to(target)

	velocity = direction * minf(
		movement_speed,
		distance / delta
	)

	update_direction(direction)
	play_animation("walk_" + current_direction)

	move_and_slide()


# Handle arrival at the destination.
func finish_path() -> void:

	stop_movement()

	destination_reached.emit()

	if test_walk:
		test_returning = not test_returning

		if test_returning:
			move_to(test_start)
		else:
			move_to(test_destination)


# Stop movement and play the idle animation.
func stop_movement() -> void:

	is_moving = false
	velocity = Vector2.ZERO

	play_animation("idle_" + current_direction)


# Determine the character's facing direction.
func update_direction(direction: Vector2) -> void:

	if abs(direction.x) > abs(direction.y):

		if direction.x > 0:
			current_direction = "right"
		else:
			current_direction = "left"

	else:

		if direction.y > 0:
			current_direction = "down"
		else:
			current_direction = "up"


# Play the animation if it is different
# OR if it is currently not playing.
func play_animation(animation_name: String) -> void:

	if animated_sprite.animation != animation_name \
	or not animated_sprite.is_playing():

		animated_sprite.play(animation_name)
