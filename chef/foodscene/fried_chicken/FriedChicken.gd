extends "user://foodscene/shared/FryerMeals.gd"

func cook(id: String) -> void:
	match id:
		"cut_chicken": await joint_bird()
		"egg_wash": await beat_eggs()
		"dredge": await coat_chicken()
		"fry":
			await fry_batch(main,1,true)
			await pack_chicken()
		_: await super.cook(id)

func joint_bird() -> void:
	var board: Node3D = picked.CuttingBoard.node
	var knife: Node3D = picked.TableKnife.node
	var bird: Node3D = picked.Chicken.node
	await frame(PREP)
	await move_food(bird,board,Vector3.UP*.021,Vector3.ONE,false)
	main = FoodProps.group(self,PREP+Vector3(.32,.048,0))
	for i in 4:
		var piece := bird.get_node("Cut%d" % i) as Node3D
		var side := -1. if i%2 == 0 else 1.
		var joint := Vector3(side*(.039 if i < 2 else .003),.003,.045 if i < 2 else -.029)
		await cut_at(knife,bird.to_global(joint),side*.26 if i < 2 else 0.)
		await slide(piece,"position:x",piece.position.x+side*.035,.22)
		piece.reparent(main)
		await slide(piece,"position",Vector3(side*.053,0,.074 if i < 2 else -.060),.34)
	bird.hide()
	await return_item("TableKnife")
	await move_item("CuttingBoard",SINK,"سینک")
	await move_item("TableKnife",SINK+Vector3.UP*.05,"سینک")
	await pour_ingredient("Water",SINK+Vector3.UP*.24,SINK,.85,Color("#a8d7e5"))
	await return_item("TableKnife")
	await return_item("CuttingBoard")

func beat_eggs() -> void:
	await move_item("MarinadeBowl",PREP,"میز آماده‌سازی")
	var bowl: Node3D = picked.MarinadeBowl.node
	var center := bowl.global_position+Vector3.UP*.045
	await frame(center)
	var whites := surface_disc(bowl,Vector3.UP*.031,.080,.008,Color("#f8dea0"))
	whites.hide()
	var yolks: Array[Node3D] = []
	for i in eggs.size():
		var egg: Node3D = eggs[i].node
		await slide(egg,"global_position",center+Vector3(.09,.09,0),.38)
		await slide(egg,"global_position",center+Vector3(.09,.066,0),.12)
		game_audio.effect("crack")
		await slide(egg,"global_position",center+Vector3.UP*.14,.25)
		egg.hide()
		await pour_ingredient("Egg",center+Vector3.UP*.14,center,.32,Color("#ffce58"))
		whites.show()
		yolks.append(FoodProps.oval(bowl,Vector3((i-.5)*.064,.042,0),Vector3(.041,.024,.041),FoodProps.finish(Color("#ffac24"))))
	var whisk: Node3D = picked.Whisk.node
	for i in 18:
		await slide(whisk,"global_position",center+Vector3(.035*cos(i*.8),.025,.035*sin(i*.8)),.075)
		if i == 6:
			for yolk in yolks: yolk.hide()
			surface_disc(bowl,Vector3.UP*.042,.090,.012,Color("#ffbc35"))
	await return_item("Whisk")

func coat_chicken() -> void:
	await move_item("MixBowl",PREP+Vector3(0,0,-.30),"میز آماده‌سازی")
	var dry: Node3D = picked.MixBowl.node
	var center := dry.global_position+Vector3.UP*.066
	await frame(center)
	for kind in ["Breadcrumbs","FryingFlour"]:
		var bag: Node3D = picked[kind].node
		await slide(bag,"global_position",center+Vector3(.13,.17,0),.4)
		bag.get_node("Seal").hide()
		await slide(bag,"rotation:z",1.94,.28)
		var crumbs: bool = kind == "Breadcrumbs"
		await pour_ingredient(kind,bag.to_global(Vector3.UP*.137),center,.85 if crumbs else .32,Color("#dca957") if crumbs else Color("#fff4d3"))
		await slide(bag,"rotation:z",0.,.26)
		await return_item(kind)
		if crumbs: surface_disc(dry,Vector3.UP*.06,.093,.012,Color("#dfb674"))
	for kind in ["Paprika","BlackPepper","Salt"]:
		await season(kind,center,1.9)
	var whisk: Node3D = picked.Whisk.node
	for i in 12:
		await slide(whisk,"global_position",center+Vector3(.04*cos(i),.022,.04*sin(i)),.08)
	await return_item("Whisk")
	var wet: Vector3 = picked.MarinadeBowl.node.global_position+Vector3.UP*.054
	await frame((wet+center)*.5)
	for piece: Node3D in main.get_children():
		var rest := piece.position
		await slide(piece,"global_position",wet+Vector3.UP*.14,.32)
		await slide(piece,"global_position",wet,.25)
		await slide(piece,"rotation:x",PI,.27)
		await slide(piece,"global_position",wet+Vector3.UP*.14,.25)
		await slide(piece,"global_position",center+Vector3.UP*.14,.24)
		await slide(piece,"global_position",center,.23)
		MealProps.bread_piece(piece)
		await slide(piece,"rotation:x",TAU,.36)
		await slide(piece,"global_position",center+Vector3.UP*.14,.25)
		await slide(piece,"position",rest,.37)

func pack_chicken() -> void:
	var box: Node3D = picked.ChickenBox.node
	var tray: Node3D = picked.ServingTray.node
	await move_food(box,tray,Vector3(-.133,.033,-.061),Vector3.ZERO,false)
	await frame(box.global_position)
	await slide(box.get_node("Lid"),"rotation:x",-1.72,.4)
	var pieces := main.get_children()
	for i in pieces.size():
		var piece := pieces[i] as Node3D
		piece.reparent(box)
		var spot := Vector3((i%2-.5)*.099,.044+floori(i/2.)*.064,-.018 if i < 2 else 0.)
		await slide(piece,"position",spot+Vector3.UP*.15,.34)
		await slide(piece,"position",spot,.26)

func plate() -> void:
	var tray: Node3D = picked.ServingTray.node
	await frame(tray.global_position)
	await move_food(picked.MiniBun.node,tray,Vector3(.033,.033,-.083),Vector3.ZERO,false)
	await move_food(picked.Slaw.node,tray,Vector3(.181,.033,-.086),Vector3.ZERO,false)
