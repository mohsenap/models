"""Build the editable café appliance collection and its three game assets."""
from math import cos, sin, tau
from pathlib import Path
import bpy
from mathutils import Vector

folder = Path(__file__).resolve().parent
bpy.ops.wm.read_factory_settings(use_empty=True)


def material(name, color, metallic=0, rough=.42, alpha=1):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    shader = m.node_tree.nodes.get("Principled BSDF")
    for key, value in [("Base Color", (*color, 1)), ("Metallic", metallic),
                       ("Roughness", rough), ("Alpha", alpha)]:
        shader.inputs[key].default_value = value
    m.diffuse_color = (*color, alpha)
    return m


steel = material("Satin stainless steel", (.57,.62,.65), .78,.31)
chrome = material("Polished basket wire", (.8,.85,.87), .88,.19)
black = material("Graphite enamel", (.026,.036,.038), .35)
teal = material("Petrol blue enamel", (.028,.18,.17), .48,.25)
brass = material("Champagne brass", (.64,.39,.15), .72)
glass = material("Clear chilled glazing", (.70,.91,.94), .04,.13,.115)
cream = material("Chantilly cream", (.99,.91,.72))
choux = material("Baked choux shell", (.72,.35,.095),rough=.72)
chocolate = material("Dark chocolate glaze", (.14,.046,.023),rough=.29)
berry = material("Raspberry", (.60,.027,.049))
oil = material("Golden frying oil", (.31,.17,.028),rough=.17)
white = material("White porcelain", (.92,.94,.88),rough=.22)
banana = material("Banana milk", (.96,.80,.46))
majoon = material("Date and walnut majoon", (.55,.32,.16))


def finish(obj, name, mat):
    obj.name = name
    obj.data.materials.append(mat)
    return obj


def box(name, xyz, dims, mat, bevel=.008):
    bpy.ops.mesh.primitive_cube_add(size=1,location=xyz)
    o = bpy.context.object
    for vert in o.data.vertices:
        for i in range(3):
            vert.co[i] *= dims[i]
    if bevel:
        edge = o.modifiers.new("Radiused edges", "BEVEL")
        edge.width = min(bevel,min(dims)*.3)
        edge.segments = 3
        o.modifiers.new("Face normals", "WEIGHTED_NORMAL")
    return finish(o,name,mat)


def cylinder(name, xyz, radius, height, mat, upper=None):
    bpy.ops.mesh.primitive_cone_add(vertices=32,radius1=radius,
        radius2=radius if upper is None else upper,depth=height,location=xyz)
    return finish(bpy.context.object,name,mat)


def oval(name, xyz, dims, mat, fluted=False):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=24,ring_count=12,location=xyz)
    o = bpy.context.object
    from math import atan2
    for v in o.data.vertices:
        x,y,z = v.co
        r = 1+.08*cos(8*atan2(y,x)+z) if fluted else 1
        v.co = (x*dims[0]*r,y*dims[1]*r,z*dims[2])
    for p in o.data.polygons: p.use_smooth = True
    return finish(o,name,mat)


def tubes(name, paths, radius, mat):
    c = bpy.data.curves.new(name,"CURVE")
    c.dimensions = "3D"
    c.bevel_depth = radius
    c.bevel_resolution = 2
    c.use_fill_caps = True
    for path in paths:
        s = c.splines.new("POLY")
        s.points.add(len(path)-1)
        for p, xyz in zip(s.points,path): p.co = (*xyz,1)
    o = bpy.data.objects.new(name,c)
    bpy.context.collection.objects.link(o)
    return finish(o,name,mat)


def fryer():
    for x in [-.53,.53]:
        for y in [-.34,.34]:
            cylinder("Adjustable stainless foot",(x,y,.035),.029,.07,steel)
    box("Insulated stainless cabinet",(0,0,.42),(1.22,.84,.72),steel)
    box("Rear splashback",(0,.395,.92),(1.22,.05,.31),steel)
    for x in [-.302,.302]:
        box("Service access door",(x,-.427,.37),(.58,.018,.54),steel)
        box("Recessed door pull",(x,-.444,.58),(.20,.022,.03),black)
        box("Thermostat panel",(x,-.435,.72),(.50,.026,.10),black)
        knob = cylinder("Thermostat dial",(x,-.463,.725),.034,.025,chrome)
        knob.rotation_euler.x = tau/4
        oval("Heating indicator",(x+.12,-.455,.72),(.011,.005,.011),brass)
        box("Independent oil well",(x,0,.785),(.55,.74,.018),black)
        box("Oil surface",(x,0,.797),(.50,.68,.007),oil)
        for side in [-1,1]:
            box("Pressed vat lip",(x+side*.276,0,.82),(.025,.75,.075),steel)
            box("Front and rear rim",(x,side*.365,.82),(.55,.025,.075),steel)
        wires = []
        for i in range(17):
            y = -.275+i*.034
            wires.append([(x-.22,y,.875),(x-.19,y,.805),(x+.19,y,.805),(x+.22,y,.875)])
        for i in range(13):
            dx = (i-6)*.031
            wires.append([(x+dx,-.29,.875),(x+dx,-.265,.807),(x+dx,.265,.807),(x+dx,.29,.875)])
        tubes("Removable basket weave",wires,.0028,chrome)
        rim = [(x+dx,y,.875) for dx,y in [(-.22,-.29),(.22,-.29),(.22,.29),(-.22,.29),(-.22,-.29)]]
        tubes("Basket rim and bail",[rim,[(x-.065,-.29,.87),(x-.025,-.43,.97),
            (x-.025,-.57,.99),(x+.025,-.57,.99),(x+.025,-.43,.97),(x+.065,-.29,.87)]],.006,chrome)
        box("Heat-proof grip",(x,-.515,.988),(.067,.15,.035),teal if x<0 else black)


def espresso():
    box("Drip tray plinth",(0,0,.049),(.77,.53,.098),black)
    box("Removable drip tray",(0,-.105,.10),(.69,.27,.018),steel)
    tubes("Tray grate",[[(-.32,-.22+i*.021,.115),(.32,-.22+i*.021,.115)] for i in range(12)],.003,chrome)
    box("Boiler casing",(0,.143,.264),(.72,.20,.36),teal,.035)
    box("Control head",(0,.012,.433),(.78,.45,.125),teal,.032)
    box("Brushed control fascia",(0,-.218,.428),(.71,.02,.094),steel)
    for x in [-.175,.175]:
        cylinder("Group head",(x,-.12,.353),.058,.054,chrome)
        cylinder("Portafilter",(x,-.12,.318),.050,.030,brass)
        tubes("Walnut portafilter grip",[[(x,-.14,.322),(x+.035,-.295,.32)]],.014,black)
        cylinder("Espresso cup",(x,-.12,.158),.032,.073,white,.045)
        cylinder("Crema",(x,-.12,.195),.040,.002,choux)
        for i in range(4):
            oval("Dose key",(x-.048+i*.032,-.232,.432),(.010,.005,.010),black)
    for x in [-.335,.335]:
        tubes("Steam wand",[[(x,-.13,.37),(x,-.18,.32),(x,-.20,.20),(x*.91,-.21,.17)]],.006,chrome)
    gauge = cylinder("Pressure dial",(0,-.233,.435),.029,.009,white)
    gauge.rotation_euler.x = tau/4
    tubes("Manometer needle",[[(0,-.24,.434),(.014,-.24,.449)]],.002,black)
    tubes("Cup rail",[[(-.35,-.18,.52),(-.35,.18,.52),(.35,.18,.52),(.35,-.18,.52)]],.007,brass)


def display():
    box("Compressor base",(0,0,.19),(1.84,.77,.38),teal,.035)
    for i in range(26):
        box("Condenser vent",(-.73+i*.058,-.388,.19),(.032,.009,.14),black)
    box("Insulated back",(0,.36,1.10),(1.84,.045,1.48),steel)
    for x in [-.90,.90]:
        box("End glass",(x,0,1.10),(.014,.72,1.46),glass)
        for y in [-.36,.36]:
            box("Corner upright",(x,y,1.10),(.032,.035,1.50),steel)
    box("Crown",(0,0,1.86),(1.84,.77,.09),teal)
    for x in [-.445,.445]:
        box("Glass display door",(x,-.369,1.10),(.875,.012,1.43),glass)
        box("Door pull",(x*.14,-.393,1.11),(.018,.035,.25),brass)
        box("Door meeting stile",(x*.026,-.37,1.10),(.014,.018,1.43),chrome)
    for z in [.41,.86,1.31]:
        box("Chilled shelf",(0,0,z),(1.74,.65,.018),steel)
        box("Shelf edge",(0,-.33,z), (1.74,.018,.029),brass)
    for x,icing in [(-.43,cream),(.42,chocolate)]:
        cylinder("Cake board",(x,0,.431),.236,.015,brass)
        cylinder("Iced layer cake",(x,0,.527),.203,.18,icing)
        for i in range(9):
            a = tau*i/9
            oval("Berry rosette",(x+.154*cos(a),.154*sin(a),.625),(.023,.023,.019),berry,True)
    for row in range(2):
        for i in range(7):
            x,y = (i-3)*.233,(row-.5)*.24
            oval("Choux base",(x,y,.905),(.081,.074,.039),choux,True)
            oval("Piped cream",(x,y,.936),(.078,.071,.034),cream,True)
            oval("Choux cap",(x,y,.967),(.077,.071,.032),choux,True)
    for i in range(8):
        x = (i-3.5)*.198
        cylinder("Tall serving glass",(x,-.03,1.446),.043,.25,glass,.059)
        cylinder("Banana milk" if i<4 else "Majoon",(x,-.03,1.435),.041,.217,banana if i<4 else majoon,.055)
        cylinder("Milk foam",(x,-.03,1.548),.054,.010,cream)


def pastry_oven():
    for x in [-.76,.76]:
        for y in [-.37,.37]:
            cylinder("Levelling foot",(x,y,.075),.046,.15,steel)
    box("Insulated oven back",(0,.42,.84),(1.80,.10,1.42),steel)
    for x in [-.865,.865]:
        box("Stainless side jacket",(x,0,.84),(.07,.88,1.42),steel)
    box("Top jacket",(0,0,1.55),(1.80,.90,.055),steel)
    for z in [.45,1.12]:
        box("Baking chamber floor",(0,0,z-.28),(1.72,.87,.09),steel)
        box("Deck lintel",(0,-.418,z+.27),(1.72,.07,.07),steel)
        for x in [-.80,.56]:
            box("Door stile",(x,-.44,z),(.065,.06,.5),steel)
        box("Heatproof door glass",(-.12,-.448,z),(1.31,.016,.47),glass)
        for dz in [-.23,.23]:
            box("Door rail",(-.12,-.45,z+dz),(1.41,.054,.047),black)
        tubes("Insulated door pull",[[(-.67,-.45,z+.17),(-.67,-.53,z+.17),
              (.43,-.53,z+.17),(.43,-.45,z+.17)]],.018,black)
        for dz in [-.14,.02]:
            box("Baking sheet",(-.12,.01,z+dz),(1.21,.69,.018),steel)
        box("Oven controls",(.72,-.43,z),(.25,.07,.53),black)
        box("Temperature display",(.72,-.47,z+.14),(.16,.01,.055),teal)
        for dz in [-.12,.015]:
            knob = cylinder("Thermostat knob",(.72,-.485,z+dz),.035,.035,chrome)
            knob.rotation_euler.x = tau/4
            box("Dial pointer",(.72,-.504,z+dz+.012),(.004,.003,.020),black)


def water_boiler():
    cylinder("Electric plinth",(0,0,.039),.186,.078,black)
    cylinder("Brushed steel reservoir",(0,0,.294),.17,.44,steel)
    cylinder("Sealed lid",(0,0,.523),.18,.025,chrome)
    oval("Lid grip",(0,0,.55),(.046,.026,.021),black)
    for side in [-1,1]:
        tubes("Lifting handle",[[(side*.166,0,.44),(side*.21,0,.44),
              (side*.21,0,.37),(side*.166,0,.37)]],.012,black)
    tubes("Dispensing spout",[[(0,-.16,.19),(0,-.235,.19),(0,-.235,.155)]],.012,brass)
    box("Tap lever",(0,-.212,.213),(.066,.022,.015),black)
    box("Water level gauge",(.078,-.151,.324),(.02,.012,.22),teal)
    for i in range(5):
        box("Gauge mark",(.078,-.16,.24+i*.04),(.014,.002,.003),white)


def tea_maker():
    amber = material("Brewed amber tea",(.43,.11,.015),rough=.18)
    box("Electric tea base",(0,0,.028),(.34,.32,.056),teal,.024)
    cylinder("Heated kettle",(0,0,.157),.119,.21,teal,.104)
    cylinder("Brass collar",(0,0,.268),.109,.018,brass)
    kettle_spout = cylinder("Lower kettle spout",(-.122,0,.205),.033,.115,teal,.022)
    kettle_spout.rotation_euler.y = -.63
    for z,r,h in [(.15,.115,.072),(.34,.088,.048)]:
        tubes("Curved insulated grip",[[(r,0,z+h),
            (r+.047,0,z+h),(r+.062,0,z+.024),(r+.054,0,z-.036),(r,0,z-h)]],.010,black)
    oval("Glass brewing pot",(0,0,.333),(.096,.092,.075),glass)
    oval("Amber infusion",(0,0,.323),(.087,.084,.052),amber)
    spout = cylinder("Teapot spout",(-.096,0,.345),.025,.082,chrome,.012)
    spout.rotation_euler.y = -.82
    cylinder("Teapot lid",(0,0,.396),.063,.014,brass)
    oval("Teapot finial",(0,0,.413),(.018,.018,.014),black)


assets = [("TwinVatFryer",fryer),("EspressoMachine",espresso),("PastryDisplay",display),
          ("PastryDeckOven",pastry_oven),("ElectricWaterBoiler",water_boiler),("ElectricTeaMaker",tea_maker)]
for index,(name,build) in enumerate(assets):
    collection = bpy.data.collections.new(name)
    bpy.context.scene.collection.children.link(collection)
    bpy.context.view_layer.active_layer_collection = bpy.context.view_layer.layer_collection.children[name]
    build()
    bpy.ops.object.select_all(action="DESELECT")
    for obj in collection.objects: obj.select_set(True)
    import sys
    if "--new-appliances" not in sys.argv or index >= 3:
        output = folder.parent / "fixedmodels" / (name + ".glb")
        output.parent.mkdir(parents=True, exist_ok=True)
        bpy.ops.export_scene.gltf(filepath=str(output),use_selection=True)
    # Space the editable assemblies apart in the Blender project.
    for obj in collection.objects: obj.location.x += index*2.5
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(folder/"CafeEquipment.blend"))
