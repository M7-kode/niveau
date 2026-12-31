# NIVEAU : construction des quatre pièces par script.
# Testé avec Blender 5.3.1. Pas encore essayé avec la 4.3.
import bpy, math, random, sys, os
from mathutils import Vector, Matrix
HERE=os.path.dirname(os.path.abspath(__file__))+'/'
KK={'F':HERE+'sources/kaykit-meubles/','R':HERE+'sources/kaykit-cuisine/'}
W,H,D=9.6,4.4,3.6                 # pièce : largeur, hauteur, profondeur en mètres
P=dict(rose='#F49FB0',lampe='#FFD23F',papier='#FBFCF7',eau='#0B5F57',fond='#06352F',encre='#0E2422',ecume='#BFEFE0',lilas='#BBA6E6',brique='#DB6A40',corail='#E8553A',bois='#B4623C',bois_f='#7C3A26',bois_c='#F0C489',metal='#8FA39E',feuille='#6FAE4A')
def lin(h):
    c=[int(h[i:i+2],16)/255 for i in (1,3,5)]
    return tuple(x/12.92 if x<=.04045 else ((x+.055)/1.055)**2.4 for x in c)+(1,)
M={}
def mat(k,rough=.85,emit=0):
    key=(k,rough,emit)
    if key in M: return M[key]
    m=bpy.data.materials.new(k); m.use_nodes=True; b=m.node_tree.nodes['Principled BSDF']
    c=lin(P.get(k,k)); b.inputs['Base Color'].default_value=c; b.inputs['Roughness'].default_value=rough
    b.inputs['Specular IOR Level'].default_value=.25
    if emit: b.inputs['Emission Color'].default_value=c; b.inputs['Emission Strength'].default_value=emit
    M[key]=m; return m
def flat(k,st=1.0):
    key=('flat',k,st)
    if key in M: return M[key]
    m=bpy.data.materials.new('aplat_'+k.strip('#')); m.use_nodes=True; nt=m.node_tree; nt.nodes.clear(); e=nt.nodes.new('ShaderNodeEmission'); e.inputs[0].default_value=lin(P.get(k,k)); e.inputs[1].default_value=st
    o=nt.nodes.new('ShaderNodeOutputMaterial'); nt.links.new(e.outputs[0],o.inputs['Surface']); M[key]=m; return m
def imat(f,rough=.85):
    if f in M: return M[f]
    m=bpy.data.materials.new(f); m.use_nodes=True; nt=m.node_tree; b=nt.nodes['Principled BSDF']
    t=nt.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(HERE+'../textures/'+f+'.png',check_existing=True)
    nt.links.new(t.outputs['Color'],b.inputs['Base Color']); b.inputs['Roughness'].default_value=rough; b.inputs['Specular IOR Level'].default_value=.2
    M[f]=m; return m
COL=[None]
def link(o):
    (COL[0] or bpy.context.scene.collection).objects.link(o); return o
OFF=[Vector((0,0,0))]
def mesh(name,v,f,ms,uv=None,smooth=False):
    me=bpy.data.meshes.new(name); me.from_pydata([tuple(Vector(p)+OFF[0]) for p in v],[],[x[0] if isinstance(x[0],(tuple,list)) else x for x in f])
    ms=ms if isinstance(ms,list) else [ms]
    for m in ms: me.materials.append(m)
    if isinstance(f[0][0],(tuple,list)):
        for p,x in zip(me.polygons,f): p.material_index=x[1]
    if uv:
        l=me.uv_layers.new()
        for p in me.polygons:
            for li,vi in zip(p.loop_indices,p.vertices): l.data[li].uv=uv(Vector(v[vi]),p.normal)
    return link(bpy.data.objects.new(name,me))
def box(name,x0,x1,y0,y1,z0,z1,m,bev=.025,uv=None):
    v=[(x,y,z) for x in(x0,x1) for y in(y0,y1) for z in(z0,z1)]
    f=[(0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)]
    o=mesh(name,v,f,m,uv)
    if bev:
        b=o.modifiers.new('b','BEVEL'); b.width=min(bev,.3*min(x1-x0,y1-y0,z1-z0)); b.segments=1
    return o
def cyl(name,x,y,z0,z1,r0,r1,m,n=12,axis='z'):
    v=[];
    for i in range(n):
        a=2*math.pi*i/n; v.append((r0*math.cos(a),r0*math.sin(a),0)); v.append((r1*math.cos(a),r1*math.sin(a),z1-z0))
    f=[(2*i,2*((i+1)%n),2*((i+1)%n)+1,2*i+1) for i in range(n)]+[tuple(range(0,2*n,2))[::-1],tuple(range(1,2*n,2))]
    if axis=='x': v=[(c,b,a) for a,b,c in v]
    if axis=='y': v=[(a,c,b) for a,b,c in v]
    return mesh(name,[(a+x,b+y,c+z0) for a,b,c in v],f,m)
def ball(name,x,y,z,r,m,sub=1,sc=(1,1,1)):
    import bmesh
    bm=bmesh.new(); bmesh.ops.create_icosphere(bm,subdivisions=sub,radius=r); me=bpy.data.meshes.new(name); bm.to_mesh(me); bm.free(); me.materials.append(m)
    o=bpy.data.objects.new(name,me); o.location=Vector((x,y,z))+OFF[0]; o.scale=sc; return link(o)
KC={}
def kk(k,n,loc,rot=0,s=1,tilt=(0,0),mats=None):
    """Meuble KayKit (CC0), repeint avec l'atlas NIVEAU."""
    if (k,n) not in KC:
        before=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=KK[k]+n+'.gltf'); new=[o for o in bpy.data.objects if o not in before]
        parts=[]
        for o in new:
            if o.type=='MESH':
                me=o.data.copy(); me.transform(o.matrix_world); me.materials.clear(); me.materials.append(imat('atlas_meubles' if k=='F' else 'atlas_cuisine')); parts.append(me)
        for o in new: bpy.data.objects.remove(o,do_unlink=True)
        KC[(k,n)]=parts
    r=[]
    for me in KC[(k,n)]:
        o=bpy.data.objects.new(n,me); s3=s if isinstance(s,(tuple,list)) else (s,)*3
        o.matrix_world=Matrix.Translation(Vector(loc)+OFF[0])@Matrix.Rotation(rot,4,'Z')@Matrix.Rotation(tilt[0],4,'X')@Matrix.Rotation(tilt[1],4,'Y')@Matrix.Diagonal((*s3,1)); r.append(link(o))
    return r[0]
def gap(z0,z1): return (z0,z1)
def shell(mur,sol,left,right,tex=2.4,T=.34,ext=2.2,slab=1.0):
    uvw=lambda v,n:(v.x/tex,v.z/tex) if abs(n.y)>.5 else (v.y/tex,v.z/tex)
    uvf=lambda v,n:(v.x/2.4,v.y/2.4)
    c=flat('encre')
    box('mur_fond',-ext,W+ext,D,D+.3,-slab,H+slab,c,0); mesh('papier_peint',[(0,D-.01,0),(W,D-.01,0),(W,D-.01,H),(0,D-.01,H)],[(0,1,2,3)],imat(mur),uvw)
    box('dalle',-ext,W+ext,-.02,D,-slab,-.01,c,0); mesh('sol',[(0,-.02,0),(W,-.02,0),(W,D,0),(0,D,0)],[(0,1,2,3)],imat(sol),uvf)
    box('plafond',-ext,W+ext,-.02,D,H,H+slab,c,0)
    box('plinthe',0,W,D-.06,D,0,.22,mat('papier'),.01)
    for s,(z0,z1) in ((0,left),(1,right)):
        x0,x1=(-T,0) if s==0 else (W,W+T); e0,e1=(-ext,-T) if s==0 else (W+T,W+ext); xi=0.005 if s==0 else W-.005
        if z0>0: box('mur',x0,x1,-.02,D,0,z0,c,0)
        box('mur',x0,x1,-.02,D,z1,H,c,0)
        box('mur',x0,x1,2.1,D,z0,z1,c,0)
        for a,b,y0,y1 in ((0,z0,0,D),(z1,H,0,D),(z0,z1,2.1,D)):
            if b-a>.01: mesh('papier_cote',[(xi,y0,a),(xi,y1,a),(xi,y1,b),(xi,y0,b)],[(0,1,2,3)] if s==0 else [(3,2,1,0)],imat(mur),uvw)
        box('seuil',x0-.02,x1+.02,-.05,2.12,z0-.07,z0,mat('papier'),.01) if z0>0 else None
        box('linteau',x0-.02,x1+.02,-.05,2.12,z1,z1+.09,mat('papier'),.01)
        box('dehors',e0,e1,1.9,2.1,0,H,flat('ecume',.9),0)
        # au-delà des ouvertures : couloir sombre au-dessus et au-dessous
        box('voisin_h',e0,e1,-.02,1.9,z1,H,c,0); 
        if z0>0: box('voisin_b',e0,e1,-.02,1.9,0,z0,c,0)
LANE=1.2
def boat(x,y,level,wet=0,rot=0,L=1.12,tilt=0,state=None):
    st=round(wet*3) if state is None else state
    w=wet; s=L
    dr=.09*s+.05*w
    V=[(-.5,0,.34-.16*w),(.5,0,.34-.10*w),(-.27,0,-.02),(.27,0,-.02),(0,-.17-.05*w,.20-.03*w),(0,.17+.05*w,.20-.03*w),
       (-.25,-.03,.17-.03*w),(.25,-.03,.17-.03*w),(.02+.22*w,-.02-.10*w,.70-.30*w),(-.25,.03,.17-.03*w),(.25,.03,.17-.03*w),(.02+.22*w,.02-.10*w,.70-.30*w),(-.15,-.13,-.0),(.15,-.13,-.0),(-.15,.13,-.0),(.15,.13,-.0)]
    F=[(0,2,12,4),(1,4,13,3),(4,12,13),(0,5,14,2),(1,3,15,5),(5,15,14),(2,14,15,3,13,12),(6,7,8),(10,9,11),(6,8,11,9),(7,10,11,8)]
    uv=lambda v,n:(.5+v.x*.95,.12+v.z*1.15) if abs(n.x)<.9 else (.5+v.y,.2+v.z)
    o=mesh('bateau',[tuple(s*q for q in v) for v in V],F,imat(f'papier_{st}',.9),uv)
    so=o.modifiers.new('ep','SOLIDIFY'); so.thickness=.008; so.offset=0
    o.location=(x,y,level-dr); o.rotation_euler=(0,tilt,rot); return o
def rings(x,y,z,rs,m):
    for r,t in rs:
        n=36; v=[]
        for i in range(n):
            a=2*math.pi*i/n; v+= [(x+(r-t)*math.cos(a),y+(r-t)*.55*math.sin(a),z),(x+(r+t)*math.cos(a),y+(r+t)*.55*math.sin(a),z)]
        mesh('rond',v,[(2*i,2*((i+1)%n),2*((i+1)%n)+1,2*i+1) for i in range(n)],m)
def water(level,dens=.42,x0=None,x1=None,surf=True):
    if level<=.03: return
    x0=-.34 if x0 is None else x0; x1=W+.34 if x1 is None else x1
    m=bpy.data.materials.new('eau_volume'); m.use_nodes=True; nt=m.node_tree; nt.nodes.clear()
    o=nt.nodes.new('ShaderNodeOutputMaterial'); t=nt.nodes.new('ShaderNodeBsdfTransparent'); t.inputs[0].default_value=(*[c**.5 for c in lin('#9FD8CB')[:3]],1)
    a=nt.nodes.new('ShaderNodeVolumeAbsorption'); a.inputs['Color'].default_value=lin('#3FA796'); a.inputs['Density'].default_value=dens
    nt.links.new(t.outputs[0],o.inputs['Surface']); nt.links.new(a.outputs[0],o.inputs['Volume'])
    box('eau',x0,x1,0,D-.015,-.0,level,m,0)
    if surf:
        m2=bpy.data.materials.new('eau_surface'); m2.use_nodes=True; nt=m2.node_tree; nt.nodes.clear()
        o=nt.nodes.new('ShaderNodeOutputMaterial'); mx=nt.nodes.new('ShaderNodeMixShader'); t=nt.nodes.new('ShaderNodeBsdfTransparent'); g=nt.nodes.new('ShaderNodeBsdfDiffuse'); g.inputs[0].default_value=lin('#5CC2AF')
        gl=nt.nodes.new('ShaderNodeBsdfGlossy'); gl.inputs['Roughness'].default_value=.12; mx2=nt.nodes.new('ShaderNodeMixShader'); mx2.inputs[0].default_value=.14
        mx.inputs[0].default_value=.55; L=nt.links
        L.new(t.outputs[0],mx.inputs[1]); L.new(g.outputs[0],mx.inputs[2]); L.new(mx.outputs[0],mx2.inputs[1]); L.new(gl.outputs[0],mx2.inputs[2]); L.new(mx2.outputs[0],o.inputs['Surface'])
        mesh('surface',[(x0,0,level+.004),(x1,0,level+.004),(x1,D-.02,level+.004),(x0,D-.02,level+.004)],[(0,1,2,3)],m2)
        box('ligne_eau',x0,x1,-.012,.0,level-.022,level+.012,mat('ecume',1,.9),0)
def gauge(level,x=W-.62,z1=4.0,marks=()):
    """Échelle de crue peinte au mur : un trait tous les 10 cm, un E tous les 50 cm."""
    box('echelle',x,x+.40,D-.05,D-.012,.22,z1,mat('papier'),.01); e=mat('encre')
    z=.25; i=0
    z=.3
    while z<z1-.06:
        k=round(z*10)
        if k%5==0: box('t',x+.03,x+.37,D-.06,D-.05,z-.022,z+.022,e,0)
        else: box('t',x+.03,x+.18,D-.06,D-.05,z-.022,z+.022,e,0)
        z+=.1
def lamp_h(x,y,z,c='lampe',drop=None,r=.42):
    cyl('fil',x,y,z+.36,H,.015,.015,mat('encre'),6); cyl('abat',x,y,z,z+.36,r,.12,mat(c,.7,.55),10); ball('ampoule',x,y,z+.02,.13,mat('papier',1,4))
    l=bpy.data.lights.new('lampe','POINT'); l.energy=170; l.color=lin('#FFC765')[:3]; l.shadow_soft_size=.35; o=bpy.data.objects.new('lampe',l); o.location=Vector((x,y,z-.2))+OFF[0]; link(o)
def window(x,z,w=1.2,h=1.3,round_=False,sky='#FFF1C9'):
    if round_:
        cyl('cadre',x,D-.09,z,z+.08,w/2+.1,w/2+.1,mat('papier'),20,'y'); 
        o=cyl('vitre',x,D-.11,z,z+.02,w/2,w/2,mat(sky,1,.9),20,'y')
        for q in bpy.data.objects:
            pass
        return
    box('cadre',x-w/2-.09,x+w/2+.09,D-.10,D-.01,z-h/2-.09,z+h/2+.09,mat('papier'),.02)
    box('vitre',x-w/2,x+w/2,D-.12,D-.09,z-h/2,z+h/2,mat(sky,1,.9),0)
    box('crois',x-.03,x+.03,D-.15,D-.1,z-h/2,z+h/2,mat('papier'),0); box('crois',x-w/2,x+w/2,D-.145,D-.1,z-.03,z+.03,mat('papier'),0)
def disc(x,y,z,r,t,m,n=20):   # disque vertical face caméra
    v=[]
    for i in range(n):
        a=2*math.pi*i/n; v+=[(x+r*math.cos(a),y,z+r*math.sin(a)),(x+r*math.cos(a),y+t,z+r*math.sin(a))]
    return mesh('disque',v,[(2*i,2*i+1,2*((i+1)%n)+1,2*((i+1)%n)) for i in range(n)]+[tuple(range(0,2*n,2)),tuple(range(1,2*n,2))[::-1]],m)
def bookcase(x0,x1,z0,z1,rows,seed,y=D-.72,dep=.7,fall=()):
    m=mat('bois_f'); t=.07; random.seed(seed)
    box('fond',x0,x1,D-.05,D-.02,z0,z1,mat('#5E2A1C'),0)
    for x in (x0,x1-t): box('cote',x,x+t,y,D-.02,z0,z1,m,.015)
    hh=(z1-z0-t)/rows
    for i in range(rows+1): box('tab',x0,x1,y,D-.02,z0+i*hh,z0+i*hh+t,m,.012)
    cs=['rose','papier','eau','corail','lilas','bois_c','lampe','encre']
    for i in range(rows):
        x=x0+t+.03
        while x<x1-t-.14:
            w=random.uniform(.06,.14); h=random.uniform(.58,.86)*(hh-t)
            if random.random()<.10 or i in fall and random.random()<.55: x+=random.uniform(.12,.3); continue
            if x+w>x1-t-.02: break
            box('livre',x,x+w,y+.12,y+.52,z0+i*hh+t,z0+i*hh+t+h,mat(random.choice(cs)),.008); x+=w+.006
def book(x,y,z,c,rot=0,tilt=(0,0),open_=False):
    o=box('livre_flottant',-.24,.24,-.17,.17,-.035,.035,mat(c),.01); p=box('pages',-.225,.245,-.155,.155,-.024,.024,mat('papier'),0)
    for q in (o,p): q.location=Vector((x,y,z)); q.rotation_euler=(tilt[0],tilt[1],rot)

def cuisine(level=1.4,bx=6.6,wet=0,ship=True,g=True):
    shell('mur_cuisine','sol_carrelage',(.0,1.9),(1.2,2.9))
    # soubassement
    kk('R','fridge_A',(1.0,2.55,0),0,(.92,.9,1.0))
    window(2.75,2.95,1.35,1.15)
    kk('F','table_medium',(2.55,1.2,0),0,(.98,.62,1.25))
    kk('R','bowl',(2.1,1.3,1.25),0,.55); kk('R','food_ingredient_tomato',(2.07,1.3,1.37),0,.38); kk('R','food_ingredient_onion',(2.27,1.22,1.35),.5,.32)
    kk('R','jar_A_large',(2.72,1.5,1.25),0,.6); kk('R','plate',(3.12,1.15,1.25),0,.5)
    lamp_h(2.55,1.25,1.88)
    for i,(n,x) in enumerate((('kitchencounter_sink',6.3),('stove_multi',8.2))): kk('R',n,(x,1.85,0),0,(.95,.98,1.0))
    kk('R','extractorhood',(8.2,2.1,.55),0,(.95,.95,.95)); kk('R','kitchencabinet',(6.3,2.3,.62),0,(.95,.98,.88)); box('conduit',7.7,8.7,2.4,D-.02,2.6,H,mat('metal'),.02); box('dos_meuble',5.35,7.25,2.9,D-.02,2.4,H-.02-.0,mat('papier'),.02); box('plan',5.35,9.15,2.6,D-.02,0,1.0,mat('lampe'),.02)
    kk('R','pot_A',(8.65,2.35,1.2),.3,.5)
    if g: gauge(level,x=4.3,z1=4.1)
    fl=max(0,level-.38)
    kk('R','chair_A',(5.0,1.0,fl if level>.5 else 0),-.5,1.0,(.0,.34 if level>.5 else 0)) if False else kk('F','chair_A_wood',(4.55,2.3,fl if level>.5 else 0),2.6,.95,(.12 if level>.5 else 0,.30 if level>.5 else 0))
    if level>.5:
        kk('R','food_ingredient_tomato',(3.75,.5,level-.13),.4,.34); kk('R','jar_B_medium',(1.1,.6,level-.2),.3,.6,(.5,.9)); kk('R','plate',(6.95,.5,level-.02),0,.5,(.05,.03))
    water(level)
    if ship: boat(bx,LANE,level,wet,.0,tilt=.03); rings(bx,LANE,level+.012,((.72,.012),(.95,.009),(1.2,.006)),mat('ecume',1,.6))
def bibliotheque(level=1.75,bx=4.3,wet=.66,ship=True,g=True):
    shell('mur_bibliotheque','sol_parquet',(1.3,3.2),(1.1,2.9))
    bookcase(.35,3.0,.0,4.0,5,3,fall=(1,2)); bookcase(6.55,9.2,.0,4.0,5,8,fall=(1,2))
    kk('F','rug_oval_A',(4.8,1.5,0),0,(1.1,.9,1))
    kk('F','pictureframe_large_A',(4.75,D-.02,3.15),0,1.15); disc(4.75,D-.26,3.12,.34,.02,mat('rose')); box('horizon',4.3,5.2,D-.25,D-.24,2.6,3.0,mat('eau'),0)
    kk('F','armchair',(4.55,1.55,0),.0,1.02); kk('F','lamp_standing',(5.75,2.75,0),0,1.08); lamp_h(6.05,1.2,2.2,'eau',r=.40)
    l=bpy.data.lights.new('lampe','POINT'); l.energy=150; l.color=lin('#FFC765')[:3]; l.shadow_soft_size=.3; o=bpy.data.objects.new('l',l); o.location=Vector((5.75,2.4,2.35))+OFF[0]; link(o)
    # échelle de bibliothèque
    for x in (2.05,2.62): 
        q=box('montant',x-.035,x+.035,-.035,.035,0,3.75,mat('bois_c'),.008); q.location=Vector((0,2.05,0)); q.rotation_euler=(-.21,0,0)
    for i in range(8):
        q=box('barreau',2.05,2.62,-.03,.03,.35+i*.43,.41+i*.43,mat('bois_c'),.006); q.location=Vector((0,2.05,0)); q.rotation_euler=(-.21,0,0)
    kk('F','table_small',(8.0,1.15,0),0,(.9,.8,.95)); 
    # globe
    cyl('pied',8.0,1.15,.95,1.05,.2,.16,mat('bois_f'),10); cyl('axe',8.0,1.15,1.05,1.2,.03,.03,mat('bois_f'),6); ball('globe',8.0,1.15,1.5,.34,mat('eau'),2); ball('terre',7.92,1.01,1.6,.24,mat('feuille'),1,(1,.8,.8))
    if g: gauge(level,x=3.18,z1=4.1)
    if level>.4:
        for x,y,c,r,t in ((1.25,.7,'corail',.4,(.08,.05)),(2.7,.5,'papier',1.2,(-.06,.1)),(5.75,.55,'rose',.2,(.1,-.06)),(7.0,.6,'lilas',2.1,(.02,.12)),(8.9,.5,'corail',.8,(-.1,.04)),(3.3,1.3,'lampe',2.6,(.05,-.1))): book(x,y,level+.0,c,r,t)
    water(level)
    if ship: boat(bx,LANE,level,wet,.0,tilt=-.05); rings(bx,LANE,level+.012,((.72,.012),(.95,.009),(1.2,.006)),mat('ecume',1,.6))
def chambre(level=.9,bx=3.3,wet=.33,ship=True,g=True):
    shell('mur_chambre','sol_parquet',(.6,2.4),(1.5,3.3))
    window(2.0,2.95,1.3,1.3,sky='#24385A'); disc(2.27,D-.14,3.2,.2,.01,mat('lampe',1,1.6))
    kk('F','bed_single_A',(7.4,1.75,0),math.pi/2,(1.05,1.0,1.05)); kk('F','pillow_A',(5.55,1.75,.75),.3,.9) if level<.5 else None
    kk('F','cabinet_small',(4.75,3.05,0),0,1.0); kk('F','lamp_table',(4.75,3.05,1.0),0,.85)
    l=bpy.data.lights.new('lampe','POINT'); l.energy=110; l.color=lin('#FFC765')[:3]; l.shadow_soft_size=.25; o=bpy.data.objects.new('l',l); o.location=Vector((4.75,2.7,1.9))+OFF[0]; link(o)
    kk('F','shelf_B_large',(7.4,D,2.7),0,1.0)
    ball('ballon',6.75,D-.32,2.98,.24,mat('corail'),2); cyl('toupie',7.35,D-.3,2.74,2.98,.03,.2,mat('lampe'),10); cyl('toupie2',7.35,D-.3,2.98,3.1,.2,.03,mat('rose'),10)
    for i,(c,s) in enumerate((('eau',.26),('papier',.2),('corail',.15))): cyl('anneau',8.0,D-.3,2.74+i*.12,2.86+i*.12,s,s*.94,mat(c),14)
    # cubes
    for x,y,z,s,c,r in ((.95,2.4,0,.52,'corail',.1),(1.55,2.5,0,.52,'lampe',-.12),(1.24,2.45,.52,.52,'papier',.3)):
        q=box('cube',-s/2,s/2,-s/2,s/2,0,s,mat(c),.04); q.location=Vector((x,y,z)); q.rotation_euler=(0,0,r)
    # mobile suspendu
    cyl('fil',3.35,LANE,3.5,H,.012,.012,mat('encre'),6); box('barre',2.75,3.95,LANE-.02,LANE+.02,3.48,3.52,mat('bois_c'),.01)
    for x,z,c in ((2.78,1.95,'lampe'),(3.35,1.65,'corail'),(3.92,2.05,'lampe')):   # obstacles : couleurs qui tranchent sur le lilas
        cyl('fil',x,LANE,z,3.5,.012,.012,mat('encre'),5)
        mesh('oiseau',[(x-.2,LANE,z+.12),(x+.2,LANE,z+.12),(x,LANE-.14,z-.03),(x,LANE+.14,z-.03),(x,LANE,z+.10)],[(0,2,4),(2,1,4),(1,3,4),(3,0,4),(0,3,2),(1,2,3)],mat(c))
    if g: gauge(level,x=3.18,z1=4.1)
    if level>.3:   # canard
        x,y,z=5.35,.7,level-.05
        ball('canard',x,y,z+.12,.27,mat('lampe'),2,(1.15,.85,.75)); ball('tete',x-.2,y,z+.42,.17,mat('lampe'),2); mesh('bec',[(x-.35,y-.06,z+.42),(x-.35,y+.06,z+.42),(x-.5,y,z+.39),(x-.35,y,z+.46)],[(0,1,2),(0,2,3),(1,3,2),(0,3,1)],mat('corail')); ball('oeil',x-.27,y-.12,z+.47,.026,mat('encre'),1); mesh('queue',[(x+.22,y-.1,z+.16),(x+.22,y+.1,z+.16),(x+.44,y,z+.36)],[(0,1,2)],mat('lampe'))
    water(level)
    if ship: boat(bx,LANE,level,wet,.0,tilt=.04); rings(bx,LANE,level+.012,((.72,.012),(.95,.009),(1.2,.006)),mat('ecume',1,.6))
def grenier(level=.55,bx=2.7,wet=0,ship=True,g=True):
    shell('mur_grenier','sol_parquet',(.4,2.0),(.9,2.5))
    m=mat('bois_f')
    for x in (0.0,3.2,6.4,9.6):
        box('poteau',max(0,x-.12),min(W,x+.12),D-.28,D-.02,0,H,m,.02)
    for y in (.5,2.9): box('poutre',0,W,y-.13,y+.13,H-.3,H,m,.02)
    for a,b in ((.15,1.3),(9.45,8.3)):   # contrefiches
        mesh('jambe',[(a,D-.26,2.9),(a,D-.04,2.9),(b,D-.26,H-.1),(b,D-.04,H-.1),(a,D-.26,3.15),(a,D-.04,3.15),(b-.0,D-.26,H+.1),(b,D-.04,H+.1)],[(0,2,6,4),(1,5,7,3),(0,1,3,2),(4,6,7,5)],m)
    disc(4.8,D-.08,2.75,.78,.06,mat('papier'),24); disc(4.8,D-.10,2.75,.66,.02,mat('#FFF1C9',1,1.2),24); box('cr',4.77,4.83,D-.13,D-.1,2.09,3.41,mat('papier'),0); box('cr',4.14,5.46,D-.125,D-.1,2.72,2.78,mat('papier'),0)
    # malle
    def malle(x,y,z,s,c,r=0):
        o=[box('malle',-.75*s,.75*s,-.42*s,.42*s,0,.55*s,mat(c),.03),box('couvercle',-.77*s,.77*s,-.44*s,.44*s,.56*s,.78*s,mat(c),.09*s)]
        for q in (-.5,.5): o.append(box('sangle',q*s-.06*s,q*s+.06*s,-.455*s,.455*s,0,.80*s,mat('bois_c'),.01))
        o.append(box('serrure',-.09*s,.09*s,-.47*s,-.43*s,.42*s,.62*s,mat('lampe'),.01))
        for k in o: k.location=Vector((x,y,z)); k.rotation_euler=(0,0,r)
    malle(1.45,2.65,0,1.15,'eau',.06); malle(1.5,2.7,.92,.8,'corail',-.1)
    kk('R','crate',(7.7,1.75,0),0,(.75,.75,.95)); kk('R','crate',(7.6,1.8,.76),.25,(.62,.62,.85)); 
    # carillon / horloge
    box('horloge',6.6,7.05,D-.5,D-.25,0,.0001,m,0) if False else None
    kk('F','chair_stool_wood',(5.9,2.2,0),.3,1.1); kk('F','cactus_medium_A',(5.9,2.2,.55),0,.7)
    kk('F','pictureframe_medium',(8.85,D-.32,1.0),.0,1.0,(-.12,0)); lamp_h(3.0,1.7,2.35,'papier',r=.34)
    # guirlande de cartes postales
    for i in range(7):
        x=6.55+i*.4; z=3.15-.12*math.sin(math.pi*i/6); q=box('carte',-.13,.13,-.005,.005,-.17,.0,mat(('papier','rose','lampe','lilas')[i%4]),0); q.location=Vector((x,D-.35,z)); q.rotation_euler=(0,.08*(-1)**i,0)
    cyl('corde',6.4,D-.35,3.12,5.6-0.0,.01,.01,mat('encre'),5,'z') if False else None
    if g: gauge(level,x=3.4,z1=4.0)
    if level>.3: 
        q=box('boite',-.3,.3,-.24,.24,-.12,.28,mat('bois_c'),.02); q.location=Vector((6.15,.75,level)); q.rotation_euler=(.08,.13,.3)
        book(4.3,.55,level,'rose',.6,(.05,.06))
    water(level)
    if ship: boat(bx,LANE,level,wet,.0,tilt=.02); rings(bx,LANE,level+.012,((.72,.012),(.95,.009),(1.2,.006)),mat('ecume',1,.6))
ROOMS=dict(cuisine=cuisine,bibliotheque=bibliotheque,chambre=chambre,grenier=grenier)

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True); M.clear(); KC.clear(); COL[0]=None; OFF[0]=Vector((0,0,0))
def camera(cx=W/2,cz=H/2,view=10.75,cam_z=4.0,dist=17,y=0):
    c=bpy.data.cameras.new('cam'); c.lens=36*dist/view; o=bpy.data.objects.new('cam',c); o.location=(cx,-dist+y,cam_z); o.rotation_euler=(math.pi/2,0,0); c.shift_y=(cz-cam_z)/view; c.clip_end=200
    bpy.context.scene.collection.objects.link(o); bpy.context.scene.camera=o; return o
def light(sun=2.9,amb=1.12,az=-28,el=34):
    s=bpy.data.lights.new('soleil','SUN'); s.energy=sun; s.angle=.12; s.color=(1,.96,.9); o=bpy.data.objects.new('soleil',s); o.rotation_euler=(math.radians(90-el),0,math.radians(az)); bpy.context.scene.collection.objects.link(o)
    a=bpy.data.lights.new('face','AREA'); a.energy=150; a.size=8; a.size_y=3; a.shape='RECTANGLE'; ao=bpy.data.objects.new('face',a); ao.location=(4.8,-7,4.5); ao.rotation_euler=(math.radians(78),0,0); bpy.context.scene.collection.objects.link(ao)
    w=bpy.data.worlds.new('w'); bpy.context.scene.world=w; w.use_nodes=True; b=w.node_tree.nodes['Background']; b.inputs[0].default_value=lin('#F3F1F6'); b.inputs[1].default_value=amb
def render(out,w=1920,h=1080,spp=64,transparent=False):
    s=bpy.context.scene; s.render.engine='CYCLES'; c=s.cycles; c.device='CPU'; c.samples=spp; c.use_adaptive_sampling=True; c.adaptive_threshold=.03; c.use_denoising=True; c.max_bounces=8; c.transparent_max_bounces=16; c.volume_bounces=0; c.diffuse_bounces=3
    s.render.resolution_x=w; s.render.resolution_y=h; s.view_settings.view_transform='Standard'; s.render.film_transparent=transparent; s.render.image_settings.file_format='PNG'; s.render.filepath=out; bpy.ops.render.render(write_still=True)

def sunk_boat(x,y,z=.0,rot=.5):
    o=boat(x,y,z+.42,1.0,rot,tilt=.5,state=3); return o
