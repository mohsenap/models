extends Node3D

# Use the appliance sockets in the restaurant pack for every transfer.
var service: Node3D
var dispenser: Node3D
var machine: Node3D
var measure: Node3D
var hopper: MultiMeshInstance3D
var dose: MultiMeshInstance3D
var portions: int
const PER_CUP := 120
const Beans = preload("res://Scripts/CoffeeBeans.gd")
var reservoir: MultiMeshInstance3D

func setup(flow: Node3D, room: Node3D, count: int) -> void:
	service = flow
	portions = count
	dispenser = room.get_node("bean_dispenser")
	machine = room.get_node("espresso_four_group")
	measure = room.cafe_stock.measure
	reservoir = dispenser.get_node("CoffeeBeans")
	hopper = Beans.beans(count*PER_CUP,.068,.009*count)
	add_child(hopper)
	hopper.global_position = machine.to_global(Vector3(0,.446,0))
	hopper.multimesh.visible_instance_count = 0

func _exit_tree() -> void:
	if is_instance_valid(reservoir):
		reservoir.multimesh.visible_instance_count = Beans.STOCK

func transfer(source: Vector3, target: Vector3, loading: bool) -> void:
	var falling := Beans.beans(36,.01,.04)
	add_child(falling)
	var total := portions*PER_CUP
	GameAudio.effect("hopper" if loading else "beans")
	var flight := create_tween()
	flight.tween_method(func(t: float):
		var amount := roundi(total*t)
		dose.multimesh.visible_instance_count = total-amount if loading else amount
		if loading: hopper.multimesh.visible_instance_count = amount
		else: reservoir.multimesh.visible_instance_count = Beans.STOCK-amount
		for i in 36:
			var u := fposmod(t*5.+i/36.,1.)
			var p := source.lerp(target,u*u)+Vector3(.018,0,0).rotated(Vector3.UP,i*2.4)
			falling.multimesh.set_instance_transform(i,Transform3D(Basis(Vector3.RIGHT,u*8.+i),p))
	,0.,1.,.86 if loading else 1.05)
	await flight.finished
	falling.queue_free()

func dispense() -> void:
	var gate := dispenser.find_child("SlideGate",true,false) as Node3D
	var seat := dispenser.find_child("CupSeat",true,false) as Node3D
	var outlet := dispenser.find_child("BeanOutlet",true,false) as Node3D
	var rest := gate.position
	service.remember(gate)
	await service.move(measure,measure.global_position+Vector3.UP*.21)
	await service.carry(measure,seat.global_position+Vector3.BACK*.23,.21,Vector3(.13,.25,.48),1.2)
	service.shot(seat.global_position+Vector3.UP*.12,Vector3(.22,.14,.53))
	await service.move(measure,seat.global_position)
	dose = Beans.beans(portions*PER_CUP,.036,.009*portions)
	add_child(dose)
	dose.global_position = seat.global_position+Vector3.UP*.012
	dose.reparent(measure)
	dose.multimesh.visible_instance_count = 0
	service.temporary.append(dose)
	GameAudio.effect("click")
	await service.move(gate,gate.global_position+Vector3.BACK*.056,.25)
	await transfer(outlet.global_position,dose.global_position,false)
	await create_tween().tween_property(gate,"position",rest,.22).finished
	await service.move(measure,seat.global_position+Vector3.BACK*.23)

func load_hopper() -> void:
	var lid := machine.find_child("HopperLid",true,false) as Node3D
	service.remember(lid)
	var inlet := machine.to_global(Vector3(0,.566,0))
	service.shot(inlet,Vector3(.36,.34,.52))
	GameAudio.effect("click")
	await create_tween().tween_property(lid,"rotation:x",-1.92,.46).finished
	var tilted := Basis(Vector3.BACK,1.98)
	var rim := inlet+Vector3.UP*.085
	var pivot := rim-tilted*Vector3(-.043,.094,0)
	await service.move(measure,measure.global_position+Vector3.UP*.65,.56)
	await service.move(measure,pivot,.6)
	await create_tween().tween_property(measure,"rotation:z",1.98,.46).finished
	await transfer(rim,hopper.global_position,true)
	await create_tween().tween_property(measure,"rotation:z",0.,.4).finished
	await service.move(measure,pivot+Vector3.BACK*.35)
	await create_tween().tween_property(lid,"rotation:x",0.,.4).finished
	GameAudio.effect("click")
	var home: Vector3 = service.work[0]+Vector3(0,0,.42)
	await service.carry(measure,home+Vector3.UP*.13,.09,Vector3(.2,.3,.49),1.)
	await service.move(measure,home)

func brew(entry: Dictionary, group: int) -> void:
	var cup: Node3D = entry.glass
	var milk: bool = entry.id == "cappuccino"
	var suffix := str(group)
	var seat := machine.find_child("CupSeat"+suffix,true,false) as Node3D
	var button := machine.find_child(("CappuccinoButton" if milk else "CoffeeButton")+suffix,true,false) as Node3D
	var outlet := machine.find_child("CoffeeOutlet"+suffix,true,false) as Node3D
	var home := cup.global_transform
	var approach := seat.global_position+Vector3.BACK*.24
	service.remember(button)
	service.shot(home.origin,Vector3(.1,.34,.53))
	await service.move(cup,home.origin+Vector3.UP*.17)
	var turn := create_tween()
	turn.tween_property(cup,"global_rotation:y",0.,.54)
	await service.carry(cup,approach,.09,Vector3(.12,.29,.49),.69)
	service.shot(seat.global_position+Vector3.UP*.12,Vector3(-.09,.135,.48))
	await service.move(cup,seat.global_position)
	GameAudio.effect("place")
	var rest := button.global_position
	await service.move(button,rest+Vector3.FORWARD*.009,.13)
	GameAudio.effect("click")
	await service.move(button,rest,.13)
	GameAudio.effect("grinder")
	var amount := hopper.multimesh.visible_instance_count
	await create_tween().tween_property(hopper.multimesh,"visible_instance_count",amount-PER_CUP,1.22).finished
	service.shot(seat.global_position+Vector3.UP*.075,Vector3(.058,.109,.285))
	var drink := cylinder(.031 if milk else .021,Color("#4c1c09"))
	drink.reparent(cup,false)
	service.temporary.append(drink)
	GameAudio.effect("espresso")
	await pour(cup,drink,outlet.global_position,.012,.033 if milk else .05,1.65,Color("#652509"),Color("#bd7136"))
	if milk:
		var dial := machine.find_child("SteamDial",true,false) as Node3D
		var nozzle := machine.find_child("MilkOutlet"+suffix,true,false) as Node3D
		service.remember(dial)
		await create_tween().tween_property(dial,"rotation:z",.9,.18).finished
		GameAudio.effect("froth")
		await pour(cup,drink,nozzle.global_position,.033,.074,1.35,Color("#fff6da"),Color("#f8e3bb"))
		await create_tween().tween_property(dial,"rotation:z",0.,.18).finished
		add_rosette(drink)
	await get_tree().create_timer(.34).timeout
	await service.move(cup,approach)
	turn = create_tween()
	turn.tween_property(cup,"global_basis",home.basis,.54)
	await service.carry(cup,home.origin+Vector3.UP*.15,.1,Vector3(.1,.31,.48),.7)
	await service.move(cup,home.origin)
	GameAudio.effect("place")

func cylinder(radius: float, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = .001
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = .4
	mesh.material = mat
	node.mesh = mesh
	add_child(node)
	return node

func pour(cup: Node3D, drink: MeshInstance3D, mouth: Vector3, low: float, high: float, seconds: float, color: Color, finish: Color) -> void:
	var stream := cylinder(.003,color)
	var flow := create_tween().set_parallel()
	flow.tween_method(func(level: float):
		# Follow the taper of the porcelain interior from the well to the rim.
		drink.mesh.top_radius = drink.mesh.bottom_radius+(level-.012)*.17
		drink.mesh.height = maxf(.001,level-.012)
		drink.position.y = (level+.012)*.5
		stream.mesh.height = mouth.y-cup.global_position.y-level
		stream.global_position = mouth-Vector3.UP*stream.mesh.height*.5
	,low,high,seconds)
	flow.tween_property(drink.mesh.material,"albedo_color",finish,seconds)
	await flow.finished
	stream.queue_free()

func add_rosette(drink: MeshInstance3D) -> void:
	for i in 5:
		for side in [-1,1]:
			var petal := cylinder(.008,Color("#b77941"))
			petal.reparent(drink,false)
			petal.scale.x = 1.28-i*.15
			petal.scale.z = .27
			petal.rotation.y = side*.37
			petal.position = Vector3(side*(.009-i*.001),.0315,.013-i*.006)
