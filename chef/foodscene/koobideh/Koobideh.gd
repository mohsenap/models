extends "user://foodscene/joojeh_kabab/JoojehKabab.gd"

# Register recipe-only stock here so installed clients need no new inventory constants.
const LABELS := {"LambShoulder":"سردست گوسفندی","LambFlank":"قلوه‌گاه","KebabButter":"کره",
	"MeatGrinder":"چرخ گوشت","KebabTray":"سینی کباب","BoxGrater":"رنده","OnionCloth":"پارچهٔ آبگیری","Onion":"چهار پیاز"}
var bulbs: Array[Dictionary] = []
var pulp: Node3D
var mince: Node3D
var dough: Node3D
var kebabs: Array[Node3D] = []
var tomatoes: Array[Node] = []
var raw := Props.finish(Color("#ba5351"),0,Vector2(3,4))
var fat := Props.finish(Color("#f7d8bd"))
var coarse: Array[Node3D] = []

func start(food: Dictionary, chef: Camera3D, stockroom: Inventory) -> void:
	var room: Dictionary = get_parent().get_node("PrepareKitchen").food_storage
	fridge_shelf = room.fridge.find_child("FridgeShelf_1_L",true,false)
	fridge_door = room.fridge.find_child("FridgeDoorLeft",true,false)
	for spec in [["LambShoulder",1,0.],["LambFlank",2,0.],["KebabButter",3,0.]]:
		var shelf: Node3D = room.fridge.find_child("FridgeShelf_%d_L"%spec[1],true,false)
		var model := ModelLibrary.instantiate_model("Materials/"+str(spec[0]))
		shelf.add_child(model)
		model.position = Vector3(spec[2],.013,0)
		stockroom.register(spec[0],model,shelf,"یخچال",fridge_door)
	var cabinet: Node3D = room.spices
	var base := cabinet.find_child("BasecabinetLeftHinge",true,false) as Node3D
	for spec in [["MeatGrinder",1,-.19],["KebabTray",1,.14],["BoxGrater",2,-.18],["OnionCloth",2,.12]]:
		var shelf := cabinet.find_child("BasecabinetShelfSocket%d"%spec[1],true,false) as Node3D
		var model := ModelLibrary.instantiate_model("Tools/"+str(spec[0]))
		shelf.add_child(model)
		model.position = Vector3(spec[2],.003,0)
		var item := stockroom.register(spec[0],model,shelf,"کابینت زیر ادویه‌ها",base)
		item.second_door = cabinet.find_child("BasecabinetRightHinge",true,false)
	# RecipeFlow.start replaces its initial detached label with a styled copy.
	var initial_label := status_marquee_copy
	super.start(food,chef,stockroom)
	if is_instance_valid(initial_label) and initial_label != status_marquee_copy and not initial_label.get_parent():
		initial_label.free()

func item_names(kinds: Array) -> String:
	var titles := PackedStringArray()
	for k in kinds: titles.append(LABELS.get(k,Inventory.NAMES.get(k,k)))
	return "، ".join(titles)

func voice_for(cue: String) -> AudioStream:
	return ModelLibrary.voice("user://foodscene/koobideh/sound/"+cue+".mp3")

func present_pickup(unit: Dictionary) -> void:
	if unit.kind == "Onion" and bulbs.size() > 0: return
	if unit.kind == "Onion": bulbs.append(unit)
	narrate(voice_for(unit.kind))
	if narrator.playing: await narrator.finished

func deliver() -> void:
	await super.deliver()
	for unit in batch:
		if unit.kind == "Onion" and unit not in bulbs: bulbs.append(unit)

func staging_slot(slot: int) -> Vector3:
	var unit: Dictionary = batch[slot-count]
	match unit.kind:
		"MeatGrinder": return Vector3(19.72,.905,-2.62)
		"KebabTray": return Vector3(20.13,.905,-2.45)
		"OnionCloth": return Vector3(19.72,.905,-2.12)
		"Platter":
			var previous := batch.slice(0,slot-count).filter(func(u): return u.kind=="Platter")
			return Vector3(19.24+.56*(platters.size()+previous.size()),.905,2.52)
		"Onion": return Vector3(19.23,.905,-.41+.115*batch.find(unit))
		"Tomatoes": return Vector3(20.19,.905,2.1)
	return Vector3(19.23+floori(slot/10.)*.47,.905,-1.67+(slot%10)*.421) if unit.kind not in ["MarinadeBowl","CuttingBoard"] else super.staging_slot(slot)

func cook(action_id: String) -> void:
	if action_id not in ["grate","squeeze","grind","regrind","knead","rest","retrieve","thread","butter"]:
		await super.cook(action_id)
		return
	narrate(voice_for(action_id))
	match action_id:
		"grate": await grate()
		"squeeze": await wring()
		"grind": await grind(false)
		"regrind": await grind(true)
		"knead": await knead()
		"rest":
			cover = surface_disc(prop("MarinadeBowl"),Vector3.UP*.109,.12,.004,Color("#c1cecf"))
			await chill(true)
		"retrieve":
			await time_card(fridge_shelf.global_position+Vector3(0,.24,.34),"۲ ساعت بعد")
			await chill(false)
			cover.hide()
		"thread":
			await move_item("Tomatoes",SINK,"سینک")
			await stream_between(SINK+Vector3.UP*.22,SINK+Vector3.UP*.04,Color("#b4d9e3"),.64)
			await return_item("Tomatoes")
			await thread_food()
		"butter": await butter_roll()
	if narrator.playing: await narrator.finished

func grate() -> void:
	var cloth := prop("OnionCloth")
	var at := cloth.global_position
	await move_item("BoxGrater",at+Vector3(0,.006,-.052),"روی پارچه")
	await close_up(at+Vector3.UP*.08)
	pulp = Node3D.new()
	cloth.add_child(pulp)
	pulp.position = Vector3(0,.014,.038)
	var pale := Props.finish(Color("#f4e3d3"))
	for i in bulbs.size():
		var bulb: Node3D = bulbs[i].node
		await slide(bulb,"global_position",at+Vector3(0,.13,.04),.35)
		for j in 5:
			await slide(bulb,"global_position",at+Vector3(0,.024,.035-j*.007),.19)
			game_audio.effect("place")
			bulb.scale *= .78
			for k in 6:
				var a := (i*30+j*6+k)*2.4
				var r := .057*sqrt((k+1.)/6.)
				Props.oval(pulp,Vector3(r*cos(a),.008*i,r*sin(a)),Vector3(.022,.014,.012),pale).rotation.y = a
			await slide(bulb,"global_position",at+Vector3(0,.13,.035-j*.007),.15)
		bulb.hide()
	await return_item("BoxGrater")

func wring() -> void:
	var cloth := prop("OnionCloth")
	await move_item("OnionCloth",SINK+Vector3.UP*.16,"بالای سینک")
	await close_up(cloth.global_position)
	var pouch := Props.oval(cloth,Vector3.UP*.046,Vector3(.156,.119,.155),Props.finish(Color("#fff4d8")))
	await slide(pulp,"position",Vector3.UP*.03,.25)
	await slide(cloth,"scale",Vector3(.77,1,.77),.28)
	for i in 3:
		await slide(cloth,"rotation:y",float(i+1)*1.3,.32)
		await slide(pouch,"scale",pouch.scale*Vector3(.88,1.05,.88),.17)
		await stream_between(cloth.global_position,SINK,Color("#dce3a2"),.42,.004-i*.001)
	pouch.hide()
	await slide(cloth,"rotation:y",0.,.3)
	await return_item("OnionCloth")

func grind(second: bool) -> void:
	var motor := prop("MeatGrinder")
	var bowl := prop("MarinadeBowl")
	var feed := motor.to_global(Vector3(0,.27,.117))
	var outlet := motor.to_global(Vector3(0,.12,.183))
	var chunks: Array[Node3D] = []
	if not second:
		var board := prop("CuttingBoard")
		for kind in ["LambShoulder","LambFlank"]:
			await cut(kind,5)
			for i in 5:
				var piece := Props.oval(board,Vector3((i-2)*.044,.047,.045 if kind=="LambFlank" else -.04),Vector3(.047,.048,.062),fat if kind=="LambFlank" and i%2 else raw)
				chunks.append(piece)
		await move_item("MarinadeBowl",outlet+Vector3(0,-.12,.071),"زیر چرخ گوشت")
	else:
		chunks.assign(coarse)
		for i in chunks.size():
			await move_food(chunks[i],prop("CuttingBoard"),Vector3((i%5-2)*.05,.044,.05 if i>=5 else -.05),Vector3.ZERO,false)
	await close_up(motor.global_position+Vector3(0,.14,.12))
	game_audio.effect("click")
	mince = Node3D.new()
	bowl.add_child(mince)
	for i in chunks.size():
		var piece := chunks[i]
		await slide(piece,"global_position",feed+Vector3.UP*.054,.31)
		await slide(piece,"global_position",feed-Vector3.UP*.04,.23)
		piece.hide()
		var clump := Node3D.new()
		mince.add_child(clump)
		clump.global_position = outlet+Vector3.BACK*.015
		if not second: coarse.append(clump)
		for j in (20 if second else 10):
			var a := j*2.4
			var w := .008 if second else .013
			Props.oval(clump,Vector3(.017*cos(a),.015*sin(a),.006*sin(j)),Vector3(w,w,.054),fat if j%7==0 else raw).rotation.y=.26*sin(j)
		clump.scale = Vector3(.65,.65,.1)
		await slide(clump,"scale",Vector3.ONE,.18)
		await slide(clump,"position",Vector3(.047*cos(i*2.4),.037+.003*i,.045*sin(i*2.4)),.22)
	game_audio.effect("click")
	if second:
		await return_item("MarinadeBowl")
		await wash_tools()

func knead() -> void:
	var bowl := prop("MarinadeBowl")
	await move_food(pulp,bowl,Vector3.UP*.078,Vector3.ONE)
	var spices := Node3D.new()
	bowl.add_child(spices)
	for spec in [["Salt","#fff8ee"],["BlackPepper","#392b22"],["Paprika","#cf4821"],["Sumac","#823441"]]:
		await add_to_bowl(spec[0],Color(spec[1]),true)
		for i in 24:
			var a := spices.get_child_count()*2.4
			var r := .065*sqrt((i+1.)/24.)
			Props.oval(spices,Vector3(r*cos(a),.096,r*sin(a)),Vector3(.006,.004,.006),Props.finish(Color(spec[1])))
	await close_up(bowl.global_position+Vector3.UP*.06)
	dough = Node3D.new()
	bowl.add_child(dough)
	dough.position.y=.054
	Props.oval(dough,Vector3.ZERO,Vector3(.181,.082,.173),raw)
	for i in 80:
		var a := i*2.4
		var r := sqrt((i+.5)/80.)
		Props.oval(dough,Vector3(.083*r*cos(a),.041*sqrt(1.-r*r),.08*r*sin(a)),Vector3(.006,.003,.004),fat if i%3 else Props.finish(Color("#632e24")))
	dough.hide()
	for i in 10:
		if i == 3:
			for layer in [pulp,mince,spices]: layer.hide()
			dough.show()
		var mass := dough if i>=3 else mince
		await slide(mass,"scale",Vector3(1.09,.73,1.07),.19)
		await slide(mass,"rotation:y",mass.rotation.y+.78,.16)
		await slide(mass,"scale",Vector3(.81,1.18,.92),.21)
	await slide(dough,"scale",Vector3.ONE,.22)

func thread_food() -> void:

	var grill := grill_socket.get_parent_node_3d()
	var bars := grill.find_children("Steel skewer*","MeshInstance3D",true,false)
	var grips := grill.find_children("Skewer grip*","MeshInstance3D",true,false)
	var tray := prop("KebabTray")
	tomatoes = prop("Tomatoes").get_children()
	for i in 5:
		var bar := bars[8+i] as Node3D
		var axis := Node3D.new()
		grill.add_child(axis)
		axis.global_position = bar.global_position
		var grip: Node3D
		var nearest := INF
		for candidate: Node3D in grips:
			var distance := absf(grill.to_local(candidate.global_position).x-axis.position.x)
			if distance < nearest:
				grip = candidate
				nearest = distance
		bar.reparent(axis)
		grip.reparent(axis)
		axis.reparent(self)
		skewers.append(axis)
		skewer_slots.append(axis.global_position)

		var work := tray.to_global(Vector3((i-2)*.066,.062,0))
		await slide(axis,"global_position",work+Vector3.UP*.13,.47)
		await slide(axis,"global_position",work,.24)
		await visit(work+Vector3(-.2,.46,.32),work,49.)
		if i == 4:
			for j in 4:
				var fruit := tomatoes[j] as Node3D
				fruit.reparent(axis)
				await slide(fruit,"position",Vector3(0,0,-.35),.24)
				await slide(fruit,"position",Vector3(0,0,.087-j*.058),.27)
			continue
		var meat := Node3D.new()
		axis.add_child(meat)
		kebabs.append(meat)
		meat.global_position = dough.global_position
		var core := Props.oval(meat,Vector3.ZERO,Vector3(.048,.028,.298),raw)
		core.scale = Vector3(.076,.063,.078)
		await slide(dough,"scale",Vector3.ONE*pow(maxf(.001,(3-i)/4.),.333),.26)
		await slide(meat,"position",Vector3.ZERO,.38)
		await slide(core,"scale",Vector3(.046,.025,.296),.55)
		for j in 12:
			var taper := .81 if j in [0,11] else 1.
			var ridge := Props.oval(meat,Vector3(0,0,(j-5.5)*.023),Vector3(.051*taper,.033*taper,.036),raw)
			ridge.rotation.y = .09*sin(j*2.7)
			await get_tree().create_timer(.046).timeout
		await slide(axis,"global_position",work-Vector3.UP*.018,.21)
	dough.hide()

func grill_food() -> void:
	var grill := grill_socket.get_parent_node_3d()
	grill.add_child(grill_flames)
	var gas := Props.finish(Color("#2978e8"))
	gas.emission_enabled = true
	gas.emission = Color("#237bff")
	for i in 5:
		for j in 8:
			var jet := Props.ring(grill_flames,.014,.003,0,.062,gas)
			jet.position = Vector3(grill.to_local(skewer_slots[i]).x,.876,(j-3.5)*.064)
	game_audio.effect("burner")
	var focus := skewer_slots[2]
	await visit(focus+Vector3(-.52,.62,.48),focus,48.)
	for i in 5:
		await slide(skewers[i],"global_position",skewer_slots[i]+Vector3.UP*.14,.5)
		await slide(skewers[i],"global_position",skewer_slots[i],.28)
	var toast := Props.finish(Color("#aa532c"),0,Vector2(3,5))
	var roast := Props.finish(Color("#8d4023"),0,Vector2(4,6))
	var charred := Props.finish(Color("#4b221a"))
	for turn in 4:
		for i in 5:
			await slide(skewers[i],"rotation:z",skewers[i].rotation.z+PI,.28)
			if i==4:
				for fruit in tomatoes:
					Props.oval(fruit,Vector3(.021*cos(turn*1.57),.021*sin(turn*1.57),0),Vector3(.009,.009,.021),charred)
			else:
				for rib in kebabs[i].get_children():
					rib.material_override = toast if turn<2 else roast
				if turn == 2:
					for j in 11:
						for side in [-1,1]:
							Props.oval(kebabs[i],Vector3(0,.012*side,(j-5)*.023),Vector3(.034,.004,.004),charred).rotation.y=.11*sin(j)
	grill_flames.hide()
	game_audio.effect("click")
	await close_up(focus)
	# Clean the raw skewer tray before using it for cooked meat.
	await move_item("KebabTray",SINK,"سینک")
	await stream_between(SINK+Vector3.UP*.27,SINK+Vector3.UP*.02,Color("#b4d9e3"),.83,.012)
	await return_item("KebabTray")

func butter_roll() -> void:
	var tray := prop("KebabTray")
	var center := tray.global_position
	await move_item("KebabButter",center+Vector3.UP*.009,"سینی کباب",tray)
	await visit(center+Vector3(-.25,.61,.29),center,49.)
	var melted := surface_disc(tray,Vector3.UP*.011,.136,.004,Color("#ffcc50"))
	melted.scale = Vector3(.3,1,.28)
	for i in 4:
		var axis := skewers[i]
		var at := center+Vector3(.11,.031,0)
		await slide(axis,"global_position",at+Vector3.UP*.16,.41)
		await slide(axis,"global_position",at,.25)
		var roll := create_tween().set_parallel()
		roll.tween_property(axis,"global_position",at-Vector3.RIGHT*.21,.92)
		roll.tween_property(axis,"rotation:z",axis.rotation.z+TAU,.92)
		roll.tween_property(prop("KebabButter"),"scale",Vector3.ONE*(.75-i*.24),.78)
		roll.tween_property(melted,"scale",Vector3(.48+i*.16,1,.62+i*.15),.75)
		await roll.finished
		var glazed := Props.finish(Color("#a45426"),0,Vector2(4,6))
		glazed.roughness=.21
		for rib in kebabs[i].get_children().slice(0,13): rib.material_override=glazed
		await slide(axis,"global_position",center+Vector3(0,.19,0),.24)
		await slide(axis,"global_position",skewer_slots[i],.54)

func plate_food() -> void:
	steam.emitting = false
	await flame(false)
	await return_item("PotLid")
	var other := grain_pile.duplicate() as Node3D
	grain_pile.get_parent().add_child(other)
	for i in 2:
		var dish: Node3D = platters[i].node
		await move_food(grain_pile if i==0 else other,dish,Vector3(-.04,.025,-.054),Vector3(1.13,1.14,.65))
		for j in range(i,slices.size(),2):
			slices[j].material_override=Props.finish(Color("#c78432"))
			await move_food(slices[j],dish,Vector3(.097,.034+floori(j/2.)*.006,-.079+floori(j/2.)*.022),Vector3(.71,1,.71),false)
		await visit(dish.global_position+Vector3(-.12,.62,.32),dish.global_position,48.)
		for j in 2:
			var k := i*2+j
			var axis := skewers[k]
			var land := dish.to_global(Vector3(0,.043,.024+j*.054))
			await slide(axis,"global_position",land+Vector3.UP*.12,.52)
			await slide(axis,"rotation:y",PI/2,.27)
			await slide(axis,"global_position",land,.21)
			kebabs[k].reparent(dish)
			await slide(axis,"global_position",land+Vector3.RIGHT*.5,.41)
			await slide(axis,"rotation:y",0.,.24)
			await slide(axis,"global_position",skewer_slots[k],.52)
		for j in 2:
			var fruit := tomatoes[3-i*2-j] as Node3D
			await slide(fruit,"position",Vector3(0,0,-.35),.21)
			await move_food(fruit,dish,Vector3(.151,.049,-.067+j*.054),Vector3.ONE,false)
		await close_up(dish.global_position)
