import bpy, bmesh, math, os
from mathutils import Vector, Matrix
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
MATS={}; SRC={}
def mat(name): return MATS[name]
def obj(name,me,m,bev=0.0012,seg=2,angle=35):
    o=bpy.data.objects.new(name,me); bpy.context.collection.objects.link(o)
    me.materials.append(mat(m))
    if bev>0:
        b=o.modifiers.new('b','BEVEL'); b.width=bev; b.segments=seg; b.limit_method='ANGLE'; b.angle_limit=math.radians(angle)
    return o
def prof(name,pts,w,m,bev=0.0012,seg=2,y=0.0,taper=None):
    """side silhouette pts [(x,z)] extruded to width w about y"""
    bm=bmesh.new()
    a=[bm.verts.new((x,y-w/2,z)) for x,z in pts]; f=bm.faces.new(a)
    r=bmesh.ops.extrude_face_region(bm,geom=[f]); vs=[v for v in r['geom'] if isinstance(v,bmesh.types.BMVert)]
    bmesh.ops.translate(bm,verts=vs,vec=(0,w,0)); bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    me=bpy.data.meshes.new(name); bm.to_mesh(me); bm.free(); return obj(name,me,m,bev,seg)
def cyl(name,x0,x1,r,m,z=0,y=0,r2=None,n=20,bev=0.0008,axis='X'):
    bm=bmesh.new(); L=x1-x0
    bmesh.ops.create_cone(bm,cap_ends=True,segments=n,radius1=r,radius2=r if r2 is None else r2,depth=L)
    R={'X':Matrix.Rotation(math.pi/2,4,'Y'),'Y':Matrix.Rotation(-math.pi/2,4,'X'),'Z':Matrix.Identity(4)}[axis]
    c={'X':((x0+x1)/2,y,z),'Y':(z,(x0+x1)/2,y),'Z':(z,y,(x0+x1)/2)}[axis]
    bm.transform(Matrix.Translation(c)@R); me=bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    return obj(name,me,m,bev,1)
def loft(name,secs,m,n=16,p=2.6,bev=0):
    """superellipse sections [(x,z,half_h,half_w)] along x: stocks, handguards"""
    bm=bmesh.new(); rings=[]
    for s in secs:
        x,z,h,w=s[:4]; lean=s[4] if len(s)>4 else 0.0
        ring=[]
        for i in range(n):
            t=2*math.pi*(i+0.5)/n; c,sn=math.cos(t),math.sin(t)
            yy=w*abs(c)**(2/p)*(1 if c>=0 else -1); zz=h*abs(sn)**(2/p)*(1 if sn>=0 else -1)
            ring.append(bm.verts.new((x+lean*zz,yy,z+zz)))
        rings.append(ring)
    for a,b in zip(rings,rings[1:]):
        for i in range(n): bm.faces.new((a[i],a[(i+1)%n],b[(i+1)%n],b[i]))
    bm.faces.new(rings[0][::-1]); bm.faces.new(rings[-1]); bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    me=bpy.data.meshes.new(name); bm.to_mesh(me); bm.free(); return obj(name,me,m,bev or 0.001,2,50)
def tube(name,pts,r,m,y=0,n=8,flat=None):
    """a bent rod or strip through [(x,z)]; flat=(thick,width) for a strip"""
    P=[Vector((x,y,z)) for x,z in pts]; bm=bmesh.new(); rings=[]
    for i,p in enumerate(P):
        d=((P[min(i+1,len(P)-1)]-P[max(i-1,0)])).normalized(); up=Vector((0,1,0)); s=d.cross(up).normalized()
        if flat: c=[s*flat[0]/2+up*flat[1]/2, s*flat[0]/2-up*flat[1]/2, -s*flat[0]/2-up*flat[1]/2, -s*flat[0]/2+up*flat[1]/2]
        else: c=[s*r*math.cos(2*math.pi*k/n)+up*r*math.sin(2*math.pi*k/n) for k in range(n)]
        rings.append([bm.verts.new(p+q) for q in c])
    k=len(rings[0])
    for a,b in zip(rings,rings[1:]):
        for i in range(k): bm.faces.new((a[i],a[(i+1)%k],b[(i+1)%k],b[i]))
    bm.faces.new(rings[0][::-1]); bm.faces.new(rings[-1]); bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    me=bpy.data.meshes.new(name); bm.to_mesh(me); bm.free(); return obj(name,me,m,0.0005 if flat else 0,1)
def words(text,x,z,w,h=.004,m='mark',side=-1,tilt=0.0):
    """stamped letters on a side face `w` wide, read from outside; x, z their middle"""
    cu=bpy.data.curves.new('t','FONT'); cu.body=text; cu.size=h*1.4; cu.extrude=.00012; cu.align_x='CENTER'; cu.align_y='CENTER'; cu.resolution_u=2
    o=bpy.data.objects.new('t',cu); bpy.context.collection.objects.link(o); bpy.context.view_layer.update()
    me=bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); bpy.data.objects.remove(o,do_unlink=True)
    R=Matrix.Rotation(math.pi/2,4,'X')
    if side>0: R=Matrix.Rotation(math.pi,4,'Z')@R
    me.transform(Matrix.Translation((x,side*(w/2+.0001),z))@Matrix.Rotation(tilt,4,'Y')@R); return obj('t',me,m,0)
def screw(x,z,y,r=.0036,m='steel',turn=.5,axis='Y'):
    """a slotted screw head standing on the face at y (its sign is the side)"""
    s=1 if y>0 else -1; h=cyl('sc',y-.0004*s if s>0 else y-.0012,y+.0012 if s>0 else y+.0004,r,m,z=x,y=z,axis='Y',n=18,bev=.0004)
    c,q=math.cos(turn),math.sin(turn); P=[(x+a*r*1.2*c-b*.0005*q,z+a*r*1.2*q+b*.0005*c) for a,b in((-1,-1),(1,-1),(1,1),(-1,1))]
    cut(h,prof('q',P,.0011,'dark',0,y=y+.0012*s)); return h
def checker(x0,x1,z0,z1,y,m,n=9,lean=.0,d=.0009):
    """crossed lines cut for the hand: raised ribs both ways on a side face at y"""
    for s in(-1,1):
        for i in range(n):
            t=(i+.5)/n; a=x0+(x1-x0)*t; L=(z1-z0)
            p,q=(a-s*L*.35,z0),(a+s*L*.35,z1)
            p=(min(max(p[0],x0),x1),p[1]); q=(min(max(q[0],x0),x1),q[1])
            tube('ck',[(p[0],p[1]),((p[0]+q[0])/2,(p[1]+q[1])/2),(q[0],q[1])],0,m,y=y,flat=(d,d))
def arc(cx,cz,r,a0,a1,n=10):
    return [(cx+r*math.cos(math.radians(a0+(a1-a0)*i/n)),cz+r*math.sin(math.radians(a0+(a1-a0)*i/n))) for i in range(n+1)]
def cut(o,c):
    """boolean difference applied before the bevel; the cutter is removed"""
    bpy.context.view_layer.update()
    m=o.modifiers.new('c','BOOLEAN'); m.object=c; m.operation='DIFFERENCE'; m.solver='EXACT'
    bpy.context.view_layer.objects.active=o
    while o.modifiers[0]!=m: bpy.ops.object.modifier_move_up(modifier=m.name)
    for x in list(c.modifiers): c.modifiers.remove(x)
    bpy.ops.object.modifier_apply(modifier=m.name); bpy.data.objects.remove(c,do_unlink=True)
def N(t,ty,**k):
    n=t.nodes.new(ty)
    for a,b in k.items(): setattr(n,a,b)
    return n
def surface(name,c1,c2,rough,metal,scale=(40,40,40),wear=None,wear_rough=0.35,bump=0.15,grain=False,wear_amt=1.0):
    """a procedural surface: two colours by noise, bare edges where hands and holsters rub, fine bump"""
    m=bpy.data.materials.new(name); m.use_nodes=True; t=m.node_tree; L=t.links
    bs=next(n for n in t.nodes if n.type=='BSDF_PRINCIPLED')
    tc=N(t,'ShaderNodeTexCoord'); mp=N(t,'ShaderNodeMapping'); mp.inputs['Scale'].default_value=scale; L.new(tc.outputs['Object'],mp.inputs['Vector'])
    no=N(t,'ShaderNodeTexNoise'); no.inputs['Scale'].default_value=1; no.inputs['Detail'].default_value=8; no.inputs['Roughness'].default_value=.65
    if grain: no.inputs['Distortion'].default_value=1.2
    L.new(mp.outputs[0],no.inputs['Vector'])
    ra=N(t,'ShaderNodeValToRGB'); ra.color_ramp.elements[0].position=.32; ra.color_ramp.elements[1].position=.68
    ra.color_ramp.elements[0].color=(*c1,1); ra.color_ramp.elements[1].color=(*c2,1); L.new(no.outputs['Fac'],ra.inputs[0])
    col=ra.outputs[0]; rg=N(t,'ShaderNodeMapRange'); rg.inputs[3].default_value=rough-.1; rg.inputs[4].default_value=rough+.12; L.new(no.outputs['Fac'],rg.inputs[0]); ro=rg.outputs[0]
    ge=N(t,'ShaderNodeNewGeometry')
    if wear:
        bv=N(t,'ShaderNodeBevel',samples=8); bv.inputs['Radius'].default_value=.0022
        dt=N(t,'ShaderNodeVectorMath',operation='DOT_PRODUCT'); L.new(bv.outputs[0],dt.inputs[0]); L.new(ge.outputs['Normal'],dt.inputs[1])
        n2=N(t,'ShaderNodeTexNoise'); n2.inputs['Scale'].default_value=60; n2.inputs['Detail'].default_value=6; L.new(tc.outputs['Object'],n2.inputs['Vector'])
        e=N(t,'ShaderNodeMath',operation='SUBTRACT'); e.inputs[0].default_value=1; L.new(dt.outputs['Value'],e.inputs[1])
        k=N(t,'ShaderNodeMath',operation='MULTIPLY'); L.new(e.outputs[0],k.inputs[0]); L.new(n2.outputs['Fac'],k.inputs[1])
        mr=N(t,'ShaderNodeMapRange'); mr.inputs[1].default_value=.012; mr.inputs[2].default_value=.09; mr.inputs[4].default_value=wear_amt; L.new(k.outputs[0],mr.inputs[0])
        mx=N(t,'ShaderNodeMix',data_type='RGBA'); L.new(mr.outputs[0],mx.inputs[0]); L.new(col,mx.inputs[6]); mx.inputs[7].default_value=(*wear,1); col=mx.outputs[2]
        m2=N(t,'ShaderNodeMix'); L.new(mr.outputs[0],m2.inputs[0]); L.new(ro,m2.inputs[2]); m2.inputs[3].default_value=wear_rough; ro=m2.outputs[0]
    L.new(col,bs.inputs['Base Color']); L.new(ro,bs.inputs['Roughness']); bs.inputs['Metallic'].default_value=metal
    bp=N(t,'ShaderNodeBump'); bp.inputs['Strength'].default_value=bump; bp.inputs['Distance'].default_value=.0006; L.new(no.outputs['Fac'],bp.inputs['Height']); L.new(bp.outputs[0],bs.inputs['Normal'])
    SRC[name]=(col.node.name,[i for i,o in enumerate(col.node.outputs) if o==col][0]); m['metal']=metal
    MATS[name]=m
def surfaces():
    MATS.clear()
    surface('blued',(.018,.019,.022),(.034,.035,.039),.42,.9,(55,55,55),wear=(.36,.35,.33),wear_rough=.3,bump=.12)
    surface('steel',(.20,.195,.185),(.33,.32,.30),.36,1.0,(90,90,90),wear=(.5,.49,.47),bump=.1)
    surface('park',(.045,.046,.045),(.075,.074,.07),.6,.75,(120,120,120),wear=(.33,.32,.30),bump=.25)
    surface('wood',(.075,.028,.010),(.21,.088,.032),.46,0,(9,70,70),wear=(.30,.155,.07),wear_rough=.62,bump=.3,grain=True,wear_amt=.6)
    surface('walnut',(.035,.016,.008),(.115,.052,.022),.4,0,(8,75,75),wear=(.20,.10,.045),wear_rough=.6,bump=.28,grain=True,wear_amt=.55)
    surface('bakelite',(.10,.028,.012),(.15,.045,.018),.34,0,(35,35,35),wear=(.24,.10,.05),bump=.06,wear_amt=.5)
    surface('mark',(.42,.41,.38),(.55,.54,.50),.7,.2,(200,200,200),bump=0)
    surface('rubber',(.012,.012,.012),(.022,.021,.02),.8,0,(200,200,200),bump=.4)
    surface('dark',(.004,.004,.004),(.007,.007,.007),.9,0,(50,50,50),bump=0)
def finish(name,out,size=1024):
    """joins, unwraps, bakes colour / normal / occlusion+roughness+metal, writes glTF"""
    sc=bpy.context.scene; ob=[o for o in sc.objects if o.type=='MESH']
    dg=bpy.context.evaluated_depsgraph_get()
    for o in ob:
        me=bpy.data.meshes.new_from_object(o.evaluated_get(dg)); o.modifiers.clear(); o.data=me
    bpy.ops.object.select_all(action='DESELECT')
    for o in ob: o.select_set(True)
    bpy.context.view_layer.objects.active=ob[0]; bpy.ops.object.join(); o=bpy.context.object; o.name=name
    bpy.ops.object.shade_auto_smooth(angle=math.radians(40)) if hasattr(bpy.ops.object,'shade_auto_smooth') else None
    for m in list(o.modifiers): bpy.ops.object.modifier_apply(modifier=m.name)
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.quads_convert_to_tris(); bpy.ops.uv.smart_project(angle_limit=math.radians(60),island_margin=.004); bpy.ops.object.mode_set(mode='OBJECT')
    sc.render.engine='CYCLES'; sc.cycles.samples=12; sc.cycles.device='CPU'; sc.render.bake.margin=6
    if sc.world is None: sc.world=bpy.data.worlds.new('w')
    sc.world.light_settings.distance=.05
    def bake(tag,ty,cs,**k):
        im=bpy.data.images.new(tag,size,size); im.colorspace_settings.name=cs
        for s in o.material_slots:
            t=s.material.node_tree; n=t.nodes.get('BK') or N(t,'ShaderNodeTexImage',name='BK'); n.image=im; t.nodes.active=n
        bpy.ops.object.bake(type=ty,**k); return im
    nor=bake('nor','NORMAL','Non-Color'); ro=bake('ro','ROUGHNESS','Non-Color'); ao=bake('ao','AO','Non-Color')
    save={}
    def emit(src):
        for s in o.material_slots:
            t=s.material.node_tree; e=t.nodes.get('EM') or N(t,'ShaderNodeEmission',name='EM'); ou=next(n for n in t.nodes if n.type=='OUTPUT_MATERIAL')
            if src=='col': nn,i=SRC[s.material.name]; t.links.new(t.nodes[nn].outputs[i],e.inputs[0])
            else:
                for l in list(e.inputs[0].links): t.links.remove(l)
                v=s.material['metal']; e.inputs[0].default_value=(v,v,v,1)
            t.links.new(e.outputs[0],ou.inputs[0])
    emit('col'); co=bake('co','EMIT','sRGB'); emit('met'); me_=bake('me','EMIT','Non-Color')
    import numpy as np
    def px(i): a=np.empty(size*size*4,np.float32); i.pixels.foreach_get(a); return a.reshape(-1,4)
    A,R,M,C=px(ao),px(ro),px(me_),px(co); arm=np.ones_like(A); arm[:,0]=A[:,0]; arm[:,1]=R[:,0]; arm[:,2]=M[:,0]
    C=C.copy(); C[:,:3]*=(.45+.55*A[:,:1])   # grime in the corners
    os.makedirs(out+'/textures',exist_ok=True)
    def write(tag,a,cs):
        i=bpy.data.images.new(name+tag,size,size); i.colorspace_settings.name=cs; i.pixels.foreach_set(np.clip(a,0,1).ravel()); i.filepath_raw=f'{out}/textures/{name}{tag}_1k.jpg'; i.file_format='JPEG'; i.save(quality=92); return i
    ci,ai,ni=write('_diff',C,'sRGB'),write('_arm',arm,'Non-Color'),write('_nor_gl',px(nor),'Non-Color')
    m=bpy.data.materials.new(name); m.use_nodes=True; t=m.node_tree; bs=next(n for n in t.nodes if n.type=='BSDF_PRINCIPLED')
    def tex(i,cs): n=N(t,'ShaderNodeTexImage'); n.image=i; return n
    t.links.new(tex(ci,0).outputs[0],bs.inputs['Base Color']); se=N(t,'ShaderNodeSeparateColor'); t.links.new(tex(ai,0).outputs[0],se.inputs[0]); t.links.new(se.outputs[1],bs.inputs['Roughness']); t.links.new(se.outputs[2],bs.inputs['Metallic'])
    nm=N(t,'ShaderNodeNormalMap'); t.links.new(tex(ni,0).outputs[0],nm.inputs['Color']); t.links.new(nm.outputs[0],bs.inputs['Normal'])
    o.data.materials.clear(); o.data.materials.append(m)
    for p in o.data.polygons: p.material_index=0
    bpy.ops.export_scene.gltf(filepath=f'{out}/{name}_1k.gltf',export_format='GLTF_SEPARATE',export_texture_dir='textures',export_keep_originals=True,export_tangents=True,use_selection=True)
    print('GUN',name,'tris',len(o.data.polygons),'size',[round(v,3) for v in o.dimensions]); return o
def picture(o,path,side=-1,w=1400,h=600):
    sc=bpy.context.scene; cs=[o.matrix_world@Vector(c) for c in o.bound_box]; c=sum(cs,Vector())/8; L=max(o.dimensions.x,o.dimensions.z*2.5)
    cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); sc.collection.objects.link(cam); cam.data.lens=70
    cam.location=c+Vector((L*.35,side*L*2.15,L*.55)); cam.rotation_euler=(c-cam.location).to_track_quat('-Z','Y').to_euler(); sc.camera=cam; cam.data.clip_start=.01
    for p,e,s in (((.5,side*1.2,1.4),24,.8),((-1.2,side*.8,.5),10,.6),((.3,-side*1.0,1.0),16,.5)):
        l=bpy.data.lights.new('l','AREA'); l.energy=e; l.size=s; lo=bpy.data.objects.new('l',l); sc.collection.objects.link(lo); lo.location=c+Vector(p); lo.rotation_euler=(c-lo.location).to_track_quat('-Z','Y').to_euler()
    sc.world.use_nodes=True; b=next(n for n in sc.world.node_tree.nodes if n.type=='BACKGROUND'); b.inputs[0].default_value=(.35,.38,.42,1); b.inputs[1].default_value=.8
    sc.cycles.samples=24; sc.render.resolution_x=w; sc.render.resolution_y=h; sc.render.filepath=path; bpy.ops.render.render(write_still=True)
