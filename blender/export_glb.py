# Exporte les pièces (sans eau ni bateau) et les 4 états du bateau en .glb pour Godot
# Lancer : blender --background --python export_glb.py
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); from scene import *
O=HERE+'../jeu/modeles/'
def tris():
    n=0; dg=bpy.context.evaluated_depsgraph_get()
    for o in bpy.context.scene.objects:
        if o.type=='MESH': m=o.evaluated_get(dg).to_mesh(); m.calc_loop_triangles(); n+=len(m.loop_triangles); o.evaluated_get(dg).to_mesh_clear()
    return n
def out(f): bpy.ops.export_scene.gltf(filepath=O+f+'.glb',export_format='GLB',export_apply=True,export_lights=False,export_cameras=False,export_yup=True)
for n in ROOMS:
    reset(); ROOMS[n](level=0,ship=False)
    # fusion par matière : moins d'appels de dessin
    ob=[o for o in bpy.context.scene.objects if o.type=='MESH']; dg=bpy.context.evaluated_depsgraph_get(); groups={}
    for o in ob:
        me=bpy.data.meshes.new_from_object(o.evaluated_get(dg)); me.transform(o.matrix_world); k=me.materials[0].name if me.materials else '-'; groups.setdefault(k,[]).append(me)
    nobj=len(ob)
    for o in list(bpy.context.scene.objects): bpy.data.objects.remove(o,do_unlink=True)
    import bmesh
    for k,ms in groups.items():
        bm=bmesh.new()
        for m in ms: bm.from_mesh(m)
        me=bpy.data.meshes.new(k); bm.to_mesh(me); bm.free(); me.materials.append(ms[0].materials[0]); bpy.context.scene.collection.objects.link(bpy.data.objects.new(k,me))
    print('GLB',n,'objets',nobj,'->',len(groups),'triangles',tris()); out(n)
for i in range(4):
    reset(); boat(0,0,.09*1.12+.05*i/3,i/3,state=i); print('GLB bateau',i,tris()); out(f'bateau_{i}')
