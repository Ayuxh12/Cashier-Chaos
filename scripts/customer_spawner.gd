extends Node

signal queue_changed

@export var customer_scene: PackedScene
@export var spawn_interval: float = 4.0
@export var max_customers: int = 4

const SPAWN_POSITION := Vector2(196, 300)
# Last walkable point near the exit mat (the doorway is outside the grid).
const EXIT_POSITION := Vector2(556, 300)
const CHARACTER_TEXTURES = [
	preload("res://assets/sprites/characters/PixelTownsfolk/sheets/Businessman.png"),
	preload("res://assets/sprites/characters/PixelTownsfolk/sheets/Woman.png"),
	preload("res://assets/sprites/characters/PixelTownsfolk/sheets/Teen.png"),
	preload("res://assets/sprites/characters/PixelTownsfolk/sheets/Grandma.png"),
	preload("res://assets/sprites/characters/PixelTownsfolk/sheets/Grandpa.png"),
	preload("res://assets/sprites/characters/PixelTownsfolk/sheets/Girl.png"),
	preload("res://assets/sprites/characters/PixelTownsfolk/sheets/Builder.png"),
	preload("res://assets/sprites/characters/PixelTownsfolk/sheets/Farmer.png")
]
const SHOPPING_POINTS := [
	Vector2(116, 140), Vector2(244, 140),
	Vector2(372, 140), Vector2(500, 140)
]
const QUEUE_POINTS := [
	Vector2(556, 260), Vector2(508, 260),
	Vector2(460, 260), Vector2(412, 260)
]

var spawn_elapsed: float = 0.0
var spawned_count: int = 0
var checkout_queue: Array[Customer] = []
var active_customers: Array[Customer] = []
# Each occupied shopping location is reserved until browsing finishes.
var shopping_slots: Dictionary = {}
var customers_served: int = 0
var cancelled_sales: int = 0
var sales_total: float = 0.0

@onready var navigation: StoreNavigation = $"../StoreNavigation"

func _process(delta: float) -> void:
	if not navigation.is_ready:
		return
	if active_customers.size() >= mini(max_customers, QUEUE_POINTS.size()):
		return
	spawn_elapsed += delta
	if spawn_elapsed >= spawn_interval:
		spawn_elapsed = 0.0
		spawn_customer()

func spawn_customer() -> void:
	if customer_scene == null:
		push_error("Customer scene is not assigned!")
		return
	var free_slots: Array[int] = []
	for i in range(SHOPPING_POINTS.size()):
		if not shopping_slots.values().has(i):
			free_slots.append(i)
	if free_slots.is_empty():
		return
	var slot: int = free_slots.pick_random()
	var customer := customer_scene.instantiate() as Customer
	if customer == null:
		push_error("Invalid customer scene!")
		return
	customer.character_texture = CHARACTER_TEXTURES.pick_random()
	customer.movement_speed = randf_range(45.0, 65.0)
	customer.test_walk = false
	customer.position = SPAWN_POSITION
	customer.name = "Customer_%02d" % (spawned_count + 1)
	customer.collision_layer = 2
	customer.collision_mask = 1
	get_parent().add_child(customer)
	if not customer.move_to(SHOPPING_POINTS[slot]):
		customer.queue_free()
		return
	spawned_count += 1
	active_customers.append(customer)
	shopping_slots[customer] = slot
	customer.destination_reached.connect(on_shopping_arrival.bind(customer), CONNECT_ONE_SHOT)
	print(customer.name, " entered the supermarket.")

func on_shopping_arrival(customer: Customer) -> void:
	if not is_instance_valid(customer):
		return
	face_direction(customer, Vector2.UP)
	print(customer.name, " is shopping.")
	await get_tree().create_timer(randf_range(3.0, 6.0), false).timeout
	if not is_instance_valid(customer):
		return
	shopping_slots.erase(customer)
	join_checkout_queue(customer)

func join_checkout_queue(customer: Customer) -> void:
	if checkout_queue.size() >= QUEUE_POINTS.size():
		push_warning("Checkout queue is full.")
		retire_customer(customer)
		return
	var index := checkout_queue.size()
	if not customer.move_to(QUEUE_POINTS[index]):
		push_warning("Customer could not reach checkout.")
		retire_customer(customer)
		return
	checkout_queue.append(customer)
	customer.destination_reached.connect(on_queue_arrival.bind(customer), CONNECT_ONE_SHOT)
	print(customer.name, " joined queue at position ", index + 1)
	queue_changed.emit()

func on_queue_arrival(customer: Customer) -> void:
	if not is_instance_valid(customer):
		return
	var index := checkout_queue.find(customer)
	if index < 0:
		return
	face_direction(customer, Vector2.UP if index == 0 else Vector2.RIGHT)
	print(customer.name, " is waiting at queue position ", index + 1)

func face_direction(customer: Customer, direction: Vector2) -> void:
	customer.update_direction(direction)
	customer.play_animation("idle_" + customer.current_direction)

# Called exactly once after checkout finishes and the receipt has been shown.
func finish_customer(customer: Customer, paid: bool, amount: float) -> void:
	if checkout_queue.is_empty() or checkout_queue[0] != customer:
		push_warning("Checkout customer no longer matches queue head.")
		return
	checkout_queue.pop_front()
	if paid:
		customers_served += 1
		sales_total += amount
	else:
		cancelled_sales += 1
	print("Completed sales: ", customers_served, " | Cancelled: ", cancelled_sales, " | Revenue: ", sales_total)

	# The served customer walks towards the exit.
	if customer.move_to(EXIT_POSITION):
		customer.destination_reached.connect(on_exit_arrival.bind(customer), CONNECT_ONE_SHOT)
	else:
		push_warning("Exit path unavailable; removing served customer.")
		retire_customer(customer)

	# Move everyone else to their new positions, including customers
	# who were still approaching the queue when checkout finished.
	advance_queue()
	queue_changed.emit()

func advance_queue() -> void:
	var index: int = 0
	while index < checkout_queue.size():
		var customer := checkout_queue[index]
		if not is_instance_valid(customer):
			checkout_queue.remove_at(index)
			continue
		var callback := on_queue_arrival.bind(customer)
		if customer.destination_reached.is_connected(callback):
			customer.destination_reached.disconnect(callback)
		if not customer.move_to(QUEUE_POINTS[index]):
			push_warning("Queue advance path unavailable; removing customer.")
			checkout_queue.remove_at(index)
			retire_customer(customer)
			continue
		customer.destination_reached.connect(callback, CONNECT_ONE_SHOT)
		index += 1

func on_exit_arrival(customer: Customer) -> void:
	if not is_instance_valid(customer):
		return
	print(customer.name, " left the supermarket.")
	retire_customer(customer)

func retire_customer(customer: Customer) -> void:
	shopping_slots.erase(customer)
	active_customers.erase(customer)
	if is_instance_valid(customer):
		customer.queue_free()
