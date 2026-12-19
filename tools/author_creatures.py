"""Run only in a separate Blender background process with factory defaults."""
import hashlib
import json
from math import cos, pi, sin, tau
from pathlib import Path

import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "game" / "creatures"
OUT.mkdir(exist_ok=True)
MANIFEST = ROOT / "content/creatures.json"
spec = json.loads(MANIFEST.read_text(encoding="utf-8"))
spec["assets"] = []
spec["source_sha256"] = hashlib.sha256(Path(__file__).read_bytes()).hexdigest()
spec["blender"] = bpy.app.version_string


def author(k: int, name: str) -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.fps = 24
    scene.frame_end = 25
    verts, faces, colors, joints = [], [], [], {}
    palette = [
        ["C88136","FFE3A4","653B30","267E7D","F4B34F"],
        ["C53F23","F7AB62","45283C","F8BC49","8E2531"],
        ["41799A","A5DFD3","1F334F","FFA533","295373"],
    ][k] + ["0D1C25","FFFFFF"]
    def tint(index):
        rgb = bytes.fromhex(palette[index])
        return tuple((component/255)**2.2 for component in rgb)+(1.,)
    def form(joint, path, color, sides=10, underside=None):
        # Swept elliptical cross sections in the local plane of the spine.
        base = len(verts)
        for i, (x,y,z,width,height) in enumerate(path):
            front = Vector(path[min(len(path)-1,i+1)][:3])
            back = Vector(path[max(0,i-1)][:3])
            axis = (front-back).normalized()
            lateral = Vector((0,1,0))
            up = axis.cross(lateral).normalized()
            lateral = up.cross(axis).normalized()
            for j in range(sides):
                angle = tau*j/sides
                p = Vector((x,y,z))+lateral*width*cos(angle)+up*height*sin(angle)
                joints.setdefault(joint,[]).append(len(verts))
                verts.append(tuple(p))
                colors.append(tint(underside if underside is not None and sin(angle)<-.45 else color))
                if i:
                    a=base+(i-1)*sides+j
                    b=base+(i-1)*sides+(j+1)%sides
                    faces.append((a,b,b+sides,a+sides))
        faces.append(tuple(reversed(range(base,base+sides))))
        faces.append(tuple(range(len(verts)-sides,len(verts))))
    def oval(joint,x,y,z,rx,ry,rz,color):
        form(joint,[(x-rx*cos(a*pi/6),y,z,ry*max(.025,sin(a*pi/6)),rz*max(.025,sin(a*pi/6))) for a in range(7)],color)
    h = [1.08,.92,.78][k]
    w = [.39,.29,.49][k]
    length = [.87,1.04,.72][k]
    skull = [1.50,1.05,.74][k]
    hx = length+.25
    anchors={"Root":(0,0,0),"Spine":(0,0,h),"Skull":(length*.66,0,h+.1),"Tail":(-length*.77,0,h)}
    form("Spine",[(x*length,0,h+z,w*r,w*r*1.12) for x,z,r in
        [(-1,.02,.16),(-.83,.02,.82),(-.55,.01,1),(-.23,.015,.93),(.12,0,.87),(.46,.015,1.06),(.71,.04,.94),(.96,.09,.46)]],0,16,1)
    form("Skull",[(length*.54,0,h,.29,.30),(length*.84,0,(skull+h)/2,.22,.26),
        (hx-.14,0,skull,.23,.24),(hx+.08,0,skull,.24,.22),
        (hx+.24,0,skull-.04,.16,.15),(hx+.4,0,skull-.1,.115,.098)],0,14,1)
    oval("Skull",hx+.39,0,skull-.075,.084,.131,.078,5)
    for side in [-1,1]:
        oval("Skull",hx+.11,side*.203,skull+.041,.099,.044,.083,2)
        oval("Skull",hx+.127,side*.232,skull+.045,.063,.032,.062,3)
        oval("Skull",hx+.14,side*.254,skull+.048,.038,.021,.049,5)
        oval("Skull",hx+.156,side*.275,skull+.068,.014,.01,.014,6)
        form("Skull",[(hx-.09,side*.14,skull+.105,.09,.105),(hx-.19,side*.25,skull+.235,.075,.096),
            (hx-.28,side*.32,skull+(.29 if k!=1 else .42),.008,.009)],2,8,1)
        if k==0:
            form("Skull",[(hx,side*.1,skull+.15,.066,.081),(hx-.13,side*.14,skull+.42,.057,.071),
                (hx-.28,side*.21,skull+.54,.045,.055),(hx-.31,side*.27,skull+.76,.006,.009)],3)
            form("Skull",[(hx-.17,side*.17,skull+.46,.052,.05),(hx-.09,side*.21,skull+.66,.006,.008)],4)
        for j in range(5):
            x=length*(j-2)*.245
            if k==1:
                form("Spine",[(x,side*w*.9,h-.08,.028,.015),(x-.08,side*w*.91,h+.08,.044,.062),
                    (x-.16,side*w*.56,h+.247,.056,.079)],2,8)
            elif k==0:
                oval("Spine",x,side*w*.86,h+.126+.048*sin(j*2),.056,.056,.054,1)
        for fore in [False,True]:
            bone=("Fore" if fore else "Hind")+("L" if side==1 else "R")
            x=length*(.57 if fore else -.61)
            y=side*w*.62
            anchors[bone]=(x,y,h)
            bend=.1 if fore else -.13
            form(bone,[(x,y,h+.18,.08,.09),(x,y,h-.04,.158,.202),
                (x-bend*.38,y,h*.67,.113,.13),(x+bend,y,h*.42,.079,.096),
                (x+.02,y,.11,.061,.069)],0,10,2)
            oval(bone,x+.069,y,.093,.152,.098,.093,2)
    if k==2:
        for j in range(5):
            x=(j-2)*.24
            r=1-.09*(j-2)**2
            oval("Spine",x,0,h+.27,.254,.55*r,.31*r,4 if j%2 else 2)
            form("Spine",[(x,0,h+.44*r,.096,.13),(x-.1,0,h+.77*r,.01,.01)],3,7)
    if k==1:
        for j in range(4):
            x=.53+j*.12
            form("Spine",[(x,0,h+.2,.12,.145),(x-.21,0,h+.49,.015,.01)],4,8)
    tail=1.21 if k==1 else .47
    form("Tail",[(-length*.78-tail*t,0,h+.13*sin(t*5),r,r) for t,r in
        [(0,.094),(.32,.104),(.66,.127),(.9,.11),(1,.015)]],2 if k==1 else 1)
    mesh=bpy.data.meshes.new(name+"Hide")
    mesh.from_pydata(verts,[],faces)
    mesh.update()
    paint=mesh.color_attributes.new(name="Color",type="FLOAT_COLOR",domain="POINT")
    for i,c in enumerate(colors):
        paint.data[i].color=c
    body=bpy.data.objects.new(name,mesh)
    scene.collection.objects.link(body)
    mat=bpy.data.materials.new(name+"Pigment")
    mat.use_nodes=True
    nodes=mat.node_tree.nodes
    color=nodes.new("ShaderNodeVertexColor")
    color.layer_name="Color"
    mat.node_tree.links.new(color.outputs[0],nodes.get("Principled BSDF").inputs["Base Color"])
    mesh.materials.append(mat)
    data=bpy.data.armatures.new(name+"Bones")
    rig=bpy.data.objects.new(name+"Rig",data)
    scene.collection.objects.link(rig)
    bpy.context.view_layer.objects.active=rig
    rig.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    for key,anchor in anchors.items():
        b=data.edit_bones.new(key)
        b.head=anchor
        b.tail=Vector(anchor)+Vector((0,0,.23))
        if key!="Root":
            b.parent=data.edit_bones["Root" if key=="Spine" else "Spine"]
    bpy.ops.object.mode_set(mode="OBJECT")
    body.parent=rig
    body.modifiers.new("Skin","ARMATURE").object=rig
    for joint,indices in joints.items():
        body.vertex_groups.new(name=joint).add(indices,1.,"REPLACE")
    rig.animation_data_create()
    for clip in spec["clips"]:
        action=bpy.data.actions.new(clip)
        rig.animation_data.action=action
        action.use_fake_user=True
        for frame in range(1,26,2):
            t=(frame-1)/24
            wave=sin(t*tau)
            stride={"walk":.26,"trot":.41,"run":.58}.get(clip,0)
            for bone in rig.pose.bones:
                bone.rotation_mode="XYZ"
                bone.rotation_euler=(0,0,0)
                bone.location=(0,0,0)
                key=bone.name
                if key=="Spine":
                    bone.location.y=.012*wave+.048*stride*abs(wave)
                    if clip=="death":
                        bone.rotation_euler.x=1.45*t
                        bone.location.y=-(h-.34)*t
                    if clip=="hit":
                        bone.rotation_euler.z=.14*sin(t*pi)
                    if clip=="rest":
                        bone.location.y=-.28
                elif key=="Tail":
                    bone.rotation_euler.y=.24*wave
                elif key=="Skull":
                    bone.rotation_euler.z=.035*wave+{"eat":-.76+.07*wave,"alert":.24,"rest":-.31}.get(clip,0)
                    if clip=="turn":
                        bone.rotation_euler.y=.5*wave
                elif key!="Root":
                    sign=1 if key in ("ForeL","HindR") else -1
                    bone.rotation_euler.z=sign*stride*wave
                    bone.location.y=.13*stride*max(0,sign*cos(t*tau))
                    if clip=="rest":
                        bone.rotation_euler.z=.78 if key.startswith("Fore") else -.78
                bone.keyframe_insert("rotation_euler",frame=frame)
                bone.keyframe_insert("location",frame=frame)
    scene.frame_set(1)
    path=OUT/(name+".glb")
    bpy.ops.export_scene.gltf(filepath=str(path),export_format="GLB",export_animation_mode="ACTIONS",
        export_force_sampling=True,export_anim_single_armature=True,export_yup=True)
    triangles=sum(len(poly.vertices)-2 for poly in mesh.polygons)
    assert triangles<20000 and len(data.bones)==8 and path.stat().st_size>10000
    spec["assets"].append(dict(filename=path.relative_to(ROOT).as_posix(),triangles=triangles,
        sha256=hashlib.sha256(path.read_bytes()).hexdigest(),bones=len(data.bones)))
    print("CREATURE",name,triangles)


if not bpy.app.background:
    raise RuntimeError("Use an isolated background process")
for index,subject in enumerate(spec["names"]):
    author(index,subject)
MANIFEST.write_text(json.dumps(spec,indent=2,ensure_ascii=False)+"\n",encoding="utf-8")
