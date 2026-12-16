extends "res://Scenes/OrderMenu.gd"

signal submitted(entries: Array[Dictionary])

const Flavors := preload("CafeFlavors.gd")
const MAX_TOTAL := 16
const MAX_QUANTITY := 4
const DIGITS := ["۰","۱","۲","۳","۴","۵","۶","۷","۸","۹","۱۰","۱۱","۱۲","۱۳","۱۴","۱۵","۱۶"]
var basket: Dictionary = {}
var customer_order: Array[Dictionary] = []
var basket_button := Button.new()
var overlay := ColorRect.new()
var checkout := PanelContainer.new()
var lines := VBoxContainer.new()
var summary := Label.new()
var confirm := Button.new()
var cup_icon := MenuIcon.make(MenuIcon.CUP)
var delete_icon := MenuIcon.make(MenuIcon.DELETE)
var add_buttons := {}
var selectors := {}
var pulse: Tween
var lock_icon := MenuIcon.make('<path d="M14 21V14a10 10 0 0 1 20 0v7" stroke="#ffe2a1" stroke-width="5" fill="none"/><rect x="7" y="19" width="34" height="25" rx="5" fill="#ffbf54"/><circle cx="24" cy="29" r="4" fill="#543713"/><path d="M24 29v8" stroke="#543713" stroke-width="4"/>')

func setup_catalog(catalog: Array, heading: String) -> void:
	super.setup_catalog(catalog,heading)
	# Use the same overflow arrows as the restaurant menu, including after resizing.
	var bar := tabs.get_tab_bar()
	bar.tab_changed.connect(func(index): bar.ensure_tab_visible(index))
	bar.resized.connect(func(): bar.ensure_tab_visible.call_deferred(bar.current_tab))
	header.add_theme_constant_override("separation",12)
	header.add_child(basket_button)
	header.move_child(basket_button,1)
	basket_button.icon = MenuIcon.make(MenuIcon.BASKET)
	style_button(basket_button,Color("#285958"),Color("#38736b"))
	basket_button.pressed.connect(open_basket)
	BazaarPayment.entitlement_changed.connect(access_changed)
	build_checkout()
	resized.connect(fit_panels)
	fit_panels()
	update_count()

func fit_panels() -> void:
	# WidthLayout scales the canvas to 1080 logical pixels across devices.
	var compact := size.y < 580
	var inset := .025 if compact else .055
	panel.anchor_top = inset
	panel.anchor_bottom = 1.-inset
	panel.anchor_left = .04 if size.x < 850 else .08
	panel.anchor_right = 1.-panel.anchor_left
	panel.add_theme_stylebox_override("panel",surface(Color("#123033"),12 if compact else 22))
	var width := minf(850.,size.x*.92)
	var height := minf(size.y*.94,clampf(230.+(116.*basket.scooped.Quantity if basket.has("scooped") else 0.)+maxi(1,basket.size())*84.,350.,960.))
	checkout.set_anchors_preset(Control.PRESET_CENTER)
	checkout.offset_left = -width/2
	checkout.offset_right = width/2
	checkout.offset_top = -height/2
	checkout.offset_bottom = height/2

func style_button(button: Button, normal: Color, hover: Color) -> void:
	button.custom_minimum_size = Vector2(56,54)
	button.add_theme_font_size_override("font_size",23)
	button.add_theme_constant_override("icon_max_width",32)
	button.add_theme_constant_override("h_separation",10)
	button.add_theme_stylebox_override("normal",surface(normal,10))
	button.add_theme_stylebox_override("hover",surface(hover,10))
	button.add_theme_stylebox_override("pressed",surface(normal.darkened(.2),10))
	button.add_theme_stylebox_override("disabled",surface(Color("#304747"),10))
	button.add_theme_color_override("font_disabled_color",Color("#b7c8c5"))

func build_checkout() -> void:
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(.01,.035,.04,.79)
	overlay.hide()
	overlay.gui_input.connect(func(event):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			close_basket())
	overlay.add_child(checkout)
	checkout.mouse_filter = Control.MOUSE_FILTER_STOP
	var card := surface(Color("#123033"),20)
	card.border_color = Color("#47716b")
	card.set_border_width_all(2)
	card.shadow_size = 14
	card.shadow_color = Color(0,0,0,.32)
	checkout.add_theme_stylebox_override("panel",card)
	var column := VBoxContainer.new()
	checkout.add_child(column)
	column.add_theme_constant_override("separation",14)
	var bar := HBoxContainer.new()
	column.add_child(bar)
	var icon := TextureRect.new()
	icon.texture = basket_button.icon
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size.x = 44
	bar.add_child(icon)
	var title := Label.new()
	title.text = "سبد خرید"
	title.add_theme_font_size_override("font_size",30)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(title)
	summary.add_theme_color_override("font_color",Color("#ffdb91"))
	summary.add_theme_font_size_override("font_size",22)
	bar.add_child(summary)
	bar.add_theme_constant_override("separation",14)
	var close := Button.new()
	close.icon = MenuIcon.make(MenuIcon.CLOSE)
	close.accessibility_name = "بستن سبد خرید"
	close.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	style_button(close,Color("#214447"),Color("#396064"))
	bar.add_child(close)
	close.pressed.connect(close_basket)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.follow_focus = true
	scroll.get_v_scroll_bar().custom_minimum_size.x = 26
	column.add_child(scroll)
	lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lines.add_theme_constant_override("separation",8)
	scroll.add_child(lines)
	confirm.text = "ثبت سفارش"
	confirm.icon = MenuIcon.make(MenuIcon.CONFIRM)
	style_button(confirm,Color("#227857"),Color("#2b936c"))
	confirm.custom_minimum_size.y = 64
	confirm.add_theme_font_size_override("font_size",27)
	column.add_child(confirm)
	confirm.pressed.connect(finalize_order)

func refresh() -> void:
	add_buttons.clear()
	super.refresh()
	update_count()

func row_for(list: VBoxContainer, title: String) -> HBoxContainer:
	var background := PanelContainer.new()
	background.mouse_filter = Control.MOUSE_FILTER_PASS
	var card := surface(Color("#203f42"),10)
	var scroll := list.get_parent() as ScrollContainer
	card.content_margin_left = 10 + scroll.get_v_scroll_bar().custom_minimum_size.x
	background.add_theme_stylebox_override("panel",card)
	list.add_child(background)
	var row := HBoxContainer.new()
	row.layout_direction = Control.LAYOUT_DIRECTION_LTR
	row.add_theme_constant_override("separation",12)
	var content := VBoxContainer.new()
	background.add_child(content)
	content.add_child(row)
	var name_label := Label.new()
	name_label.text = title
	name_label.text_direction = Control.TEXT_DIRECTION_RTL
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(name_label)
	return row

func add_catalog_row(page: VBoxContainer, food: Dictionary) -> void:
	var row := row_for(page,food.Name)
	if food.has("detail"):
		var detail := Label.new()
		detail.text = food.detail
		detail.text_direction = Control.TEXT_DIRECTION_RTL
		detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		detail.add_theme_font_size_override("font_size",19)
		detail.modulate = Color("ffdb91")
		row.get_parent().add_child(detail)
	var add := Button.new()
	add.text = "افزودن به سبد خرید"
	add.accessibility_name = add.text + "، " + food.Name
	style_button(add,Color("#25664f"),Color("#308361"))
	row.add_child(add)
	row.move_child(add,0)
	if not food.enabled:
		add.text = "به‌زودی"
		add.disabled = true
		return
	if requires_purchase(food):
		add.icon = lock_icon
		add.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		add.text = "نسخهٔ حرفه‌ای"
		add.accessibility_name = "خرید نسخهٔ حرفه‌ای برای " + food.Name
		style_button(add,Color("#524732"),Color("#705c3a"))
		add.pressed.connect(unlock_item.bind(food))
	else:
		add_buttons[food.Id] = add
		add.pressed.connect(add_item.bind(food,add))

func access_changed() -> void:
	for group in groups.values():
		for food in group:
			if requires_purchase(food): basket.erase(food.Id)
	refresh()
	if overlay.visible: rebuild_lines()

func unlock_item(food: Dictionary) -> void:
	if BazaarPayment.requested: return
	BazaarPayment.purchase_finished.connect(func(success: bool, message: String):
		if not is_inside_tree(): return
		if success and visible and add_buttons.has(food.Id):
			add_item(food,add_buttons[food.Id])
		elif not message.is_empty():
			CafeContent.report(message)
	,CONNECT_ONE_SHOT)
	BazaarPayment.request_purchase()

func total() -> int:
	var count := 0
	for entry in basket.values(): count += entry.Quantity
	return count

func update_count() -> void:
	var count := total()
	basket_button.text = "سبد خرید  ·  " + DIGITS[count] + " از ۱۶"
	summary.text = "ظرفیت تکمیل شد  ·  ۱۶ از ۱۶" if count == MAX_TOTAL else DIGITS[count]+" از ۱۶"
	confirm.disabled = count == 0 or count > MAX_TOTAL or needs_flavor()
	if needs_flavor(): summary.text = "طعم بستنی را انتخاب کنید"
	for id in add_buttons:
		var button: Button = add_buttons[id]
		var full: bool = basket.has(id) and basket[id].Quantity == MAX_QUANTITY
		button.disabled = full or count == MAX_TOTAL
		if count == MAX_TOTAL:
			button.text = "سبد پر است"
		elif full:
			button.text = "حداکثر ۴ عدد"
		else:
			button.text = "افزودن به سبد خرید"
	for id in selectors:
		var select: OptionButton = selectors[id]
		for index in MAX_QUANTITY:
			select.set_item_disabled(index,count-basket[id].Quantity+index+1 > MAX_TOTAL)

func add_item(food: Dictionary, source: Button) -> void:
	if not food.enabled or requires_purchase(food) or total() >= MAX_TOTAL: return
	if CafeContent.busy or not await CafeContent.select_item(food.Id): return
	if requires_purchase(food) or not is_instance_valid(source) or not visible or total() >= MAX_TOTAL: return
	if basket.has(food.Id):
		if basket[food.Id].Quantity >= MAX_QUANTITY: return
		basket[food.Id].Quantity += 1
	else:
		basket[food.Id] = {"Id":food.Id,"Name":food.Name,"Quantity":1,"kind":food.kind}
	if food.Id == "scooped":
		if not basket.scooped.has("Bowls"): basket.scooped.Bowls = []
		basket.scooped.Bowls.append([])
	fly_to_basket(source.get_global_rect().get_center())
	update_count()

func fly_to_basket(origin: Vector2) -> void:
	var cup := TextureRect.new()
	cup.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cup.texture = cup_icon
	cup.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cup.size = Vector2(54,54)
	cup.pivot_offset = cup.size*.5
	add_child(cup)
	move_child(cup,overlay.get_index())
	cup.global_position = origin-cup.pivot_offset
	var flight := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	flight.tween_method(func(t: float):
		var rect := basket_button.get_global_rect()
		var target := Vector2(rect.end.x-26,rect.get_center().y)
		var arc := sin(PI*t)
		cup.global_position = origin.lerp(target,t)+Vector2(70,-68)*arc-cup.pivot_offset
		cup.rotation = -.38*arc
		cup.scale = Vector2.ONE*(1.+.22*arc-.58*t)
	,0.,1.,.54)
	flight.tween_callback(cup.queue_free)
	flight.tween_callback(pulse_basket)

func pulse_basket() -> void:
	if pulse: pulse.kill()
	basket_button.pivot_offset = basket_button.size*.5
	pulse = create_tween()
	pulse.tween_property(basket_button,"scale",Vector2.ONE*1.07,.10)
	pulse.tween_property(basket_button,"scale",Vector2.ONE,.16)

func open_basket() -> void:
	panel.hide()
	overlay.show()
	rebuild_lines()
	if not confirm.disabled: confirm.grab_focus()

func close_basket() -> void:
	overlay.hide()
	panel.show()
	basket_button.grab_focus()

func rebuild_lines() -> void:
	selectors.clear()
	for child in lines.get_children():
		lines.remove_child(child)
		child.queue_free()
	if basket.is_empty():
		var empty := Label.new()
		empty.text = "سبد خرید خالی است"
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.custom_minimum_size.y = 88
		empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lines.add_child(empty)
	for id in basket:
		var entry: Dictionary = basket[id]
		var row := row_for(lines,entry.Name)
		var remove := Button.new()
		remove.icon = delete_icon
		remove.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		remove.accessibility_name = "حذف " + entry.Name
		style_button(remove,Color("#553637"),Color("#824746"))
		row.add_child(remove)
		row.move_child(remove,0)
		remove.pressed.connect(remove_item.bind(id))
		var quantity := OptionButton.new()
		quantity.accessibility_name = "تعداد " + entry.Name
		style_button(quantity,Color("#305858"),Color("#42736d"))
		quantity.custom_minimum_size.x = 104
		for n in range(1,MAX_QUANTITY+1): quantity.add_item(DIGITS[n],n)
		quantity.select(entry.Quantity-1)
		quantity.get_popup().add_theme_font_size_override("font_size",25)
		quantity.get_popup().add_theme_constant_override("v_separation",14)
		quantity.item_selected.connect(change_quantity.bind(id))
		row.add_child(quantity)
		row.move_child(quantity,1)
		selectors[id] = quantity
		if id == "scooped":
			for i in entry.Quantity:
				var target := row if i == 0 else row_for(lines,"بستنی اسکوپی "+DIGITS[i+1])
				flavor_picker(target,entry.Bowls[i],i)
	update_count()
	fit_panels()

func needs_flavor() -> bool:
	return basket.has("scooped") and basket.scooped.Bowls.any(func(b): return b.is_empty())

func flavor_picker(row: HBoxContainer, chosen: Array, unit: int) -> void:
	var picker := OptionButton.new()
	style_button(picker,Color("#305858"),Color("#42736d"))
	picker.disabled = chosen.size() >= Flavors.LIMIT
	picker.add_item("۴ اسکوپ کامل" if picker.disabled else "انتخاب طعم  ·  "+DIGITS[chosen.size()]+" از ۴")
	picker.allow_reselect = true
	for key in Flavors.NAMES: picker.add_item(Flavors.NAMES[key])
	picker.select(0)
	picker.set_item_disabled(0,true)
	picker.get_popup().add_theme_font_size_override("font_size",24)
	picker.get_popup().add_theme_constant_override("v_separation",12)
	picker.item_selected.connect(func(index):
		if index > 0 and chosen.size() < Flavors.LIMIT:
			chosen.append(Flavors.NAMES.keys()[index-1])
			rebuild_lines())
	row.add_child(picker)
	row.move_child(picker,2 if unit == 0 else 0)
	if chosen.is_empty(): return
	var badges := HFlowContainer.new()
	badges.layout_direction = Control.LAYOUT_DIRECTION_RTL
	row.get_parent().add_child(badges)
	for i in chosen.size():
		var badge := Button.new()
		badge.text = Flavors.NAMES[chosen[i]]
		badge.icon = delete_icon
		badge.accessibility_name = "حذف طعم "+badge.text
		style_button(badge,Color("#286653"),Color("#884244"))
		badge.add_theme_constant_override("icon_max_width",21)
		badge.custom_minimum_size.y = 42
		badges.add_child(badge)
		badge.pressed.connect(func():
			chosen.remove_at(i)
			rebuild_lines())

func remove_item(id: String) -> void:
	basket.erase(id)
	rebuild_lines()

func change_quantity(index: int, id: String) -> void:
	var entry: Dictionary = basket[id]
	var amount := index+1
	if amount >= 1 and amount <= MAX_QUANTITY and total()-entry.Quantity+amount <= MAX_TOTAL:
		entry.Quantity = amount
		if id == "scooped":
			while entry.Bowls.size() < amount: entry.Bowls.append([])
			entry.Bowls.resize(amount)
			rebuild_lines()
			return
	selectors[id].select(entry.Quantity-1)
	update_count()

func finalize_order() -> void:
	if basket.is_empty() or total() > MAX_TOTAL or needs_flavor(): return
	customer_order.clear()
	for entry in basket.values():
		if entry.Id == "scooped":
			for i in entry.Quantity:
				customer_order.append({"Id":entry.Id,"Name":entry.Name+" "+DIGITS[i+1],"Quantity":1,
					"kind":entry.kind,"Flavors":entry.Bowls[i].duplicate()})
		else:
			customer_order.append(entry.duplicate(true))
	basket.clear()
	selectors.clear()
	update_count()
	close_basket()
	hide()
	submitted.emit(customer_order.duplicate(true))

func _input(event: InputEvent) -> void:
	if visible and overlay.visible and event.is_action_pressed("ui_cancel"):
		close_basket()
		get_viewport().set_input_as_handled()
	else:
		super._input(event)
