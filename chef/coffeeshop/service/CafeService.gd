extends Node3D

var lines: Dictionary = CafeContent.lines
const DIGITS = CafeContent.DIGITS
var hud := preload("CafeHud.gd").new()
var camera: Camera3D
var room: Node3D
var cart: Node3D
var table: Node3D
var trays: Array[Node3D] = []
var seats: Array[Dictionary] = []
var homes := {}
var work: Array[Vector3] = []
var cancelled := false
var served := 0
var jobs: Array[Callable] = []
var temporary: Array[Node3D] = []
var tea_count := 0
var sugar_bowl: Node3D
var pastry_count := 0
var cups := 0
var large_count := 0
var shakes := 0
var dairy := preload("CafeMilk.gd").new()
var coffee := preload("CafeCoffee.gd").new()
var tabletop := 0.
var interaction := preload("CafeTableDrag.gd").new()

func remember(node: Node3D) -> void:
	if not homes.has(node):
		homes[node] = [node.get_parent(),node.transform,node.visible]

var replaying := false
var previous_speed := 1.

func _exit_tree() -> void:
	if replaying:
		Engine.time_scale = previous_speed
		GameAudio.set_replay(false)

func run(entries: Array[Dictionary], kitchen: Node3D, eye: Camera3D, target := -1) -> void:
	room = kitchen
	camera = eye
	var old_fov := camera.fov
	remember(camera)
	cart = room.service.cart
	remember(cart)
	for wheel in room.service.wheels: remember(wheel)
	table = room.service.find_child("CafeTable1",true,false)
	add_child(hud)
	add_child(interaction)
	add_child(coffee)
	add_child(dairy)
	stock_downloaded_pastries(entries)
	plan(entries)
	prepare_table()
	hud.build(get_parent().get("options_button") as Control)
	hud.cancel.pressed.connect(func():
		cancelled = true
		GameAudio.voice.stop()
		hud.action.pressed.emit())
	hud.cancel.disabled = true
	hud.action.disabled = true
	hud.refresh()
	hud.action.text = "آماده‌سازی سفارش"
	target = clampi(target,0,jobs.size()-1)
	if target > 0:
		previous_speed = Engine.time_scale
		replaying = true
		GameAudio.set_replay(true)
		Engine.time_scale = 64.
		hud.status.disabled = true
		for i in target:
			hud.action.text = "بازیابی سفارش  •  "+hud.persian_number(i+1)+" از "+hud.persian_number(target)
			await jobs[i].call()
			hud.completed[i] = true
		Engine.time_scale = previous_speed
		GameAudio.set_replay(false)
		replaying = false
		hud.status.disabled = false
	for i in range(target,jobs.size()):
		hud.step = i
		hud.refresh()
		hud.action.disabled = false
		hud.cancel.disabled = i == jobs.size()-1
		if not hud.details.visible: hud.action.grab_focus()
		GameAudio.speak(CafeContent.voice(hud.steps[i].cue))
		await hud.action.pressed
		if cancelled: break
		hud.action.disabled = true
		hud.cancel.disabled = true
		await jobs[i].call()
		if GameAudio.voice.playing: await GameAudio.voice.finished
		hud.completed[i] = true
	interaction.stop()
	for node: Node3D in homes:
		var old: Array = homes[node]
		if node.get_parent() != old[0]: node.reparent(old[0])
		node.transform = old[1]
		node.visible = old[2]
	for node in temporary: node.queue_free()
	camera.fov = old_fov

func task(title: String, cue: String, job: Callable, collect := false) -> void:
	hud.steps.append({"Title":title,"Prompt":lines.get(cue,title),"Action":"collect" if collect else "serve","cue":cue})
	jobs.append(job)

func plan(entries: Array[Dictionary]) -> void:
	var ticket := PackedStringArray()
	for entry in entries:
		ticket.append(DIGITS[entry.Quantity]+" "+CafeContent.describe(entry))
		match entry.kind:
			"tea": tea_count += entry.Quantity
			"pastry": pastry_count += entry.Quantity
			"espresso": cups += entry.Quantity
			"milk","juice","nut_milk","vitamin": large_count += entry.Quantity
			"shake":
				large_count += entry.Quantity
				shakes += entry.Quantity
	hud.description = "سفارش میز ۱   •   "+"، ".join(ticket)
	# Keep tea together so one visit to the samovar handles every glass.
	for kind in ["tea","espresso","milk","shake","juice","nut_milk","vitamin","bowl","pastry","icecream","falooda"]:
		for entry in entries:
			if entry.kind != kind: continue
			for i in entry.Quantity:
				var index := seats.size()
				seats.append({"id":entry.Id,"name":entry.Name,"kind":kind,"unit":i,"flavors":entry.get("Flavors",[]),"tray":index/4,
					"offset":Vector3((index%2-.5)*.31,.012,(-1 if index%4<2 else 1)*.082)})
	var needed := ceili(seats.size()/4.)
	var center: Vector3 = room.get_node("PastryWorkTable").global_position+Vector3(0,.905,-.45)
	for i in needed:
		trays.append(room.cafe_trays[i])
		work.append(center+Vector3.RIGHT*(i-(needed-1)*.5)*.77)
	var fresh := seats.filter(func(s): return s.kind in ["juice","nut_milk","vitamin","bowl"])
	var needs_cutting := fresh.any(func(s): return s.kind != "nut_milk")
	if large_count or fresh: dairy.setup(self,room,shakes,needs_cutting)
	if shakes:
		task("برداشتن چاقو از کشوی ابزار کافی‌شاپ","banana_knife",dairy.take_knife,true)
	elif needs_cutting:
		task("برداشتن چاقو از کشوی ابزار","fresh_knife",dairy.take_knife,true)
	task("برداشتن %s سینی و چیدن روی میز" % DIGITS[needed],"trays" if needed>1 else "tray",gather.bind("tray"),true)
	if tea_count:
		task("برداشتن %s استکان و نعلبکی و یک قندان" % DIGITS[tea_count],"collect_tea",gather.bind("tea"),true)
	if cups:
		coffee.setup(self,room,cups)
		task("برداشتن %s فنجان و لیوان دانه‌ها" % DIGITS[cups],"cups",gather.bind("espresso"),true)
	if large_count:
		task("برداشتن %s لیوان بزرگ" % DIGITS[large_count],"big_glasses",gather.bind("large"),true)
	if shakes and not fresh:
		task("برداشتن شیر و %s موز از یخچال" % DIGITS[shakes],"fridge_milk",dairy.collect,true)
	if pastry_count:
		task("برداشتن %s پیش‌دستی" % DIGITS[pastry_count],"collect_plates",gather.bind("plate"),true)
	var desserts := preload("CafeDesserts.gd").new()
	add_child(desserts)
	if tea_count:
		var shelf: Node3D = room.food_storage.pastry1.find_child("BasecabinetShelfSocket2",true,false)
		sugar_bowl = desserts.sugar_dish(shelf)
		temporary.append(sugar_bowl)
	desserts.prepare(self)
	var bar := preload("CafeFresh.gd").new()
	add_child(bar)
	if fresh: bar.prepare(self,desserts,fresh)
	for i in needed:
		var num: String = DIGITS[i+1]
		var cakes := seats.filter(func(s): return s.tray == i and s.kind == "pastry")
		if cakes:
			task("سینی %s • باز کردن یخچال شیرینی" % num,"case",station.bind(i,false))
			for s in cakes:
				task("برداشتن "+s.name+" • "+DIGITS[s.unit+1],s.id,pastry.bind(s))
			task("برگرداندن سینی %s به میز کار" % num,"return",return_tray.bind(i,true))
	if shakes:
		for i in shakes:
			task("پوست گرفتن موز "+DIGITS[i+1],"banana_peel",dairy.peel.bind(i))
			task("خرد کردن موز "+DIGITS[i+1]+" داخل پارچ","banana_cut",dairy.cut.bind(i))
		task("مخلوط کردن شیر و موز","banana_mix",dairy.blend)
	for kind in ["shake","milk"]:
		if kind == "milk":
			if fresh: bar.plan(fresh)
			desserts.plan(self)
		for i in needed:
			var servings := seats.filter(func(s): return s.tray == i and s.kind == kind)
			if servings.is_empty(): continue
			var cold: bool = kind == "shake"
			var device := "blender" if cold else "milk_dispenser"
			task("سینی %s • " % DIGITS[i+1]+("مخلوط‌کن" if cold else "شیر داغ"),"shake_tray" if cold else "milk_tray",station.bind(i,true,device))
			for seat in servings:
				var cue := "pour_shake" if cold else ("mix_chocolate" if seat.id == "hot_chocolate" else "pour_milk")
				task(seat.name+" • "+DIGITS[seat.unit+1],cue,dairy.serve.bind(seat))
			task("برگرداندن سینی %s به میز کار" % DIGITS[i+1],"return",return_tray.bind(i,false))
	if cups:
		task("گرفتن دانه‌های قهوه در لیوان بزرگ","beans",coffee.dispense)
		task("پر کردن مخزن قهوه‌ساز","hopper",coffee.load_hopper)
		for i in needed:
			var drinks := seats.filter(func(s): return s.tray == i and s.kind == "espresso")
			if drinks.is_empty(): continue
			task("سینی %s • کنار قهوه‌ساز" % DIGITS[i+1],"espresso_station",station.bind(i,true))
			for j in drinks.size():
				var drink: Dictionary = drinks[j]
				task("روشن کردن دستگاه • "+drink.name+" "+DIGITS[drink.unit+1],"make_"+drink.id,coffee.brew.bind(drink,j+1))
			task("برگرداندن سینی %s به میز کار" % DIGITS[i+1],"return",return_tray.bind(i,false))
	if tea_count:
		task("بردن سینی کنار سماور","station",station.bind(0,true))
		task("ریختن چای در %s استکان" % DIGITS[tea_count],"brew" if tea_count>1 else "one_brew",brew)
		task("پر کردن استکان‌ها با شیر سماور","tap",hot_water)
		task("برگرداندن سینی چای به میز کار","return",return_tray.bind(0,false))
	task("آوردن چرخ پذیرایی","cart",bring_cart)
	task("چیدن سینی روی چرخ","load" if needed>1 else "one_load",load_cart)
	task("بردن چرخ به سالن کافی‌شاپ","drive",drive)
	task("پذیرایی از میز ۱","serve" if needed>1 else "one_serve",unload)
	task("نوش جان!  •  پایان سفارش","done",finish)

func view(target: Vector3, offset: Vector3) -> Transform3D:
	return Transform3D(Basis.IDENTITY,target+offset).looking_at(target+Vector3.UP*offset.length()*.065)

func shot(target: Vector3, offset: Vector3) -> void:
	camera.fov = 52
	camera.global_transform = view(target,offset)

func tween() -> Tween:
	return create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func move(item: Node3D, destination: Vector3, seconds := .36) -> void:
	await tween().tween_property(item,"global_position",destination,seconds).finished

func carry(item: Node3D, target: Vector3, height: float, offset: Vector3, duration: float) -> void:
	var start := item.global_position
	var travel := tween()
	travel.tween_method(func(t: float):
		item.global_position = start.lerp(target,t)+Vector3.UP*sin(PI*t)*height
		camera.global_transform = view(item.global_position,offset)
	,0.,1.,duration)
	await travel.finished

func doors(left: Node3D, right: Node3D, opened: bool) -> void:
	remember(left)
	remember(right)
	if opened: GameAudio.effect("open")
	var angle := 1.48 if opened else 0.
	var swing := tween().set_parallel()
	swing.tween_property(left,"rotation:y",-angle,.55)
	swing.tween_property(right,"rotation:y",angle,.55)
	await swing.finished

func gather(kind: String) -> void:
	var cabinet: Node3D = room.food_storage[{"tray":"pastry0","tea":"pastry1","plate":"pastry2","espresso":"pastry3","large":"pastry1","bowls":"pastry0"}[kind]]
	var left := cabinet.find_child("BasecabinetLeftHinge",true,false) as Node3D
	var right := cabinet.find_child("BasecabinetRightHinge",true,false) as Node3D
	var shelf := cabinet.find_child("BasecabinetShelfSocket1" if kind in ["large","bowls"] else "BasecabinetShelfSocket2",true,false) as Node3D
	shot(shelf.global_position,Vector3(0,.17,1.52))
	await doors(left,right,true)
	var items: Array[Node3D] = []
	var targets: Array[Vector3] = []
	var parents: Array[Node3D] = []
	if kind == "tray":
		items.assign(trays)
		targets.assign(work)
		parents.resize(trays.size())
		parents.fill(self)
	else:
		var n := 0
		for seat in seats:
			if kind == "bowls":
				if not seat.has("bowl_slot"): continue
				items.append(seat.glass)
				parents.append(trays[seat.tray])
				targets.append(trays[seat.tray].to_global(seat.offset))
				continue
			if kind in ["espresso","large"]:
				if kind == "large" and seat.kind not in ["milk","shake","juice","nut_milk","vitamin"]: continue
				if kind == "espresso" and seat.kind != kind: continue
				var cup: Node3D = room.cafe_stock.large[n] if kind == "large" else room.cafe_stock[seat.id][seat.unit]
				n += 1
				seat.glass = cup
				items.append(cup)
				parents.append(trays[seat.tray])
				targets.append(trays[seat.tray].to_global(seat.offset))
				continue
			if seat.kind != ("pastry" if kind == "plate" else "tea"): continue
			var tray := trays[seat.tray]
			for key in (["saucer","glass"] if kind == "tea" else ["plate"]):
				var item: Node3D = room.cafe_stock[key][n]
				seat[key] = item
				items.append(item)
				parents.append(tray)
				targets.append(tray.to_global(seat.offset)+Vector3.UP*(.007 if key=="glass" else 0.))
			n += 1
	if kind == "tea":
		items.append(sugar_bowl)
		parents.append(trays[0])
		targets.append(trays[0].to_global(Vector3.UP*.012))
	if kind == "espresso":
		items.append(room.cafe_stock.measure)
		parents.append(self)
		targets.append(work[0]+Vector3(0,0,.42))
	var batch := Node3D.new()
	add_child(batch)
	batch.global_position = shelf.global_position+Vector3.BACK*.91
	for i in items.size():
		var item := items[i]
		if kind != "bowls" and item != sugar_bowl: remember(item)
		item.reparent(batch)
		var at := Vector3(0,i*.035,0)
		if kind == "bowls":
			at = item.get_meta("batch_offset")
			await move(item,item.global_position+Vector3.UP*.04,.15)
		if kind == "large": at = Vector3((i%4-1.5)*.115,0,(i/4-1)*.12)
		if kind == "espresso": at = Vector3((i%3-1)*.16,0,(i/3-1)*.16)
		if kind == "plate": at = Vector3((i/4-1.5)*.18,(i%4)*.014,0)
		if kind == "tea": at = Vector3(0,0,.13) if item == sugar_bowl else Vector3((i/2-1.5)*.15,.008*(i%2),0)
		if kind == "espresso":
			await move(item,item.global_position+Vector3.UP*.103,.18)
		await move(item,item.global_position+Vector3.BACK*.64+Vector3.UP*.045,.23)
		await move(item,batch.to_global(at),.18)
	await move(batch,batch.global_position+Vector3.BACK*.26,.24)
	await doors(left,right,false)
	await carry(batch,work[0]+Vector3(0,.28,-.38),.53,Vector3(-.72,.62,.65),1.45)
	# Unstack from the top. Tea sets travel side by side, saucer first.
	for j in items.size():
		var i := j if kind == "tea" else items.size()-1-j
		var item := items[i]
		item.reparent(parents[i])
		shot(targets[i],Vector3(0,.6,-.84))
		if kind == "tea" and item != sugar_bowl and i%2 == 0:
			var cup := items[i+1]
			cup.reparent(item)
			await move(item,targets[i]+Vector3.UP*.17,.25)
			cup.reparent(batch)
		else:
			await move(item,targets[i]+Vector3.UP*.17,.25)
		await move(item,targets[i],.19)
	batch.queue_free()

func station(i: int, hot_drink: bool, device := "samovar") -> void:
	var tray := trays[i]
	var dest: Vector3
	if device == "blender" or device == "milk_dispenser":
		dest = room.get_node(device).global_position+Vector3(.377 if device=="blender" else .408,.003,.045)
		dest.z = room.get_node(device).get_meta("tray_center_z")+.045
	elif hot_drink:
		# Espresso machine and samovar share the counter slot between them.
		var samovar: Node3D = room.get_node("samovar")
		dest = samovar.global_position+Vector3(-.46,.003,.052)
		dest.z = samovar.get_meta("tray_center_z")+.052
	else:
		var cabinet: Node3D = room.food_storage.pastry0
		dest = cabinet.global_position+Vector3(-.235,.913,.36)
	shot(tray.global_position,Vector3(0,.64,.91))
	await move(tray,tray.global_position+Vector3.UP*.31)
	if tray.global_position.z < -14.5:
		await move(tray,tray.global_position+Vector3.BACK*1.14)
	else:
		await tween().tween_property(tray,"rotation:y",PI*.5,.4).finished
	# Approach the empty counter slot straight from the aisle, clear of the machines.
	await carry(tray,dest+Vector3(0,.19,.91),.16,Vector3(0,.69,1.04),1.48)
	await carry(tray,dest+Vector3.UP*.15,.02,Vector3(0,.58,.9),.63)
	await move(tray,dest)
	if not hot_drink:
		shot(Vector3(10.36,1.05,-14.65),Vector3(.34,.28,2.1))
		await doors(room.case_doors[0],room.case_doors[1],true)

func return_tray(i: int, from_case: bool) -> void:
	if from_case:
		shot(Vector3(10,1.05,-14.65),Vector3(0,.18,2.1))
		await doors(room.case_doors[0],room.case_doors[1],false)
	var tray := trays[i]
	shot(tray.global_position,Vector3(0,.46,.88))
	await move(tray,tray.global_position+Vector3.UP*.25)
	await carry(tray,tray.global_position+Vector3.BACK*.91,.02,Vector3(0,.58,.9),.6)
	await tween().tween_property(tray,"rotation:y",0.,.36).finished
	await carry(tray,work[i]+Vector3.UP*.17,.18,Vector3(0,.65,.95),1.4)
	await move(tray,work[i])

# Use the selected release's models, including on clients whose kitchen
# predates these pastries. Keep all four portions stocked between orders.
func stock_downloaded_pastries(entries: Array) -> void:
	for row in CafeContent.items:
		if row.kind != "pastry" or not row.has("shelf_x"): continue
		if not entries.any(func(entry): return entry.Id == row.Id): continue
		var display := room.get_node("PastryDisplay") as Node3D
		var shelves := display.find_children("Chilled shelf*","MeshInstance3D",true,false)
		shelves.sort_custom(func(a,b): return a.position.y < b.position.y)
		var middle := shelves[1] as MeshInstance3D
		var y := display.to_local(middle.to_global(Vector3.UP*middle.get_aabb().end.y)).y+.001
		for old in room.pastry_samples.get(row.Id,[]): old.queue_free()
		room.pastry_samples[row.Id] = []
		for unit in 4:
			var item := CafeContent.model(row.Id)
			display.add_child(item)
			item.position = Vector3(row.shelf_x,y,(1.5-unit)*.15)
			item.rotation.y = unit*1.77
			room.pastry_samples[row.Id].append(item)

func pastry(seat: Dictionary) -> void:
	var cake: Node3D = room.pastry_samples[seat.id][seat.unit]
	seat.pastry = cake
	remember(cake)
	var tray := trays[seat.tray]
	var dest: Vector3 = seat.plate.global_position+Vector3.UP*.009
	var edge := Vector3(cake.global_position.x,cake.global_position.y+.057,-14.37)
	shot(cake.global_position,Vector3(0,.105,.76+seat.unit*.15))
	await move(cake,cake.global_position+Vector3.UP*.05,.2)
	await move(cake,edge,.57)
	if seat.id in ["sugar_donut","cocoa_donut"]:
		shot(edge+Vector3.UP*.016,Vector3(.035,.145,.215))
		if not replaying: await get_tree().create_timer(.65).timeout
	cake.reparent(tray)
	# Round the outer edge of the open glass door before approaching the counter.
	var corner := room.get_node("PastryDisplay").global_position as Vector3
	corner += Vector3(.84,1.14,1.46)
	await carry(cake,corner,.12,Vector3(0,.35,.86),.72)
	await move(cake,Vector3(dest.x,corner.y,corner.z),.29)
	await carry(cake,dest+Vector3.UP*.14,.08,Vector3(.1,.36,.71),.67)
	await move(cake,dest,.34)

func brew() -> void:
	var pot := room.get_node("samovar").find_child("Teapot",true,false) as Node3D
	remember(pot)
	var rest := pot.global_position
	shot(rest+Vector3(.13,.08,0),Vector3(0,.39,.66))
	# The attached pot has its origin above the base and to the left of center.
	var lift := tween().set_parallel()
	lift.tween_property(pot,"global_position",rest+Vector3.UP*.13,.55)
	lift.tween_property(pot,"rotation:y",-PI/2,.55)
	await lift.finished
	await move(pot,rest+Vector3(-.41,.12,0))
	# Keep all glass positions stable on screen as the pot moves between them.
	shot(trays[0].global_position+Vector3.UP*.075,Vector3(-.49,.62,.48))
	for i in tea_count:
		var seat := seats[i]
		var glass: Node3D = seat.glass
		var liquid := MeshInstance3D.new()
		var shape := CylinderMesh.new()
		shape.top_radius = .026
		shape.bottom_radius = .024
		shape.height = .001
		var mat := StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.render_priority = -1 # Draw the tea before the transparent glass.
		mat.roughness = .19
		mat.albedo_color = Color("#520907e8")
		shape.material = mat
		liquid.mesh = shape
		glass.add_child(liquid)
		liquid.visible = false
		liquid.position.y = .01
		temporary.append(liquid)
		seat.liquid = liquid
		var mouth := glass.global_position+Vector3.UP*.166
		var angle := .69
		var tilted := Basis(Vector3.UP,-PI/2)*Basis(Vector3.BACK,angle)
		var pivot := mouth-tilted*Vector3(-.127,.041,0)
		await move(pot,pivot,.66)
		await tween().tween_property(pot,"rotation:z",angle,.4).finished
		await fill(seat,mouth,.001,.025)
		await tween().tween_property(pot,"rotation:z",0.,.34).finished
	await move(pot,rest+Vector3(-.41,.12,0))
	await carry(pot,rest+Vector3.UP*.13,.08,Vector3(.04,.33,.62),.65)
	var lower := tween().set_parallel()
	lower.tween_property(pot,"rotation:y",0.,.5)
	lower.tween_property(pot,"global_position",rest,.5)
	await lower.finished

func hot_water() -> void:
	var samovar: Node3D = room.get_node("samovar")
	var lever := samovar.find_child("Tap",true,false) as Node3D
	# The GLB centers Tap on its slanted grip. Rotate around its lower pin.
	var pin := Vector3(0,.209,.139)
	var mouth := samovar.to_global(Vector3(0,.182,.151))
	var rest := lever.transform
	var turn := func(angle: float):
		lever.transform = Transform3D(Basis(Vector3.RIGHT,angle),pin)*Transform3D(Basis.IDENTITY,-pin)*rest
	remember(lever)
	var tray_center := trays[0].global_position
	var overview := view(tray_center.lerp(mouth,.4),Vector3(-.28,.6,.77))
	camera.global_transform = overview
	for i in tea_count:
		var seat := seats[i]
		var glass: Node3D = seat.glass
		var home := glass.global_position
		var under := mouth-Vector3.UP*.108
		await move(glass,home+Vector3.UP*.14,.26)
		await move(glass,under+Vector3.BACK*.19,.55)
		await tween().tween_property(camera,"global_transform",view(mouth,Vector3(-.18,.12,.41)),.35).finished
		await move(glass,under)
		GameAudio.effect("click")
		await tween().tween_method(turn,0.,.76,.26).finished
		await fill(seat,mouth,.025,.067)
		await tween().tween_method(turn,.76,0.,.22).finished
		await move(glass,under+Vector3.BACK*.19)
		await tween().tween_property(camera,"global_transform",overview,.35).finished
		await move(glass,home+Vector3.UP*.12,.57)
		await move(glass,home,.28)

func fill(seat: Dictionary, mouth: Vector3, low: float, high: float) -> void:
	var liquid: MeshInstance3D = seat.liquid
	liquid.show()
	var stream := MeshInstance3D.new()
	var shape := CylinderMesh.new()
	shape.top_radius = .0036
	shape.bottom_radius = .0028
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#b5dee5") if low>.01 else Color("#731109")
	shape.material = material
	stream.mesh = shape
	add_child(stream)
	GameAudio.effect("samovar" if low>.01 else "tea_pour")
	var bubbles: Array[MeshInstance3D] = []
	if low > .01:
		var bead := SphereMesh.new()
		bead.radius = .00135
		bead.height = .0027
		bead.radial_segments = 8
		bead.rings = 4
		var foam := StandardMaterial3D.new()
		foam.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		foam.albedo_color = Color("fff3c799")
		foam.roughness = .12
		bead.material = foam
		for i in 20:
			var bubble := MeshInstance3D.new()
			bubble.mesh = bead
			seat.glass.add_child(bubble)
			bubbles.append(bubble)
	var pour := tween()
	pour.tween_method(func(h: float):
		for i in bubbles.size():
			var phase := fposmod(i*.618+(h-low)*(48.+i%5*5.),1.)
			var radius := .004+.0024*(i%6)
			bubbles[i].position = Vector3(radius*cos(i*2.4),.01+h*phase,radius*sin(i*2.4))
			bubbles[i].scale = Vector3.ONE*(.45+.84*phase)

		liquid.mesh.height = h
		liquid.position.y = .009+h*.5
		var surface: Vector3 = seat.glass.global_position+Vector3.UP*(.009+h)
		shape.height = mouth.y-surface.y
		stream.global_position = (mouth+surface)*.5
	,low,high,.86)
	if low>.01:
		pour.parallel().tween_property(liquid.mesh.material,"albedo_color",Color("#86190cce"),.86)
	await pour.finished
	for bubble in bubbles: bubble.queue_free()
	stream.queue_free()

func prepare_table() -> void:
	var surface := table.find_child("Honed quartzite*",true,false) as MeshInstance3D
	var top := (surface.global_transform*surface.get_aabb()).end.y
	tabletop = top+.002

const LOWER_LEVEL := .211
const NORMAL_TOP := .841
const FOUR_TRAY_TOP := 1.141

func raise_cart() -> void:
	# The mesh vertices are in cart coordinates. Extend only the posts,
	# keeping their bottom ends anchored above the wheels.
	var rise := FOUR_TRAY_TOP-NORMAL_TOP
	for part: MeshInstance3D in cart.find_children("*","MeshInstance3D",true,false):
		var bounds := part.get_aabb()
		if part.name.begins_with("Upright"):
			remember(part)
			var stretch := rise/bounds.size.y
			part.scale.y += stretch
			part.position.y -= bounds.position.y*stretch
		elif bounds.position.y > .8:
			remember(part)
			part.position.y += rise

func bring_cart() -> void:
	prepare_shelves()
	shot(cart.global_position+Vector3.UP*.54,Vector3(1,.74,1.52))
	await room.service.drive(Vector3(9.28,0,-12.89),camera)
	await room.service.drive(Vector3(17.8,0,-12.89),camera)
	await tween().tween_property(cart,"rotation:y",PI,.55).finished

func prepare_shelves() -> void:
	if trays.size() == 4: raise_cart()
	var shelf := cart.find_child("Walnut shelf_001",true,false) as MeshInstance3D
	for i in range(1,trays.size()-1):
		var extra := shelf.duplicate() as Node3D
		shelf.get_parent().add_child(extra)
		extra.global_position.y -= shelf_y(0)-shelf_y(i)
		temporary.append(extra)

func shelf_y(i: int) -> float:
	var top := FOUR_TRAY_TOP if trays.size()==4 else NORMAL_TOP
	return top if trays.size()==1 else lerpf(top,LOWER_LEVEL,float(i)/(trays.size()-1))

func load_cart() -> void:
	if trays.size()==4:
		shot(cart.global_position+Vector3.UP*.66,Vector3(1.44,.32,1.84))
	else:
		shot(cart.global_position+Vector3.UP*.64,Vector3(1.46,1.02,1.54))
	for i in trays.size():
		var tray := trays[i]
		var entry := cart.to_global(Vector3(0,shelf_y(i),-.56))
		await move(tray,tray.global_position+Vector3.UP*.18)
		await move(tray,Vector3(entry.x,maxf(1.09,shelf_y(i)+.12),entry.z),.56)
		await move(tray,entry,.44)
		await move(tray,cart.to_global(Vector3(0,shelf_y(i),0)),.54)
		tray.reparent(cart)

func drive() -> void:
	var door: Vector3 = room.service.portals[1].world
	await room.service.drive(Vector3(12,0,-12.89),camera)
	await room.service.drive(Vector3(9.28,0,door.z),camera)
	await room.service.drive(Vector3(table.global_position.x,0,door.z),camera)
	await tween().tween_property(cart,"rotation:y",0.,.54).finished

func unload() -> void:
	var center := table.global_position
	center.y = tabletop
	shot(center,Vector3(-1.92,1.48,1.77))
	for i in trays.size():
		var tray := trays[i]
		tray.reparent(self)
		var entry := cart.to_global(Vector3(0,shelf_y(i),-.58))
		await move(tray,entry,.52)
		await move(tray,Vector3(entry.x,maxf(1.1,shelf_y(i)+.12),entry.z),.43)
		var x := 0. if trays.size()<3 or (trays.size()==3 and i==2) else (i%2-.5)*.695
		# Reserve the middle of the table for the tissue box, even for one tray.
		var row := i if trays.size() <= 2 else i/2
		var z := -.305 if row == 0 else .305
		var dest := center+Vector3(x,0,z)
		await move(tray,dest+Vector3.UP*.15,.64)
		await move(tray,dest)
		served += mini(4,seats.size()-served)
	shot(center,Vector3(0,1.65,1.05))
	interaction.setup(camera,seats)

func finish() -> void:
	await get_tree().process_frame
