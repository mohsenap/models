extends Node

const MOUSE := -1
const LIFT := .135
var eye: Camera3D
var places := {}
var returns := {}
var held: Node3D
var pointer := MOUSE
var offset := Vector3.ZERO
var lift: Tween

func setup(camera: Camera3D, seats: Array[Dictionary]) -> void:
	eye = camera
	for seat in seats:
		var item: Node3D = seat.pastry if seat.kind == "pastry" else seat.glass
		places[item] = item.global_position
	get_window().focus_exited.connect(release)

# Let menus and the finish button handle their clicks before picking up food.
func _unhandled_input(event: InputEvent) -> void:
	if held: return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		pick(event.position,MOUSE)
	elif event is InputEventScreenTouch and event.pressed:
		pick(event.position,event.index)
	if held: get_viewport().set_input_as_handled()

func _input(event: InputEvent) -> void:
	if not held: return
	if pointer == MOUSE:
		if event is InputEventMouseMotion:
			drag(event.position)
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			release()
		else: return
	else:
		if event is InputEventScreenDrag and event.index == pointer:
			drag(event.position)
		elif event is InputEventScreenTouch and event.index == pointer and (not event.pressed or event.canceled):
			release()
		else: return
	get_viewport().set_input_as_handled()

func pick(screen: Vector2, id: int) -> void:
	var nearest := maxf(26.,get_viewport().get_visible_rect().size.y*.045)
	for item: Node3D in places:
		var center := eye.unproject_position(item.global_position+Vector3.UP*.04)
		var distance := center.distance_to(screen)
		if distance < nearest:
			nearest = distance
			held = item
	if not held: return
	pointer = id
	if returns.has(held):
		returns[held].kill()
		returns.erase(held)
	var home: Vector3 = places[held]
	offset = held.global_position-project(screen,home.y+LIFT)
	lift = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	lift.tween_property(held,"global_position:y",home.y+LIFT,.15)

func project(screen: Vector2, height: float) -> Vector3:
	var plane := Plane(Vector3.UP,height)
	return plane.intersects_ray(eye.project_ray_origin(screen),eye.project_ray_normal(screen))

func drag(screen: Vector2) -> void:
	var home: Vector3 = places[held]
	var target := project(screen,home.y+LIFT)+offset
	held.global_position = Vector3(target.x,held.global_position.y,target.z)

func release() -> void:
	if not held: return
	lift.kill()
	var item := held
	held = null
	var home: Vector3 = places[item]
	var back := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	returns[item] = back
	back.tween_property(item,"global_position",home+Vector3.UP*LIFT,.26)
	back.tween_property(item,"global_position",home,.21)
	back.tween_callback(func(): returns.erase(item))

func stop() -> void:
	if lift: lift.kill()
	for motion in returns.values(): motion.kill()
	set_process_input(false)
	set_process_unhandled_input(false)
	held = null
