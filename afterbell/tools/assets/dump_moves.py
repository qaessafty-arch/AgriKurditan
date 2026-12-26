"""Reads every frame of .fbx clips into .npz files for build_moves.py (needs bpy):
  python3 dump_moves.py OUT_DIR clip.fbx ...
"""
import bpy, sys, numpy as np, os
out=sys.argv[1]
for f in sys.argv[2:]:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if f.endswith('.fbx'): bpy.ops.import_scene.fbx(filepath=f, ignore_leaf_bones=False, automatic_bone_orientation=False)
    else: bpy.ops.import_scene.gltf(filepath=f)
    arm=[o for o in bpy.data.objects if o.type=='ARMATURE'][0]
    names=[b.name for b in arm.data.bones]; par=[names.index(b.parent.name) if b.parent else -1 for b in arm.data.bones]
    rest=np.array([np.array(arm.matrix_world@b.matrix_local) for b in arm.data.bones])
    for act in ([arm.animation_data.action] if f.endswith('.fbx') else [a for a in bpy.data.actions]):
        arm.animation_data.action=act
        if hasattr(arm.animation_data,'action_slot') and act.slots: arm.animation_data.action_slot=act.slots[0]
        a,b=[int(round(x)) for x in act.frame_range]; fr=[]
        for t in range(a,b+1):
            bpy.context.scene.frame_set(t); fr.append([np.array(arm.matrix_world@arm.pose.bones[n].matrix) for n in names])
        n=os.path.basename(f).replace('.max.fbx','') if f.endswith('.fbx') else 'ual_'+act.name.split('|')[-1]
        np.savez(out+'/'+n+'.npz',m=np.array(fr,'f4'),names=names,par=par,rest=rest,fps=bpy.context.scene.render.fps/bpy.context.scene.render.fps_base)
        print('DUMP',n,len(fr),bpy.context.scene.render.fps,len(names),flush=True)
