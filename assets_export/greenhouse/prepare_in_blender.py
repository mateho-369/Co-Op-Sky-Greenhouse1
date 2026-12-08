"""Import the generated OBJ modules, author Blender PBR materials, save a .blend,
and export FBX for Roblox Studio import. Run with Blender 4.2+ desktop:
  blender --background --python prepare_in_blender.py
The script requires the two generated OBJ files and uses no external asset IDs.
"""
from pathlib import Path
import bpy

ROOT = Path(__file__).resolve().parent
OUTPUT = ROOT / "blender_output"
OUTPUT.mkdir(exist_ok=True)

# Clear default scene.
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)

# Material palette matches REFERENCE_BOARD.md.
def material(name, color, metallic, roughness, alpha=1.0, transmission=0.0):
    mat=bpy.data.materials.get(name) or bpy.data.materials.new(name)
    mat.diffuse_color=(*color,alpha)
    mat.use_nodes=True
    bsdf=mat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value=(*color,alpha)
        bsdf.inputs["Metallic"].default_value=metallic
        bsdf.inputs["Roughness"].default_value=roughness
        if "Alpha" in bsdf.inputs: bsdf.inputs["Alpha"].default_value=alpha
        if "Transmission Weight" in bsdf.inputs: bsdf.inputs["Transmission Weight"].default_value=transmission
        elif "Transmission" in bsdf.inputs: bsdf.inputs["Transmission"].default_value=transmission
    if alpha < 1:
        try: mat.surface_render_method="DITHERED"
        except Exception: pass
    return mat

materials={
 "iron_deep":material("Iron · Forest Deep",(0.08,0.13,0.11),0.72,0.28),
 "warm_brass":material("Brass · Warm Gold",(0.84,0.66,0.31),0.68,0.24),
 "ivory_stone":material("Stone · Ivory Slate",(0.48,0.52,0.55),0.12,0.62),
 "glass":material("Glass · Sky Tint",(0.62,0.84,0.93),0.08,0.18,0.42,0.35),
}

# Import modules. OBJ/MTL are portable; custom principled materials above are
# reapplied by material slot name so final assets remain editable in Blender.
for filename, expected_name in (("Conservatory_Frame.obj","Conservatory_Frame"),
                                ("Conservatory_Glazing.obj","Conservatory_Glazing")):
    filepath=str(ROOT/filename)
    before=set(bpy.data.objects)
    if hasattr(bpy.ops.wm,"obj_import"):
        bpy.ops.wm.obj_import(filepath=filepath,forward_axis="NEGATIVE_Z",up_axis="Y")
    else:
        bpy.ops.import_scene.obj(filepath=filepath,axis_forward="-Z",axis_up="Y")
    added=[o for o in bpy.data.objects if o not in before and o.type=="MESH"]
    for obj in added:
        obj.name=expected_name
        obj.data.name=expected_name+"_Mesh"
        # Mesh components use one material slot per MTL group; replace each
        # imported slot with the authored PBR material of the same token.
        for slot in obj.material_slots:
            old=slot.material.name.lower() if slot.material else ""
            key=next((k for k in materials if k in old),None)
            if key: slot.material=materials[key]
        for poly in obj.data.polygons: poly.use_smooth=False
        obj.scale=(1,1,1)
        bpy.context.view_layer.objects.active=obj
        bpy.ops.object.transform_apply(location=False,rotation=True,scale=True)

# Keep origin at center of base, Y up; scene uses meters-equivalent studs.
scene=bpy.context.scene
scene.unit_settings.system="NONE"
scene.render.engine="BLENDER_EEVEE_NEXT"
scene.world.color=(0.19,0.28,0.38)
scene.render.resolution_x=1280
scene.render.resolution_y=900
scene.render.resolution_percentage=100

blend_path=OUTPUT/"Victorian_Sky_Conservatory.blend"
bpy.ops.wm.save_as_mainfile(filepath=str(blend_path))

# FBX exporter is an official Blender extension; export only if installed.
try:
    if not hasattr(bpy.ops.export_scene,"fbx"):
        bpy.ops.preferences.addon_enable(module="io_scene_fbx")
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.fbx(filepath=str(OUTPUT/"Victorian_Sky_Conservatory.fbx"),
        use_selection=True,apply_unit_scale=True,global_scale=1.0,
        axis_forward="-Z",axis_up="Y",use_mesh_modifiers=True,
        mesh_smooth_type="OFF",path_mode="COPY",embed_textures=False)
    print("FBX exported:",OUTPUT/"Victorian_Sky_Conservatory.fbx")
except Exception as exc:
    print("FBX exporter unavailable; saved editable .blend and OBJ source modules.")
    print("Enable Blender's official FBX exporter extension and export manually:",exc)

print("Blender preparation complete:",blend_path)
