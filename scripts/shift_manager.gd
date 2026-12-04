extends Node

const GameAudio = preload("res://scripts/game_audio.gd")

const HighScores = preload("res://scripts/high_scores.gd")
var leaderboard_message: String = ""

# All times are in seconds. Change these values in the Inspector.
@export_range(10.0, 1800.0, 1.0) var shift_seconds: float = 180.0
@export var points_per_sale: int = 100
@export var penalty_per_cancel: int = 25

const CREAM := Color("#E9E3C6")
const GREEN := Color("#B9DDA6")
const RED := Color("#E8A29A")
const DARK := Color("#304B40")

var time_remaining: float = 0.0
var closing: bool = false
var shift_finished: bool = false
var ui_layer: CanvasLayer
var store_hud: ColorRect
var checkout_hud: ColorRect
var store_stats: Label
var checkout_time: Label
var checkout_stats: Label
var timer_fill: ColorRect
var score: int = 0

# Each difficulty occupies one third of the shift.
@export var dynamic_difficulty: bool = true
const STAGE_NAMES := ["NORMAL", "BUSY", "RUSH"]
const SPAWN_INTERVALS := [4.0, 3.0, 2.0]
const PATIENCE_LIMITS := [90.0, 65.0, 45.0]
const ORDER_MIN := [3, 4, 5]
const ORDER_MAX := [4, 5, 6]
var difficulty_stage: int = -1
var base_spawn_interval: float = 4.0

@onready var spawner = $"../CustomerSpawner"
@onready var interaction = $"../CheckoutInteraction"


func _ready() -> void:
	var game_audio := GameAudio.new()
	add_child(game_audio)
	game_audio.start_audio(false)
	time_remaining = shift_seconds
	base_spawn_interval = spawner.spawn_interval
	update_difficulty()
	create_hud()
	update_hud()


func _process(delta: float) -> void:
	if shift_finished:
		return

	if not closing:
		time_remaining = maxf(0.0, time_remaining - delta)
		if time_remaining <= 0.0:
			close_shift()
		else:
			update_difficulty()

	update_hud()

	# The integration script records the transaction after the receipt delay.
	# Wait for that update, including an accepted payment at the deadline.
	if closing and not interaction.checkout_busy:
		finish_shift()


# Scale with shift duration, including shortened test shifts.
func update_difficulty() -> void:
	var elapsed_fraction := 1.0 - time_remaining / maxf(shift_seconds, 1.0)
	var next_stage := clampi(floori(elapsed_fraction * 3.0), 0, 2) if dynamic_difficulty else 0
	if next_stage == difficulty_stage:
		return
	difficulty_stage = next_stage
	if dynamic_difficulty:
		# Do not make a custom faster spawn setting slower.
		spawner.spawn_interval = minf(base_spawn_interval, SPAWN_INTERVALS[difficulty_stage])
	else:
		spawner.spawn_interval = base_spawn_interval
	print("Difficulty: ", difficulty_name(), " | Spawn interval: ", spawner.spawn_interval)


func difficulty_name() -> String:
	return STAGE_NAMES[clampi(difficulty_stage, 0, 2)] if dynamic_difficulty else "FIXED"


# Called before the checkout enters the scene tree. Its children generate
# their groceries and initialize their patience timers during _ready().
func configure_checkout(new_checkout: Control) -> void:
	if not dynamic_difficulty:
		return
	var stage := clampi(difficulty_stage, 0, 2)
	var items := new_checkout.get_node_or_null("GroceryItems")
	var customers := new_checkout.get_node_or_null("CheckoutCustomers")
	if items != null:
		items.set("min_order_items", ORDER_MIN[stage])
		items.set("max_order_items", ORDER_MAX[stage])
	if customers != null:
		# Keep shorter Inspector values usable for patience timeout tests.
		customers.set("patience_seconds", minf(float(customers.get("patience_seconds")), PATIENCE_LIMITS[stage]))
	print("Checkout difficulty: ", difficulty_name(), " | Order: ", ORDER_MIN[stage], "-", ORDER_MAX[stage], " items")


func close_shift() -> void:
	if closing:
		return
	closing = true

	# Prevent new arrivals and new register clicks without interrupting the
	# existing checkout's payment_finished signal or receipt delay.
	spawner.set_process(false)
	interaction.set_process_unhandled_input(false)

	# Reuse Step 59's cancellation method. It safely recovers items even
	# while dragging, locks input and emits payment_finished exactly once.
	if interaction.checkout_busy and not interaction.finishing:
		var current_checkout = interaction.checkout
		if is_instance_valid(current_checkout):
			current_checkout.call("cancel_order", "Shift ended", "SHIFT ENDED")

	print("Shift closed. Waiting for final transaction to settle.")


func calculate_score() -> int:
	# Calculated from the authoritative counters, not separate UI events.
	return maxi(0, int(spawner.customers_served) * points_per_sale - int(spawner.cancelled_sales) * penalty_per_cancel)


func clock_text() -> String:
	var seconds_left: int = ceili(time_remaining)
	return "%02d:%02d" % [floori(float(seconds_left) / 60.0), seconds_left % 60]


func create_hud() -> void:
	ui_layer = CanvasLayer.new()
	ui_layer.name = "ShiftHUDLayer"
	ui_layer.layer = 30 # Above the checkout overlay (layer 20).
	# The restart button must still respond when the game tree is paused.
	ui_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(ui_layer)

	store_hud = make_rect(ui_layer, Vector2.ZERO, Vector2(640, 27), DARK)
	store_stats = make_label(store_hud, "", Vector2(6, 1), Vector2(628, 20), 10, CREAM)
	make_rect(store_hud, Vector2(0, 24), Vector2(640, 3), Color("#597064"))
	timer_fill = make_rect(store_hud, Vector2(0, 24), Vector2(640, 3), GREEN)

	# Cover only the checkout's existing customer-count header; the bag
	# counter and payment status keep their original positions.
	checkout_hud = make_rect(ui_layer, Vector2(22, 3), Vector2(166, 21), DARK)
	checkout_time = make_label(checkout_hud, "", Vector2(0, 0), Vector2(166, 10), 9, CREAM)
	checkout_stats = make_label(checkout_hud, "", Vector2(0, 10), Vector2(166, 10), 8, GREEN)
	checkout_hud.hide()


func update_hud() -> void:
	score = calculate_score()
	var served: int = spawner.customers_served
	var cancelled: int = spawner.cancelled_sales
	var revenue: int = roundi(spawner.sales_total)
	var clock := clock_text()
	var in_checkout: bool = interaction.checkout_busy
	store_hud.visible = not in_checkout
	checkout_hud.visible = in_checkout

	store_stats.text = "%s | TIME %s | SCORE %d | SALES ₹%d | SERVED %d | X:%d" % [difficulty_name(), clock, score, revenue, served, cancelled]
	checkout_time.text = "%s | %s | S:%d" % [difficulty_name(), clock, score]
	checkout_stats.text = "₹%d   OK:%d   X:%d" % [revenue, served, cancelled]

	var urgent: bool = time_remaining <= 30.0
	store_stats.add_theme_color_override("font_color", RED if urgent else CREAM)
	checkout_time.add_theme_color_override("font_color", RED if urgent else CREAM)
	timer_fill.color = RED if urgent else GREEN
	timer_fill.size.x = 640.0 * clampf(time_remaining / maxf(shift_seconds, 1.0), 0.0, 1.0)

	if closing:
		store_stats.text = "SHIFT ENDED"
		checkout_time.text = "SHIFT ENDED"


func finish_shift() -> void:
	if shift_finished:
		return
	shift_finished = true
	score = calculate_score()
	save_completed_shift()
	store_hud.hide()
	checkout_hud.hide()
	create_results()
	print("SHIFT COMPLETE | Score: ", score, " | Served: ", spawner.customers_served, " | Cancelled: ", spawner.cancelled_sales, " | Revenue: ", spawner.sales_total)
	# Freeze all shoppers, navigation and timers until the player restarts.
	get_tree().paused = true


# Record only standard shifts; restarting or quitting never reaches this method.
func save_completed_shift() -> void:
	if not is_equal_approx(shift_seconds, 180.0) or not dynamic_difficulty or points_per_sale != 100 or penalty_per_cancel != 25:
		leaderboard_message = "CUSTOM SHIFT - NOT RANKED"
		return
	var result := HighScores.record_shift(score, int(spawner.customers_served), int(spawner.cancelled_sales), roundi(spawner.sales_total))
	if not bool(result["saved"]):
		leaderboard_message = "SCORE COULD NOT BE SAVED"
	elif bool(result["new_best"]):
		leaderboard_message = "NEW HIGH SCORE!"
	else:
		leaderboard_message = "PERSONAL BEST: %d" % int(result["best"])


func create_results() -> void:
	var shade := make_rect(ui_layer, Vector2.ZERO, Vector2(640, 360), Color(0.05, 0.09, 0.07, 0.92))
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	var border := make_rect(shade, Vector2(145, 27), Vector2(350, 306), Color("#819681"))
	var panel := make_rect(border, Vector2(3, 3), Vector2(344, 300), Color("#243A32"))
	make_label(panel, "SHIFT COMPLETE!", Vector2(0, 12), Vector2(344, 30), 23, CREAM)
	make_label(panel, "FINAL SCORE", Vector2(0, 49), Vector2(344, 16), 11, CREAM)
	make_label(panel, str(score), Vector2(0, 65), Vector2(344, 37), 31, GREEN)
	make_rect(panel, Vector2(20, 108), Vector2(304, 1), Color("#63796A"))

	var served: int = spawner.customers_served
	var cancelled: int = spawner.cancelled_sales
	var attempts: int = served + cancelled
	var rate: float = 100.0 * float(served) / float(attempts) if attempts > 0 else 0.0
	result_row(panel, 117, "Customers served", str(served), CREAM)
	result_row(panel, 143, "Cancelled transactions", str(cancelled), RED)
	result_row(panel, 169, "Total revenue", "₹%.0f" % spawner.sales_total, GREEN)
	result_row(panel, 195, "Success rate", "%.1f%%" % rate, CREAM)
	make_rect(panel, Vector2(20, 226), Vector2(304, 1), Color("#63796A"))

	var restart := Button.new()
	restart.text = "PLAY AGAIN"
	restart.focus_mode = Control.FOCUS_NONE
	restart.add_theme_font_size_override("font_size", 15)
	restart.add_theme_color_override("font_color", CREAM)
	restart.add_theme_color_override("font_hover_color", CREAM)
	restart.add_theme_color_override("font_pressed_color", CREAM)
	restart.add_theme_stylebox_override("normal", button_style(Color("#52775B")))
	restart.add_theme_stylebox_override("hover", button_style(Color("#668F6E")))
	restart.add_theme_stylebox_override("pressed", button_style(Color("#3F6248")))
	panel.add_child(restart)
	restart.position = Vector2(20, 245)
	restart.size = Vector2(146, 32)
	restart.pressed.connect(restart_shift)

	var menu := Button.new()
	menu.text = "MAIN MENU"
	menu.focus_mode = Control.FOCUS_NONE
	menu.add_theme_font_size_override("font_size", 15)
	for color_name in ["font_color", "font_hover_color", "font_pressed_color"]:
		menu.add_theme_color_override(color_name, CREAM)
	menu.add_theme_stylebox_override("normal", button_style(Color("#304B40")))
	menu.add_theme_stylebox_override("hover", button_style(Color("#668F6E")))
	menu.add_theme_stylebox_override("pressed", button_style(Color("#3F6248")))
	panel.add_child(menu)
	menu.position = Vector2(178, 245)
	menu.size = Vector2(146, 32)
	menu.pressed.connect(return_to_main_menu)
	make_label(panel, leaderboard_message, Vector2(8, 280), Vector2(328, 15), 9, GREEN)


func return_to_main_menu() -> void:
	var tree := get_tree()
	tree.paused = false
	var error := tree.change_scene_to_file("res://scenes/main/main_menu.tscn")
	if error != OK:
		tree.paused = true
		push_error("Could not open main menu: " + str(error))


func result_row(parent: Control, y: float, title_text: String, value: String, value_color: Color) -> void:
	var title_label := make_label(parent, title_text, Vector2(24, y), Vector2(190, 22), 13, CREAM)
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var value_label := make_label(parent, value, Vector2(208, y), Vector2(112, 22), 14, value_color)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func restart_shift() -> void:
	get_tree().paused = false
	var error := get_tree().reload_current_scene()
	if error != OK:
		get_tree().paused = true
		push_error("Could not restart the shift: " + str(error))


func button_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = Color("#A3B99A")
	style.set_border_width_all(1)
	return style


func make_rect(parent: Node, at: Vector2, dimensions: Vector2, color: Color) -> ColorRect:
	var rect := ColorRect.new()
	rect.color = color
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(rect)
	rect.position = at
	rect.size = dimensions
	return rect


func make_label(parent: Node, value: String, at: Vector2, dimensions: Vector2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	label.position = at
	label.size = dimensions
	return label
