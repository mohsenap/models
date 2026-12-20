extends "user://foodscene/kalle_pache/Kalle.gd"

const LABELS := {"DiziMeat":"گوشت گوسفندی","Pulses":"نخود و لوبیا","DiziPotato":"سیب‌زمینی","Masher":"گوشت‌کوب","MashPlate":"پیش‌دستی","SirTorshi":"شیشهٔ سیرترشی","PickleDish":"چهار ماست‌خوری","BrothBowl":"کاسهٔ آبگوشت"}
var skins: Array[Node3D] = []
var garlic: Array[Node3D] = []
var jar_cap: Node3D
var finishes := {}

func item_names(kinds: Array) -> String:
	var titles := PackedStringArray()
	for k in kinds: titles.append(LABELS.get(k,super.item_names([k])))
	return "، ".join(titles)

func voice_for(_cue: String) -> AudioStream:
	return null

func sound(cue: String) -> void:
	if game_audio.replaying: return
	var player := AudioStreamPlayer.new()
	add_child(player)
	player.stream = ModelLibrary.voice("user://foodscene/abgoosht/sound/"+cue+".wav")
	player.finished.connect(player.queue_free)
	player.volume_db = -9
	player.play()

func glaze(hex: String, rough := .51, metal := 0., grain := Vector2.ZERO) -> StandardMaterial3D:
	if not finishes.has(hex):
		var mat := Props.finish(Color(hex),metal,grain)
		mat.roughness = rough
		if mat.albedo_color.a < 1.: mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		finishes[hex] = mat
	return finishes[hex]

func oval(parent: Node3D, at: Vector3, radii: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radial_segments = 16
	mesh.rings = 8
	mesh.radius = 1
	mesh.height = 2
	var part := Props.part(parent,mesh,at,mat)
	part.scale = radii
	return part

func dish(parent: Node3D, radius: float, height: float) -> void:
	var porcelain := glaze("fff4db",.18)
	Props.ring(parent,radius*.73,radius,.5*height,height,porcelain)
	var lip := TorusMesh.new()
	lip.inner_radius = radius-.005
	lip.outer_radius = radius+.001
	Props.part(parent,lip,Vector3.UP*height,glaze("087989",.15))
	for i in 24:
		var at := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/24.)*(radius-.009)
		oval(parent,at+Vector3.UP*height,Vector3(.002,.001,.002),glaze("194681"))

func sculpt(kind: String, obj: Node3D) -> void:
	match kind:
		"Masher":
			var wood := glaze("c98547",.34,0,Vector2(5,.42))
			var brass := glaze("efb94d",.21,.86)
			var walnut := glaze("68331e",.32,0,Vector2(4,.3))
			var y := 0.
			for band in [[46,48,8,walnut],[48,43,35,wood],[43,42,4,brass],[42,21,21,walnut],[21,16,6,brass],[16,12,68,wood],[12,17,48,wood],[17,18,4,brass],[18,21,12,walnut],[21,14,9,wood]]:
				var h: float = band[2]*.001
				Props.ring(obj,band[0]*.001,band[1]*.001,y+h*.5,h,band[3])
				y += h
			oval(obj,Vector3.UP*y,Vector3(.014,.007,.014),brass)
		"MashPlate": dish(obj,.112,.014)
		"PickleDish": dish(obj,.047,.026)
		"SirTorshi":
			var glass := glaze("bce8dc42",.09)
			Props.ring(obj,.052,.052,.071,.142,glass)
			Props.ring(obj,.052,.042,.149,.014,glass)
			Props.ring(obj,.049,.049,.06,.113,glaze("69230e77",.16))
			jar_cap = Props.ring(obj,.045,.045,.162,.014,glaze("ba8538",.24,.8))
			for i in 12:
				var bulb := Node3D.new()
				obj.add_child(bulb)
				garlic.append(bulb)
				bulb.position = Vector3.RIGHT.rotated(Vector3.UP,i*TAU/3.)*.025+Vector3.UP*(.023+.031*floori(i/3.))
				for j in 7:
					var v := Vector3.RIGHT.rotated(Vector3.UP,j*TAU/7.)
					oval(bulb,v*.011,Vector3(.009,.015,.009),glaze("86391b" if j%2 else "ac5627",.19))
				oval(bulb,Vector3.UP*.009,Vector3(.006,.012,.006),glaze("c37b40"))
		"DiziPotato":
			oval(obj,Vector3.UP*.037,Vector3(.049,.036,.035),glaze("ffdf91"))
			for i in 12:
				var a := i*TAU/12.
				var peel := oval(obj,Vector3(0,.037+.021*cos(a),.021*sin(a)),Vector3(.051,.018,.014),glaze("ad743e",.62,0,Vector2(2,2)))
				peel.rotation.x = a
				skins.append(peel)
		"DiziMeat","Pulses":
			var meat := kind=="DiziMeat"
			var n := 8 if meat else 60
			for i in n:
				var pos := Vector3.RIGHT.rotated(Vector3.UP,i*2.4)*.062*sqrt(float(i)/n)
				pos.y = .019 if meat else .009+.011*(i%2)
				var tint := ("ad4436" if i%3 else "e38772") if meat else ("e0a94f" if i%2 else "fff0ca")
				var size := Vector3(.026,.02,.023) if meat else (Vector3(.008,.008,.008) if i%2 else Vector3(.011,.006,.006))
				oval(obj,pos,size,glaze(tint)).rotation.y = i*2.4

func start(food: Dictionary, chef: Camera3D, stockroom: Inventory) -> void:
	var room: Dictionary = get_parent().get_node("PrepareKitchen").food_storage
	for spec in [["DiziMeat",2,-.18],["Pulses",2,.01],["DiziPotato",2,.18],["SirTorshi",3,.19],["MashPlate",0,.17],["Masher",0,-.04],["PickleDish",0,.27]]:
		var cold: bool = spec[1]>0
		var holder: Node3D = room.fridge if cold else room.dishes
		var shelf := holder.find_child("FridgeShelf_%d_L"%spec[1] if cold else "WallcabinetShelfSocket2",true,false) as Node3D
		var door := holder.find_child("FridgeDoorLeft" if cold else ("WallcabinetRightHinge" if spec[2]>0 else "WallcabinetLeftHinge"),true,false)
		for i in (4 if spec[0]=="PickleDish" else 1):
			var obj := Node3D.new()
			shelf.add_child(obj)
			obj.position = Vector3(spec[2],.015+.033*i,.14 if spec[0]=="PickleDish" else 0.)
			sculpt(spec[0],obj)
			stockroom.register(spec[0],obj,shelf,"یخچال" if cold else "کابینت ظروف",door)
	super.start(food,chef,stockroom)
	film.get_parent().hide()

func staging_slot(slot: int) -> Vector3:
	var index := slot-count
	match batch[index].kind:
		"DiziMeat": return Vector3(20.3,.905,-1.45)
		"Pulses": return Vector3(20.3,.905,-1.19)
		"DiziPotato": return Vector3(20.3,.905,-1.67)
		"MashPlate": return Vector3(19.49,.905,.57)
		"Masher": return Vector3(19.26,.905,.57)
		"SirTorshi": return Vector3(19.33,.905,.27)
		"PickleDish": return Vector3(19.23+.14*index,.905,.88)
	return super.staging_slot(slot)

func arrange(unit: Dictionary, index: int, x: float, z: float, y := .011) -> void:
	var tray: Node3D = groups.ServingTray[index].node
	await transfer(unit,tray.to_global(Vector3(x,y,z)),"سینی",tray)

func cook(action_id: String) -> void:
	var pot := prop("PressureCooker")
	match action_id:
		"load":
			for kind in ["DiziMeat","Pulses","DiziPotato"]:
				var pos: Vector3 = {"DiziMeat":Vector3(-.052,.025,0),"Pulses":Vector3(.055,.025,0),"DiziPotato":Vector3(0,.069,0)}[kind]
				await move_food(prop(kind),pot,pos)
			water.position.y = .158
			await move_item("PressureCooker",BURNER,"اجاق")
			await flame(true)
			await close_up(BURNER+Vector3.UP*.18)
			sound("simmer")
			show_steam(pot,.22)
		"rest":
			await flame(false)
			steam.emitting = false
			await time_card(pot.global_position+Vector3.UP*.4,"پس از افت کامل فشار")
			for chunk in prop("DiziMeat").get_children():
				if chunk is MeshInstance3D: chunk.material_override = glaze("834125",.46)
			sound("lock")
			await slide(lid,"rotation:y",0.,.5)
			await move_food(lid,self,LID_REST)
			await scatter("Salt",Color.WHITE)
			water.mesh.material.albedo_color = Color("c75117eb")
		"soup":
			await arrange(picked.BrothBowl,2,-.11,-.065)
			await pour_broth(false)
		"garnish":
			await quarter(2)
			await arrange(picked.OnionPlate,3,-.11,-.065)
			await arrange(picked.Sabzi,2,.127,0)
		"peel":
			var potato := prop("DiziPotato")
			await move_food(potato,prop("CuttingBoard"),Vector3.UP*.023)
			await close_up(potato.global_position)
			var knife := prop("TableKnife")
			await move_item("TableKnife",potato.global_position+Vector3.UP*.15,"تخته")
			await slide(knife,"rotation:z",-PI/2,.25)
			for i in skins.size():
				await slide(potato,"rotation:x",-i*TAU/12.,.1)
				var edge := knife.global_basis*Vector3(knife.get_meta("cutting_edge"))
				await slide(knife,"global_position",potato.global_position+Vector3(-.045,.078,0)-edge,.09)
				await slide(knife,"global_position",potato.global_position+Vector3(.045,.078,0)-edge,.13)
				skins[i].reparent(prop("CuttingBoard"))
				await slide(skins[i],"position",Vector3(.132,.043+i*.003,0),.12)
			await slide(knife,"rotation",Vector3.ZERO,.25)
			await return_item("TableKnife")
			await move_food(potato,prop("MashPlate"),Vector3(0,.015,.041))
		"drain":
			await move_food(prop("Pulses"),prop("MashPlate"),Vector3(0,.015,-.021))
			await move_food(prop("DiziMeat"),prop("MashPlate"),Vector3(0,.033,-.027))
		"mash": await pound()
		"pickles":
			await close_up(jar_cap.global_position)
			await slide(jar_cap,"rotation:y",PI,.35)
			await slide(jar_cap,"position",Vector3(0,.21,0),.2)
			await move_food(jar_cap,self,Vector3(19.48,.913,.27))
			for i in 4:
				var bowl: Node3D = groups.PickleDish[i].node
				for j in 3:
					await move_food(garlic.pop_back(),bowl,Vector3.RIGHT.rotated(Vector3.UP,j*TAU/3.)*.021+Vector3.UP*.04)
				await arrange(groups.PickleDish[i],i/2,-.17,.064 if i%2 else -.064)
		"bread":
			for i in 4:
				var unit: Dictionary = groups.Bread[i]
				for label in unit.node.find_children("*","Label3D",true,false): label.hide()
				unit.node.scale = Vector3(.69,1,.69)
				await arrange(unit,2+i/2,-.113,.092,.011+.027*(i%2))
		_: await super.cook(action_id)

func pour_broth(_on_meat: bool) -> void:
	var spoon := prop("Ladle")
	var source := prop("PressureCooker").global_position
	var vessel := prop("BrothBowl")
	var tint := Color("c75117")
	await move_item("Ladle",source+Vector3.UP*.26,"زودپز")
	await slide(spoon,"position:y",source.y+.132,.48)
	var scoop := golden(spoon,Vector3.UP*.028,.04)
	scoop.mesh.material.albedo_color = tint
	water.position.y -= .044
	await slide(spoon,"position:y",source.y+.27,.35)
	await move_item("Ladle",vessel.global_position+Vector3(.035,.18,0),"بالای ظرف")
	await close_up(vessel.global_position+Vector3.UP*.05)
	await slide(spoon,"rotation:z",1.22,.34)
	scoop.queue_free()
	sound("ladle")
	var soup := golden(vessel,Vector3.UP*.014,.063)
	soup.mesh.material.albedo_color = tint
	create_tween().tween_property(soup,"position:y",.054,.86)
	await stream_between(spoon.to_global(Vector3(-.043,.032,0)),vessel.global_position+Vector3.UP*.049,tint,.86,.007)
	for i in 26:
		var pos := Vector3.RIGHT.rotated(Vector3.UP,i*2.4)*.054*sqrt(i/26.)
		surface_disc(soup,pos+Vector3.UP*.002,.001+i%4*.001,.0006,Color("#ffc048"))
	await slide(spoon,"rotation:z",0.,.34)
	await return_item("Ladle")

func pound() -> void:
	var plate := prop("MashPlate")
	var tool := prop("Masher")
	var at := plate.global_position
	await move_item("Masher",at+Vector3.UP*.18,"پیش‌دستی")
	await visit(at+Vector3(-.32,.42,.42),at+Vector3.UP*.085,42.)
	var mash := Node3D.new()
	plate.add_child(mash)
	mash.position.y = .015
	mash.scale = Vector3.ONE*.01
	var paste := glaze("ae592c",.62,0,Vector2(3,3))
	oval(mash,Vector3.UP*.016,Vector3(.084,.023,.082),paste)
	for i in 95:
		var r := sqrt(i/95.)
		var pos := Vector3.RIGHT.rotated(Vector3.UP,i*2.4)*r*.075
		pos.y = .036-.013*r*r
		oval(mash,pos,Vector3(.013,.006,.008),paste if i%5 else glaze("cc773f")).rotation.y = i*2.4
	for i in 10:
		var offset := Vector3.RIGHT.rotated(Vector3.UP,i*2.4)*.033
		await slide(tool,"global_position",at+offset+Vector3.UP*.145,.19)
		await slide(tool,"global_position",at+offset+Vector3.UP*(.061-.003*i),.12)
		sound("cut")
		var t := (i+1)*.1
		for kind in ["DiziPotato","DiziMeat","Pulses"]:
			prop(kind).scale = Vector3.ONE*maxf(.001,1.-t)
			if i==9: prop(kind).hide()
		await slide(mash,"scale",Vector3.ONE*t,.09)
	await slide(tool,"global_position",at+Vector3.UP*.16,.2)
	await return_item("Masher")
	await arrange(picked.MashPlate,0,0.,0.)
