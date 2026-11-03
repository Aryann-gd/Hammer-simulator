import bpy
import math
import random
import os

OUT_DIR = r"d:\ONGOING PROJECTS\robloxcopy\new-game-project\assets\models\decor"
os.makedirs(OUT_DIR, exist_ok=True)

def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for obj in list(bpy.data.objects):
        bpy.data.objects.remove(obj, do_unlink=True)
    for mat in list(bpy.data.materials):
        bpy.data.materials.remove(mat, do_unlink=True)
    for mesh in list(bpy.data.meshes):
        bpy.data.meshes.remove(mesh, do_unlink=True)

def create_mat(name, color_rgba, roughness=0.85, metallic=0.0):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    bsdf = nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = color_rgba
        bsdf.inputs["Roughness"].default_value = roughness
        bsdf.inputs["Metallic"].default_value = metallic
    return mat

def export_glb(filename):
    filepath = os.path.join(OUT_DIR, filename)
    if os.path.exists(filepath):
        try:
            os.remove(filepath)
        except Exception:
            pass
    bpy.ops.export_scene.gltf(
        filepath=filepath,
        export_format='GLB',
        use_selection=False
    )
    print("SUCCESS: Exported", filepath)


# ==============================================================================
# 1. LOW POLY ROCK BOULDER
# ==============================================================================
def make_rock_boulder():
    reset_scene()
    rock_mat = create_mat("RockStone", (0.42, 0.44, 0.48, 1.0), roughness=0.9, metallic=0.0)

    # Base low-poly icosphere
    bpy.ops.mesh.primitive_ico_sphere_add(
        subdivisions=2,
        radius=1.5,
        location=(0.0, 0.0, 0.0)
    )
    obj = bpy.context.active_object
    obj.scale = (1.4, 1.1, 1.2)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)

    # Displace vertices slightly for rocky faceted feel
    random.seed(42)
    for v in obj.data.vertices:
        offset = (random.random() - 0.5) * 0.35
        v.co.x += offset
        v.co.y += offset * 0.8
        v.co.z += (random.random() - 0.5) * 0.4
        # Flatten bottom slightly
        if v.co.z < -0.8:
            v.co.z = -0.8 + (v.co.z + 0.8) * 0.3

    bpy.ops.object.shade_flat()
    obj.data.materials.append(rock_mat)
    obj.name = "RockBoulder"

    export_glb("rock_boulder.glb")


# ==============================================================================
# 2. LOW POLY ROCK CLIFF / SPIRE
# ==============================================================================
def make_rock_cliff():
    reset_scene()
    cliff_mat = create_mat("CliffSlate", (0.36, 0.38, 0.42, 1.0), roughness=0.88, metallic=0.0)

    # Stacked faceted blocks forming a towering cliff spire
    bpy.ops.mesh.primitive_cylinder_add(
        vertices=7,
        radius=2.0,
        depth=5.5,
        location=(0, 0, 2.75)
    )
    obj1 = bpy.context.active_object

    # Taper top
    for v in obj1.data.vertices:
        if v.co.z > 1.0:
            v.co.x *= 0.65
            v.co.y *= 0.65
        elif v.co.z < -1.5:
            v.co.x *= 1.2
            v.co.y *= 1.2

    # Add jagged side slabs
    bpy.ops.mesh.primitive_ico_sphere_add(
        subdivisions=1,
        radius=1.6,
        location=(0.8, -0.6, 2.2)
    )
    obj2 = bpy.context.active_object
    obj2.scale = (1.1, 0.9, 1.8)

    bpy.ops.mesh.primitive_ico_sphere_add(
        subdivisions=1,
        radius=1.4,
        location=(-0.7, 0.5, 3.2)
    )
    obj3 = bpy.context.active_object
    obj3.scale = (0.9, 1.2, 1.5)

    # Join all
    for o in [obj1, obj2, obj3]:
        o.select_set(True)
    bpy.context.view_layer.objects.active = obj1
    bpy.ops.object.join()
    cliff_obj = bpy.context.view_layer.objects.active
    cliff_obj.name = "RockCliff"

    # Random vertex displacement for jagged rock look
    random.seed(101)
    for v in cliff_obj.data.vertices:
        v.co.x += (random.random() - 0.5) * 0.25
        v.co.y += (random.random() - 0.5) * 0.25

    bpy.ops.object.shade_flat()
    cliff_obj.data.materials.append(cliff_mat)

    export_glb("rock_cliff.glb")


if __name__ == "__main__":
    make_rock_boulder()
    make_rock_cliff()
    print("ALL ROCK MODELS GENERATED SUCCESSFULLY!")
