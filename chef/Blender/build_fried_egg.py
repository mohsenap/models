"""Run with Blender in background mode to rebuild the fried egg props."""
from pathlib import Path
from math import cos, sin, tau
import sys
import bpy
import numpy as np
from mathutils import Vector

source = Path(__file__).resolve().parent
model_root = source.parent
bpy.ops.wm.read_factory_settings(use_empty=True)
metal = (.44, .48, .52)
white = (.94, .92, .83)


def part(name, xyz, radii, rgb, cylinder=False):
    if cylinder:
        bpy.ops.mesh.primitive_cylinder_add(vertices=48, radius=1, depth=2, location=xyz)
    else:
        bpy.ops.mesh.primitive_uv_sphere_add(location=xyz)
    obj = bpy.context.object
    obj.name = name
    obj.scale = radii
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*rgb, 1)
    obj.data.materials.append(mat)
    for face in obj.data.polygons:
        face.use_smooth = True
    return obj


def export(name, category, objects):
    key = f"{category}/{name}.glb"
    fixed = category == "Dining" or key in {
        "Storage/BreadBox.glb",
        "Tools/Fork.glb",
        "Tools/Plate.glb",
        "Tools/Teaspoon.glb",
    }
    pack = "fixedmodels" if fixed else "foodmodels"
    folder = model_root / pack / category
    folder.mkdir(parents=True, exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    group = bpy.data.collections.new(name)
    bpy.context.scene.collection.children.link(group)
    for obj in objects:
        for previous in list(obj.users_collection):
            previous.objects.unlink(obj)
        group.objects.link(obj)
        obj.select_set(True)
    if "--serving-update" in sys.argv:
        write_model = name in {"Plate", "ServingTray", "Bread"}
    elif "--pantry-update" in sys.argv:
        write_model = name in {"Turmeric", "Paprika", "Cumin", "BlackPepper", "Sumac", "FriedEgg"}
    else:
        write_model = "--oil-only" not in sys.argv or name == "Oil"
    if write_model:
        bpy.ops.export_scene.gltf(filepath=str(folder / (name + ".glb")), use_selection=True)
    # Separate the editable models after exporting at their local origin.
    for obj in objects:
        obj.location.x += len(bpy.data.collections) * .65


export("Egg", "Materials", [part("Shell", (0,0,.033), (.024,.024,.033), (.72,.43,.24))])
def turned(name, rings, color, roughness, alpha=1.0):
    segments = 64
    vertices = [(r*cos(tau*i/segments), r*sin(tau*i/segments), z)
                for z, r in rings for i in range(segments)]
    faces = [(j*segments+i, j*segments+(i+1)%segments,
              (j+1)*segments+(i+1)%segments, (j+1)*segments+i)
             for j in range(len(rings)-1) for i in range(segments)]
    faces += [tuple(reversed(range(segments))), tuple(range(len(vertices)-segments,len(vertices)))]
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices, [], faces)
    mesh.update()
    obj = bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(obj)
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*color,1)
    shader.inputs["Roughness"].default_value = roughness
    shader.inputs["Alpha"].default_value = alpha
    mesh.materials.append(mat)
    for face in mesh.polygons:
        face.use_smooth = True
    return obj


export("Oil", "Materials", [
    turned("Golden glass", [(0,.046),(.004,.054),(.012,.057),(.202,.057),
           (.215,.055),(.236,.043),(.251,.026),(.258,.019),(.29,.019)],
           (1,.85,.35), .13, .24),
    turned("Sunflower oil", [(.009,.048),(.015,.053),(.201,.053),
           (.212,.052),(.222,.048),(.221,.046)], (1,.73,.018), .20),
    turned("Screw cap", [(.282,.021),(.285,.023),(.307,.023),(.310,.020)],
           (.19,.12,.027), .32),
    turned("Tamper band", [(.274,.020),(.276,.022),(.281,.022)], (.83,.57,.12), .28)])
export("Salt", "Materials", [
    part("Salt shaker", (0,0,.045), (.025,.025,.045), white, True),
    part("Shaker lid", (0,0,.091), (.026,.026,.009), metal)])
export("Teaspoon", "Tools", [
    part("Bowl", (0,0,.006), (.017,.025,.005), metal),
    part("Stem", (0,.072,.007), (.005,.058,.004), metal)])
def decorated(objects, style, width, depth):
    # Planar UVs keep the painted rim and grain continuous over the top faces.
    size = 512
    y,x = np.mgrid[0:size,0:size] / (size-1)
    rng = np.random.default_rng(41)
    def noise(cells):
        grid = rng.random((cells+1,cells+1))
        u,v = x*cells,y*cells
        i,j = np.minimum(u.astype(int),cells-1),np.minimum(v.astype(int),cells-1)
        a,b = u-i,v-j
        a,b = a*a*(3-2*a),b*b*(3-2*b)
        return (1-b)*((1-a)*grid[j,i]+a*grid[j,i+1])+b*((1-a)*grid[j+1,i]+a*grid[j+1,i+1])
    if style == "Painted porcelain":
        radius = np.hypot(2*x-1,2*y-1)
        angle = np.arctan2(y-.5,x-.5)
        rgb = np.full((size,size,3), [.95,.93,.86])
        for r in [.79,.815,.957,.98]:
            rgb[np.abs(radius-r)<.007] = [.09,.29,.39]
        petals = np.abs(radius-(.882+.034*np.cos(32*angle)))<.009
        rgb[petals] = [.08,.46,.47]
        rgb[(np.abs(radius-.885)<.013) & (np.cos(32*angle)>.86)] = [.78,.51,.19]
    elif style == "Oiled walnut":
        grain = .5+.5*np.sin(tau*(y*32+.9*noise(4)+.22*np.sin(x*11)))
        tone = .4*grain+.4*noise(7)+.2*rng.random(x.shape)
        rgb = np.array([.29,.14,.08])+tone[:,:,None]*[.34,.24,.14]
        border = np.minimum.reduce([x,1-x,y*.56,(1-y)*.56])
        rgb[(border>.028)&(border<.032)] = [.84,.65,.36]
    else:
        toast = np.clip((.56*noise(9)+.29*noise(24)+.15*noise(65)-.39)*2.6,0,1)
        rgb = np.array([.94,.77,.49])-toast[:,:,None]**2*[.61,.55,.40]
        rgb += (rng.random(x.shape)[:,:,None]-.5)*.065
    image = bpy.data.images.new(style,size,size,alpha=False)
    rgba = np.ones((size,size,4),dtype=np.float32)
    rgba[:,:,:3] = np.clip(rgb,0,1)
    image.pixels.foreach_set(rgba.ravel())
    image.pack()
    mat = bpy.data.materials.new(style)
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Roughness"].default_value = {"Painted porcelain":.22,"Oiled walnut":.39,"Baked flatbread":.84}[style]
    texture = mat.node_tree.nodes.new("ShaderNodeTexImage")
    texture.image = image
    mat.node_tree.links.new(texture.outputs["Color"],shader.inputs["Base Color"])
    bpy.context.view_layer.update()
    for obj in objects:
        uv = obj.data.uv_layers.active or obj.data.uv_layers.new()
        for loop in obj.data.loops:
            pos = obj.matrix_world @ obj.data.vertices[loop.vertex_index].co
            uv.data[loop.index].uv = (.5+pos.x/width,.5+pos.y/depth)
        obj.data.materials[0] = mat
    return objects


export("Plate", "Tools", decorated([
    part("Porcelain", (0,0,.012), (.135,.135,.012), white),
    part("Well", (0,0,.019), (.105,.105,.006), (.98,.97,.93))],"Painted porcelain",.27,.27))
for spice, color in [("Turmeric", (.92,.48,.012)), ("Paprika", (.66,.077,.021)),
                     ("Cumin", (.40,.23,.072)), ("BlackPepper", (.065,.048,.033)),
                     ("Sumac", (.36,.045,.08))]:
    export(spice, "Materials", [
        turned("Clear spice glass", [(0,.029),(.004,.034),(.077,.034),(.085,.03),(.09,.028)],
               (.94,.98,.95),.15,.22),
        turned("Ground spice", [(.005,.029),(.01,.031),(.068,.031),(.071,.024),(.073,.009)],
               color,.91),
        turned("Brushed pewter lid", [(.087,.03),(.09,.033),(.102,.033),(.105,.03)],
               (.30,.32,.31),.30),
        turned("Cap seam", [(.091,.0332),(.093,.0336),(.094,.0332)], (.12,.14,.13),.35)])


def fried_white():
    rings = [(.20,.010),(.46,.009),(.73,.006),(.95,.004),(1,.002),(.98,.001)]
    vertices = [(0,0,.011)]
    faces = []
    segments = 80
    for radius, height in rings:
        for i in range(segments):
            angle = tau*i/segments
            edge = 1 + radius*(.065*sin(3*angle)+.06*cos(5*angle)+.035*sin(9*angle))
            vertices.append((.062*radius*edge*cos(angle), .046*radius*edge*sin(angle),
                             height+.0013*radius*(1+sin(7*angle))))
    for i in range(segments):
        faces.append((0,1+i,1+(i+1)%segments))
    for ring in range(len(rings)-1):
        for i in range(segments):
            a = 1+ring*segments+i
            b = 1+ring*segments+(i+1)%segments
            faces.append((a,a+segments,b+segments,b))
    mesh = bpy.data.meshes.new("Fried white")
    mesh.from_pydata(vertices,[],faces)
    mesh.update()
    obj = bpy.data.objects.new("Fried white",mesh)
    bpy.context.collection.objects.link(obj)
    for name,color in [("Set albumen",(.97,.95,.85)),("Golden edge",(.64,.36,.12))]:
        mat = bpy.data.materials.new(name)
        mat.diffuse_color = (*color,1)
        mesh.materials.append(mat)
    for face in mesh.polygons:
        face.use_smooth = True
        face.material_index = int(face.index >= segments*(len(rings)-1))
    return obj


export("FriedEgg", "Prepared", [fried_white(),
    turned("Golden yolk", [(.007,.022),(.010,.024),(.016,.022),(.022,.018),
           (.026,.012),(.028,.005),(.0283,.001)], (1,.73,.008),.23)])

def block(name, xyz, size, rgb):
    bpy.ops.mesh.primitive_cube_add(size=1, location=xyz)
    obj = bpy.context.object
    obj.name = name
    obj.dimensions = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    bevel = obj.modifiers.new("Rounded edges", "BEVEL")
    bevel.width = min(size) * .22
    bevel.segments = 3
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*rgb, 1)
    obj.data.materials.append(mat)
    return obj


def bin_parts(width, depth, height, color):
    parts = [block("Base", (0,0,.005), (width,depth,.01), color)]
    for side in (-1,1):
        parts.append(block("Side", (side*(width-.01)/2,0,height/2), (.01,depth,height), color))
        parts.append(block("Lip", (0,side*(depth-.01)/2,height/2), (width,.01,height), color))
    return parts


wood = (.46,.27,.12)
export("ServingTray", "Tools", decorated(bin_parts(.68,.38,.03,wood),"Oiled walnut",.68,.38))
export("BreadBox", "Storage", bin_parts(.56,.39,.14,wood) + [
    block("Stand", (0,0,-.36), (.45,.30,.72), wood)])
export("Bread", "Materials", decorated([part("Flatbread", (0,0,.014), (.133,.082,.014), (.78,.48,.20))] + [
    part("Toasted blister", (x,y,.025), (.014,.009,.003), (.52,.28,.09))
    for x,y in [(-.05,.018),(.02,.03),(.06,-.019),(-.022,-.027)]],"Baked flatbread",.266,.164))
carton = bin_parts(.32,.26,.023,(.53,.44,.31))
for col in range(5):
    for row in range(4):
        bpy.ops.mesh.primitive_torus_add(location=((col-2)*.061,(row-1.5)*.061,.018),
            major_radius=.023, minor_radius=.005)
        cup = bpy.context.object
        cup.name = "Egg cup"
        cup.data.materials.append(carton[0].data.materials[0])
        carton.append(cup)
export("EggCarton", "Storage", carton)
export("UtensilHolder", "Storage", bin_parts(.32,.31,.024,wood))
export("Fork", "Tools", [
    block("Handle", (0,.053,.005), (.013,.13,.009), metal),
    block("Fork head", (0,-.015,.005), (.025,.022,.009), metal)] + [
    block("Tine", (x,-.042,.005), (.003,.04,.007), metal) for x in (-.011,-.004,.004,.011)])
export("TableKnife", "Tools", [
    block("Handle", (0,.052,.006), (.015,.11,.012), wood),
    block("Blade", (0,-.05,.006), (.021,.10,.004), metal)])

for name, length in [("FryingPan", .46), ("Spatula", .31)]:
    with bpy.data.libraries.load(str(source / "tools/KitchenTools.blend")) as (_, target):
        target.collections = [name]
    collection = target.collections[0]
    bpy.context.scene.collection.children.link(collection)
    objects = list(collection.all_objects)
    bpy.context.view_layer.update()
    corners = [obj.matrix_world @ Vector(c) for obj in objects for c in obj.bound_box]
    low = Vector([min(c[i] for c in corners) for i in range(3)])
    high = Vector([max(c[i] for c in corners) for i in range(3)])
    base = (low + high) / 2
    base.z = low.z
    factor = length / max(high - low)
    for obj in objects:
        if not obj.parent:
            obj.location = (obj.location - base) * factor
            obj.scale *= factor
    export(name, "Tools", objects)

bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(source / "FriedEggProps.blend"))
