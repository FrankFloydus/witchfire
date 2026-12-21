"""Blender material preview for the isolated model. Render the game look via bake.gd."""
import bpy

def preview(rig):
    for o in rig.children:
        if o.name in {'Cuff','Sleeve','Emerald'}:
            continue
        if o.name.startswith('Claw_') and bpy.data.materials.get("Plum lacquer"):
            o.data.materials[0]=bpy.data.materials['Plum lacquer']
            continue
        nail = o.name.startswith('Claw_')
        material = o.data.materials[0].copy()
        material.name = 'Plum lacquer' if nail else 'Witch • dorsal ink'
        o.data.materials[0]=material
        tree = material.node_tree
        src = next(n.image for n in tree.nodes if n.type=='TEX_IMAGE')
        tree.nodes.clear()
        def node(kind,x,y):
            n = tree.nodes.new("ShaderNode"+kind)
            n.location=(x,y)
            return n
        link = tree.links.new
        def ink(name,x,y):
            uv=node("UVMap",x-200,y)
            uv.uv_map=name
            tex=node("TexImage",x,y)
            tex.image=src
            link(uv.outputs[0],tex.inputs[0])
            return tex
        full=ink('Witch • ink',-1040,130)
        bg=node('MixRGB',-600,80)
        bg.inputs[1].default_value= (.018,.004,.046,1) if nail else (.29,.146,.175,1.)
        link(full.outputs['Alpha'],bg.inputs[0])
        link(full.outputs[0],bg.inputs[2])
        result=bg.outputs[0]
        if not nail:
            detail=ink('Witch • rest details',-1040,510)
            mask=node('VertexColor',-990,-240)
            mask.layer_name='COLOR_0'
            separate=node('SeparateColor',-720,-240)
            link(mask.outputs[0],separate.inputs[0])
            mul=node("Math",-355,40)
            mul.operation='MULTIPLY'
            link(separate.outputs[2],mul.inputs[0])
            link(detail.outputs['Alpha'],mul.inputs[1])
            mix=node('MixRGB',-120,260)
            link(mul.outputs[0],mix.inputs[0])
            link(bg.outputs[0],mix.inputs[1])
            link(detail.outputs[0],mix.inputs[2])
            result=mix.outputs[0]
        em=node('Emission',160,240)
        link(result,em.inputs[0])
        em.inputs[1].default_value=.84
        link(em.outputs[0],node("OutputMaterial",400,240).inputs['Surface'])
    silver=bpy.data.objects['Emerald'].data.materials[0]
    tree=silver.node_tree
    surface=tree.nodes['Principled BSDF']
    shade=next(n for n in tree.nodes if n.type=='VERTEX_COLOR')
    tree.links.new(shade.outputs['Color'],surface.inputs["Emission Color"])
    surface.inputs["Emission Strength"].default_value=.87
