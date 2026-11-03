import bpy
import math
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

def make_koth_hill():
    reset_scene()
    grass_mat = create_mat("HillGrass", (0.24, 0.65, 0.22, 1.0), roughness=0.8)
    stone_mat = create_mat("HillStone", (0.46, 0.44, 0.42, 1.0), roughness=0.9)
    gold_mat = create_mat("HillGoldTrim", (0.95, 0.78, 0.18, 1.0), roughness=0.4, metallic=0.3)

    # 1. Base Hill Mound (Tapered Cylinder / Truncated Cone)
    # Base radius 8.2m, top radius 4.5m, height 2.2m (Z from 0.0 to 2.2)
    # Using cylinder with vertices=24
    bpy.ops.mesh.primitive_cylinder_add(
        vertices=24,
        radius=8.2,
        depth=2.2,
        location=(0, 0, 1.1)
    )
    base_mound = bpy.context.active_object
    base_mound.name = "HillBase"

    # Taper top vertices to radius 4.5m
    for v in base_mound.data.vertices:
        if v.co.z > 0.5: # top ring
            v.co.x = v.co.x * (4.5 / 8.2)
            v.co.y = v.co.y * (4.5 / 8.2)

    base_mound.data.materials.append(stone_mat)

    # 2. Summit Plateau Disk (top layer at Z = 2.2m to 2.3m)
    bpy.ops.mesh.primitive_cylinder_add(
        vertices=24,
        radius=4.5,
        depth=0.15,
        location=(0, 0, 2.25)
    )
    summit_disk = bpy.context.active_object
    summit_disk.name = "HillSummit"
    summit_disk.data.materials.append(grass_mat)

    # 3. Gold / Stone Rim around summit edge
    bpy.ops.mesh.primitive_torus_add(
        major_radius=4.5,
        minor_radius=0.18,
        major_segments=24,
        minor_segments=6,
        location=(0, 0, 2.3)
    )
    rim = bpy.context.active_object
    rim.name = "HillRim"
    rim.data.materials.append(gold_mat)

    # 4. Low-poly rock boulders embedded around the base slope for natural look
    rock_mat = stone_mat
    rock_coords = [
        (6.5, 2.2, 0.4, 1.4),
        (-5.8, 3.5, 0.5, 1.5),
        (-6.2, -3.1, 0.45, 1.3),
        (5.2, -4.5, 0.5, 1.6),
        (0.0, 7.2, 0.35, 1.4),
        (0.0, -7.0, 0.4, 1.5),
    ]
    rock_objs = []
    for rx, ry, rz, s in rock_coords:
        bpy.ops.mesh.primitive_ico_sphere_add(
            subdivisions=1,
            radius=s,
            location=(rx, ry, rz)
        )
        ro = bpy.context.active_object
        ro.scale = (1.2, 0.9, 0.8)
        ro.data.materials.append(rock_mat)
        rock_objs.append(ro)

    # Join everything into a single cohesive model
    all_objs = [base_mound, summit_disk, rim] + rock_objs
    for o in all_objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = base_mound
    bpy.ops.object.join()
    final_hill = bpy.context.view_layer.objects.active
    final_hill.name = "KothHill"
    bpy.ops.object.shade_flat()

    filepath = os.path.join(OUT_DIR, "koth_hill.glb")
    if os.path.exists(filepath):
        try: os.remove(filepath)
        except Exception: pass

    bpy.ops.export_scene.gltf(
        filepath=filepath,
        export_format='GLB',
        use_selection=False
    )
    print("SUCCESS: Exported", filepath)

if __name__ == "__main__":
    make_koth_hill()
