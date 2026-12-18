extends Node3D

const COLORS := {
	"vanilla":"fff1c8", "chocolate":"83432e", "traditional_saffron":"ffc340",
	"pistachio":"afce74", "strawberry":"ff92a7", "mango":"ffaf24", "coffee":"ae7856",
	"raspberry":"db3768", "peach":"ffa680", "saffron":"ffcc47", "blueberry":"8577d4",
	"mint":"84e6bb", "caramel":"dc9241", "melon":"c5ec8e", "rose":"ffb3cf"
}
var freezer: Node3D
var lid: Node3D
const CANDY := ["ff3658","39bfea","79cf44","ffcc23","9a52d3"]
const STEEL := "cedeeb"
var flow: Node3D
var jar: Node3D
var cabinet: Node3D
var materials := {}
const BOTTLE_HALF := .08375
var bottles := {}
var creams: Array = []
var large_bowls: Array = []
var noodles_orders: Array = []

func prepare(service: Node3D) -> void:
	flow = service
	var orders: Array = flow.seats.filter(func(s): return s.kind in ["icecream","falooda","bowl","shake","juice","nut_milk","vitamin"])
	if orders.is_empty(): return
	cabinet = flow.room.food_storage.pastry2
	var shelf: Node3D = cabinet.find_child("BasecabinetShelfSocket1",true,false)
	var pack := group(shelf,Vector3(-.14,.012,.08))
	flow.temporary.append(pack)
	for i in orders.size():
		var seat: Dictionary = orders[i]
		var item := group(pack,Vector3((i%8-3.5)*.037,0,(i/8)*.207))
		seat.utensil = item
		if seat.kind in ["shake","juice","nut_milk","vitamin"]:
			item.name = "Straw"+str(i)
			rod(item,Vector3.DOWN*.101,Vector3.UP*.101,.0038,"cd3932")
			for j in 11:
				cone(item,.095-j*.019,.0039,.0039,.006,"fff8e4")
			item.rotation.x = PI*.5
		else:
			if seat.kind == "falooda": noodles_orders.append(seat)
			elif seat.kind == "bowl": large_bowls.append(seat)
			else: creams.append(seat)
			item.name = "DessertSpoon"+str(i)
			rod(item,Vector3(0,0,-.062),Vector3(0,0,.03),.003,STEEL)
			ball(item,Vector3(0,0,-.047),.006,STEEL).scale = Vector3(1,.55,3)
			ball(item,Vector3(0,0,.045),.014,STEEL).scale = Vector3(1,.28,1.5)
	var desk: Vector3 = flow.work[0]+Vector3(0,0,.79)
	var bowls := large_bowls+creams+noodles_orders
	if bowls:
		stock_bowls(bowls)
		flow.task("برداشتن %s کاسه از کابینت و چیدن روی سینی‌ها" % flow.DIGITS[bowls.size()],"collect_bowls",flow.gather.bind("bowls"),true)
	var has_straw := orders.size() > creams.size()+noodles_orders.size()+large_bowls.size()
	flow.task("برداشتن نی و قاشق" if has_straw and (creams or noodles_orders or large_bowls) else ("برداشتن نی" if has_straw else "برداشتن قاشق دسر"),"utensils",fetch.bind(pack,desk+Vector3(-.46,.008,0),false),true)
	var needs_sweets := not creams.is_empty() or orders.any(func(s): return s.kind in ["vitamin","bowl"])
	if not needs_sweets and not noodles_orders: return
	if needs_sweets:
		stock()
		flow.task("گذاشتن اسمارتیز روی میز کار","candy_table",fetch.bind(jar,desk+Vector3(.28,0,0),false),true)
	var fridge: Node3D = flow.room.get_node("PastryIngredientFridge")
	var rack := group(fridge.find_child("FridgeShelf_2_R",true,false),Vector3(0,.006,.12))
	flow.temporary.append(rack)
	var colors := ["592512","fff6de","cf174e","e3eb59"]
	for k in 4:
		if (k < 2 and not needs_sweets) or (k >= 2 and not noodles_orders): continue
		var bottle := group(rack,Vector3((k-1.5)*.1,BOTTLE_HALF,0))
		bottles[k] = bottle
		bottle.rotation.z = PI
		var body := group(bottle,Vector3.DOWN*BOTTLE_HALF)
		cone(body,.021,.002,.013,.042,"f35b46" if k%2 == 0 else "40bfa7")
		cone(body,.051,.014,.032,.02,colors[k])
		cone(body,.114,.032,.031,.107,colors[k])
		cone(body,.112,.0325,.0325,.042,"fff0c8")
		cone(body,.112,.033,.033,.024,colors[k])
	flow.task("برداشتن "+("شکلات و خامه" if needs_sweets else "")+(" و " if needs_sweets and noodles_orders else "")+("شربت و آبلیمو" if noodles_orders else ""),"cold_toppings",fetch.bind(rack,desk,true),true)

func fetch(item: Node3D, target: Vector3, cold: bool) -> void:
	var unit: Node3D = flow.room.get_node("PastryIngredientFridge") if cold else cabinet
	var left := unit.find_child("FridgeDoorLeft" if cold else "BasecabinetLeftHinge",true,false) as Node3D
	var right := unit.find_child("FridgeDoorRight" if cold else "BasecabinetRightHinge",true,false) as Node3D
	flow.shot(item.global_position,Vector3(0,.23,2.1 if cold else 1.48))
	await flow.doors(left,right,true)
	item.reparent(self)
	await flow.move(item,item.global_position+Vector3(0,.04,1.52 if cold else .89),.68)
	await flow.doors(left,right,false)
	await flow.carry(item,target+Vector3.UP*.23,.49,Vector3(.11,.45,.82),1.25)
	await flow.move(item,target)


func plan(service: Node3D) -> void:
	flow = service
	for i in flow.trays.size():
		var orders: Array = flow.seats.filter(func(s): return s.tray == i and s.kind in ["icecream","falooda"])
		if orders.is_empty(): continue
		var title: String = "سینی "+flow.DIGITS[i+1]+" • "
		flow.task(title+"باز کردن یخچال بستنی","gelato_open",open_case.bind(i,orders))
		for seat in orders:
			if seat.kind == "falooda":
				flow.task(seat.name+" • چنگال فالوده","dessert_fork",portion.bind(seat,-1))
				if seat.id != "mix": continue
			if seat.id != "scooped": seat.flavors = ["traditional_saffron"]
			for j in seat.flavors.size():
				var flavor: String = CafeContent.flavors.NAMES.get(seat.flavors[j],"زعفرانی")
				flow.task(seat.name+" • اسکوپ "+flow.DIGITS[j+1]+" • "+flavor,"scoop_traditional_saffron" if seat.flavors[j] == "saffron" else "scoop_"+seat.flavors[j],portion.bind(seat,j))
		flow.task(title+"بستن یخچال و بازگشت","gelato_return",close_case.bind(i))
	if creams:
		flow.task("شکلات روی همهٔ بستنی‌ها","choc_all",decorate.bind(0))
		flow.task("خامه روی همهٔ بستنی‌ها","cream_all",decorate.bind(1))
		flow.task("اسمارتیز روی همهٔ بستنی‌ها","candy_all",sprinkle_all)
	if noodles_orders:
		flow.task("شربت و آبلیمو روی فالوده‌ها","syrup_all",syrup)

func setup_lid() -> void:
	if not lid:
		freezer = flow.room.get_node("GelatoCase")
		lid = group(freezer,Vector3(0,.444,-.235))
		flow.temporary.append(lid)
		for part in ["Viewing_glass","Glass_frame"]:
			var panel := freezer.find_child(part,true,false) as Node3D
			flow.remember(panel)
			panel.reparent(lid)

func open_case(i: int, orders: Array) -> void:
	setup_lid()
	var tray: Node3D = flow.trays[i]
	flow.shot(tray.global_position,Vector3(0,.7,-.85))
	for seat in orders:
		var spoon: Node3D = seat.utensil
		spoon.reparent(seat.glass)
		await flow.carry(spoon,seat.glass.to_global(Vector3(-signf(seat.offset.x)*.098,.005,0)),.18,Vector3(.05,.4,-.54),.58)
	await flow.move(tray,tray.global_position+Vector3.UP*.28)
	await flow.carry(tray,freezer.to_global(Vector3(0,.45,.46)),.23,Vector3(0,.66,-.95),1.75)
	await swing(-1.48)

func swing(angle: float) -> void:
	flow.shot(freezer.to_global(Vector3(0,.43,.08)),Vector3(.32,1.24,-1.62))
	await flow.tween().tween_property(lid,"rotation:x",angle,.86).finished

func close_case(i: int) -> void:
	await swing(0.)
	var tray: Node3D = flow.trays[i]
	await flow.carry(tray,flow.work[i]+Vector3.UP*.28,.23,Vector3(0,.66,-.95),1.75)
	await flow.move(tray,flow.work[i])

func group(parent: Node3D, at: Vector3) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	root.position = at
	return root

func piece(parent: Node3D, mesh: PrimitiveMesh, at: Vector3, color: String) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	if not materials.has(color):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(color)
		mat.roughness = .29 if color == STEEL else .52
		if color == STEEL: mat.metallic = .65
		if color.length() == 8: mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		materials[color] = mat
	mesh.material = materials[color]
	part.mesh = mesh
	parent.add_child(part)
	part.position = at
	return part

func cone(parent: Node3D, y: float, base: float, top: float, h: float, color: String) -> Node3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = base
	mesh.height = h
	mesh.radial_segments = 32
	return piece(parent,mesh,Vector3.UP*y,color)

func ball(parent: Node3D, at: Vector3, r: float, color: String) -> Node3D:
	var mesh := SphereMesh.new()
	mesh.radius = r
	mesh.height = 2*r
	mesh.radial_segments = 16
	mesh.rings = 9
	return piece(parent,mesh,at,color)

func rod(parent: Node3D, a: Vector3, b: Vector3, r: float, color: String) -> Node3D:
	var part := cone(parent,0,r,r,a.distance_to(b),color)
	part.position = (a+b)*.5
	part.quaternion = Quaternion(Vector3.UP,a.direction_to(b))
	return part

# Trace the vessel cross section from the outside wall over the lip and back inside.
func ring(parent: Node3D, profile: Array, color: String) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 64:
		var a := Vector3.RIGHT.rotated(Vector3.UP,TAU*i/64.)
		var b := Vector3.RIGHT.rotated(Vector3.UP,TAU*(i+1)/64.)
		for j in range(1,profile.size()):
			var p: Vector2 = profile[j-1]
			var q: Vector2 = profile[j]
			var v := a*p.x+Vector3.UP*p.y
			var w := b*p.x+Vector3.UP*p.y
			var x := a*q.x+Vector3.UP*q.y
			var y := b*q.x+Vector3.UP*q.y
			for point in [v,x,w,x,y,w]: surface.add_vertex(point)
	surface.index()
	surface.generate_normals()
	var shell := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color)
	mat.roughness = .38
	shell.material_override = mat
	shell.mesh = surface.commit()
	parent.add_child(shell)

func open_bowl(dish: Node3D, foot: float, rim: float, h: float, outside: String, edge: String, inside: String, floor_y := .005) -> void:
	cone(dish,floor_y*.5,foot,foot,floor_y,inside)
	ring(dish,[Vector2(foot,0),Vector2(rim,h)],outside)
	ring(dish,[Vector2(rim,h),Vector2(rim+.001,h+.002),Vector2(rim-.003,h+.003),Vector2(rim-.005,h)],edge)
	ring(dish,[Vector2(rim-.005,h),Vector2(foot-.004,floor_y)],inside)

func stock_bowls(bowls: Array) -> void:
	var shelf: Node3D = flow.room.food_storage.pastry0.find_child("BasecabinetShelfSocket1",true,false)
	var stack := 0
	var first := 0
	while first < bowls.size():
		var count := 1
		while count < 3 and first+count < bowls.size() and bowls[first+count].kind == bowls[first].kind:
			count += 1
		var base := Vector3((stack%4-1.5)*.216,.003,.11-(stack/4)*.20)
		var step := .032 if bowls[first].kind == "bowl" else .023
		for i in count:
			var seat: Dictionary = bowls[first+i]
			var dish := group(shelf,base+Vector3.UP*(count-1-i)*step)
			dish.set_meta("batch_offset",base+Vector3.UP*i*step)
			seat.bowl_slot = stack
			bowl(seat,dish)
		first += count
		stack += 1

func bowl(seat: Dictionary, dish: Node3D) -> void:
	flow.temporary.append(dish)
	seat.glass = dish
	seat.tops = []
	if seat.kind == "bowl":
		var shell := group(dish,Vector3.ZERO)
		shell.scale.x = 1.33
		open_bowl(shell,.055,.077,.078,"137578","f7bd61","95dad0",.014)
		return
	var waffle: bool = seat.kind == "icecream"
	open_bowl(dish,.043,.071,.046,"d58a3d" if waffle else "25b5bb","ffcf79" if waffle else "a4fff2","bb6b30" if waffle else "ddffff")
	for i in 32:
		var axis := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/32)
		if waffle:
			for side in [-1,1]:
				rod(dish,axis*.045+Vector3.UP*.002,axis.rotated(Vector3.UP,side*.32)*.073+Vector3.UP*.045,.0014,"ffc575")
		else:
			ball(dish,axis*.059+Vector3.UP*.025,.004,"fff4d5")
			rod(dish,axis*.044,axis*.071+Vector3.UP*.042,.0015,"72ede2")

func utensil(fork: bool) -> Node3D:
	var tool := group(self,Vector3.ZERO)
	var axis := Vector3(.84,.5,-.22).normalized()
	rod(tool,Vector3.ZERO,axis*.115,.006,STEEL)
	rod(tool,axis*.095,axis*.21,.013,"165c65")
	rod(tool,axis*.19,axis*.196,.014,"fbb64c")
	if fork:
		rod(tool,Vector3(0,0,-.041),Vector3(0,0,.041),.004,STEEL)
		for j in 7:
			var a := Vector3(0,0,(j-3)*.013)
			var b := a+Vector3(-.065,-.015,0)
			rod(tool,a,b,.002,STEEL)
			rod(tool,b,b+Vector3(-.012,.013,0),.0019,STEEL)
	else:
		var head := SphereMesh.new()
		head.is_hemisphere = true
		head.radius = .036
		head.height = .036
		piece(tool,head,Vector3.ZERO,STEEL).rotation.z = PI
		rod(tool,axis*.06,axis*.17+Vector3.DOWN*.028,.005,STEEL)
	return tool

func noodles(parent: Node3D) -> void:
	# A single mesh of fine, wavy strands layered in different directions.
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 156:
		var angle := i*2.4
		# Narrow the bottom layers to follow the bowl, allowing for waves and strand thickness.
		var layer := i/155.
		var radius := lerpf(.033,.051,layer)
		var across := sin(i*1.17)*.86
		var z := across*radius
		var half := sqrt(radius*radius-z*z)
		var y := -.013+.029*layer+.009*(1.-absf(across))
		var start := i*25*5
		for j in 25:
			var x := half*(j/12.-1.)
			var center := Vector3(x,y+.002*sin(j*.8+i),z+.0035*cos(j*.6+i))
			for k in 5:
				var normal := Vector3.UP.rotated(Vector3.RIGHT,k*TAU/5.)
				mesh.set_normal(normal.rotated(Vector3.UP,angle))
				mesh.add_vertex((center+normal*.00135).rotated(Vector3.UP,angle))
				if j == 0: continue
				var a := start+j*5+k
				var b := start+j*5+(k+1)%5
				for n in [a-5,a,b,b,b-5,a-5]: mesh.add_index(n)
	var strands := MeshInstance3D.new()
	strands.mesh = mesh.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("fffdf4")
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	strands.material_override = mat
	parent.add_child(strands)

func portion(seat: Dictionary, index: int) -> void:
	var dish: Node3D = seat.glass
	var fork := index < 0
	var key: String = "faloodeh_shirazi" if fork else seat.flavors[index]
	var tub := freezer.find_child("Tub_"+key,true,false) as MeshInstance3D
	var origin := tub.to_global(tub.get_aabb().get_center()+Vector3.UP*.082)
	var tool := utensil(fork)
	tool.global_position = origin+Vector3.UP*.62
	flow.shot(origin,Vector3(.08,.91,-.28))
	await flow.move(tool,origin,.76)
	var food := group(tool,Vector3(-.036,.01,0) if fork else Vector3.ZERO)
	var target := Vector3.UP*(.023 if fork else .037)
	if fork:
		noodles(food)
	else:
		var color: String = COLORS[key]
		ball(food,Vector3.ZERO,.032,color)
		for j in 12:
			ball(food,Vector3.RIGHT.rotated(Vector3.UP,j*TAU/12)*.024+Vector3.DOWN*.012,.009,color)
		if seat.id == "mix": target.y = .073
		elif seat.flavors.size() == 4:
			# Three scoops against the sloping wall and one centered above them.
			if index == 3:
				target = Vector3.UP*.103
			else:
				target = Vector3.UP*.051+Vector3.BACK.rotated(Vector3.UP,index*TAU/3.)*.025
		elif seat.flavors.size() > 1:
			target = Vector3([-.024,.024,0.][index],.050,0)
			if index == 2: target.y += .052
		seat.tops.append(target+Vector3.UP*.032)
	var end := dish.to_global(target)-food.position
	await flow.move(tool,origin+Vector3.UP*.62,.58)
	await flow.carry(tool,end+Vector3.UP*.2,.12,Vector3(.09,.47,-.44),1.1)
	flow.shot(end,Vector3(.08,.33,-.36))
	await flow.move(tool,end,.45)
	food.reparent(dish)
	await flow.move(tool,end+Vector3(.14,.11,0))
	tool.queue_free()

func syrup() -> void:
	await decorate(2)
	await decorate(3)

func decorate(k: int, selected: Array = []) -> void:
	var bottle: Node3D = bottles[k]
	var home := bottle.global_position
	var ice := k < 2
	var color: String = ["592512","fff6de","cf174e","e3eb59"][k]
	for seat in (selected if selected else (creams if ice else noodles_orders)):
		var dish: Node3D = seat.glass
		await flow.carry(bottle,dish.global_position+Vector3(.09,.26,0),.18,Vector3(.09,.26,.45),.65)
		flow.shot(dish.global_position+Vector3.UP*.09,Vector3(.06,.32,.38))
		if absf(bottle.rotation.z) > 2.: await flow.tween().tween_property(bottle,"rotation:z",TAU-.55 if bottle.rotation.z > 0 else -.55,.42).finished
		bottle.rotation.z = -.55
		var points: Array = seat.tops if ice else [Vector3(0,.055,.035)]
		for top: Vector3 in points:
			var last := top
			for i in 33:
				var x := (i-16)*.00145
				var z := sin(i*.62)*.012+(k%2-.5)*.012
				var y := sqrt(.032*.032-x*x-z*z)-.031 if ice else -.014
				var p := top+Vector3(x,y,z)
				var tip := dish.to_global(p)+Vector3.UP*.072+bottle.global_basis.y*BOTTLE_HALF
				if i == 0: await flow.move(bottle,tip,.28)
				else:
					bottle.global_position = tip
					var stream := rod(dish,p,p+Vector3.UP*.072,.0035,color)
					if ice: rod(dish,last,p,.005 if k else .004,color)
					if not flow.replaying: await get_tree().create_timer(.023).timeout
					stream.queue_free()
				last = p
		if not ice:
			if k == 2:
				seat.syrup = cone(dish,.029,.052,.052,.003,"cd2654")
				await flow.tween().tween_property(seat.syrup,"position:y",.031,.42).finished
			else:
				var mat: StandardMaterial3D = seat.syrup.mesh.material.duplicate()
				seat.syrup.mesh.material = mat
				var mix: Tween = flow.tween().set_parallel()
				mix.tween_property(mat,"albedo_color",Color("ee7960"),.55)
				mix.tween_property(seat.syrup,"position:y",.037,.55)
				await mix.finished
		await flow.move(bottle,bottle.global_position+Vector3.UP*.22)
	await flow.tween().tween_property(bottle,"rotation:z",-PI,.42).finished
	await flow.carry(bottle,home,.18,Vector3(0,.41,.62),.65)

func candy(parent: Node3D, at: Vector3, i: int) -> Node3D:
	var sweet := ball(parent,at,.0038,CANDY[i%CANDY.size()])
	sweet.scale.y = .55
	return sweet

func drop_candy(parent: Node3D, end: Vector3, i: int) -> Node3D:
	var offset := Vector3.RIGHT.rotated(Vector3.UP,i*2.4)*.009
	var sweet := candy(parent,parent.to_local(jar.to_global(offset+Vector3.UP*.066)),i)
	var exit := parent.to_local(jar.to_global(offset+Vector3.UP*.103))
	if flow.replaying:
		sweet.position = end
	else:
		var fall := create_tween()
		fall.tween_property(sweet,"position",exit,.085)
		fall.tween_property(sweet,"position",end,.19).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	return sweet

func stock() -> void:
	cabinet = flow.room.food_storage.pastry2
	var shelf: Node3D = cabinet.find_child("BasecabinetShelfSocket1",true,false)
	jar = group(shelf,Vector3(.18,.005,.12))
	flow.temporary.append(jar)
	var glass := cone(jar,.046,.038,.038,.092,"a6ecff50") as MeshInstance3D
	glass.mesh.cap_top = false
	ring(jar,[Vector2(.04,.089),Vector2(.04,.095),Vector2(.019,.095),Vector2(.019,.089),Vector2(.04,.089)],"ffb43d")
	for i in 140:
		var p := Vector3.RIGHT.rotated(Vector3.UP,2.4*i)*(.033*sqrt((i%28)/28.))
		candy(jar,p+Vector3.UP*(.009+.016*(i/28)),i).scale *= 1.55

func sprinkle_all() -> void:
	var home := jar.global_position
	for seat in creams: await sprinkle(seat)
	await flow.carry(jar,home,.24,Vector3(0,.28,.8),.9)

func sprinkle(seat: Dictionary) -> void:
	var dish: Node3D = seat.glass
	await flow.carry(jar,dish.global_position+Vector3(.065,.265,0),.24,Vector3(.07,.18,.45),.95)
	flow.shot(dish.global_position+Vector3.UP*.13,Vector3(.05,.21,.38))
	await flow.tween().tween_property(jar,"rotation:z",2.5,.4).finished
	for top: Vector3 in seat.tops:
		for i in 14:
			var r := .023*sqrt(i/14.)
			var end := top+Vector3.RIGHT.rotated(Vector3.UP,i*2.4)*r+Vector3.UP*(sqrt(.032*.032-r*r)-.028)
			drop_candy(dish,end,i)
			if not flow.replaying: await get_tree().create_timer(.045).timeout
	if not flow.replaying: await get_tree().create_timer(.25).timeout
	await flow.tween().tween_property(jar,"rotation:z",0.,.4).finished

# Follow the same spiral for the piping nozzle, chocolate and candy.
func swirl(t: float, size: float) -> Vector3:
	var radius := .024*pow(1.-t,.82)
	var angle := t*TAU*3.35
	return Vector3(radius*cos(angle),.007+.052*t,-radius*sin(angle))*size

func crown(seat: Dictionary) -> Vector3:
	var dish: Node3D = seat.glass
	var large: bool = seat.kind == "bowl"
	var size := 1.27 if large else .89
	var icing := group(self,Vector3.ZERO)
	icing.global_position = dish.global_position+Vector3.UP*(.098 if large else .13)
	icing.reparent(dish)
	flow.temporary.append(icing)
	var center := icing.global_position
	for k in [1,0]:
		var bottle: Node3D = bottles[k]
		var home := bottle.global_position
		await flow.carry(bottle,center+Vector3(.1,.22,0),.21,Vector3(.06,.27,.39),.72)
		flow.shot(center+Vector3.UP*.034,Vector3(.06,.18,.27))
		await flow.tween().tween_property(bottle,"rotation:z",-.45,.33).finished
		var previous := Vector3.ZERO
		for i in 95:
			var t := i/94.
			var p := swirl(t,size)
			var radius := .0125*size*(1.-.94*pow(t,7.))
			if k == 0:
				p += Vector3(cos(t*TAU*3.35),.78,-sin(t*TAU*3.35)).normalized()*radius
			var tip := p+Vector3.UP*(radius+.004 if k else .042)
			bottle.global_position = center+tip+bottle.global_basis.y*BOTTLE_HALF
			var stream := rod(icing,p,tip,.005 if k else .002,"fff6de" if k else "562611")
			if k:
				ball(icing,p,radius,"fff6de")
			elif i:
				rod(icing,previous,p,.0023,"562611")
			previous = p
			if not flow.replaying: await get_tree().process_frame
			stream.queue_free()
		await flow.move(bottle,bottle.global_position+Vector3.UP*.14)
		await flow.tween().tween_property(bottle,"rotation:z",-PI,.31).finished
		await flow.carry(bottle,home,.19,Vector3(.08,.33,.52),.55)
	var rest := jar.global_position
	await flow.carry(jar,center+Vector3(.064,.186,0),.24,Vector3(.08,.22,.35),.72)
	flow.shot(center+Vector3.UP*.038,Vector3(.05,.18,.26))
	await flow.tween().tween_property(jar,"rotation:z",2.5,.4).finished
	for i in 16:
		var t := .05+i*.055
		var p := swirl(t,size)
		var outward := Vector3(p.x,0,p.z).normalized()
		var end := p+outward*(.0135*size*(1.-.75*pow(t,7.)))+Vector3.UP*.005
		var sweet := drop_candy(icing,end,i)
		sweet.rotation = Vector3(.43,i*1.7,.32)
		if not flow.replaying: await get_tree().create_timer(.046).timeout
	if not flow.replaying: await get_tree().create_timer(.25).timeout
	await flow.tween().tween_property(jar,"rotation:z",0.,.37).finished
	await flow.carry(jar,rest,.23,Vector3(.08,.34,.55),.64)
	flow.shot(center,Vector3(.05,.19,.28))
	# Support the tilted ring just below the tip of the cream spiral.
	return icing.to_global(swirl(1.,size)+Vector3.UP*.003)

func sugar_dish(shelf: Node3D) -> Node3D:
	var dish := group(shelf,Vector3(0,.003,-.085))
	dish.name = "SugarBowl"
	open_bowl(dish,.032,.046,.042,"206368","e7b961","fff2d6")
	for layer in 3:
		for i in 9:
			if layer == 2 and i%2 == 0: continue
			var cube := BoxMesh.new()
			cube.size = Vector3.ONE*.015
			var pos := Vector3((i%3-1)*.017,.013+layer*.015,(i/3-1)*.017)
			var lump := piece(dish,cube,pos,"fffdf6" if i%2 else "f5f2eb")
			lump.rotation = Vector3(.08*layer,.15*sin(i+layer),.1*cos(i))
	return dish
