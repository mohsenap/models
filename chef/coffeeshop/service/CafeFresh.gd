extends Node3D

const MACHINES := {"apple":"apple_juicer","carrot":"carrot_juicer","orange":"orange_reamer","pomegranate":"pomegranate_press"}
const COLORS := {"apple":"e9bb54","carrot":"fc730c","orange":"ffb71c","pomegranate":"ac1439",
	"pistachio":"d4e5ac","dates":"d8ad78","nuts":"c8d887","pine":"ffea96"}
const RECIPES := {
	"dates":"موز، شیر، خرمای بدون هسته، گردو و عسل",
	"nuts":"موز، شیر، پسته، بادام هندی و بستنی وانیلی",
	"pine":"موز، شیر، حلقهٔ کمپوت آناناس و بستنی وانیلی"
}
const BLENDS := {
	"gold":{"ice":"saffron","label":"بستنی زعفرانی، پودر بادام و گل محمدی","powders":["efd5a1","cb4566"],"base":"ffcd68","rim":"874255"},
	"cocoa":{"ice":"chocolate","label":"بستنی شکلاتی، پودر فندق و کاکائو","powders":["c88d57","612d23"],"base":"a76344","rim":"472842"},
	"emerald":{"ice":"pistachio","label":"بستنی پسته‌ای، پودر پسته و هل","powders":["91ad39","d8bc8a"],"base":"bfd37e","rim":"106358"},
	"island":{"ice":"mango","label":"بستنی انبه، پودر نارگیل و زنجبیل","powders":["fff9ed","d69a36"],"base":"ffad49","rim":"126488"}
}
const POWDER_NAMES := {
	"efd5a1":"پودر بادام", "cb4566":"گل محمدی",
	"c88d57":"پودر فندق", "612d23":"کاکائو",
	"91ad39":"پودر پسته", "d8bc8a":"هل",
	"fff9ed":"پودر نارگیل", "d69a36":"زنجبیل"
}

func label_powder(cup: Node3D, tone: String) -> void:
	var plaque: Node3D = props.group(cup,Vector3(0,.028,.033))
	# Tilt the front plate toward the camera above the worktop.
	plaque.rotation.x = -.105
	var border := BoxMesh.new()
	border.size = Vector3(.057,.025,.002)
	props.piece(plaque,border,Vector3.ZERO,"d8a44f")
	var paper := BoxMesh.new()
	paper.size = Vector3(.054,.022,.001)
	props.piece(plaque,paper,Vector3.BACK*.0014,"fff2d6")
	var caption := Label3D.new()
	caption.name = "PowderLabel"
	caption.text = POWDER_NAMES[tone]
	caption.font = preload("res://Assets/Fonts/Vazirmatn/Vazirmatn.ttf")
	caption.font_size = 64
	caption.text_direction = TextServer.DIRECTION_RTL
	caption.language = "fa"
	caption.outline_size = 0
	caption.modulate = Color("123936")
	caption.pixel_size = minf(.000225,.049/caption.font.get_string_size(caption.text,HORIZONTAL_ALIGNMENT_LEFT,-1,64).x)
	caption.position = Vector3(0,.0007,.0024)
	plaque.add_child(caption)

var powders := {}
var slices: Node3D
var flow: Node3D
var props: Node3D
var milk: Node3D
var board: Node3D
var stock: Node3D
var pantry: Node3D
var portions: Array[Node3D] = []
var toppings: Array[Node3D] = []
var can: Node3D
var honey: Node3D
var can_lid: Node3D

var bins := {}
var ice := {}
var cold_box: Node3D
var fruit_bins := {}
var pineapple: Array[Node3D] = []
var rings: Array[Node3D] = []
var servings := 0
var milk_supply: Node3D

func prepare(service: Node3D, desserts: Node3D, orders: Array) -> void:
	flow = service
	props = desserts
	milk = service.dairy
	board = props.group(self,Vector3(17.8,.925,-10.28))
	var slab := BoxMesh.new()
	slab.size = Vector3(.43,.018,.29)
	props.piece(board,slab,Vector3.DOWN*.009,"b67b45")
	var counts := {}
	if flow.shakes: counts.banana = flow.shakes
	var dry: Array[String] = []
	var chilled := {}
	var vitamins := 0
	var pistachio_milk := false
	var bowls := 0
	for seat in orders:
		var key: String = seat.id
		if seat.kind == "juice":
			counts[key] = counts.get(key,0)+(4 if key=="carrot" else 2)
			continue
		if seat.kind == "nut_milk":
			pistachio_milk = true
			if not dry.has("pistachio"): dry.append("pistachio")
			continue
		counts.banana = counts.get("banana",0)+1
		vitamins += 1
		if seat.kind == "bowl":
			bowls += 1
			for tone in BLENDS[key].powders: powders[tone] = null
		var nuts: Array = {"dates":["date","walnut"],"nuts":["pistachio","cashew"],"pine":[]}.get(key,["walnut","pistachio","cashew"])
		for nut in nuts:
			if not dry.has(nut): dry.append(nut)
		if key == "pine" or seat.kind == "bowl": servings += 1
		if key != "dates":
			var flavor: String = BLENDS[key].ice if seat.kind == "bowl" else "vanilla"
			chilled[flavor] = chilled.get(flavor,0)+(2 if seat.kind=="bowl" else 1)
	var fridge: Node3D = flow.room.get_node("PastryIngredientFridge")
	stock = props.group(fridge.find_child("FridgeShelf_3_L",true,false),Vector3(0,.006,.02))
	flow.temporary.append(stock)
	var index := 0
	for key in counts:
		fruit_bins[key] = []
		var long: bool = key in ["carrot","banana"]
		var start := Vector3((index%3-1)*.233,0,(index/3-.5)*.216)
		for j in counts[key]:
			var pos := Vector3(0,(j/3)*.048,(j%3-1)*.065) if long else Vector3((j%2-.5)*.096,(j/4)*.096,((j/2)%2-.5)*.096)
			fruit_bins[key].append(asset(key,stock,start+pos))
		index += 1
	if vitamins or flow.shakes or pistachio_milk:
		milk_supply = asset("milk",stock,Vector3(.24,0,.108))
	if flow.shakes:
		milk.bottle = milk_supply
		milk.fruit.clear()
		for i in flow.shakes: milk.fruit.append(fruit_bins.banana.pop_back())
	var description := PackedStringArray()
	for key in counts:
		var title: String = {"apple":"سیب","carrot":"هویج","orange":"پرتقال","pomegranate":"انار","banana":"موز"}[key]
		description.append(flow.DIGITS[counts[key]]+" "+title)
	if vitamins or flow.shakes or pistachio_milk: description.append("شیر")
	flow.task("برداشتن "+"، ".join(description),"order_fruit" if counts.has("carrot") else "order_cold",props.fetch.bind(stock,Vector3(15.47,.906,-10.67),true),true)
	if dry or vitamins:
		var shelf: Node3D = flow.room.food_storage.pastry2.find_child("BasecabinetShelfSocket1",true,false)
		pantry = props.group(shelf,Vector3(0,.009,0))
		flow.temporary.append(pantry)
		for j in dry.size():
			fill_bin(dry[j],Vector3((j%2-.5)*.19,0,(j/2-.5)*.19))
		if bowls or dry.has("date"): honey = asset("honey",pantry,Vector3(.28,0,-.106))
		var index_powder := 0
		for tone in powders:
			var cup: Node3D = props.group(pantry,Vector3(-.32+(index_powder%2)*.074,0,(index_powder/2-1.5)*.084))
			props.cone(cup,.028,.029,.035,.056,"215459")
			props.cone(cup,.056,.036,.036,.004,"e5b05c")
			props.ball(cup,Vector3.UP*.058,.033,tone).scale.y = .3
			label_powder(cup,tone)
			powders[tone] = cup
			index_powder += 1
		if vitamins: build_can(vitamins)
		flow.task("مواد ویتامینه و نوشیدنی‌ها" if vitamins else "برداشتن مغز پسته","order_pantry" if vitamins else "pistachio_stock",props.fetch.bind(pantry,Vector3(19.97,.906,-10.59),false),true)
		if vitamins: flow.task("آماده‌سازی آناناس کمپوتی","order_pine",prepare_pine,true)
	if chilled:
		flow.task("آماده‌سازی بستنی ویتامینه‌ها","order_ice",collect_ice.bind(chilled),true)
	if bowls:
		slices = props.group(board,Vector3.ZERO)

func plan(orders: Array) -> void:
	var rinse_needed: bool = flow.shakes > 0
	for seat in orders:
		var name_tag: String = seat.name+" "+flow.DIGITS[seat.unit+1]+" • "
		if seat.kind == "juice":
			flow.task(name_tag+"آماده‌سازی میوه","prep_"+seat.id,cut_fruit.bind(seat.id))
			flow.task(name_tag+"آب‌گیری و سرو","press_"+seat.id,juice.bind(seat))
			continue
		if rinse_needed: flow.task("آبکشی پارچ","vit_rinse",rinse)
		rinse_needed = true
		if seat.kind == "nut_milk":
			flow.task(name_tag+"ریختن مغز پسته در پارچ","pistachio_mix",load_pistachios)
			flow.task(name_tag+"افزودن شیر سرد و مخلوط کردن","pistachio_spin",milk.blend.bind(Color(COLORS.pistachio)))
			flow.task(name_tag+"تزیین با پستهٔ خردشده","pistachio_serve",serve_pistachio.bind(seat))
			continue
		flow.task(name_tag+"پوست گرفتن موز","banana_peel",start_banana)
		if seat.kind == "bowl":
			var recipe: Dictionary = BLENDS[seat.id]
			flow.task(name_tag+"برش موز","bowl_cut",milk.cut.bind(0,slices))
			flow.task(recipe.label,"bowl_"+seat.id,blend_ingredients.bind(recipe))
			flow.task(name_tag+"افزودن شیر و مخلوط کردن","vit_spin",milk.blend.bind(Color(recipe.base),true,seat.id))
			flow.task(name_tag+"ریختن معجون","bowl_start",pour_bowl.bind(seat))
			flow.task(name_tag+"موز، آناناس و سه مغز","bowl_fruit",layer_fruit.bind(seat))
			flow.task(name_tag+"پودر مخصوص و عسل","bowl_finish",finish_bowl.bind(seat))
			flow.task(name_tag+"خامه، شکلات، اسمارتیز و حلقهٔ آناناس","vit_crown",finish_vitamin.bind(seat))
			continue
		flow.task(name_tag+"برش موز","banana_cut",milk.cut.bind(0))
		flow.task(RECIPES[seat.id],"pine_ready" if seat.id=="pine" else "vit_"+seat.id,add_mix.bind(seat.id))
		if seat.id != "dates": flow.task(name_tag+"اسکوپ وانیلی","ice_ready",vanilla)
		flow.task(name_tag+"مخلوط کردن","vit_spin",milk.blend.bind(Color(COLORS[seat.id]),false,seat.id))
		flow.task(name_tag+"تزیین و سرو","vit_serve",serve.bind(seat))
		flow.task(name_tag+"خامه، شکلات، اسمارتیز و حلقهٔ آناناس","vit_crown",finish_vitamin.bind(seat))

func load_pistachios() -> void:
	milk.remaining = 1
	milk.bottle = milk_supply
	await milk.open_blender()
	await add_mix("pistachio")

func serve_pistachio(seat: Dictionary) -> void:
	await serve(seat)
	var glass: Node3D = seat.glass
	var garnish: Node3D = props.group(glass,Vector3.ZERO)
	flow.temporary.append(garnish)
	var fall: Tween = flow.tween().set_parallel()
	for i in 36:
		var chip: Node3D = props.ball(garnish,Vector3.ZERO,.0024,["739132","bad264","d9cd89"][i%3])
		chip.scale = Vector3(1.35,.55,.84)
		chip.rotation.y = i*1.72
		var point := Vector3.RIGHT.rotated(Vector3.UP,i*2.4)*(.031*sqrt(i/36.))
		point.y = .129
		chip.global_position = glass.global_position+point+Vector3.UP*.083
		fall.tween_property(chip,"global_position",glass.global_position+point,.24).set_delay(i*.018)
	await fall.finished

func start_banana() -> void:
	milk.remaining = 1
	milk.bottle = milk_supply
	milk.fruit.clear()
	milk.fruit.append(fruit_bins.banana.pop_back())
	await milk.peel(0)

func asset(key: String, parent: Node3D, at: Vector3) -> Node3D:
	if key == "apple":
		var fruit: Node3D = props.group(parent,at)
		apple_mesh(fruit,false)
		props.rod(fruit,Vector3.UP*.063,Vector3(.005,.086,.002),.0019,"56351b")
		return fruit
	var item := CafeContent.model(key)
	if key == "walnut":
		for part: MeshInstance3D in item.find_children("*","MeshInstance3D",true,false):
			var skin := part.get_active_material(0) as StandardMaterial3D
			skin.vertex_color_use_as_albedo = true
			skin.vertex_color_is_srgb = true
	parent.add_child(item)
	item.position = at
	return item

# Both pieces follow the same lobed profile, including the stem and blossom dimples.
func apple_point(t: float, angle: float) -> Vector3:
	var h := -cos(t)
	var lobe := cos(5.*angle)
	var radius := .039*sin(t)*(1.+.115*h+.021*lobe)
	var y := .036+.04*h-.014*pow(maxf(h,0.),13.)+.009*pow(maxf(-h,0.),10.)
	y += .002*lobe*sin(t)*h*h
	return Vector3(radius*cos(angle),y,radius*sin(angle))

func apple_mesh(parent: Node3D, cut: bool) -> void:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := 40 if cut else 80
	var center := Vector3.UP*.036 if cut else Vector3.ZERO
	for i in 41:
		var t := PI*i/40.
		for j in count+1:
			var a := PI*(j/40.-.5)
			var p := apple_point(t,a)
			var stripe := sin(a*23.+t*.8)+.5*sin(a*37.-t*1.7)
			var blush := clampf(.43+.28*cos(a*3.+t)+.11*stripe+.12*sin(7.*a),0.,1.)
			var color := Color("8c1017").lerp(Color("ef3821"),blush)
			color = color.lerp(Color("ffbe51"),pow(absf(cos(t)),6.)*.78)
			if (i*37+j*17)%47 == 1: color = color.lightened(.23)
			mesh.set_color(color)
			mesh.add_vertex(p-center)
			if not i or not j: continue
			var n := i*(count+1)+j
			for k in [n-count-2,n-count-1,n,n-count-2,n,n-1]: mesh.add_index(k)
	if cut:
		mesh.set_smooth_group(1)
		var face_vertex := 0
		for side in [-1.,1.]:
			for i in 40:
				var p := apple_point(PI*i/40.,side*PI*.5)-center
				var q := apple_point(PI*(i+1)/40.,side*PI*.5)-center
				for point in [Vector3.ZERO,p*.96,q*.96,p*.96,p,q,p*.96,q,q*.96]:
					mesh.set_color(Color("dc3020") if point == p or point == q else (Color("e7ce8c") if point == Vector3.ZERO else Color("fff6d3")))
					mesh.add_vertex(point)
					mesh.add_index((count+1)*41+face_vertex)
					face_vertex += 1
			var seed: Node3D = props.ball(parent,Vector3(0,.002,side*.005),.0023,"592b13")
			seed.scale = Vector3(.55,1.9,.86)
			seed.rotation.x = side*.37
	mesh.generate_normals()
	var skin := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = .36
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	skin.mesh = mesh.commit()
	skin.material_override = mat
	parent.add_child(skin)

func chop(at: Vector3, strokes: int, step: float) -> void:
	var knife: Node3D = milk.knife
	await flow.carry(knife,at+Vector3.UP*.21,.19,Vector3(.1,.32,.5),.66)
	knife.rotation.z = -PI*.5
	var contact := at-knife.global_basis*Vector3(knife.get_meta("cutting_edge"))
	flow.shot(at,Vector3(.16,.33,.41))
	for i in strokes:
		var p := contact+Vector3.RIGHT*(i-(strokes-1)*.5)*step
		await flow.move(knife,p+Vector3.UP*.115,.14)
		await flow.move(knife,p,.15)
		GameAudio.effect("place")
		await flow.move(knife,p+Vector3.UP*.12,.16)
	knife.rotation.z = 0
	await flow.move(knife,board.to_global(Vector3(.18,0,0)))

func half_fruit(key: String, at: Vector3) -> Node3D:
	var half: Node3D = props.group(board,at)
	var skin := SphereMesh.new()
	skin.is_hemisphere = true
	skin.radius = .043
	skin.height = .043
	var orange := key == "orange"
	props.piece(half,skin,Vector3.ZERO,"ff8d0b" if orange else "a71939")
	props.cone(half,0,.042,.042,.002,"fff1c8")
	props.cone(half,-.001,.038,.038,.002,"ffae12" if orange else "faad96")
	for i in (10 if orange else 60):
		var axis := Vector3.RIGHT.rotated(Vector3.UP,i*2.4 if not orange else i*TAU/10.)
		if orange:
			props.rod(half,Vector3.DOWN*.002,axis*.039+Vector3.DOWN*.002,.00085,"fff1be")
		else:
			props.ball(half,axis*sqrt(i/60.)*.035+Vector3.DOWN*.002,.0037,"ac0027" if i%3 else "e51341")
	return half

func cut_fruit(key: String) -> void:
	portions.clear()
	for i in (4 if key=="carrot" else 2):
		var fruit: Node3D = fruit_bins[key].pop_back()
		var at := Vector3(-.06,0,.025)
		await flow.carry(fruit,board.to_global(at),.13,Vector3(.08,.38,.38),.62)
		var carrot := key == "carrot"
		var apple := key == "apple"
		await chop(board.to_global(at),4 if carrot else 1,.05 if carrot else .018)
		fruit.hide()
		if apple:
			var split: Tween = flow.tween().set_parallel()
			for j in 2:
				var half: Node3D = props.group(board,at+Vector3.UP*.036)
				apple_mesh(half,true)
				half.rotation.y = PI*j
				portions.append(half)
				# Roll the cut faces upward as the two halves separate.
				var rest := Vector3(.146-j*.094,.040,(i-.5)*.108)
				split.tween_property(half,"rotation:z",-PI*.5,.34)
				split.tween_property(half,"position",rest,.46)
			await split.finished
			continue
		for j in (3 if carrot else 2):
			var part: Node3D
			var target := Vector3((j-1)*.091,.002,(i-1.5)*.054 if carrot else (i-.5)*.124)
			if carrot:
				part = milk.cylinder(.018,.049,Color("ff7624"))
				part.reparent(board,false)
				part.rotation.z = PI*.5
				target.y = .019
			else:
				part = half_fruit(key,at)
				part.rotation.z = PI
				target.y = .044
			part.position = at+Vector3.UP*target.y
			portions.append(part)
			await flow.move(part,board.to_global(target),.19)
	await flow.carry(milk.knife,milk.knife_rest,.23,Vector3(.13,.41,.58),.7)

func glass_fill(seat: Dictionary) -> MeshInstance3D:
	var liquid: MeshInstance3D = milk.cylinder(.036,.001,Color(COLORS[seat.id]))
	liquid.global_position = seat.glass.global_position+Vector3.UP*.008
	liquid.reparent(seat.glass)
	flow.temporary.append(liquid)
	return liquid

func juice(seat: Dictionary) -> void:
	var unit: Node3D = flow.room.get_node(MACHINES[seat.id])
	var glass: Node3D = seat.glass
	var home := glass.global_position
	var press: bool = seat.id in ["orange","pomegranate"]
	var mouth := unit.to_global(Vector3(0,.181 if press else .171,.136 if press else .149))
	var spot := unit.to_global(Vector3(0,.003,.163))
	await flow.move(glass,home+Vector3.UP*.22)
	await flow.carry(glass,spot+Vector3.BACK*.23,.37,Vector3(.13,.34,.58),1.25)
	await flow.move(glass,spot)
	var liquid := glass_fill(seat)
	var basket := Node3D.new()
	add_child(basket)
	basket.global_position = board.global_position
	for part in portions: part.reparent(basket)
	var plate := BoxMesh.new()
	plate.size = Vector3(.28,.011,.23)
	props.piece(basket,plate,Vector3.DOWN*.0055,"d8f1eb")
	await flow.carry(basket,unit.to_global(Vector3(-.193,.17,.46)),.4,Vector3(.13,.34,.57),1.14)
	await flow.move(basket,unit.to_global(Vector3(-.193,.013,.46)))
	for i in portions.size():
		var part := portions[i]
		var start := .001+.116*i/portions.size()
		var end := .001+.116*(i+1)/portions.size()
		var pour: Callable = milk.fill.bind(liquid,spot+Vector3.UP*.008,mouth,start,end,Color(COLORS[seat.id]))
		if press: await squeeze(unit,part,seat.id=="pomegranate",pour)
		else: await feed(unit,part,pour)
	basket.queue_free()
	await flow.move(glass,spot+Vector3.BACK*.23)
	await flow.carry(glass,home+Vector3.UP*.21,.31,Vector3(.14,.28,.46),1.1)
	await flow.move(glass,home)
	await milk.add_straw(glass,seat.utensil)

func feed(unit: Node3D, part: Node3D, pour: Callable) -> void:
	var plunger := unit.find_child("Plunger",true,false) as Node3D
	flow.remember(plunger)
	var home := plunger.global_position
	flow.shot(unit.to_global(Vector3(0,.29,0)),Vector3(.28,.27,.87))
	await flow.move(plunger,home+Vector3.UP*.205,.32)
	await flow.move(part,unit.to_global(Vector3(0,.46,.24)),.45)
	await flow.move(part,unit.to_global(Vector3(0,.45,0)),.22)
	GameAudio.effect("blender")
	var push: Tween = flow.tween().set_parallel()
	push.tween_property(part,"global_position",unit.to_global(Vector3(0,.286,0)),.48)
	push.tween_property(plunger,"global_position",home,.48)
	await get_tree().create_timer(.34).timeout
	flow.shot(unit.to_global(Vector3(0,.119,.165)),Vector3(.12,.105,.39))
	await pour.call()
	if push.is_running(): await push.finished
	part.hide()

func squeeze(unit: Node3D, part: Node3D, red: bool, pour: Callable) -> void:
	var cone := unit.find_child("Reamer",true,false) as Node3D
	flow.remember(cone)
	var top := unit.to_global(Vector3(0,.251,0))
	flow.shot(top-Vector3.UP*.024,Vector3(.29,.19,.68))
	await flow.move(part,top+Vector3.BACK*.18+Vector3.UP*.04,.32)
	await flow.tween().tween_property(part,"rotation:z",0.,.32).finished
	await flow.move(part,top+Vector3.UP*.029,.27)
	var spin: Tween = flow.tween().set_parallel()
	spin.tween_property(part,"global_position",top,.53)
	spin.tween_property(part,"scale:y",.63,.69)
	if red:
		var head := unit.find_child("PressHead",true,false) as Node3D
		var lever := unit.find_child("Lever",true,false) as Node3D
		flow.remember(head)
		flow.remember(lever)
		var rest := head.position
		var pivot := Vector3(0,.41,-.09)
		var original := lever.transform
		var tilt := func(a: float): lever.transform = Transform3D(Basis(Vector3.RIGHT,a),pivot)*Transform3D(Basis.IDENTITY,-pivot)*original
		spin.tween_method(tilt,0.,.45,.65)
		spin.tween_property(head,"position",rest+Vector3.DOWN*.056,.65)
		spin.chain().tween_method(tilt,.45,0.,.42)
		spin.parallel().tween_property(head,"position",rest,.42)
	else:
		spin.tween_property(cone,"rotation:y",TAU*4,1.1).from(0.)
		spin.tween_property(part,"rotation:y",.72,1.)
	await get_tree().create_timer(.26).timeout
	flow.shot(unit.to_global(Vector3(0,.18,.1)),Vector3(.23,.116,.52))
	await pour.call()
	if spin.is_running(): await spin.finished
	await flow.move(part,top+Vector3(.03,.036,.19),.29)
	part.hide()
	flow.shot(unit.to_global(Vector3(0,.14,.17)),Vector3(.12,.12,.43))

func nut(key: String, parent: Node3D, at: Vector3) -> Node3D:
	if key != "cashew": return asset(key,parent,at)
	var cashew: Node3D = props.group(parent,at)
	for n in 6:
		props.ball(cashew,Vector3.RIGHT.rotated(Vector3.UP,n*.58)*.007,.004,"ffe5ad")
	return cashew

func fill_bin(key: String, at: Vector3) -> void:
	var bowl: Node3D = props.group(pantry,at)
	bins[key] = bowl
	props.cone(bowl,.026,.057,.086,.052,"176964")
	props.cone(bowl,.053,.087,.087,.005,"d6a559")
	var tone: String = {"date":"522314","walnut":"905229","pistachio":"70942d","cashew":"cca86a"}[key]
	props.cone(bowl,.054,.084,.084,.005,tone)
	props.ball(bowl,Vector3.UP*.054,.084,tone).scale.y = .23
	# Keep a dense bed of kernels below the handfuls used for each serving.
	var count: int = {"date":50,"walnut":20,"pistachio":196,"cashew":108}[key]
	var sample := nut(key,bowl,Vector3.ZERO)
	for part: MeshInstance3D in sample.find_children("*","MeshInstance3D",true,false):
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = part.mesh
		batch.instance_count = count
		var local := sample.global_transform.affine_inverse()*part.global_transform
		for i in count:
			var r := sqrt((i+.5)/count)
			var pos := Vector3.RIGHT.rotated(Vector3.UP,i*2.4)*r*(.064 if key=="walnut" else .075)
			pos.y = .055+.019*sqrt(1.-r*r)+.003*sin(i*1.38)
			var rotation := Basis(Vector3.UP,i*1.71+sin(i*4.3))*Basis(Vector3.RIGHT,.32*sin(i))
			batch.set_instance_transform(i,Transform3D(rotation,pos)*local)
		var scatter := MultiMeshInstance3D.new()
		scatter.multimesh = batch
		scatter.material_override = part.material_override
		bowl.add_child(scatter)
	sample.queue_free()

func build_can(vitamins: int) -> void:
	can = props.group(pantry,Vector3(.28,0,.098))
	props.cone(can,.002,.058,.058,.004,"b0c1c6")
	props.ring(can,[Vector2(.058,0),Vector2(.058,.12),Vector2(.055,.12),Vector2(.055,.004)],"b0c1c6")
	props.ring(can,[Vector2(.059,.009),Vector2(.059,.092)],"df9821")
	props.ring(can,[Vector2(.0595,.048),Vector2(.0595,.074)],"286c51")
	var total := maxi(6,servings+vitamins)
	var pitch := minf(.011,.106/total)
	for i in total:
		var ring: Node3D = props.group(can,Vector3.UP*(.114-i*pitch))
		var h := pitch*.45
		props.ring(ring,[Vector2(.014,-h),Vector2(.048,-h),Vector2(.05,-h*.6),Vector2(.05,h*.6),Vector2(.048,h),Vector2(.014,h),Vector2(.013,h*.6),Vector2(.013,-h),Vector2(.014,-h)],"ffda58" if i%2 else "ffc947")
		rings.append(ring)
	can_lid = props.group(can,Vector3(0,.122,-.056))
	var cover: Node3D = props.cone(can_lid,0,.058,.058,.004,"c7d0d1")
	cover.position.z = .056
	var pull := TorusMesh.new()
	pull.inner_radius = .008
	pull.outer_radius = .011
	props.piece(can_lid,pull,Vector3(0,.004,.081),"f4f4ef")

func prepare_pine() -> void:
	var home := can.global_position
	await flow.carry(can,board.to_global(Vector3(-.12,0,0)),.18,Vector3(.16,.29,.45),.78)
	flow.shot(can.global_position+Vector3.UP*.131,Vector3(.14,.31,.41))
	GameAudio.effect("click")
	await flow.tween().tween_property(can_lid,"rotation:x",-1.98,.54).finished
	var plate: Node3D = props.group(self,Vector3(18.47,.906,-10.26))
	props.cone(plate,.011,.11,.129,.022,"28796f")
	flow.shot(can.global_position+Vector3.UP*.10,Vector3(.025,.31,.095))
	await get_tree().create_timer(.65).timeout
	for i in servings:
		var ring: Node3D = rings.pop_front()
		ring.reparent(self)
		await flow.move(ring,can.global_position+Vector3.UP*.24)
		for j in 3:
			var drip: Node3D = props.ball(self,ring.global_position+Vector3.RIGHT*(j-1)*.025,.003,"ffdd73")
			await flow.move(drip,drip.global_position+Vector3.DOWN*.125,.15)
			drip.queue_free()
		var cut_at := board.global_position+Vector3(.066,0,0)
		await flow.move(ring,cut_at+Vector3.UP*.008)
		await chop(cut_at,3,.023)
		ring.hide()
		var chunks: Node3D = props.group(self,cut_at+Vector3.UP*.01)
		for j in 10:
			var cube := BoxMesh.new()
			cube.size = Vector3(.026,.012,.018)
			var angle := j*TAU/10
			props.piece(chunks,cube,Vector3.RIGHT.rotated(Vector3.UP,angle)*.031,"ffda58").rotation.y = angle
		await flow.carry(chunks,plate.to_global(Vector3((i%2-.5)*.1,.03+.013*(i/4),((i/2)%2-.5)*.1)),.1,Vector3(.04,.31,.33),.47)
		pineapple.append(chunks)
	await flow.move(can,home)
	if servings: await flow.carry(milk.knife,milk.knife_rest,.22,Vector3(.13,.41,.58),.72)

func collect_ice(chilled: Dictionary) -> void:
	props.setup_lid()
	cold_box = props.group(self,props.freezer.to_global(Vector3(0,.45,.46)))
	var bin := BoxMesh.new()
	bin.size = Vector3(.49,.072,.336)
	props.piece(cold_box,bin,Vector3.UP*.036,"286679")
	await props.swing(-1.48)
	var index := 0
	for key in chilled:
		var tub := props.freezer.find_child("Tub_"+key,true,false) as MeshInstance3D
		var origin := tub.to_global(tub.get_aabb().get_center()+Vector3.UP*.082)
		var tool: Node3D = props.utensil(false)
		ice[key] = []
		for j in chilled[key]:
			tool.global_position = origin+Vector3.UP*.62
			flow.shot(origin,Vector3(.08,.91,-.28))
			await flow.move(tool,origin,.43)
			var color: String = props.COLORS[key]
			var scoop: Node3D = props.ball(tool,Vector3.ZERO,.032,color)
			await flow.move(tool,origin+Vector3.UP*.71,.38)
			var pos := cold_box.to_global(Vector3((index%6-2.5)*.077,.09+(index/24)*.065,((index/6)%4-1.5)*.076))
			await flow.carry(tool,pos,.19,Vector3(.09,.31,-.42),.59)
			scoop.reparent(cold_box)
			ice[key].append(scoop)
			index += 1
		tool.queue_free()
	await props.swing(0.)
	await flow.carry(cold_box,Vector3(16.34,.906,-10.26),.64,Vector3(.06,.57,.72),1.2)

func drop_piece(part: Node3D, at: Vector3, n: int) -> void:
	part.reparent(self)
	var dest := at+Vector3.DOWN*(.173-.003*(n%8))+Vector3.RIGHT.rotated(Vector3.UP,n*2.4)*.026
	await flow.move(part,dest,.19)
	milk.pieces.append(part)

func add_mix(key: String) -> void:
	var top: Vector3 = milk.mixer.to_global(Vector3(0,.369,0))
	toppings.clear()
	if key == "pine":
		var chunks: Node3D = pineapple.pop_back()
		await flow.carry(chunks,top+Vector3.UP*.09,.36,Vector3(.16,.29,.45),.98)
		for i in 9: await drop_piece(chunks.get_child(0),top,i)
		await flow.move(chunks,board.global_position+Vector3.UP*.009)
		toppings.append(chunks)
		return
	var ingredients: Array = {"dates":["date","walnut"],"nuts":["pistachio","cashew"],"pistachio":["pistachio"]}[key]
	for kind in ingredients:
		var bowl: Node3D = bins[kind]
		var home := bowl.global_position
		var batch: Node3D = props.group(bowl,Vector3.UP*.079)
		toppings.append(batch)
		for i in (4 if kind=="walnut" else (6 if key=="dates" else 13)):
			var offset := Vector3.RIGHT.rotated(Vector3.UP,i*2.4)*(.04*sqrt(i/13.))
			if kind == "walnut": offset = Vector3.RIGHT.rotated(Vector3.UP,i*PI*.5)*.032
			nut(kind,batch,offset)
		await flow.carry(bowl,top+Vector3(.069,.14,0),.32,Vector3(.14,.18,.46),.94)
		await flow.tween().tween_property(bowl,"rotation:z",1.24,.4).finished
		for piece in batch.get_children():
			if batch.get_child_count() <= (1 if kind == "walnut" else 2): break
			await drop_piece(piece,top,batch.get_child_count())
		await flow.tween().tween_property(bowl,"rotation:z",0.,.26).finished
		await flow.carry(bowl,home,.24,Vector3(.11,.35,.47),.62)
	if key == "dates":
		var cap := honey.find_child("Cap",true,false) as Node3D
		var rest := cap.global_position
		await flow.move(cap,rest+Vector3.UP*.045)
		cap.hide()
		var home := honey.global_position
		var mouth := top+Vector3.UP*.105
		await flow.carry(honey,mouth+Vector3(.095,.05,0),.28,Vector3(.12,.18,.46),.92)
		await flow.tween().tween_property(honey,"rotation:z",2.05,.42).finished
		var stream: Node3D = props.rod(self,honey.to_global(Vector3.UP*.1),top+Vector3.DOWN*.15,.0035,"f9a91a")
		await get_tree().create_timer(.92).timeout
		stream.queue_free()
		await flow.tween().tween_property(honey,"rotation:z",0.,.32).finished
		await flow.carry(honey,home,.26,Vector3(.12,.36,.51),.7)
		cap.show()
		await flow.move(cap,rest)

func vanilla() -> void:
	var scoop: Node3D = ice.vanilla.pop_back()
	var top: Vector3 = milk.mixer.to_global(Vector3(0,.369,0))
	await flow.carry(scoop,top+Vector3.UP*.096,.5,Vector3(.15,.32,.49),1.46)
	await drop_piece(scoop,top,4)

func blend_ingredients(recipe: Dictionary) -> void:
	var top: Vector3 = milk.mixer.to_global(Vector3(0,.369,0))
	for i in 2:
		var scoop: Node3D = ice[recipe.ice].pop_back()
		await flow.carry(scoop,top+Vector3.UP*.1,.38,Vector3(.14,.28,.45),.78)
		await drop_piece(scoop,top,i)
		scoop.global_position = top+Vector3((i-.5)*.066,-.128,0)
	for tone in recipe.powders:
		await sprinkle_powder(tone,milk.mixer,true)

func sprinkle_powder(tone: String, target: Node3D, blending: bool) -> void:
	var cup: Node3D = powders[tone]
	var home := cup.global_position
	if not flow.replaying:
		flow.shot(home+Vector3.UP*.1,Vector3(.012,.065,.155))
		await flow.move(cup,home+Vector3.UP*.079,.38)
		await get_tree().create_timer(.47).timeout
	var center := target.to_global(Vector3.UP*(.369 if blending else .081))
	await flow.carry(cup,center+Vector3(.066,.118,0),.26,Vector3(.09,.24,.39),.72)
	flow.shot(center,Vector3(.08,.27,.34))
	await flow.tween().tween_property(cup,"rotation:z",1.94,.3).finished
	var dust: Node3D = props.group(self if blending else target,Vector3.ZERO)
	dust.global_position = center
	# One instanced stream per pour. Settled grains remain on the dessert.
	var grains := MultiMesh.new()
	grains.transform_format = MultiMesh.TRANSFORM_3D
	grains.use_colors = true
	var grain := SphereMesh.new()
	grain.radial_segments = 6
	grain.rings = 2
	grain.radius = .00135
	grain.height = .0022
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = .92
	grain.material = mat
	grains.mesh = grain
	grains.instance_count = 960
	grains.visible_instance_count = 0
	var stream := MultiMeshInstance3D.new()
	stream.multimesh = grains
	stream.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dust.add_child(stream)
	var lip := dust.to_local(cup.to_global(Vector3.UP*.06))
	var landing := PackedVector3Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = tone.hex_to_int() + 42
	for i in grains.instance_count:
		var r := sqrt(rng.randf())
		var pos := Vector3.RIGHT.rotated(Vector3.UP,i*2.4)*r
		pos *= Vector3(.041,0,.041) if blending else Vector3(.086,0,.056)
		pos.y = -.108 if blending else .001+rng.randf()*.002
		landing.append(pos)
		grains.set_instance_color(i,Color(tone).darkened(rng.randf()*.25))
	var animate := func(time: float):
		var visible_count := mini(grains.instance_count,int(time*grains.instance_count))
		for i in visible_count:
			var t := minf(1.,(time-float(i)/grains.instance_count)/.33)
			var pos := lip.lerp(landing[i],t*t)
			pos.x += sin(i*1.73)*.006*sin(t*PI)
			var scale_factor := .65+.53*fposmod(i*.618,1.)
			grains.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*scale_factor),pos))
		grains.visible_instance_count = visible_count
	if flow.replaying: animate.call(1.34)
	else: await create_tween().tween_method(animate,0.,1.34,1.34).finished
	if blending: milk.pieces.append(dust)
	await flow.tween().tween_property(cup,"rotation:z",0.,.26).finished
	await flow.move(cup,home,.53)

func pour_bowl(seat: Dictionary) -> void:
	var dish: Node3D = seat.glass
	var spoon: Node3D = seat.utensil
	spoon.reparent(dish)
	await flow.carry(spoon,dish.to_global(Vector3(-signf(seat.offset.x)*.124,.005,0)),.19,Vector3(.08,.33,.41),.58)
	var recipe: Dictionary = BLENDS[seat.id]
	props.ring(dish,[Vector2(.074,.067),Vector2(.077,.076)],recipe.rim)
	(dish.get_child(-1) as Node3D).scale.x = 1.33
	var base: MeshInstance3D = props.cone(dish,.014,.050,.050,.001,recipe.base)
	base.set_meta("bowl",true)
	base.scale.x = 1.33
	await milk.pour_shake(dish,base,null,Color(recipe.base),.081)

func layer_fruit(seat: Dictionary) -> void:
	var dish: Node3D = seat.glass
	var accent: String = {"gold":"walnut","cocoa":"cashew","emerald":"pistachio","island":"cashew"}[seat.id]
	for side in [-1,1]:
		var banana := slices.get_child(0) as Node3D
		banana.reparent(dish)
		await flow.carry(banana,dish.to_global(Vector3(side*.031,.091,0)),.19,Vector3(.07,.28,.32),.43)
	var chunks: Node3D = pineapple.pop_back()
	await flow.carry(chunks,dish.global_position+Vector3.UP*.23,.17,Vector3(.07,.31,.39),.72)
	flow.shot(dish.global_position+Vector3.UP*.10,Vector3(.08,.32,.28))
	for i in 10:
		var part := chunks.get_child(0) as Node3D
		part.reparent(dish)
		var a := i*TAU/10
		await flow.move(part,dish.to_global(Vector3(cos(a)*.078,.086,sin(a)*.054)),.115)
	chunks.queue_free()
	for key in ["walnut","pistachio","cashew"]:
		var batch := Node3D.new()
		bins[key].add_child(batch)
		batch.position.y = .082
		var count := 12 if key=="pistachio" else 5
		if key == accent: count += 4
		if key == "walnut": count = 4 if key == accent else 2
		for i in count:
			nut(key,batch,Vector3.RIGHT.rotated(Vector3.UP,i*2.4)*.03)
		await flow.carry(batch,dish.global_position+Vector3.UP*.23,.22,Vector3(.08,.27,.39),.71)
		flow.shot(dish.global_position+Vector3.UP*.10,Vector3(.08,.32,.28))
		var scatter: Tween = flow.tween().set_parallel()
		var pieces := batch.get_children()
		for n in pieces.size():
			var piece: Node3D = pieces[n]
			piece.reparent(dish)
			var a := n*TAU/pieces.size()+float(["walnut","pistachio","cashew"].find(key))*.56
			var radius := .061 if key == accent else .047
			var pos := Vector3(radius*cos(a),.087,.66*radius*sin(a))
			if key == "walnut":
				pos = Vector3(.065*cos(a),.096,.045*sin(a))
				piece.rotation.y = -a
			scatter.tween_property(piece,"position",pos,.22).set_delay(n*.019)
		await scatter.finished
		batch.queue_free()

func finish_bowl(seat: Dictionary) -> void:
	var dish: Node3D = seat.glass
	var recipe: Dictionary = BLENDS[seat.id]
	await sprinkle_powder(recipe.powders[0],dish,false)
	var cap := honey.find_child("Cap",true,false) as Node3D
	var home := honey.global_position
	cap.hide()
	await flow.carry(honey,dish.global_position+Vector3(.09,.23,0),.29,Vector3(.12,.22,.46),.78)
	await flow.tween().tween_property(honey,"rotation:z",2.05,.35).finished
	flow.shot(dish.global_position+Vector3.UP*.105,Vector3(.07,.31,.3))
	var last := Vector3.ZERO
	for i in 61:
		var t := i/60.
		var p := Vector3((i-30)*.0024,.094,.036*sin(i*.46))
		match seat.id:
			"cocoa": p = Vector3(.06*sin(i*.36),.094,(t-.5)*.094)
			"emerald": p = Vector3(.078*t*cos(i*.39),.094,.054*t*sin(i*.39))
			"island": p = Vector3(.074*cos(t*TAU),.094,.042*sin(t*TAU*2))
		var mouth := dish.to_global(p)+Vector3.UP*.088
		honey.global_position = mouth-honey.global_basis.y*.1
		var stream: Node3D = props.rod(dish,p,p+Vector3.UP*.088,.0024,"f7ab22")
		if i: props.rod(dish,last,p,.0027,"e99516")
		last = p
		if not flow.replaying: await get_tree().create_timer(.02).timeout
		stream.queue_free()
	await flow.tween().tween_property(honey,"rotation:z",0.,.32).finished
	await flow.move(honey,home,.65)
	cap.show()
	flow.shot(dish.global_position+Vector3.UP*.085,Vector3(.05,.29,.27))

func serve(seat: Dictionary) -> void:
	await milk.pour_shake(seat.glass,glass_fill(seat),seat.utensil,Color(COLORS[seat.id]))
	var glass: Node3D = seat.glass
	var top := glass.global_position+Vector3.UP*.128
	flow.shot(top,Vector3(.11,.22,.29))
	var garnish_index := 0
	for batch in toppings:
		for part in batch.get_children():
			part.reparent(self)
			var at := top+Vector3.RIGHT.rotated(Vector3.UP,garnish_index*PI*.5)*.02
			garnish_index += 1
			if batch.get_parent() == bins.get("walnut"):
				at = top+Vector3(-.018,.01,.012)
				part.rotation.y = -.54
			await flow.carry(part,at,.14,Vector3(.05,.21,.3),.4)
			part.reparent(glass)
			flow.temporary.append(part)

func rinse() -> void:
	var sink: Node3D = flow.room.get_node("KitchenSink")
	var jug: Node3D = milk.pitcher
	var home := jug.global_position
	await flow.move(milk.lid,milk.lid.global_position+Vector3.UP*.16)
	await flow.move(milk.lid,milk.mixer.to_global(Vector3(-.209,.018,0)))
	await flow.move(jug,home+Vector3.UP*.24)
	var tap := sink.to_global(Vector3(-.32,1.14,-.07))
	await flow.carry(jug,tap+Vector3(-.33,.19,0),.88,Vector3(-.63,.43,.22),2.)
	flow.shot(tap+Vector3.DOWN*.11,Vector3(-.63,.36,.12))
	await flow.move(jug,tap+Vector3(-.33,-.18,0))
	await flow.move(jug,tap+Vector3.DOWN*.18)
	GameAudio.effect("samovar")
	var stream: Node3D = props.rod(self,tap,tap+Vector3.DOWN*.27,.006,"9cdeff")
	milk.mixture.material_override = null
	milk.mixture.mesh.material.albedo_color = Color("a6e3ff")
	await flow.tween().tween_method(milk.set_level,.001,.076,.72).finished
	stream.queue_free()
	await flow.move(jug,tap+Vector3(-.17,-.135,0))
	await flow.tween().tween_property(jug,"rotation:z",-2.1,.55).finished
	var lip := jug.to_global(Vector3(.08,.11,0))
	var drain: Node3D = props.rod(self,lip,lip+Vector3.DOWN*.16,.01,"9cdeff")
	await flow.tween().tween_method(milk.set_level,.076,.001,.43).finished
	drain.queue_free()
	milk.mixture.hide()
	await flow.tween().tween_property(jug,"rotation:z",0.,.37).finished
	await flow.move(jug,tap+Vector3(-.36,.19,0))
	await flow.carry(jug,home+Vector3.UP*.27,.88,Vector3(.17,.43,.68),2.)
	await flow.move(jug,home)
	await flow.move(milk.lid,milk.lid_rest+Vector3.UP*.14)
	await flow.move(milk.lid,milk.lid_rest)


func finish_vitamin(seat: Dictionary) -> void:
	var target: Vector3 = await props.crown(seat)
	await garnish(seat,target)

func garnish(seat: Dictionary, target: Vector3) -> void:
	var ring: Node3D = rings.pop_front()
	var dish: Node3D = seat.glass
	flow.shot(can.global_position+Vector3.UP*.11,Vector3(.04,.32,.11))
	ring.reparent(dish)
	flow.temporary.append(ring)
	await flow.move(ring,can.global_position+Vector3.UP*.24)
	await flow.carry(ring,target+Vector3.UP*.09,.22,Vector3(.1,.31,.34),.85)
	flow.shot(target,Vector3(.04,.32,.24))
	var settle: Tween = flow.tween().set_parallel()
	settle.tween_property(ring,"global_rotation",Vector3(deg_to_rad(20.),0.,deg_to_rad(-14.)),.42)
	await settle.tween_property(ring,"global_position",target,.42).finished
