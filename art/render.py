"""Original low-poly articulated characters. Run blender -b -t 4 -P art/render.py."""
from pathlib import Path
from math import sin, cos, pi
import bpy
from mathutils import Vector
ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'assets'/'sprites'
OUT.mkdir(exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
s=bpy.context.scene
s.render.engine='BLENDER_WORKBENCH'
s.render.resolution_x=s.render.resolution_y=320
s.render.resolution_percentage=100
s.render.film_transparent=True
s.display.shading.light='STUDIO'
s.display.shading.studiolight_rotate_z=0.4
s.display.shading.color_type='MATERIAL'
s.display.shading.show_cavity=True
s.display.shading.show_specular_highlight=False
s.display.shading.cavity_type='BOTH'
s.display.shading.curvature_ridge_factor=1.2
s.display.shading.curvature_valley_factor=0.48
s.display.shading.show_object_outline=True
s.display.shading.object_outline_color=(0.023,0.04,0.055)
s.display.render_aa='8'
s.view_settings.view_transform='Standard'
bpy.ops.object.camera_add(location=(4.8,-11,4.2))
cam=bpy.context.object
cam.rotation_euler=(Vector((0,0,1.19))-cam.location).to_track_quat('-Z','Y').to_euler()
cam.data.type='ORTHO'
cam.data.ortho_scale=4.05
s.camera=cam
materials={}
def material(rgb):
    if rgb not in materials:
        m=bpy.data.materials.new('Pigment '+str(rgb)); m.diffuse_color=(*rgb,1); materials[rgb]=m
    return materials[rgb]
def finish(o,col,label):
    o.name=label; o.data.materials.append(material(col));return o
def ell(p,size,c,name='Form',seg=12):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg,ring_count=8,location=p)
    o=bpy.context.object;o.scale=size;return finish(o,c,name)
def taper(a,b,r1,r2,c,name='Panel',n=8):
    a,b=Vector(a),Vector(b)
    d=b-a
    bpy.ops.mesh.primitive_cone_add(vertices=n,radius1=r1,radius2=r2,depth=d.length,location=(a+b)*.5)
    o=bpy.context.object;o.rotation_euler=d.to_track_quat('Z','Y').to_euler()
    return finish(o,c,name)
def mesh(verts, faces, c, name):
    me=bpy.data.meshes.new(name);me.from_pydata(verts,[],faces);me.update()
    ob=bpy.data.objects.new(name,me);s.collection.objects.link(ob);return finish(ob,c,name)
navy=(.025,.073,.102); seal=(.07,.20,.21); teal=(.046,.38,.38); mint=(.32,.91,.78)
cream=(.81,.88,.78); gold=(.82,.40,.14); skin=(.82,.52,.34); peach=(.94,.67,.50)
hair=(.055,.09,.13); silver=(.47,.79,.80); red=(.55,.11,.055)
H=(0,0,1.31)
def actor(kind,mode,t):
    is_hero=kind=='hero'; enemy=not is_hero
    accent=teal if is_hero else (gold if kind=='warden' else red)
    edge=mint if is_hero else (.95,.48,.16)
    drag=sin(t*2*pi)
    speed=drag if mode=='run' else 0
    strike=sin(t*pi) if mode in ['cut','lift','air','dive'] else 0
    crouch=.017*sin(t*2*pi) if mode=="idle" else .16 if mode in ['hurt','dive'] else (.13 if mode=='dodge' else 0)
    lean= strike*.32+abs(speed)*.13+(.34 if mode=='dodge' else 0)-(.22 if mode=='hurt' else 0)
    def sh(p): return (p[0]+lean*max(0,p[2]-1),p[1],p[2]-crouch)
    h=sh(H); collar=sh((.05,0,1.82))
    taper(h,collar,.205,.267,navy,'Tailored cuirass')
    ell(sh((.028,-.105,1.64)),(.206,.137,.23),accent,'Lacquer breastplate')
    for j in range(3):
        taper(sh((-.15,-.225,1.73-j*.097)),sh((.18,-.232,1.70-j*.097)),.023,.013,edge,'Inlay',6)
    taper(sh((0,0,1.29)),sh((0,0,1.38)),.219,.224,gold,'Belt')
    ell(sh((.065,-.219,1.34)),(.071,.034,.061),cream,'Buckle')
    for side in [-1,1]:
        # Flaring coat panels, with a thread of contrasting lining.
        x=side*.164
        verts=[sh((x,-.156,1.37)),sh((x,.17,1.38)),sh((x+side*.14,.31+abs(speed)*.2,.81)),sh((x+side*.09,-.13,.91))]
        mesh(verts,[(0,1,2,3)],accent,'Split coat panel')
        taper(verts[2],verts[3],.015,.02,edge,'Hem',5)
    taper(sh((.05,0,1.79)),sh((.05,0,1.96)),.11,.103,cream,'High collar')
    head=sh((.078,-.018,2.099))
    if is_hero:
        ell((head[0]-.026,head[1]+.047,head[2]+.056),(.23,.207,.248),hair,'Bob silhouette')
        ell((head[0]+.045,head[1]-.075,head[2]-.022),(.168,.162,.191),peach,'Face')
        ell((head[0]-.054,head[1]-.132,head[2]+.13),(.183,.145,.104),hair,'Swept fringe')
        for i in range(3):
            taper(sh((-.057-i*.035,-.161,2.27-i*.014)),sh((.034-i*.064,-.234,2.052+i*.023)),.042,.006,hair,'Fringe lock',7)
        ell(sh((.184,-.213,2.124)),(.050,.024,.021),navy,'Lash')
        ell(sh((.193,-.235,2.121)),(.027,.012,.013),mint,'Iris')
        ell(sh((.231,-.131,2.074)),(.047,.049,.045),skin,'Nose')
        ell(sh((-.085,-.182,2.099)),(.035,.028,.049),skin,'Ear')
        ell(sh((-.087,-.19,2.047)),(.026,.021,.027),gold,'Earring')
        taper(sh((-.103,.14,2.17)),sh((-.23-abs(speed)*.15,.31,1.79)),.10,.015,hair,'Wind-swept knot')
        taper(sh((-.16,.08,1.89)),sh((-.49-abs(speed)*.15,.19,1.64)),.072,.018,edge,'Scarf tail')
    else:
        ell(head,(.223,.204,.231),navy,'Helmet')
        ell(sh((.107,-.152,2.122)),(.165,.096,.073),silver,'Visor')
        taper(sh((-.086,-.225,2.126)),sh((.225,-.214,2.108)),.022,.017,edge,'Visor lamp',6)
        if kind=='warden':
            for j in [-1,1]: taper(sh((-.035,j*.153,2.19)),sh((-.18,j*.28,2.48)),.082,.006,gold,'Crown prong')
    for si in [-1,1]:
        f=stride=si*speed*.34
        z=abs(f)*.36 if si*speed>0 else 0
        if mode in ('air','dive','lift'):
            f=si*.17+strike*.20;z=.11+strike*.16
        if mode=='dodge': f=si*.29
        hip=sh((si*.112,si*.069,1.33)); knee=sh((f*.52+si*.117,si*.095,.77+z*.58))
        ankle=(f+si*.13,si*.11,.19+z)
        taper(hip,knee,.115,.084,navy,'Upper leg')
        taper(knee,ankle,.089,.076,seal,'Boot shaft')
        ell(knee,(.105,.098,.101),accent,'Knee guard')
        ell((ankle[0]+.064,ankle[1]-.016,ankle[2]-.065),(.169,.089,.089),navy,'Boot')
        taper((ankle[0]+.144,ankle[1],ankle[2]),(ankle[0]+.175,ankle[1],ankle[2]-.07),.068,.054,gold,'Toe cap')
    for si in [-1,1]:
        shoulder=sh((si*.203,si*.137,1.775))
        elbow=sh((si*.233-speed*si*.20,si*.17,1.48))
        palm=sh((si*.25-speed*si*.30+.09,si*.18,1.26))
        if si==-1 and strike>.01:
            elbow=sh((.07+strike*.41,-.25,1.55+strike*.22))
            palm=sh((.36+strike*.39,-.35,1.46+strike*(.62 if mode=='lift' else .22)))
        taper(shoulder,elbow,.093,.069,cream if is_hero else accent,'Sleeve')
        ell(shoulder,(.129,.115,.112),accent,'Pauldron')
        taper(elbow,palm,.076,.063,navy,'Bracer')
        ell(palm,(.073,.06,.069),navy,'Glove')
        if si==-1:
            if mode=='lift': a=-1.93+3.28*t
            elif mode in ['cut','air','dive']: a=1.95-3.51*t
            elif mode=='dodge': a=-2.75
            else: a=-.86+speed*.21
            v=Vector((cos(a),-.04,sin(a))); w=Vector((-v.z,0,v.x))
            p=Vector(palm)
            taper(p-v*.18,p+v*.12,.035,.039,navy,'Hilt',6)
            taper(p+w*.126+v*.11,p-w*.123+v*.11,.026,.026,gold,'Crossguard',6)
            stem=p+v*.15; tip=p+v*(1.02 if is_hero else .86)
            mesh([stem+w*.061,stem-w*.07,p+v*.68-w*.054,tip,p+v*.83+w*.054,stem-w*.004+Vector((0,-.035,0))],
                 [(0,5,4),(4,5,3),(3,5,2),(2,5,1),(0,4,3,2,1)],silver if is_hero else gold,'Blade')
for kind, seq in {'hero':{'idle':4,'run':6,'cut':7,'lift':7,'air':6,'dive':6,'hurt':1,'dodge':2},'raider':{'idle':2,'run':4,'cut':4,'hurt':1},'warden':{'idle':2,'run':4,'cut':4,'hurt':1}}.items():
    for mode,n in seq.items():
        for i in range(n):
            for o in list(s.objects):
                if o!=cam: bpy.data.objects.remove(o,do_unlink=True)
            actor(kind,mode, i/n if mode in ['idle','run'] else (i+.20)/n)
            s.render.filepath=str(OUT/f'{kind}_{mode}_{i}.png')
            bpy.ops.render.render(write_still=True)
