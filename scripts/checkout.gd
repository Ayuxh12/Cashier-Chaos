extends Control

signal payment_finished(paid: bool, amount: float)

enum PaymentState { PACKING, OFFER, CASH, CARD, DECLINED, COMPLETE }
@export_enum("Random", "Cash", "Card Approved", "Card Declined") var payment_test_mode: int = 0

var state: PaymentState = PaymentState.PACKING
var total_amount: float = 0.0
var entered_code: String = ""
var cash_received: int = 0
var change_selected: int = 0
var customer_uses_card: bool = false
var transaction_code: String = ""
var timed_out: bool = false
var register_display: Label
var status_label: Label
var left_title: Label
var right_title: Label
var left_page: Array[Label] = []
var right_page: Array[Label] = []
var return_button: Button
var keypad_buttons: Dictionary = {}
var cash_buttons: Array[Button] = []

const KEYPAD_START := Vector2(449, 102)
const BUTTON_SIZE := Vector2(29, 19)
const BUTTON_SPACING := Vector2(34, 24)
const KEY_LAYOUT := [
	["PAY", "CLR", "1", "2", "3"],
	["VOID", "QTY", "4", "5", "6"],
	["CARD", "CASH", "7", "8", "9"],
	["BACK", "OK", "0", "00", "ENT"]
]
const CASH_VALUES := [1, 2, 5, 10, 20, 50, 100, 200]
const BELT_POSITIONS := [
	Vector2(240, 65), Vector2(307, 65), Vector2(374, 65),
	Vector2(240, 111), Vector2(307, 111), Vector2(374, 111)
]
@onready var groceries = $GroceryItems

func _ready() -> void:
	$ProductCatalogue.hide()
	create_register_display()
	create_keypad()
	create_payment_book()
	refresh_interface()

func create_register_display() -> void:
	register_display = create_label("", Vector2(453, 63), Vector2(160, 24), 16, Color("#B1DDA1"))
	register_display.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	status_label = create_label("", Vector2(426, 3), Vector2(208, 20), 9, Color("#E8E3C9"))
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func update_display() -> void:
	if state == PaymentState.CARD and not entered_code.is_empty():
		register_display.text = "CODE: " + entered_code
		return
	register_display.text = "₹ %.2f" % total_amount

func create_keypad() -> void:
	for row in range(KEY_LAYOUT.size()):
		for column in range(KEY_LAYOUT[row].size()):
			var key: String = KEY_LAYOUT[row][column]
			var button := Button.new()
			button.name = "Key_" + key
			button.text = key
			button.focus_mode = Control.FOCUS_NONE
			button.alignment = HORIZONTAL_ALIGNMENT_CENTER
			button.add_theme_font_size_override("font_size", 9)
			configure_button_style(button)
			button.pressed.connect(on_key_pressed.bind(key))
			add_child(button)
			button.reset_size()
			button.size = BUTTON_SIZE
			button.position = KEYPAD_START + Vector2(column * BUTTON_SPACING.x, row * BUTTON_SPACING.y)
			keypad_buttons[key] = button

func configure_button_style(button: Button) -> void:
	var normal := StyleBoxEmpty.new()
	var hover := StyleBoxFlat.new()
	hover.bg_color = Color(1, 1, 1, 0.20)
	var pressed := StyleBoxFlat.new()
	pressed.bg_color = Color(0, 0, 0, 0.20)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		normal.set_content_margin(side, 0)
		hover.set_content_margin(side, 0)
		pressed.set_content_margin(side, 0)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("disabled", normal)
	button.add_theme_stylebox_override("focus", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_color_override("font_color", Color("#41443B"))
	button.add_theme_color_override("font_hover_color", Color("#202820"))
	button.add_theme_color_override("font_pressed_color", Color("#202820"))
	button.add_theme_color_override("font_disabled_color", Color("#99998B"))

func on_key_pressed(key: String) -> void:
	if state == PaymentState.COMPLETE:
		return
	match key:
		"PAY":
			request_payment()
		"CASH":
			select_payment_method(false)
		"CARD":
			select_payment_method(true)
		"CLR":
			if state == PaymentState.CASH:
				change_selected = 0
			else:
				entered_code = ""
			refresh_interface()
		"BACK":
			if not entered_code.is_empty():
				entered_code = entered_code.left(-1)
			update_display()
		"ENT":
			if state == PaymentState.CARD:
				process_card_payment()
		"OK":
			if state == PaymentState.CASH:
				confirm_cash_payment()
		_:
			if state == PaymentState.CARD and key.is_valid_int():
				if entered_code.length() + key.length() <= 4:
					entered_code += key
			update_display()

func request_payment() -> void:
	if state != PaymentState.PACKING:
		return
	if groceries.grocery_items.is_empty():
		return
	if groceries.bagged_count != groceries.grocery_items.size():
		status_label.text = "BAG ALL ITEMS FIRST"
		return
	match payment_test_mode:
		1:
			customer_uses_card = false
		2, 3:
			customer_uses_card = true
		_:
			customer_uses_card = randf() < 0.5
	state = PaymentState.OFFER
	refresh_interface()

func select_payment_method(use_card: bool) -> void:
	if state != PaymentState.OFFER:
		return
	if use_card != customer_uses_card:
		status_label.text = "WRONG PAYMENT METHOD"
		return
	if use_card:
		state = PaymentState.CARD
		transaction_code = str(randi_range(1000, 9999))
		entered_code = ""
	else:
		state = PaymentState.CASH
		cash_received = ceili(total_amount / 100.0) * 100 + randi_range(0, 1) * 100
		if payment_test_mode == 1:
			cash_received = maxi(500, ceili(total_amount / 100.0) * 100)
		change_selected = 0
	refresh_interface()

func add_change(amount: int) -> void:
	if state != PaymentState.CASH:
		return
	change_selected += amount
	refresh_interface()

func confirm_cash_payment() -> void:
	var correct_change := cash_received - roundi(total_amount)
	if change_selected < correct_change:
		status_label.text = "NOT ENOUGH CHANGE"
		return
	if change_selected > correct_change:
		status_label.text = "TOO MUCH CHANGE"
		return
	complete_payment()

func process_card_payment() -> void:
	if entered_code.length() != 4:
		status_label.text = "ENTER FOUR DIGITS"
		return
	if entered_code != transaction_code:
		entered_code = ""
		update_display()
		status_label.text = "INCORRECT CODE"
		return
	var declined: bool = randf() < 0.25
	if payment_test_mode == 2:
		declined = false
	elif payment_test_mode == 3:
		declined = true
	entered_code = ""
	if declined:
		state = PaymentState.DECLINED
		refresh_interface()
		print("Card declined.")
	else:
		complete_payment()

# A rejected card has already ended the payment attempt. Allow the player
# to recover the groceries without racing the patience timer.
func is_patience_running() -> bool:
	return state != PaymentState.COMPLETE and state != PaymentState.DECLINED

# Called once when the active customer's patience reaches zero.
func expire_customer() -> void:
	if not is_patience_running():
		return
	timed_out = true
	cancel_order("Customer left", "PATIENCE EXPIRED")

func return_groceries() -> void:
	if state != PaymentState.DECLINED:
		return
	cancel_order("Card declined", "SALE CANCELLED")

# Recover the entire order, even if an item was being dragged when time ran out.
func cancel_order(reason: String, message: String) -> void:
	if state == PaymentState.COMPLETE:
		return
	state = PaymentState.COMPLETE
	groceries.set_process_input(false)
	groceries.dragged_item = null
	groceries.drag_offset = Vector2.ZERO
	for i in range(groceries.grocery_items.size()):
		var item := groceries.grocery_items[i] as Sprite2D
		item.position = BELT_POSITIONS[i]
		item.z_index = 0
		groceries.fit_sprite(item, 38.0)
		item.set_meta("home_position", item.position)
		item.set_meta("scanned", false)
		item.set_meta("bagged", false)
	groceries.scanned_count = 0
	groceries.bagged_count = 0
	groceries.bag_counter.text = "GROCERIES RETURNED"
	groceries.bag_counter.add_theme_color_override("font_color", Color("#E8A29A"))
	total_amount = 0.0
	entered_code = ""
	change_selected = 0
	refresh_interface()
	left_title.text = "CANCELLED"
	set_book_page(left_page, [reason, "Items returned", "No sale made"])
	right_title.text = "RETURNED"
	set_book_page(right_page, ["All groceries", "recovered"])
	status_label.text = message
	payment_finished.emit(false, 0.0)
	print(reason, ". Groceries returned. Sale cancelled.")

func complete_payment() -> void:
	state = PaymentState.COMPLETE
	entered_code = ""
	refresh_interface()
	left_title.text = "RECEIPT"
	set_book_page(left_page, ["TOTAL", "₹ %.0f" % total_amount, "PAID"])
	right_title.text = "SUCCESS"
	if customer_uses_card:
		set_book_page(right_page, ["Card approved", "", "Thank you!"])
	else:
		set_book_page(right_page, ["Cash accepted", "Change given", "₹ %d" % change_selected, "Thank you!"])
	status_label.text = "PAYMENT SUCCESSFUL"
	groceries.success_audio.play()
	payment_finished.emit(true, total_amount)
	print("Payment successful!")
	print("Sale amount: ", total_amount)

# PAYMENT BOOK: fixed rows match the printed rules in checkout_base.png.
func create_payment_book() -> void:
	var title_color := Color("#354D3D")
	var text_color := Color("#514D3D")
	left_title = create_label("PAYMENT", Vector2(450, 230), Vector2(70, 14), 10, title_color)
	right_title = create_label("METHODS", Vector2(543, 230), Vector2(70, 14), 10, title_color)
	left_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	right_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	# Artwork rules are at y=260, 284 and 308. Keep each label
	# inside its own band rather than using multiline text spacing.
	for i in range(4):
		var row_y := 246.0 + i * 24.0
		var left := create_label("", Vector2(450, row_y), Vector2(70, 14), 9, text_color)
		var right := create_label("", Vector2(543, row_y), Vector2(70, 14), 9, text_color)
		for label in [left, right]:
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			label.clip_text = true
		left_page.append(left)
		right_page.append(right)

	# Two columns of cash buttons aligned with the same page rows.
	for i in range(CASH_VALUES.size()):
		var amount: int = CASH_VALUES[i]
		var button := create_book_button("₹" + str(amount), Vector2(543 + (i % 2) * 36, 245 + floori(float(i) / 2.0) * 24), Vector2(33, 15))
		button.pressed.connect(add_change.bind(amount))
		cash_buttons.append(button)
		button.hide()
	return_button = create_book_button("RETURN", Vector2(546, 315), Vector2(64, 15))
	return_button.pressed.connect(return_groceries)
	return_button.hide()


# Clear unused rows on every state change to prevent leftover text.
func set_book_page(rows: Array[Label], lines: Array) -> void:
	for i in range(rows.size()):
		rows[i].text = str(lines[i]) if i < lines.size() else ""
		# Fit wider numbers or messages without touching the binding.
		rows[i].add_theme_font_size_override("font_size", 9)
		var font := rows[i].get_theme_font("font")
		if font.get_string_size(rows[i].text, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x > 68.0:
			rows[i].add_theme_font_size_override("font_size", 8)

func create_book_button(button_text: String, button_position: Vector2, button_size: Vector2) -> Button:
	var button := Button.new()
	button.text = button_text
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 9)
	configure_button_style(button)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#C9C8A5")
	style.border_color = Color("#8D9374")
	style.set_border_width_all(1)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		style.set_content_margin(side, 0)
	var hover := style.duplicate() as StyleBoxFlat
	hover.bg_color = Color("#DCE1BC")
	var pressed := style.duplicate() as StyleBoxFlat
	pressed.bg_color = Color("#A9AE86")
	button.add_theme_stylebox_override("normal", style)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	add_child(button)
	button.reset_size()
	button.position = button_position
	button.size = button_size
	return button

func refresh_interface() -> void:
	for key in keypad_buttons:
		var button := keypad_buttons[key] as Button
		button.disabled = true
		match state:
			PaymentState.PACKING:
				button.disabled = key != "PAY"
			PaymentState.OFFER:
				button.disabled = not (key in ["CASH", "CARD"])
			PaymentState.CASH:
				button.disabled = not (key in ["CLR", "OK"])
			PaymentState.CARD:
				button.disabled = not (key.is_valid_int() or key in ["CLR", "BACK", "ENT"])
	for button in cash_buttons:
		button.visible = state == PaymentState.CASH
	return_button.visible = state == PaymentState.DECLINED
	for label in right_page:
		label.visible = state != PaymentState.CASH
	match state:
		PaymentState.PACKING:
			left_title.text = "PAYMENT"
			set_book_page(left_page, ["Scan items", "Click scanned", "items to bag", "Press PAY"])
			right_title.text = "METHODS"
			set_book_page(right_page, ["CASH", "Give change", "CARD", "Enter code"])
			status_label.text = "PROCESSING ORDER"
		PaymentState.OFFER:
			left_title.text = "CUSTOMER"
			set_book_page(left_page, ["Paying by", "CARD" if customer_uses_card else "CASH"])
			right_title.text = "SELECT"
			set_book_page(right_page, ["Choose CASH", "or CARD", "on register"])
			status_label.text = "SELECT PAYMENT"
		PaymentState.CASH:
			left_title.text = "CASH"
			set_book_page(left_page, ["Bill: ₹%d" % roundi(total_amount), "Cash: ₹%d" % cash_received, "Change: ₹%d" % change_selected])
			right_title.text = "CASH TRAY"
			status_label.text = "SELECT CHANGE / OK"
		PaymentState.CARD:
			left_title.text = "CARD"
			set_book_page(left_page, ["Card code", transaction_code])
			right_title.text = "TERMINAL"
			set_book_page(right_page, ["Enter code", "on keypad", "", "Press ENT"])
			status_label.text = "AWAITING CARD"
		PaymentState.DECLINED:
			left_title.text = "DECLINED"
			set_book_page(left_page, ["Card rejected", "Payment failed"])
			right_title.text = "RETURN"
			set_book_page(right_page, ["Take back", "all groceries"])
			status_label.text = "CARD DECLINED"
		PaymentState.COMPLETE:
			status_label.text = "TRANSACTION ENDED"
	update_display()

func create_label(label_text: String, label_position: Vector2, label_size: Vector2, font_size: int, font_color: Color) -> Label:
	var label := Label.new()
	label.text = label_text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", font_color)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	label.position = label_position
	label.size = label_size
	return label
