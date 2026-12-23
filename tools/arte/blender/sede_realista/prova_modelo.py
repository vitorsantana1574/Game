import bpy,sys,math,numpy as np,importlib,pessoa
from mathutils import Vector
s=bpy.context.scene; 
for o in list(bpy.data.objects): bpy.data.objects.remove(o)
i=sys.argv[1]; G=pessoa.Gente(i)
s.render.engine='CYCLES'; s.cycles.samples=24; s.cycles.use_denoising=True; s.render.resolution_x=520; s.render.resolution_y=int(sys.argv[2]) if len(sys.argv)>2 else 560; s.view_settings.view_transform='AgX'
w=bpy.data.worlds.new('w'); s.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.5,.55,.6,1); w.node_tree.nodes['Background'].inputs[1].default_value=.6
l=bpy.data.lights.new('l','SUN'); l.energy=2.5; l.angle=.2; lo=bpy.data.objects.new('l',l); lo.rotation_euler=(.7,.3,.6); s.collection.objects.link(lo)
c=bpy.data.cameras.new('c'); c.type='ORTHO'; co=bpy.data.objects.new('c',c); s.collection.objects.link(co); s.camera=co
al=G.J['head'] if 'head' in G.J else (G.J['l-eye']+G.J['r-eye'])/2
def foto(alvo,az,el,tam,nome):
    d=Vector((math.sin(az)*math.cos(el),-math.cos(az)*math.cos(el),math.sin(el))); co.location=Vector(alvo)+d*4; co.rotation_euler=d.to_track_quat('Z','Y').to_euler(); c.ortho_scale=tam; s.render.filepath=f'/tmp/pm_{nome}.png'; bpy.ops.render.render(write_still=True)
ol=(G.J['l-eye']+G.J['r-eye'])/2
for k,a in enumerate((.0,.8,1.57,2.6)): foto(ol+np.array([0,.06,-.02]),a,.5 if k in(1,3) else .15,.42,f'{i}_c{k}')
for k,a in enumerate((.0,.9,1.57)): foto(np.array([0,0,G.J['l-upper-leg'][2]+.12]),a,.3,1.0,f'{i}_r{k}')
