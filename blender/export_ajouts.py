# Objets mobiles et suspendus : canard, caisse, lampion, valise, malle. Refait aussi la chambre (mobile plus bas).
# Lancer : blender --background --python export_ajouts.py
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); from scene import *
import bmesh
O=HERE+'../jeu/modeles/'
def sortir(f):
    dg=bpy.context.evaluated_depsgraph_get(); g={}
    for o in [o for o in bpy.context.scene.objects if o.type=='MESH']:
        me=bpy.data.meshes.new_from_object(o.evaluated_get(dg)); me.transform(o.matrix_world); g.setdefault(me.materials[0].name,[]).append(me)
    for o in list(bpy.context.scene.objects): bpy.data.objects.remove(o,do_unlink=True)
    n=0
    for k,ms in g.items():
        bm=bmesh.new()
        for m in ms: bm.from_mesh(m)
        me=bpy.data.meshes.new(k); bm.to_mesh(me); bm.free(); me.materials.append(ms[0].materials[0]); me.calc_loop_triangles(); n+=len(me.loop_triangles)
        bpy.context.scene.collection.objects.link(bpy.data.objects.new(k,me))
    print('GLB',f,'triangles',n,'matieres',len(g))
    bpy.ops.export_scene.gltf(filepath=O+f+'.glb',export_format='GLB',export_apply=True,export_lights=False,export_cameras=False,export_yup=True)
def bagage(x,z,c,l=.55,p=.36,h=.42):
    y=LANE
    box('corps',x-l/2,x+l/2,y-p/2,y+p/2,z,z+h,mat(c),.03)
    for q in (-.3,.3): box('sangle',x+q*l-.03,x+q*l+.03,y-p/2-.012,y+p/2+.012,z-.012,z+h+.012,mat('bois_c'),.006)
    box('serrure',x-.05,x+.05,y-p/2-.02,y-p/2,z+h*.55,z+h*.8,mat('lampe'),.006)
    cyl('fil',x,y,z+h,H-.3,.015,.015,mat('encre'),6)
which=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else ['canard','caisse','chambre_plus','grenier_plus','chambre']
if 'canard' in which:
    reset(); y=0; ball('c',0,y,.12,.27,mat('lampe'),2,(1.15,.85,.75)); ball('t',-.2,y,.42,.17,mat('lampe'),2)
    mesh('bec',[(-.35,-.06,.42),(-.35,.06,.42),(-.5,0,.39),(-.35,0,.46)],[(0,1,2),(0,2,3),(1,3,2),(0,3,1)],mat('corail'))
    for s in (-1,1): ball('oeil',-.27,s*.12,.47,.026,mat('encre'),1)
    mesh('queue',[(.22,-.1,.16),(.22,.1,.16),(.44,0,.36),(.24,0,.1)],[(0,1,2),(0,3,1),(0,2,3),(1,3,2)],mat('lampe')); sortir('canard')
if 'caisse' in which:      # cube de 1 m, mis à l'échelle dans le jeu ; façade pleine pour la cote peinte
    reset(); box('c',-.46,.46,-.46,.46,0,1,mat('bois'),0)
    for z in (0,.36,.72): 
        for s in (-1,1): box('p',-.5,.5,s*.46-.04,s*.46+.04,z+.01,z+.27,mat('bois'),.02); box('q',s*.46-.04,s*.46+.04,-.5,.5,z+.01,z+.27,mat('bois'),.02)
    for a in (-.44,.44):
        for b in (-.44,.44): box('m',a-.07,a+.07,b-.07,b+.07,0,1.0,mat('bois_f'),.02)
    sortir('caisse')
if 'chambre_plus' in which:
    reset(); x,z=7.85,1.85; cyl('bas',x,LANE,z,z+.18,.12,.27,mat('rose'),10); cyl('haut',x,LANE,z+.18,z+.42,.27,.1,mat('papier'),10); cyl('fil',x,LANE,z+.42,H,.012,.012,mat('encre'),6); sortir('chambre_plus')
if 'grenier_plus' in which:
    reset(); bagage(1.45,1.28,'lilas'); bagage(4.70,1.48,'eau',.5); sortir('grenier_plus')
if 'chambre' in which:
    reset(); chambre(level=0,ship=False); sortir('chambre')
