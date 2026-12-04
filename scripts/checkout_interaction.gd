extends Node2D

signal checkout_requested(customer: Customer)

const CHECKOUT_SCENE := preload("res://scenes/main/checkout.tscn")
const CHECKOUT_AREA := Rect2(448, 176, 128, 32)
const SERVICE_POSITION := Vector2(556, 260)

var checkout_layer: CanvasLayer
var checkout: Control
var serving_customer: Customer
var checkout_busy: bool = false
var finishing: bool = false

@onready var spawner = $"../CustomerSpawner"

func _ready() -> void:
	spawner.queue_changed.connect(sync_checkout_queue)

func _unhandled_input(event: InputEvent) -> void:
	if checkout_busy:
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			if CHECKOUT_AREA.has_point(get_local_mouse_position()):
				get_viewport().set_input_as_handled()
				request_checkout()

func request_checkout() -> void:
	if checkout_busy:
		return
	if spawner.checkout_queue.is_empty():
		print("No customers waiting for checkout.")
		return
	var customer := spawner.checkout_queue[0] as Customer
	if not is_instance_valid(customer):
		return
	if customer.is_moving or customer.global_position.distance_to(SERVICE_POSITION) > 2.0:
		print("Customer is still approaching the checkout.")
		return
	checkout_busy = true
	finishing = false
	serving_customer = customer
	checkout_layer = CanvasLayer.new()
	checkout_layer.name = "CheckoutOverlay"
	checkout_layer.layer = 20
	add_child(checkout_layer)
	checkout = CHECKOUT_SCENE.instantiate() as Control
	# Configure difficulty before the checkout's child _ready() callbacks.
	var shift_manager := get_parent().get_node_or_null("ShiftManager")
	if shift_manager != null and shift_manager.has_method("configure_checkout"):
		shift_manager.call("configure_checkout", checkout)
	checkout_layer.add_child(checkout)
	checkout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	checkout.connect("payment_finished", on_payment_finished)
	sync_checkout_queue()
	checkout_requested.emit(customer)
	print("Checkout started for: ", customer.name)

func sync_checkout_queue() -> void:
	if not is_instance_valid(checkout) or finishing:
		return
	var display := checkout.get_node_or_null("CheckoutCustomers")
	if display != null:
		display.call("set_queue", spawner.checkout_queue)

func on_payment_finished(paid: bool, amount: float) -> void:
	if not checkout_busy or finishing:
		return
	finishing = true
	# Leave the receipt visible briefly before returning to the store.
	await get_tree().create_timer(1.5, false).timeout
	if is_instance_valid(checkout_layer):
		checkout_layer.queue_free()
	checkout = null
	checkout_layer = null
	if is_instance_valid(serving_customer):
		spawner.finish_customer(serving_customer, paid, amount)
	serving_customer = null
	checkout_busy = false
	finishing = false
