import bpy
import numpy as np
from pathlib import Path
from mathutils import Vector

out = Path(__file__).resolve().parent
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene

def mat(name, rgb, metal=0, alpha=1):
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*rgb, alpha)
    m.use_nodes = True
    p = m.node_tree.nodes.get("Principled BSDF")
    for key, value in [('Base Color', (*rgb, 1)), ('Metallic', metal), ('Alpha', alpha), ('Roughness', .24 if alpha < 1 else .45)]:
        p.inputs[key].default_value = value
    return m

frame = mat('Dark anodized bronze', (.075,.06,.044), .72)
brass = mat('Brushed champagne door trim', (.60,.39,.18), .75)
glass = mat('Clear blue-green glazing', (.49,.83,.82), .05,.19)
stone = mat('Warm limestone', (.62,.56,.46))
roof = mat('Ivory ceiling', (.85,.82,.74))

def surface(material, stem, roughness, relief):
    material.name = stem.replace('-', ' ')
    nodes = material.node_tree.nodes
    link = material.node_tree.links.new
    shader = nodes.get('Principled BSDF')
    base = bpy.data.images.load(str(out/'images'/f'{stem}.png'))
    color = nodes.new('ShaderNodeTexImage')
    color.image = base
    link(color.outputs['Color'], shader.inputs['Base Color'])
    w, h = base.size
    pixels = np.empty(w*h*4, dtype=np.float32)
    base.pixels.foreach_get(pixels)
    gray = pixels.reshape(h,w,4)[:,:,:3].mean(axis=2)
    detail = np.clip((gray-gray.mean()) / max(gray.std(), .01), -3, 3)
    dx = (np.roll(detail,1,1)-np.roll(detail,-1,1))*relief
    dy = (np.roll(detail,1,0)-np.roll(detail,-1,0))*relief
    normal = np.stack((dx,dy,np.ones_like(dx)), axis=2)
    normal /= np.linalg.norm(normal,axis=2,keepdims=True)
    for suffix in ('Roughness','Normal'):
        data = np.ones((h,w,4), dtype=np.float32)
        if suffix == 'Normal':
            data[:,:,:3] = normal*.5+.5
        else:
            data[:,:,:3] = np.clip(roughness-detail*.025,0,1)[:,:,None]
        im = bpy.data.images.new(f'{stem}-{suffix}',w,h,alpha=False)
        im.colorspace_settings.name = 'Non-Color'
        im.pixels.foreach_set(data.ravel())
        filename = f'{stem}-{suffix}.png'
        im.filepath_raw = str(out/'images'/filename)
        im.save()
        tex = nodes.new('ShaderNodeTexImage')
        tex.image = im
        if suffix == 'Normal':
            convert = nodes.new('ShaderNodeNormalMap')
            link(tex.outputs['Color'],convert.inputs['Color'])
            link(convert.outputs['Normal'],shader.inputs['Normal'])
        else:
            link(tex.outputs['Color'],shader.inputs['Roughness'])

surface(stone,'Honed-terrazzo',.42,.045)
surface(roof,'Ivory-plaster',.86,.10)

def group(name):
    global collection
    collection = bpy.data.collections.new(name)
    scene.collection.children.link(collection)

def box(name, pos, size, material):
    bpy.ops.mesh.primitive_cube_add(size=1, location=pos)
    o = bpy.context.object
    o.name = name
    for c in list(o.users_collection):
        c.objects.unlink(o)
    collection.objects.link(o)
    for v in o.data.vertices:
        for i in range(3):
            v.co[i] *= size[i]
    o.data.materials.append(material)
    return o

group('01 Floors')
box('Salon floor',(-8,0,-.35),(32,16,.7),stone)
box('Kitchen floor',(16,0,-.35),(16,16,.7),stone)

def wall(name, side, fixed, door=False):
    group(name)
    def part(label, u, z, width, height, depth, material, offset=0):
        pos = (fixed+offset,u,z) if side else (u,fixed+offset,z)
        size = (depth,width,height) if side else (width,depth,height)
        return box(label,pos,size,material)
    span = 7.65 if side else 24
    def bays(a,b,n):
        w = (b-a)/n
        for i in range(n):
            mid = a+(i+.5)*w
            part('Fixed glass',mid,8,w-.26,15.48,.13,glass)
            if i:
                part('Glazing mullion',a+i*w,8,.26,16,.42,frame)
        for z in (.13,15.87):
            part('Perimeter rail',(a+b)/2,z,b-a,.26,.45,frame)
    if door:
        gap = 2
        bays(-span,-gap,1)
        bays(gap,span,1)
        for u in (-gap,gap):
            part('Portal jamb',u,8,.4,16,.56,brass)
        part('Door header',0,10.3,2*gap,.4,.56,brass)
        part('Portal transom',0,13.15,2*gap-.4,5.3,.13,glass)
        part('Portal crown',0,15.86,2*gap,.28,.5,brass)
        for sign in (-1,1):
            mid = sign*(gap/2+.08)
            w = gap-.3
            part('Door leaf glass',mid,5.1,w-.36,9.58,.16,glass)
            for u in (mid-w/2+.09,mid+w/2-.09):
                part('Door stile',u,5.1,.18,9.96,.32,brass)
            for z in (.23,9.97):
                part('Door rail',mid,z,w,.22,.32,brass)
            for face in (-1,1):
                for z in (3.45,5.85):
                    part('Pull mount',sign*.66,z,.16,.16,.52,brass,face*.29)
                part('Vertical pull',sign*.66,4.65,.18,2.72,.2,brass,face*.56)
    else:
        bays(-span,span,10)
    for u in (-span+.13,span-.13):
        part('End jamb',u,8,.26,16,.48,frame)

wall('02 Entrance facade',True,-23.7,True)
wall('03 Rear facade',True,23.7)
wall('04 South facade',False,-7.7)
wall('05 North facade',False,7.7)
wall('06 Kitchen glass partition',True,8,True)
group('07 Ceiling')
box('Full ceiling slab',(0,0,16.32),(48,16,.64),roof)

# Fit the glazing, portals, and ceiling to the finished clear height.
scene.unit_settings.system = 'METRIC'
for obj in scene.objects:
    if obj.users_collection[0].name != '01 Floors':
        obj.location.z *= 6 / 16
        for vertex in obj.data.vertices:
            vertex.co.z *= 6 / 16

for obj in scene.objects:
    if obj.active_material not in (stone,roof):
        continue
    mesh = obj.data
    uv = mesh.uv_layers.active.data
    repeat = 1.2 if obj.active_material == stone else .8
    for face in mesh.polygons:
        axes = [i for i in range(3) if abs(face.normal[i]) < .5]
        for loop in face.loop_indices:
            p = mesh.vertices[mesh.loops[loop].vertex_index].co + obj.location
            uv[loop].uv = (p[axes[0]]/repeat,p[axes[1]]/repeat)


# Rear-wall exhausts above the barbecue, griddle, range, and bread oven.
slab = bpy.data.objects['Full ceiling slab']
for x,y,radius in [(23.125,4.02,.232),(23.125,1.87,.232),
                   (23.125,-.71,.232),(14,-6.50,.152)]:
    bpy.ops.mesh.primitive_cylinder_add(vertices=64, radius=radius, depth=1,
                                        location=(x,y,6.12))
    cutter = bpy.context.object
    penetration = slab.modifiers.new('Exhaust penetration', 'BOOLEAN')
    penetration.operation = 'DIFFERENCE'
    penetration.object = cutter
    bpy.context.view_layer.objects.active = slab
    bpy.ops.object.modifier_apply(modifier=penetration.name)
    bpy.data.objects.remove(cutter, do_unlink=True)

steel = mat('Satin stainless steel', (.52,.56,.57), .85)
enamel = mat('Eucalyptus powder coat', (.13,.22,.19), .28)
liner = mat('Graphite cabinet liner', (.043,.053,.05), .35)
proxy_material = mat('Invisible collision geometry', (0,0,0), alpha=0)
group('08 Collision proxies - shell')
shell_objects = list(scene.objects)
proxy_meshes = {}

def collider(name, mesh, location, parent=None):
    if mesh not in proxy_meshes:
        proxy = mesh.copy()
        proxy.materials.clear()
        proxy.materials.append(proxy_material)
        proxy_meshes[mesh] = proxy
    obj = bpy.data.objects.new(name+'-colonly', proxy_meshes[mesh])
    collection.objects.link(obj)
    obj.parent = parent
    obj.location = location
    obj.display_type = 'WIRE'

for obj in shell_objects:
    collider(obj.name,obj.data,obj.location)

for area in bpy.context.screen.areas:
    if area.type == 'VIEW_3D':
        s = area.spaces.active
        s.shading.type = 'MATERIAL'
        s.overlay.show_overlays = False
        s.region_3d.view_rotation = Vector((.32,1,.035)).to_track_quat('-Z','Y')
        s.region_3d.view_location = (0,0,7)
        s.region_3d.view_distance = 144
bpy.ops.object.select_all(action='DESELECT')
bpy.context.preferences.filepaths.save_version = 0
restaurant = out/'Restaurant.blend'
model_path = out.parent / 'fixedmodels' / 'Kitchen.glb'
model_path.parent.mkdir(parents=True, exist_ok=True)
bpy.ops.export_scene.gltf(filepath=str(model_path))
for image in bpy.data.images:
    if image.filepath:
        image.filepath_raw = '//images/' + Path(image.filepath).name
# Retain the editable cabinet assemblies when rebuilding the architectural shell.
if restaurant.exists():
    with bpy.data.libraries.load(str(restaurant)) as (source, assets):
        assets.collections = [name for name in ('Cabinet pair','Drawer cabinet') if name in source.collections]
    for cabinetry in assets.collections:
        scene.collection.children.link(cabinetry)
        for obj in cabinetry.objects:
            if obj.parent is None:
                obj.location.x = 23.42
                obj.location.y = -3.005 if cabinetry.name == 'Cabinet pair' else -1.925
staged = out/'Restaurant.rebuild.blend'
bpy.ops.wm.save_as_mainfile(filepath=str(staged),relative_remap=False)
staged.replace(restaurant)
