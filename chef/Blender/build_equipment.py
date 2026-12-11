"""Run with Blender in background mode to rebuild the metric equipment library."""
import math
from pathlib import Path

import bpy
from mathutils import Vector

folder = Path(__file__).resolve().parent
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.unit_settings.system = 'METRIC'


def material(name, color, metallic, roughness):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*color, 1)
    mat.use_nodes = True
    shader = mat.node_tree.nodes["Principled BSDF"]
    shader.inputs["Base Color"].default_value = (*color, 1)
    shader.inputs["Metallic"].default_value = metallic
    shader.inputs["Roughness"].default_value = roughness
    return mat


steel = material("Satin stainless steel", (.52,.58,.59), .78,.31)
trim = material("Polished stainless trim", (.72,.76,.77), .88,.20)
iron = material("Graphite cast iron", (.046,.051,.055), .68,.53)
black = material("Dark rubber", (.024,.029,.031), .03,.65)
brass = material("Burner brass", (.55,.30,.10), .76,.38)
green = material("Sage powder coat", (.17,.30,.25), .32,.41)
seat = material("Saddle upholstery", (.28,.12,.065), .03,.58)


def finish(obj, name, mat, radius):
    obj.name = name
    obj.parent = root
    obj.data.materials.append(mat)
    if radius:
        bevel = obj.modifiers.new("Rolled edge", "BEVEL")
        bevel.width = radius
        bevel.segments = 3
        obj.modifiers.new("Face normals", "WEIGHTED_NORMAL")
    return obj


def box(name, pos, size, mat=steel, radius=.004):
    bpy.ops.mesh.primitive_cube_add(size=1, location=pos)
    obj = bpy.context.object
    for v in obj.data.vertices:
        for axis in range(3):
            v.co[axis] *= size[axis]
    return finish(obj, name, mat, radius)


def rod(name, start, end, radius, mat=steel):
    delta = Vector(end) - Vector(start)
    bpy.ops.mesh.primitive_cylinder_add(vertices=32, radius=radius,
        depth=delta.length, location=(Vector(start)+Vector(end))/2)
    obj = bpy.context.object
    obj.rotation_euler = delta.to_track_quat('Z','Y').to_euler()
    return finish(obj,name,mat,min(.002,radius/5))


def legs(width, depth, top):
    for x in (-width/2,width/2):
        for y in (-depth/2,depth/2):
            rod("Adjustable foot",(x,y,0),(x,y,.035),.032,black)
            rod("Tubular leg",(x,y,.035),(x,y,top),.025)


def hood(width):
    box("Extraction canopy",(0,.015,2.14),(width,.95,.20))
    # Sloped stainless transition from the capture canopy to the round riser.
    transition = box("Tapered extractor plenum",(0,.015,2.39),(width-.04,.91,.30))
    for vertex in transition.data.vertices:
        if vertex.co.z > 0:
            vertex.co.x *= .49 / (width-.04)
            vertex.co.y = vertex.co.y*.48/.91 + .13
    rod("Galvanized exhaust riser",(0,.145,2.53),(0,.145,6.62),.22,steel)
    for z in (2.55,3.44,4.39,5.34,6.25,6.61):
        rod("Rolled duct coupling",(0,.145,z-.014),(0,.145,z+.014),.231,trim)
    box("Roof flashing",(0,.145,6.255),(.57,.57,.025))
    rod("Rain cowl",(0,.145,6.68),(0,.145,6.73),.29,steel)
    for x in (-.16,.16):
        rod("Cowl bracket",(x,.145,6.60),(x,.145,6.69),.012)
    box("Filter recess",(0,.03,2.034),(width-.12,.70,.018),iron)
    for i in range(round(width/.055)-2):
        x = -width/2+.085+i*.055
        rod("Baffle filter",(x,-.28,2.023),(x,.34,2.023),.012,trim)


def hollow_case(width, depth, bottom, top, thickness, lining):
    mid = (top+bottom)/2
    for sign in (-1,1):
        box("Double skin side",(sign*(width-thickness)/2,0,mid),
            (thickness,depth,top-bottom),steel)
        box("Washable liner",(sign*(width/2-thickness),0,mid),
            (.005,depth-.016,top-bottom-.015),lining)
    for z in (bottom+thickness/2,top-thickness/2):
        box("Insulated deck",(0,0,z),(width-2*thickness,depth,thickness),lining)
    box("Rear liner",(0,(depth-thickness)/2,mid),
        (width-2*thickness,thickness,top-bottom),lining)


def hinge(name, origin, axis, degrees, parts):
    pivot = bpy.data.objects.new(name,None)
    scene.collection.objects.link(pivot)
    pivot.parent = root
    pivot.location = origin
    for obj in parts:
        obj.parent = pivot
        obj.location -= Vector(origin)
    pivot.rotation_euler[axis] = math.radians(degrees)
    return pivot


def shelf_anchor(name, position):
    anchor = bpy.data.objects.new(name,None)
    scene.collection.objects.link(anchor)
    anchor.parent = root
    anchor.location = position


def wire_rack(width,depth,z):
    for y in (-depth/2,depth/2):
        rod("Rack rail",(-width/2,y,z),(width/2,y,z),.008,trim)
    for i in range(17):
        x = (i/16-.5)*width
        rod("Rack wire",(x,-depth/2,z),(x,depth/2,z),.005,trim)


def knob(x):
    rod("Control dial",(x,-.39,.76),(x,-.435,.76),.037,black)
    box("Dial index",(x,-.437,.781),(.005,.005,.020),trim)


def stove():
    legs(1.08,.61,.16)
    hollow_case(1.20,.78,.14,.83,.047,iron)
    for z in (.32,.54):
        wire_rack(1.08,.61,z)
        shelf_anchor("OvenRackSocket",(0,0,z+.009))
        for x in (-.546,.546):
            box("Rack runner",(x,0,z-.012),(.018,.66,.019),trim)
    rod("Convection fan boss",(0,.326,.50),(0,.298,.50),.044,trim)
    for i in range(8):
        angle = i*math.tau/8
        blade = box("Impeller blade",(.08*math.cos(angle),.317,.50+.08*math.sin(angle)),
                    (.08,.015,.036),steel)
        blade.rotation_euler.y = -angle
    parts = []
    for x in (-.55,.55):
        parts.append(box("Oven door stile",(x,-.416,.451),(.09,.054,.57)))
    for z in (.20,.703):
        parts.append(box("Oven door rail",(0,-.416,z),(1.02,.054,.069)))
    glass = material("Heat resistant smoked glass",(.12,.17,.18),.1,.18)
    glass.node_tree.nodes["Principled BSDF"].inputs["Alpha"].default_value = .35
    parts.append(box("Oven viewing window",(0,-.416,.451),(1.03,.012,.44),glass))
    for x in (-.44,.44):
        parts.append(rod("Handle stand",(x,-.438,.70),(x,-.51,.70),.016))
    parts.append(rod("Oven door handle",(-.49,-.51,.70),(.49,-.51,.70),.019,trim))
    hinge("OvenDoorHinge",(0,-.402,.162),0,78,parts)
    box("Control fascia",(0,-.395,.793),(1.18,.045,.118))
    box("Sealed hob",(0,0,.85),(1.20,.78,.053))
    box("Rear splash",(0,.375,.943),(1.20,.035,.19))
    for x in (-.45,-.27,-.09,.09,.27,.45):
        knob(x)
    for x,y,r in [(-.39,-.19,.105),(-.39,.18,.095),(0,0,.145),(.39,-.19,.105),(.39,.18,.095)]:
        rod("Burner well",(x,y,.875),(x,y,.881),r+.038,iron)
        rod("Burner crown",(x,y,.881),(x,y,.901),r*.70,brass)
        rod("Burner cap",(x,y,.901),(x,y,.908),r*.61,iron)
        for i in range(6):
            angle = i*math.tau/6
            support = box("Pan support",(x+r*math.cos(angle),y+r*math.sin(angle),.913),
                          (r*.72,.018,.026),iron)
            support.rotation_euler.z = angle
    hood(1.36)


def grill():
    legs(2.64,.61,.64)
    for y in (-.305,.305):
        rod("Centre support",(0,y,0),(0,y,.64),.027)
    box("Undershelf",(0,0,.21),(2.70,.68,.035))
    hollow_case(2.80,.76,.57,.76,.028,iron)
    for x in (-1.383,1.383):
        box("Firebox cheek",(x,0,.856),(.034,.76,.21))
    box("Wind guard",(0,.36,.91),(2.74,.035,.30))
    box("Front apron",(0,-.37,.80),(2.74,.040,.18))
    for i in range(14):
        x = (i-6.5)*.19
        rod("Radiant burner",(x,-.30,.797),(x,.30,.797),.021,brass)
        for side in (-1,1):
            shield = box("Angled radiant",(x+side*.035,0,.844),(.086,.58,.012),iron)
            shield.rotation_euler.y = side*.55
    shelf_anchor("GrillSurfaceSocket",(0,0,.957))
    for y in (-.305,.305):
        box("Skewer rest",(0,y,.914),(2.64,.025,.055),iron)
    for i in range(22):
        x = (i-10.5)*.115
        rod("Steel skewer",(x,-.39,.946),(x,.34,.946),.006,trim)
        rod("Skewer grip",(x,-.47,.946),(x,-.37,.946),.014,black)
    for x in (-1.12,-.72,-.32,.32,.72,1.12):
        knob(x)
    for centre in (-.68,.68):
        box("Grease pan front",(centre,-.40,.64),(1.33,.036,.079))
        rod("Grease pan pull",(centre-.13,-.443,.645),(centre+.13,-.443,.645),.012,trim)
        for x in (centre-.11,centre+.11):
            rod("Pull standoff",(x,-.411,.645),(x,-.443,.645),.009)
    hood(2.96)


def fridge():
    legs(1.94,.78,.15)
    hollow_case(2.10,.94,.14,2.15,.065,steel)
    box("Centre partition",(0,0,1.15),(.052,.85,1.88))
    for level,z in enumerate((.48,.89,1.30,1.71)):
        for side in (-1,1):
            x = side*.51
            box("Removable shelf",(x,.075,z),(.925,.59,.021),trim)
            box("Rolled shelf lip",(x,-.22,z+.008),(.925,.017,.032))
            shelf_anchor(f"FridgeShelf_{level+1}_{'L' if side<0 else 'R'}",(x,-.015,z+.012))
    box("Compressor housing",(0,0,2.285),(2.10,.94,.27))
    box("Intake recess",(-.12,-.475,2.285),(1.55,.015,.195),iron)
    for i in range(7):
        box("Intake louver",(-.12,-.491,2.21+i*.025),(1.51,.026,.011),trim)
    box("Thermostat bezel",(.84,-.482,2.285),(.23,.026,.12),black)
    display = material("Thermostat mint segments",(.23,.85,.60),.05,.28)
    for x,segments in [(.794,"ab cdef".replace(" ","")),(.848,"bcfg")]:
        for key,dx,dz,w,h in [('a',0,.03,.029,.005),('g',0,0,.029,.005),('d',0,-.03,.029,.005),
                              ('f',-.016,.015,.005,.023),('e',-.016,-.015,.005,.023),
                              ('b',.016,.015,.005,.023),('c',.016,-.015,.005,.023)]:
            if key in segments:
                box("Display segment",(x+dx,-.497,2.285+dz),(w,.002,h),display,.001)
    for side in (-1,1):
        x = side*.522
        parts = [box("Brushed door skin",(x,-.512,1.145),(1.032,.069,1.984),steel,.015),
                 box("Thermal door liner",(x,-.471,1.145),(.952,.024,1.902),trim,.012)]
        for offset in (-.48,.48):
            parts.append(box("Magnetic seal",(x+offset,-.452,1.145),(.016,.013,1.918),black))
        for z in (.191,2.099):
            parts.append(box("Magnetic seal",(x,-.452,z),(.966,.013,.016),black))
        for level, height in enumerate((.34, .77, 1.35, 1.81)):
            depth = .30 if level == 1 else .20
            middle = -.45 + depth / 2
            parts.append(box("Door bin floor", (x,middle,height), (.84,depth,.018), trim))
            parts.append(box("Door bin guard", (x,-.45+depth,height+.045), (.84,.015,.09), steel))
            for dx in (-.415,.415):
                parts.append(box("Door bin side", (x+dx,middle,height+.045), (.015,depth,.09), trim))
            socket = bpy.data.objects.new(f"DoorBin_{side}_{level}", None)
            scene.collection.objects.link(socket)
            socket.location = (x,middle,height+.01)
            parts.append(socket)
        handle = side*.12
        for z in (.88,1.42):
            parts.append(rod("Handle mount",(handle,-.54,z),(handle,-.61,z),.017,trim))
        parts.append(rod("Bar handle",(handle,-.61,.86),(handle,-.61,1.44),.022,trim))
        hinge("FridgeDoor"+("Left" if side<0 else "Right"),(side*1.043,-.515,0),2,side*84,parts)


def bin_unit():
    for x in (-.23,.23):
        rod("Bin wheel",(x-.025,.20,.085),(x+.025,.20,.085),.085,black)
    for side in (-1,1):
        box("Bin side",(side*.27,0,.49),(.02,.54,.86),green)
        box("Bin panel",(0,side*.26,.49),(.52,.02,.86),green)
    box("Bin bottom",(0,0,.07),(.52,.50,.025),black)
    lid = box("Hinged lid",(0,0,.94),(.60,.58,.075),iron,.025)
    hinge("BinLidHinge",(0,.25,.92),0,-78,[lid])
    box("Foot pedal",(0,-.30,.082),(.24,.12,.026),black)
    rod("Lid hinge",(-.24,.25,.92),(.24,.25,.92),.022,trim)


def pressed_bowl(x):
    # Concentric profiles form the rolled lip, radiused corners and sloped floor.
    profiles = [(.32,.30,.001,.91),(.288,.265,.055,.91),(.279,.256,.055,.904),
                (.275,.252,.055,.895),(.257,.235,.060,.655),(.247,.225,.062,.635),
                (.224,.202,.064,.625),(.038,.038,.037,.615)]
    vertices, faces = [], []
    for w,d,r,z in profiles:
        for quadrant,(sx,sy) in enumerate(((1,1),(-1,1),(-1,-1),(1,-1))):
            for step in range(9):
                a = (quadrant+step/8)*math.pi/2
                vertices.append((x+sx*(w-r)+r*math.cos(a),
                                 -.04+sy*(d-r)+r*math.sin(a),z))
    for ring in range(len(profiles)-1):
        for i in range(36):
            a = ring*36+i
            b = ring*36+(i+1)%36
            faces.append((a,b,b+36,a+36))
    mesh = bpy.data.meshes.new("Pressed stainless bowl")
    mesh.from_pydata(vertices,[],faces)
    mesh.update()
    obj = bpy.data.objects.new("Pressed wash bowl",mesh)
    scene.collection.objects.link(obj)
    finish(obj,"Pressed wash bowl",steel,0)
    for face in mesh.polygons:
        face.use_smooth = True
    shell = obj.modifiers.new("Steel gauge","SOLIDIFY")
    shell.thickness = .0018
    rod("Drain basket",(x,-.04,.608),(x,-.04,.615),.039,iron)
    for offset in (-.018,-.006,.006,.018):
        rod("Strainer slot",(x+offset,-.068,.616),(x+offset,-.012,.616),.0018,trim)
    rod("Waste tailpiece",(x,-.04,.49),(x,-.04,.61),.023)
    rod("Waste branch",(x,-.04,.49),(x,.23,.46),.023)
    shelf_anchor("BasinSocket",(x,-.04,.63))


def sink():
    legs(1.78,.59,.89)
    for x in (-.64,0,.64):
        pressed_bowl(x)
    box("Rear mixer deck",(0,.31,.90),(1.92,.10,.02))
    box("Splashback",(0,.35,1.01),(1.92,.023,.22))
    box("Rolled front apron",(0,-.335,.867),(1.92,.014,.082))
    for x in (-.954,.954):
        box("Side apron",(x,.01,.867),(.012,.69,.082))
        box("Sink cabinet end",(x,.005,.48),(.012,.67,.76))
    box("Sink cabinet floor",(0,.005,.117),(1.90,.67,.028))
    box("Sink cabinet back",(0,.337,.475),(1.90,.014,.72))
    for side in (-1,1):
        x = side*.475
        handle = side*.09
        parts = [box("Folded stainless door",(x,-.348,.48),(.941,.024,.69))]
        for z in (.64,.76):
            parts.append(rod("Pull standoff",(handle,-.36,z),(handle,-.39,z),.009,trim))
        parts.append(rod("Sink door pull",(handle,-.39,.63),(handle,-.39,.77),.012,trim))
        hinge("SinkDoor"+("Left" if side<0 else "Right"),(side*.949,-.348,0),2,side*83,parts)
    # Open pull-out recycling container, below the left bowl and forward of the trap.
    bx,by = -.61,-.15
    box("Recycling slide tray",(bx,by,.148),(.47,.34,.026),iron)
    box("Recycling bin floor",(bx,by,.173),(.42,.29,.026),green)
    for side in (-1,1):
        box("Recycling bin side",(bx+side*.205,by,.318),(.012,.29,.30),green)
        box("Recycling bin end",(bx,by+side*.14,.318),(.40,.012,.30),green)
    shelf_anchor("RecyclingBinSocket",(bx,by,.195))
    rod("Waste manifold",(-.66,.23,.46),(.66,.23,.46),.028)
    rod("Waste outlet",(0,.23,.46),(0,.35,.42),.028)
    for x in (-.32,.32):
        rod("Swivel mixer base",(x,.31,.911),(x,.31,.947),.037,trim)
        rod("Mixer column",(x,.31,.947),(x,.31,1.16),.018,trim)
        points = [(x,.19+.12*math.cos(i*math.pi/16),1.16+.12*math.sin(i*math.pi/16))
                  for i in range(17)]
        for a,b in zip(points,points[1:]):
            rod("Gooseneck spout",a,b,.014,trim)
        rod("Aerator",(x,.07,1.16),(x,.07,1.13),.018,trim)
        rod("Mixer lever",(x,.31,.99),(x+.09,.27,1.035),.009,trim)

    # Shallow, open-front draining cabinet above the backsplash.
    for x in (-.948,.948):
        box("Drainer cabinet side",(x,.16,1.92),(.024,.38,.66))
    box("Drainer cabinet back",(0,.342,1.92),(1.88,.016,.66))
    box("Drainer cabinet crown",(0,.16,2.24),(1.92,.38,.025))
    box("Removable drip tray",(0,.15,1.60),(1.87,.35,.015))
    box("Tray grip",(0,-.021,1.613),(1.87,.012,.031),trim)
    for z in (1.68,1.98):
        for y in (.006,.296):
            rod("Rack support",(-.936,y,z),(.936,y,z),.009,trim)
    for i in range(32):
        x = -.90+i*.058
        rod("Plate cradle",(x,.006,1.68),(x,.296,1.68),.005,trim)
        for y in (.02,.28):
            rod("Plate divider",(x,y,1.68),(x+.028,y,1.785),.005,trim)
        rod("Cup shelf wire",(x,.006,1.98),(x,.296,1.98),.004,trim)
    shelf_anchor("PlateRackSocket",(0,.15,1.69))
    shelf_anchor("CupShelfSocket",(0,.15,1.99))


def table():
    legs(1.62,.66,.87)
    with bpy.data.libraries.load(str(folder / "Restaurant.blend")) as (_, assets):
        assets.materials = ["Quartzite cabinet finish"]
    box("Prep surface",(0,0,.88),(1.80,.80,.045),assets.materials[0],.012)
    # A rear stretcher leaves knee clearance for the chair.
    rod("Rear stretcher",(-.81,.33,.27),(.81,.33,.27),.018)
    for x in (-.81,.81):
        rod("Side stretcher",(x,-.33,.27),(x,.33,.27),.018)


def chair():
    for side in (-1,1):
        path = [(side*.19,-.16,.63),(side*.23,-.21,.023),
                (side*.23,.22,.023),(side*.19,.17,.63),(side*.20,.21,.96)]
        for a,b in zip(path,path[1:]):
            rod("Sled frame",a,b,.014,iron)
    for y,z in [(-.185,.23),(.17,.60)]:
        rod("Cross rail",(-.21,y,z),(.21,y,z),.013,trim)
    box("Seat welt",(0,0,.628),(.466,.441,.042),brass,.019)
    box("Upholstered seat",(0,0,.656),(.47,.445,.056),seat,.026)
    # Faceted curved shell sweeps forward around the sitter.
    verts = []
    for i in range(17):
        angle = math.radians(-64+8*i)
        x,y = .259*math.sin(angle),.032+.20*math.cos(angle)
        verts.extend([(x,y,.825),(x,y+.014,.993+.024*math.cos(angle))])
    mesh = bpy.data.meshes.new("Curved backrest")
    mesh.from_pydata(verts,[],[(2*i,2*i+1,2*i+3,2*i+2) for i in range(16)])
    back = bpy.data.objects.new("Wrapped upholstered back",mesh)
    scene.collection.objects.link(back)
    finish(back,back.name,seat,0)
    for face in mesh.polygons:
        face.use_smooth=True
    solid = back.modifiers.new("Back padding","SOLIDIFY")
    solid.thickness=.028
    bevel=back.modifiers.new("Piped edges","BEVEL")
    bevel.width=.008
    bevel.segments=3


clay = material("Terracotta firebrick",(.44,.145,.072),.03,.78)
firestone = material("Buff refractory stone",(.66,.45,.28),.02,.84)
wood = material("Oiled beech",(.49,.27,.114),.02,.42)


def prism(name, outline, near, far, mat):
    # Extrude the X/Z outline along the oven or tool depth.
    count = len(outline)
    verts = [(x,y,z) for y in (near,far) for x,z in outline]
    faces = [tuple(range(count)),tuple(reversed(range(count,2*count)))]
    faces += [(i,i+count,(i+1)%count+count,(i+1)%count) for i in range(count)]
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts,[],faces)
    mesh.update()
    obj = bpy.data.objects.new(name,mesh)
    scene.collection.objects.link(obj)
    return finish(obj,name,mat,.002)


def oven_burner():
    x = -.83
    box("Cast burner cradle",(x,-.38,1.144),(.16,1.28,.055),iron,.012)
    rod("Ribbon burner",(x,-.99,1.18),(x,.23,1.18),.045,black)
    flame = material("Gas flame blue",(.035,.22,.90),0,.3)
    shader = flame.node_tree.nodes["Principled BSDF"]
    shader.inputs["Emission Color"].default_value = (.035,.28,1,1)
    shader.inputs["Emission Strength"].default_value = 3
    for i in range(15):
        height = .115+.025*math.sin(i*2.1)
        y = -.94+i*.08
        bpy.ops.mesh.primitive_cone_add(vertices=14,radius1=.024,radius2=.002,
            depth=height,location=(x,y,1.213+height/2))
        jet = finish(bpy.context.object,"Blue burner flame",flame,0)
        jet.rotation_euler.y=.12*math.sin(i)


def bread_oven():
    for x in (-1.17,1.17):
        box("Masonry pier",(x,-.35,.49),(.20,2.16,.98),clay,.015)
    box("Wood store back",(0,.67,.49),(2.16,.10,.98),clay)
    box("Hearth slab",(0,-.48,1.02),(2.70,2.48,.10),firestone,.018)
    box("Loading ledge",(0,-1.62,1.092),(2.54,.43,.045),firestone)
    box("Baking stone",(0,-.35,1.092),(2.32,2.10,.045),firestone)
    spring = 1.115
    def arch(r,a):
        return (1.50*r*math.cos(a),spring+r*math.sin(a))
    for course in range(7):
        for i in range(25):
            a,b = i*math.pi/25,(i+1)*math.pi/25
            outline = [arch(.69,a),arch(.85,a),arch(.85,b),arch(.69,b)]
            y = -1.40+course*.30
            prism("Vault brick",outline,y,y+.299,firestone if course==0 else clay)
    prism("Refractory back",[arch(.84,i*math.pi/32) for i in range(33)],.69,.73,clay)
    box("Mouth vapor collector",(0,-1.34,1.971),(1.02,.28,.14),iron,.025)
    rod("Vapor takeoff",(0,-1.34,2.03),(0,-1.34,2.28),.105,steel)
    rod("Sloped vapor duct",(0,-1.34,2.28),(0,0,2.53),.105,steel)
    rod("Vapor exhaust stack",(0,0,1.94),(0,0,6.63),.14,steel)
    for x in (-.095,.095):
        rod("Cowl bracket",(x,0,6.62),(x,0,6.71),.009,trim)
    rod("Rain cowl",(0,0,6.71),(0,0,6.75),.205,steel)
    for z in (2.0,3.4,4.8,6.25,6.55):
        rod("Flue collar",(0,0,z-.014),(0,0,z+.014),.15,trim)
    shelf_anchor("BakingStoneSocket",(0,-.35,1.117))
    oven_burner()


def peel(round_blade):
    if round_blade:
        outline=[(.17*math.cos(i*math.tau/48),1.42+.17*math.sin(i*math.tau/48)) for i in range(48)]
    else:
        outline=[(-.065,1.22),(.065,1.22),(.18,1.30),(.18,1.57),(.145,1.61),(-.145,1.61),(-.18,1.57),(-.18,1.30)]
    outline = [(x*1.20,1.94+(z-1.22)*1.20) for x,z in outline]
    prism("Turning blade" if round_blade else "Bread paddle",outline,-.004,.004,trim if round_blade else wood)
    rod("Beech handle",(0,0,.015),(0,0,1.98),.019,wood)
    rod("Handle ferrule",(0,0,1.89),(0,0,2.00),.021,trim)


for index,(name, build) in enumerate([
    ("FiveBurnerOven",stove),("KebabGrill",grill),("LargeFridge",fridge),
    ("WasteBin",bin_unit),("SinkWithDishRack",sink),("PrepTable",table),("PrepChair",chair),
    ("BreadPizzaOven",bread_oven),("BreadPeel",lambda: peel(False)),("PizzaPeel",lambda: peel(True))
]):
    root = bpy.data.objects.new(name,None)
    scene.collection.objects.link(root)
    build()
    bpy.ops.object.select_all(action='DESELECT')
    for obj in [root,*root.children_recursive]:
        obj.select_set(True)
    pack = "foodmodels" if name in {"BreadPeel", "PizzaPeel"} else "fixedmodels"
    output = folder.parent / pack / (name + ".glb")
    output.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=str(output),
                              use_selection=True,export_apply=True)
    root.location.x = index*3.2

bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(folder/"KitchenEquipment.blend"))
