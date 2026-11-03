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

def create_mat(name, color_rgba, roughness=0.5, metallic=0.0, emission=None, emission_strength=1.0):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    bsdf = nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = color_rgba
        bsdf.inputs["Roughness"].default_value = roughness
        bsdf.inputs["Metallic"].default_value = metallic
        if emission:
            # Blender 3.1 Principled BSDF emission
            if "Emission" in bsdf.inputs:
                bsdf.inputs["Emission"].default_value = emission
            if "Emission Strength" in bsdf.inputs:
                bsdf.inputs["Emission Strength"].default_value = emission_strength
    return mat

def join_all(name):
    obs = [o for o in bpy.context.scene.objects if o.type == 'MESH']
    if not obs:
        return None
    for o in obs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
    bpy.ops.object.join()
    active = bpy.context.view_layer.objects.active
    active.name = name
    return active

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
# 1. LOW POLY CLOUD
# ==============================================================================
def make_cloud():
    reset_scene()
    cloud_mat = create_mat("CloudWhite", (0.95, 0.97, 1.0, 1.0), roughness=0.8, metallic=0.0)

    puffs = [
        # (x, y, z, sx, sy, sz)
        (0.0, 0.0, 0.0, 2.2, 1.8, 1.2),
        (-1.6, 0.2, -0.1, 1.5, 1.4, 1.0),
        (1.7, -0.2, 0.1, 1.6, 1.5, 1.1),
        (0.6, -1.0, -0.2, 1.2, 1.1, 0.9),
        (-0.7, 0.9, 0.1, 1.3, 1.2, 0.9),
        (0.2, 0.1, 0.8, 1.3, 1.2, 1.0),
        (-1.0, -0.8, -0.2, 1.1, 1.0, 0.8),
    ]

    for i, (px, py, pz, sx, sy, sz) in enumerate(puffs):
        bpy.ops.mesh.primitive_ico_sphere_add(
            subdivisions=2,
            radius=1.0,
            location=(px, py, pz)
        )
        obj = bpy.context.active_object
        obj.scale = (sx, sy, sz)
        bpy.ops.object.shade_flat()
        obj.data.materials.append(cloud_mat)

    join_all("Cloud_LowPoly")
    export_glb("cloud.glb")


# ==============================================================================
# 2. LOW POLY TREE
# ==============================================================================
def make_tree():
    reset_scene()
    trunk_mat = create_mat("TrunkWood", (0.40, 0.23, 0.12, 1.0), roughness=0.85)
    leaves_mat = create_mat("FoliageGreen", (0.16, 0.68, 0.24, 1.0), roughness=0.5)

    # Trunk
    bpy.ops.mesh.primitive_cylinder_add(
        vertices=7,
        radius=0.45,
        depth=3.0,
        location=(0, 0, 1.5)
    )
    trunk = bpy.context.active_object
    trunk.data.materials.append(trunk_mat)
    bpy.ops.object.shade_flat()

    # Stacked Foliage Cones
    cones = [
        (2.4, 2.2, 3.2),  # radius, depth, z_center
        (1.9, 2.0, 4.4),
        (1.3, 1.8, 5.5),
    ]
    for r, d, z in cones:
        bpy.ops.mesh.primitive_cone_add(
            vertices=7,
            radius1=r,
            radius2=0.0,
            depth=d,
            location=(0, 0, z)
        )
        cone = bpy.context.active_object
        cone.data.materials.append(leaves_mat)
        bpy.ops.object.shade_flat()

    join_all("Tree_LowPoly")
    export_glb("tree_lowpoly.glb")


# ==============================================================================
# 3. LOW POLY BUSH
# ==============================================================================
def make_bush():
    reset_scene()
    bush_mat = create_mat("BushGreen", (0.22, 0.65, 0.18, 1.0), roughness=0.6)

    spheres = [
        (0.0, 0.0, 0.7, 1.2, 1.2, 0.9),
        (-0.7, 0.2, 0.55, 0.85, 0.85, 0.75),
        (0.7, -0.2, 0.5, 0.8, 0.8, 0.7),
        (0.1, -0.7, 0.45, 0.75, 0.75, 0.65),
        (-0.2, 0.7, 0.5, 0.8, 0.8, 0.7),
        (0.4, 0.5, 0.55, 0.7, 0.7, 0.6),
    ]
    for px, py, pz, sx, sy, sz in spheres:
        bpy.ops.mesh.primitive_ico_sphere_add(
            subdivisions=2,
            radius=1.0,
            location=(px, py, pz)
        )
        obj = bpy.context.active_object
        obj.scale = (sx, sy, sz)
        obj.data.materials.append(bush_mat)
        bpy.ops.object.shade_flat()

    join_all("Bush_LowPoly")
    export_glb("bush_lowpoly.glb")


# ==============================================================================
# 4. TRAMPOLINE
# ==============================================================================
def make_trampoline():
    reset_scene()
    frame_mat = create_mat("TrampolineFrame", (0.15, 0.45, 0.92, 1.0), roughness=0.3, metallic=0.7)
    rim_mat = create_mat("SafetyRim", (1.0, 0.82, 0.05, 1.0), roughness=0.4, metallic=0.1)
    canvas_mat = create_mat("BounceCanvas", (0.09, 0.09, 0.11, 1.0), roughness=0.85, metallic=0.0)
    leg_mat = create_mat("LegSteel", (0.28, 0.30, 0.34, 1.0), roughness=0.35, metallic=0.85)

    # Outer Frame Torus
    bpy.ops.mesh.primitive_torus_add(
        major_radius=2.5,
        minor_radius=0.12,
        major_segments=28,
        minor_segments=8,
        location=(0, 0, 1.2)
    )
    frame = bpy.context.active_object
    frame.data.materials.append(frame_mat)

    # Yellow Safety Padding Rim
    bpy.ops.mesh.primitive_cylinder_add(
        vertices=28,
        radius=2.45,
        depth=0.08,
        location=(0, 0, 1.18)
    )
    rim = bpy.context.active_object
    rim.data.materials.append(rim_mat)

    # Dark Bouncy Center Canvas
    bpy.ops.mesh.primitive_cylinder_add(
        vertices=28,
        radius=2.05,
        depth=0.09,
        location=(0, 0, 1.19)
    )
    canvas = bpy.context.active_object
    canvas.data.materials.append(canvas_mat)

    # 4 Steel Legs with feet
    for angle_deg in [45, 135, 225, 315]:
        rad = math.radians(angle_deg)
        lx = math.cos(rad) * 2.3
        ly = math.sin(rad) * 2.3
        # Vertical leg post
        bpy.ops.mesh.primitive_cylinder_add(
            vertices=12,
            radius=0.08,
            depth=1.2,
            location=(lx, ly, 0.6)
        )
        leg = bpy.context.active_object
        leg.data.materials.append(leg_mat)

        # Foot pad
        bpy.ops.mesh.primitive_cylinder_add(
            vertices=12,
            radius=0.18,
            depth=0.06,
            location=(lx, ly, 0.03)
        )
        foot = bpy.context.active_object
        foot.data.materials.append(canvas_mat)

    join_all("Trampoline_Prop")
    export_glb("trampoline.glb")


if __name__ == "__main__":
    print("Generating Low-Poly Decoration Models...")
    make_cloud()
    make_tree()
    make_bush()
    make_trampoline()
    print("ALL MODELS GENERATED SUCCESSFULLY!")

