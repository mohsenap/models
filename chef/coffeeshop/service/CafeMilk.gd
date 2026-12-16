extends Node3D

const BlendSurface = preload("BlendSurface.gd")
const MILK := Color("#fff3d4")
const SHAKE := Color("#ffe39c")
var flow: Node3D
var kitchen: Node3D
var mixer: Node3D
var pitcher: Node3D
var lid: Node3D
var bottle: Node3D
var fruit: Array[Node3D] = []
var mixture: MeshInstance3D
var remaining := 0
var drawer: Node3D
var knife: Node3D
var knife_rest: Vector3
var pieces: Array[Node3D] = []
var peeled: Node3D
var lid_rest: Vector3

func set_level(height: float) -> void:
	# Follow the taper of the pitcher, with clearance for its glass wall.
	mixture.mesh.height = height
	mixture.mesh.top_radius = .052 + height*.12
	mixture.position = Vector3(0,-.1025+height*.5,0)

func turn_dial(on: bool) -> void:
	var dial := mixer.find_child("Body_fff3da",true,false) as MeshInstance3D
	var pivot := mixer.find_child("PowerDial",true,false) as Node3D
	if not pivot:
		pivot = Node3D.new()
		pivot.name = "PowerDial"
		var body := dial.get_parent()
		body.add_child(pivot)
		pivot.position = dial.get_aabb().get_center()
		flow.remember(dial)
		dial.reparent(pivot)
		flow.temporary.append(pivot)
		var pointer := cylinder(.0022,.014,Color("#153939"))
		pointer.reparent(pivot,false)
		pointer.position = Vector3(0,.006,.004)
	flow.shot(pivot.global_position,Vector3(.04,.04,.26))
	await create_tween().tween_property(pivot,"rotation:z",-PI*.5 if on else 0.,.42).finished
	GameAudio.effect("click")

func setup(service: Node3D, room: Node3D, count: int, needs_knife := false) -> void:
	flow = service
	kitchen = room
	remaining = count
	mixer = room.get_node("blender")
	pitcher = mixer.find_child("Pitcher",true,false)
	lid = mixer.find_child("Lid",true,false)
	bottle = room.cafe_stock.bottle
	for i in count: fruit.append(room.cafe_stock.bananas[i])
	if not count and not needs_knife: return
	drawer = room.food_storage.cafe_tools.find_child("Drawer 3",true,false)
	knife = Node3D.new()
	drawer.find_child("DrawerContents*",true,false).add_child(knife)
	preload("res://Scripts/KitchenProps.gd").knife(knife,1)
	# Lay the utensil across the drawer, close to the front.
	knife.rotation.y = PI*.5
	knife.position.z = .135
	flow.temporary.append(knife)
	knife_rest = mixer.to_global(Vector3(.41,.002,0))

func take_knife() -> void:
	flow.remember(drawer)
	var home := drawer.global_position
	# PrepareKitchen widens this countertop to accommodate the appliances.
	var counter := kitchen.food_storage.cafe_tools.find_child("Drawer countertop",true,false) as MeshInstance3D
	var edge := (counter.global_transform*counter.get_aabb()).end.z
	var travel := maxf(.51,edge+.095-knife.global_position.z)
	var opened := home+Vector3.BACK*travel
	var pickup := knife.global_position+Vector3.BACK*travel
	flow.shot(pickup,Vector3(.09,.62,.75))
	GameAudio.effect("open")
	await flow.move(drawer,opened,.72)
	flow.shot(pickup,Vector3(.07,.54,.32))
	knife.reparent(self)
	var above := Vector3(pickup.x,maxf(knife_rest.y+.18,pickup.y+.35),pickup.z)
	await flow.move(knife,above,.52)
	await flow.move(knife,above+Vector3.BACK*.16,.28)
	await flow.move(drawer,home,.46)
	await flow.tween().tween_property(knife,"rotation:y",0.,.31).finished
	await flow.carry(knife,knife_rest+Vector3.UP*.15,.22,Vector3(.04,.43,.48),1.1)
	await flow.move(knife,knife_rest)

func cylinder(radius: float, height: float, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var shape := CylinderMesh.new()
	shape.top_radius = radius
	shape.bottom_radius = radius
	shape.height = height
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = .33
	shape.material = mat
	node.mesh = shape
	add_child(node)
	return node

func collect() -> void:
	var fridge: Node3D = kitchen.get_node("PastryIngredientFridge")
	var left := fridge.find_child("FridgeDoorLeft",true,false) as Node3D
	var right := fridge.find_child("FridgeDoorRight",true,false) as Node3D
	var bundle := Node3D.new()
	add_child(bundle)
	bundle.global_position = fridge.to_global(Vector3(-.44,1.,1.64))
	flow.shot(fridge.global_position+Vector3.UP*1.04,Vector3(0,.35,2.54))
	await flow.doors(left,right,true)
	flow.shot(bottle.global_position+Vector3(.22,.06,0),Vector3(.1,.24,1.14))
	var ingredients: Array[Node3D] = [bottle]
	ingredients.append_array(fruit)
	for i in ingredients.size():
		var item := ingredients[i]
		flow.remember(item)
		item.reparent(bundle)
		await flow.move(item,item.global_position+Vector3.UP*.07,.18)
		var offset := Vector3(-.28,0,0) if i==0 else Vector3(-.06+(i-1)%2*.23,0,(i-1)/2*.095)
		await flow.move(item,bundle.to_global(offset),.46)
	await flow.doors(left,right,false)
	var at: Vector3 = flow.work.back()+Vector3(.62,0,.33)
	await flow.carry(bundle,at+Vector3.UP*.13,.34,Vector3(.16,.47,.86),1.35)
	await flow.move(bundle,at)

# Six adjoining sections share the same curved centre line and tapered ends.
func banana_axis(u: float) -> Vector3:
	return Vector3((u-.5)*.168,.034*pow(2.*u-1.,2),0)

func banana_point(u: float, angle: float, skin: bool) -> Vector3:
	var radius := .016*sqrt(maxf(.02,1.-pow(absf(2.*u-1.),3.8)))
	if skin: radius += .002
	return banana_axis(u)+Vector3(0,cos(angle),sin(angle))*radius

func banana_mesh(section: int, skin: bool) -> MeshInstance3D:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 36 if skin else 6
	var sides := 10 if skin else 30
	var center := Vector3.ZERO if skin else banana_axis((section+.5)/6.)
	for j in steps+1:
		var u := float(j)/steps if skin else (section+j/6.)/6.
		for k in sides+1:
			var angle := (section*10+k if skin else k)*TAU/30.
			var tangent := banana_point(minf(1.,u+.001),angle,skin)-banana_point(maxf(0.,u-.001),angle,skin)
			mesh.set_normal(Vector3(0,-sin(angle),cos(angle)).cross(tangent).normalized())
			mesh.add_vertex(banana_point(u,angle,skin)-center)
			if not j or not k: continue
			var n := j*(sides+1)+k
			for i in [n-sides-2,n-1,n,n,n-sides-1,n-sides-2]: mesh.add_index(i)
	if not skin:
		for end in 2:
			var start := end*steps*(sides+1)
			for k in range(1,sides):
				for i in ([0,k,k+1] if end else [0,k+1,k]): mesh.add_index(start+i)
	var node := MeshInstance3D.new()
	node.mesh = mesh.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#ffc622" if skin else "#fff0bc")
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	node.material_override = mat
	peeled.add_child(node)
	node.position = center
	return node

func peel(index: int) -> void:
	var banana := fruit[index]
	var at := mixer.to_global(Vector3(.244,.15,.06))
	await flow.carry(banana,at,.32,Vector3(.08,.27,.54),1.2)
	flow.shot(at+Vector3.UP*.027,Vector3(.035,.087,.33))
	peeled = Node3D.new()
	add_child(peeled)
	peeled.global_position = at+Vector3.UP*.019
	for j in 6: banana_mesh(j,false)
	banana.hide()
	var pivot := banana_axis(0.)
	var curl := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	for side in 3:
		var skin := banana_mesh(side,true)
		var outward := Vector3.UP.rotated(Vector3.RIGHT,(side+.5)*TAU/3.)
		var axis := Vector3.RIGHT.cross(outward)
		curl.tween_method(func(t: float):
			var turn := Basis(axis,t*1.82)
			skin.transform = Transform3D(turn,pivot-turn*pivot+outward*t*.012)
		,0.,1.,.75).set_delay(side*.22)
	await curl.finished
	for i in 3:
		var skin := peeled.get_child(6) as Node3D
		skin.reparent(self)
		var fall := create_tween()
		fall.tween_property(skin,"position:y",skin.position.y-.065,.21)
		fall.tween_callback(skin.queue_free)
	await flow.move(peeled,peeled.global_position+Vector3.UP*.08,.32)

func open_blender() -> void:
	var top := mixer.to_global(Vector3(0,.369,0))
	flow.remember(lid)
	flow.remember(pitcher)
	lid_rest = lid.global_position
	flow.shot(top,Vector3(.16,.29,.57))
	await flow.move(lid,lid_rest+Vector3.UP*.12)
	await flow.move(lid,mixer.to_global(Vector3(-.209,.018,0)))

func cut(index: int, garnish: Node3D = null) -> void:
	var top := mixer.to_global(Vector3(0,.369,0))
	if index == 0:
		await open_blender()
	var drop := top+Vector3.UP*.088
	await flow.move(peeled,drop+Vector3.RIGHT*.07,.55)
	await flow.move(knife,knife_rest+Vector3.UP*.36)
	knife.rotation.z = -PI*.5
	var edge: Vector3 = knife.get_meta("cutting_edge")
	var contact := drop+Vector3(.014,-.017,0)-knife.global_basis*edge
	flow.shot(top+Vector3.UP*.044,Vector3(.16,.26,.45))
	await flow.move(knife,contact+Vector3.UP*.072)
	for j in 6:
		var slice := peeled.get_child(0) as Node3D
		if j < 5:
			var edge_at := contact+Vector3.UP*banana_axis((j+1)/6.).y
			await flow.move(knife,edge_at,.16)
		slice.reparent(self)
		if garnish and j >= 4:
			slice.reparent(garnish)
			slice.rotation.z = PI*.5
			await flow.move(slice,garnish.to_global(Vector3((j-4.5)*.047,.015,0)))
			continue
		pieces.append(slice)
		var dest := mixer.to_global(Vector3(.033,.17+index*.024,0).rotated(Vector3.UP,j*TAU/6.+index))
		var fall := create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fall.tween_property(slice,"global_position",dest,.29)
		fall.tween_property(slice,"rotation:z",0.,.25)
		await flow.move(knife,contact+Vector3.UP*.072,.14)
		if j < 5: await flow.move(peeled,peeled.global_position-Vector3.RIGHT*.028,.16)
		elif fall.is_running(): await fall.finished
	peeled.queue_free()
	await flow.move(knife,knife_rest+Vector3.UP*.32)
	knife.rotation.z = 0
	await flow.move(knife,knife_rest)

func blend(color := SHAKE, large := false, flavor := "") -> void:
	var top := mixer.to_global(Vector3(0,.369,0))
	var rest := lid_rest
	var cap := bottle.find_child("Cap",true,false) as Node3D
	flow.remember(cap)
	var home := bottle.global_position
	await flow.move(cap,cap.global_position+Vector3.UP*.035,.2)
	cap.reparent(self)
	await flow.move(cap,home+Vector3(.11,.011,0))
	var mouth := top+Vector3.UP*.126
	var angle := 1.96
	var target := mouth-Basis(Vector3.BACK,angle)*Vector3.UP*.21
	await flow.carry(bottle,target,.26,Vector3(.18,.23,.54),1.05)
	flow.shot(top,Vector3(.16,.29,.76))
	await create_tween().tween_property(bottle,"rotation:z",angle,.4).finished
	mixture = cylinder(.052,.001,MILK)
	mixture.reparent(pitcher)
	flow.temporary.append(mixture)
	var base := mixer.to_global(Vector3(0,.153,0))
	await fill(mixture,base,mouth,.001,.107 if large else .044*remaining,MILK)
	await create_tween().tween_property(bottle,"rotation:z",0.,.39).finished
	await flow.move(bottle,home,.64)
	await flow.move(cap,home+Vector3.UP*.253,.25)
	await flow.move(cap,home+Vector3.UP*.217,.15)
	cap.reparent(bottle)
	await flow.move(lid,rest+Vector3.UP*.1)
	await flow.move(lid,rest)
	await turn_dial(true)
	flow.shot(mixer.global_position+Vector3.UP*.19,Vector3(.12,.17,.57))
	GameAudio.effect("blender")
	var spin := create_tween().set_parallel()
	for slice in pieces:
		spin.tween_property(slice,"scale",Vector3.ONE*.001,1.38)
	if flavor.is_empty():
		spin.tween_property(mixture.mesh.material,"albedo_color",color,1.6)
	else:
		var texture := BlendSurface.surface(flavor,color,0.)
		mixture.material_override = texture
		spin.tween_method(func(t: float): texture.set_shader_parameter("strength",t),0.,1.,1.6)
	var origin := pitcher.position
	spin.tween_method(func(t: float):
		pitcher.position = origin+Vector3.RIGHT*.002*sin(t*92.)
		for j in pieces.size():
			var p := Vector3(.033,.175+.013*(j/6)+.012*sin(t*12.+j),0)
			pieces[j].global_position = mixer.to_global(p.rotated(Vector3.UP,t*17.+j))
	,0.,2.,2.)
	await spin.finished
	pitcher.position = origin
	await turn_dial(false)
	flow.shot(top,Vector3(.18,.28,.49))
	for slice in pieces: slice.queue_free()
	pieces.clear()
	await flow.move(lid,rest+Vector3.UP*.11)
	await flow.move(lid,mixer.to_global(Vector3(-.209,.018,0)))

func serve(seat: Dictionary) -> void:
	var glass: Node3D = seat.glass
	var liquid := cylinder(.037,.001,MILK)
	flow.temporary.append(liquid)
	liquid.global_position = glass.global_position+Vector3.UP*.008
	liquid.reparent(glass)
	if seat.id == "banana":
		await pour_shake(glass,liquid,seat.utensil)
		return
	var home := glass.global_position
	flow.shot(home,Vector3(.14,.29,.44))
	await flow.move(glass,home+Vector3.UP*.19)
	var chocolate: bool = seat.id == "hot_chocolate"
	await dispense(glass,liquid,"milk_dispenser",.001,.081 if chocolate else .117,MILK)
	if chocolate:
		await dispense(glass,liquid,"chocolate_dispenser",.081,.117,Color("#502312"))
		await stir(glass,liquid)
	await flow.carry(glass,home+Vector3.UP*.18,.1,Vector3(.14,.3,.5),.65)
	await flow.move(glass,home)
	GameAudio.effect("place")

func dispense(glass: Node3D, liquid: MeshInstance3D, device: String, low: float, high: float, color: Color) -> void:
	var unit: Node3D = kitchen.get_node(device)
	var lever := unit.find_child("Tap",true,false) as Node3D
	flow.remember(lever)
	var rest := lever.transform
	var pin := Vector3(0,.209,.139)
	var turn := func(angle: float):
		lever.transform = Transform3D(Basis(Vector3.RIGHT,angle),pin)*Transform3D(Basis.IDENTITY,-pin)*rest
	var mouth := unit.to_global(Vector3(0,.182,.151))
	var at := unit.to_global(Vector3(0,.016,.18))
	await flow.carry(glass,at+Vector3.BACK*.23,.08,Vector3(.14,.23,.46),.59)
	flow.shot(at+Vector3.UP*.12,Vector3(-.16,.135,.44))
	await flow.move(glass,at)
	GameAudio.effect("click")
	await create_tween().tween_method(turn,0.,.76,.25).finished
	await fill(liquid,at+Vector3.UP*.008,mouth,low,high,color)
	await create_tween().tween_method(turn,.76,0.,.22).finished
	await flow.move(glass,at+Vector3.BACK*.22)

func fill(liquid: MeshInstance3D, base: Vector3, mouth: Vector3, low: float, high: float, color: Color) -> void:
	var stream := cylinder(.005,.01,color)
	if liquid.material_override is ShaderMaterial:
		stream.material_override = liquid.material_override
	GameAudio.effect("samovar" if color==MILK else "tea_pour")
	var pour := create_tween().set_parallel()
	pour.tween_method(func(h: float):
		if liquid == mixture: set_level(h)
		else:
			liquid.mesh.height = h
			if liquid.has_meta("bowl"):
				liquid.mesh.top_radius = .050+.34*h
			liquid.global_position = base+Vector3.UP*h*.5
		stream.mesh.height = mouth.y-base.y-h
		stream.global_position = mouth-Vector3.UP*stream.mesh.height*.5
	,low,high,.86)
	pour.tween_property(liquid.mesh.material,"albedo_color",color,.86)
	await pour.finished
	stream.queue_free()

func stir(glass: Node3D, liquid: MeshInstance3D) -> void:
	var spoon := ModelLibrary.instantiate_model("Tools/Teaspoon")
	add_child(spoon)
	var center := glass.global_position+Vector3.UP*.073
	flow.shot(center,Vector3(.1,.32,.24))
	spoon.rotation.x = PI/2
	spoon.global_position = center+Vector3.UP*.17
	await flow.move(spoon,center)
	GameAudio.effect("metal")
	var mix := create_tween().set_parallel()
	mix.tween_method(func(t: float):
		spoon.global_position = center+Vector3.RIGHT.rotated(Vector3.UP,t)*.015
	,0.,TAU*3,1.24)
	mix.tween_property(liquid.mesh.material,"albedo_color",Color("#995333"),1.24)
	await mix.finished
	await flow.move(spoon,center+Vector3.UP*.17)
	spoon.queue_free()

func pour_shake(glass: Node3D, liquid: MeshInstance3D, straw: Node3D, color := SHAKE, surface_y := .127) -> void:
	var home := pitcher.global_position
	var mouth := glass.global_position+Vector3.UP*.227
	# Tip farther as the batch empties, keeping the pitcher lip over this glass.
	var angle := 1.52-remaining*.17
	var rim := Vector3(-.084,.11,0)
	var pivot := mouth-Basis(Vector3.BACK,angle)*rim
	await flow.move(pitcher,home+Vector3.UP*.2)
	await flow.carry(pitcher,pivot,.14,Vector3(.18,.32,.64),.71)
	flow.shot(mouth,Vector3(.24,.26,.61))
	await create_tween().tween_property(pitcher,"rotation:z",angle,.43).finished
	remaining -= 1
	var drain := create_tween().set_parallel()
	drain.tween_method(func(t: float):
		pitcher.rotation.z = t
		pitcher.global_position = mouth-pitcher.global_basis*rim
	,angle,angle+.17,.86)
	drain.tween_method(set_level,mixture.mesh.height,maxf(.001,remaining*.044),.86)
	# Start at the inner floor of the glass or bowl.
	var bottom := .008 if straw else .014
	liquid.material_override = mixture.material_override
	await fill(liquid,glass.global_position+Vector3.UP*bottom,mouth,.001,surface_y-bottom,color)
	if liquid.material_override is ShaderMaterial:
		BlendSurface.froth(liquid,color)
	await create_tween().tween_property(pitcher,"rotation:z",0.,.4).finished
	await flow.move(pitcher,home+Vector3.UP*.17,.49)
	await flow.move(pitcher,home)
	if remaining == 0:
		await flow.move(lid,home+Vector3.UP*.22)
		await flow.move(lid,home+Vector3.UP*.121)
	if straw: await add_straw(glass,straw)

func add_straw(glass: Node3D, straw: Node3D) -> void:
	flow.shot(glass.global_position+Vector3.UP*.09,Vector3(.11,.23,.37))
	var at := glass.global_position+Vector3(.012,.111,0)
	straw.reparent(self)
	await flow.carry(straw,at+Vector3.UP*.16,.23,Vector3(.12,.22,.48),.82)
	straw.rotation = Vector3(0,0,-.26)
	await flow.move(straw,at)
	straw.reparent(glass)
	flow.temporary.append(straw)
