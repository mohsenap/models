extends CanvasLayer

# Mirror the downloaded food RecipeFlow controls without requiring a food pack.
const PERSIAN_DIGITS := "۰۱۲۳۴۵۶۷۸۹"
signal jump_requested(index: int)

var steps: Array[Dictionary] = []
var step := 0
var completed: Array[bool] = []
var description := ""
var cancel := Button.new()
var status := Button.new()
var status_marquee_clip := Control.new()
var status_marquee_label := Label.new()
var status_marquee_copy: Label
var status_marquee_tween: Tween
var action := Button.new()
var details := PanelContainer.new()
var details_backdrop := ColorRect.new()
var flow := VBoxContainer.new()
var scroll := ScrollContainer.new()
var current_card: Control

func build(options: Control) -> void:
	layer = 2
	completed.resize(steps.size())
	completed.fill(false)
	add_child(status)
	status.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	status.offset_left = -264
	status.offset_right = -14
	status.offset_top = 104
	status.offset_bottom = 180
	# Lay out in screen coordinates. Only the button text should be RTL.
	var row := HBoxContainer.new()
	row.layout_direction = Control.LAYOUT_DIRECTION_LTR
	add_child(row)
	row.set_anchors_preset(Control.PRESET_TOP_WIDE)
	row.offset_left = 14
	row.offset_top = 14
	row.offset_bottom = 90
	row.add_child(action)
	action.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	action.text_direction = Control.TEXT_DIRECTION_RTL
	action.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	decorate(action)
	var fit := func():
		var width := get_viewport().get_visible_rect().size.x
		var menu_left := options.get_global_rect().position.x if options else width-264.
		row.offset_right = menu_left-width-22.
		status.offset_left = menu_left-width
		action.add_theme_font_size_override("font_size",24 if menu_left < 620 else 32)
	fit.call()
	get_viewport().size_changed.connect(fit)
	if options: options.item_rect_changed.connect(fit)
	status.text_direction = Control.TEXT_DIRECTION_RTL
	status.text = ""
	status.clip_contents = true
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status.alignment = HORIZONTAL_ALIGNMENT_CENTER
	var badge := StyleBoxFlat.new()
	badge.bg_color = Color(.04,.12,.14,.65)
	badge.set_corner_radius_all(14)
	badge.content_margin_left = 12
	badge.content_margin_right = 12
	badge.set_border_width_all(1)
	badge.border_color = Color(1,1,1,.3)
	for state in ["normal","hover","pressed","hover_pressed"]:
		status.add_theme_stylebox_override(state,badge)
	status_marquee_clip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	status_marquee_clip.offset_left = 12
	status_marquee_clip.offset_right = -12
	status_marquee_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_marquee_clip.clip_contents = true
	status.add_child(status_marquee_clip)
	status_marquee_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	status_marquee_label.text_direction = Control.TEXT_DIRECTION_RTL
	status_marquee_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	status_marquee_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	status_marquee_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_marquee_label.add_theme_font_size_override("font_size",20)
	status_marquee_label.add_theme_color_override("font_color",Color("#fff1d8"))
	status_marquee_label.add_theme_constant_override("outline_size",1)
	status_marquee_label.add_theme_color_override("font_outline_color",Color("#192b2d"))
	var bold_font := FontVariation.new()
	bold_font.base_font = load("res://Assets/Fonts/Vazirmatn/Vazirmatn.ttf") as Font
	bold_font.variation_embolden = .8
	status_marquee_label.add_theme_font_override("font",bold_font)
	status_marquee_clip.add_child(status_marquee_label)
	status_marquee_copy = status_marquee_label.duplicate() as Label
	status_marquee_clip.add_child(status_marquee_copy)
	status_marquee_copy.hide()
	status_marquee_clip.resized.connect(func(): call_deferred("layout_status_marquee"))
	# Keep cancellation available in the step panel, below the shared Options menu.
	flow.add_child(cancel)
	cancel.text = "لغو سفارش"
	cancel.custom_minimum_size.y = 54
	details_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	details_backdrop.color = Color(0,0,0,.52)
	details_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	details_backdrop.hide()
	add_child(details_backdrop)
	add_child(details)
	details.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	details.layout_direction = Control.LAYOUT_DIRECTION_RTL
	details.add_theme_stylebox_override("panel",surface(Color(.06,.12,.13,.94)))
	details.add_child(scroll)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(flow)
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var layout_details := func():
		var bounds := get_viewport().get_visible_rect().size
		var width := minf(680,bounds.x-28)
		var height := minf(620,bounds.y-28)
		details.custom_minimum_size = Vector2(width,height)
		details.offset_left = -width*.5
		details.offset_right = width*.5
		details.offset_top = -height*.5
		details.offset_bottom = height*.5
		scroll.custom_minimum_size.y = height-36
	layout_details.call()
	get_viewport().size_changed.connect(layout_details)
	status.pressed.connect(func():
		details.visible = not details.visible
		details_backdrop.visible = details.visible
		if details.visible and current_card: scroll.ensure_control_visible.call_deferred(current_card)
	)
	details.hide()

func refresh() -> void:
	action.text = steps[step].Title
	update_status_marquee("کافی‌شاپ  •  %s  •  %s از %s" % [action.text,persian_number(step+1),persian_number(steps.size())])
	if steps[step].cue == "done":
		update_status_marquee("برای جابه‌جایی، نوشیدنی یا شیرینی را بکشید و رها کنید")
	for child in flow.get_children():
		if child == cancel: continue
		flow.remove_child(child)
		child.queue_free()
	line_of_flow(description,Color.WHITE)
	for phase in [true,false]:
		line_of_flow("۱   گردآوری مواد و وسایل" if phase else "۲   آماده‌سازی و سرو",Color("#ffd090"))
		for i in steps.size():
			if (steps[i].Action == "collect") != phase: continue
			add_step_card(i)

func add_step_card(index: int) -> void:
	var active := index == step
	var card := PanelContainer.new()
	var background := surface(Color("#20544e") if active else Color("#1a3033"))
	if active:
		current_card = card
		background.border_width_right = 4
		background.border_color = Color("#80e9bc")
	card.add_theme_stylebox_override("panel",background)
	flow.add_child(card)
	var row := HBoxContainer.new()
	card.add_child(row)
	row.add_theme_constant_override("separation",14)
	var badge := Label.new()
	badge.text = "✓" if completed[index] else str(index+1)
	badge.custom_minimum_size.x = 32
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.modulate = Color("#8be5c2") if active or completed[index] else Color("#abc0bf")
	row.add_child(badge)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(content)
	var title := Label.new()
	title.text = str(steps[index].Title)
	title.add_theme_font_size_override("font_size",19)
	content.add_child(title)
	if active:
		var instruction := Label.new()
		instruction.text = "مرحلهٔ فعلی  •  " + str(steps[index].get("Prompt",""))
		instruction.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		instruction.modulate = Color("#c1f2df")
		content.add_child(instruction)

	var select := Button.new()
	select.flat = true
	select.accessibility_name = title.text
	select.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.add_child(select)
	select.pressed.connect(func():
		details.hide()
		details_backdrop.hide()
		if index != step: jump_requested.emit(index))

func _input(event: InputEvent) -> void:
	if details.visible and event.is_action_pressed("ui_cancel"):
		details.hide()
		details_backdrop.hide()
		get_viewport().set_input_as_handled()
	if details.visible and (event is InputEventMouseButton or event is InputEventScreenTouch):
		if event.pressed and not details.get_global_rect().has_point(event.position) and not status.get_global_rect().has_point(event.position):
			details.hide()
			details_backdrop.hide()
			get_viewport().set_input_as_handled()

func surface(color: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(12)
	box.set_content_margin_all(10)
	return box

func decorate(button: Button) -> void:
	const MenuIcon = preload("res://Scenes/MenuIcon.gd")
	button.icon = MenuIcon.make(MenuIcon.ACTION)
	button.add_theme_constant_override("icon_max_width",42)
	button.add_theme_constant_override("h_separation",12)
	button.layout_direction = Control.LAYOUT_DIRECTION_RTL
	button.custom_minimum_size.y = 80
	button.add_theme_font_size_override("font_size",32)
	var colors := {"normal":"#21574f","hover":"#306d5e","pressed":"#153f39","disabled":"#374b49"}
	for state in colors:
		var box := surface(Color(colors[state]))
		box.bg_color.a = .6
		box.set_corner_radius_all(20)
		box.set_border_width_all(2)
		box.border_color = Color("#d7b87d") if state != "disabled" else Color("#86918a")
		box.content_margin_left = 20
		box.content_margin_right = 20
		box.shadow_color = Color(0,0,0,.32)
		box.shadow_size = 3
		box.shadow_offset = Vector2(0,2)
		button.add_theme_stylebox_override(state,box)

func line_of_flow(value: String, color: Color) -> void:
	var line := Label.new()
	line.text = value
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.modulate = color
	flow.add_child(line)

func persian_number(value: int) -> String:
	var result := ""
	for digit in str(value):
		result += PERSIAN_DIGITS.substr(int(digit),1)
	return result

func update_status_marquee(text: String) -> void:
	status_marquee_label.text = text
	status_marquee_copy.text = text
	status_marquee_label.reset_size()
	status_marquee_copy.reset_size()
	call_deferred("layout_status_marquee")

func layout_status_marquee() -> void:
	if not is_instance_valid(status_marquee_clip):
		return
	var available_width := status_marquee_clip.size.x
	var text_width := status_marquee_label.get_minimum_size().x
	if available_width <= 0 or text_width <= 0:
		return
	if status_marquee_tween and status_marquee_tween.is_running():
		status_marquee_tween.kill()
	status_marquee_label.size = Vector2(text_width,status_marquee_clip.size.y)
	status_marquee_copy.size = status_marquee_label.size
	if text_width <= available_width:
		status_marquee_label.position = Vector2((available_width-text_width)*.5,0)
		status_marquee_copy.hide()
		return
	status_marquee_copy.show()
	var spacing := text_width + 24.0
	status_marquee_tween = create_tween().set_loops()
	status_marquee_tween.tween_method(
		Callable(self,"set_status_marquee_offset").bind(spacing),
		0.0,spacing,spacing/45.0
	).set_trans(Tween.TRANS_LINEAR)

func set_status_marquee_offset(offset: float, spacing: float) -> void:
	status_marquee_label.position = Vector2(offset,0)
	status_marquee_copy.position = Vector2(offset-spacing,0)

