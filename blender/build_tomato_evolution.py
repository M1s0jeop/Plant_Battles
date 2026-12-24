"""
Stylized 3-Stage Evolving Tomato Plant + Animated 3D VFX Showcase for Blender 5.3.1.
Inspired by Plant Battles' Roblox Tomato Plant (zero Roblox files modified).

Collections created:
  - Stage_Pedestal_Env : Sculpted circular botanical stone/moss pedestal + lighting + cameras
  - Hero_Evolution     : Overlaid Stage 1 -> Stage 2 -> Stage 3 evolution + animated VFX (Frames 1-240 @ 30fps)
  - Stage_Lineup       : Side-by-side static lineup at X = 6.5, 9.5, 12.8 for inspection/export
"""

import math
import os
import random
import bpy
import bmesh
from mathutils import Vector, Matrix, Euler
import bpy_extras.anim_utils as anim_utils

BLEND_OUT_PATH = "/Users/michalalexanderrak/Documents/Roblox/Plant_Battles/blender/Tomato_3Stage_Evolution_VFX.blend"
os.makedirs(os.path.dirname(BLEND_OUT_PATH), exist_ok=True)


# ---------------------------------------------------------------------------
# Utilities: Scene Reset, Collections, Smooth Shading, Keyframe Helpers
# ---------------------------------------------------------------------------

def reset_scene():
    # Safely clear scene data without read_factory_settings (which disables live addons/MCP!)
    scene = bpy.context.scene
    scene.camera = None
    scene.compositing_node_group = None
    for obj in list(bpy.data.objects):
        bpy.data.objects.remove(obj, do_unlink=True)
    for col in list(bpy.data.collections):
        bpy.data.collections.remove(col)
    for block_col in (
        bpy.data.meshes,
        bpy.data.materials,
        bpy.data.lights,
        bpy.data.cameras,
        bpy.data.actions,
        bpy.data.node_groups,
        bpy.data.worlds,
    ):
        for b in list(block_col):
            block_col.remove(b, do_unlink=True)
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.fps = 30
    scene.frame_start = 1
    scene.frame_end = 240
    scene.frame_set(1)
    scene.render.resolution_x = 1280
    scene.render.resolution_y = 720
    scene.render.resolution_percentage = 100
    scene.view_settings.view_transform = "AgX"
    try:
        scene.view_settings.look = "AgX - Medium High Contrast"
    except Exception:
        pass
    scene.view_settings.exposure = 0.08
    return scene


def make_collection(name, parent=None):
    col = bpy.data.collections.new(name)
    if parent is None:
        bpy.context.scene.collection.children.link(col)
    else:
        parent.children.link(col)
    return col


def link_obj(obj, col):
    for c in list(obj.users_collection):
        c.objects.unlink(obj)
    col.objects.link(obj)
    return obj


def set_smooth(mesh, smooth=True):
    mesh.polygons.foreach_set("use_smooth", [smooth] * len(mesh.polygons))
    mesh.update()


def create_mesh_obj(name, bm, mat, col, parent=None, location=(0, 0, 0), rotation=(0, 0, 0), smooth=True, shadow=True):
    mesh = bpy.data.meshes.new(name)
    bm.normal_update()
    bm.to_mesh(mesh)
    bm.free()
    set_smooth(mesh, smooth)
    if mat is not None:
        mesh.materials.append(mat)
    obj = bpy.data.objects.new(name, mesh)
    obj.location = location
    obj.rotation_euler = rotation
    obj.visible_shadow = shadow
    link_obj(obj, col)
    if parent is not None:
        obj.parent = parent
    return obj


def make_empty(name, col, parent=None, location=(0, 0, 0), size=0.25):
    emp = bpy.data.objects.new(name, None)
    emp.empty_display_type = "PLAIN_AXES"
    emp.empty_display_size = size
    emp.location = location
    link_obj(emp, col)
    if parent is not None:
        emp.parent = parent
    return emp


def set_key_interpolation(obj, interp="BEZIER", data_path_prefix=None):
    ad = obj.animation_data
    if not ad or not ad.action or not ad.action_slot:
        return
    try:
        cb = anim_utils.action_get_channelbag_for_slot(ad.action, ad.action_slot)
    except Exception:
        return
    if not cb:
        return
    for fc in cb.fcurves:
        if data_path_prefix and not fc.data_path.startswith(data_path_prefix):
            continue
        for kp in fc.keyframe_points:
            kp.interpolation = interp


def key_scale_vec(obj, frame, s, interp="BEZIER"):
    if isinstance(s, (int, float)):
        obj.scale = (s, s, s)
    else:
        obj.scale = s
    obj.keyframe_insert(data_path="scale", frame=frame)
    if interp != "BEZIER":
        set_key_interpolation(obj, interp, "scale")


def key_hide(obj, frame, hidden):
    obj.hide_viewport = hidden
    obj.hide_render = hidden
    obj.keyframe_insert(data_path="hide_viewport", frame=frame)
    obj.keyframe_insert(data_path="hide_render", frame=frame)
    set_key_interpolation(obj, "CONSTANT", "hide_")


def key_loc(obj, frame, loc):
    obj.location = loc
    obj.keyframe_insert(data_path="location", frame=frame)


def key_rot(obj, frame, rot):
    obj.rotation_euler = rot
    obj.keyframe_insert(data_path="rotation_euler", frame=frame)


# ---------------------------------------------------------------------------
# World, Lighting, Compositor Bloom (Blender 5.3)
# ---------------------------------------------------------------------------

def setup_world_and_compositor(scene):
    world = bpy.data.worlds.new("BotanicalStudioWorld")
    scene.world = world
    world.use_nodes = True
    nt = world.node_tree
    nt.nodes.clear()
    bg = nt.nodes.new("ShaderNodeBackground")
    tex_coord = nt.nodes.new("ShaderNodeTexCoord")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.0
    ramp.color_ramp.elements[0].color = (0.012, 0.030, 0.038, 1.0)
    ramp.color_ramp.elements[1].position = 0.58
    ramp.color_ramp.elements[1].color = (0.038, 0.088, 0.114, 1.0)
    out = nt.nodes.new("ShaderNodeOutputWorld")
    nt.links.new(tex_coord.outputs["Generated"], sep.inputs["Vector"])
    nt.links.new(sep.outputs["Z"], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], bg.inputs["Color"])
    bg.inputs["Strength"].default_value = 0.90
    nt.links.new(bg.outputs["Background"], out.inputs["Surface"])

    # Blender 5.3 compositor node group for crisp stylized bloom
    scene.use_nodes = True
    ng = bpy.data.node_groups.new("BloomCompositor", "CompositorNodeTree")
    ng.interface.new_socket(name="Image", in_out="OUTPUT", socket_type="NodeSocketColor")
    rl = ng.nodes.new("CompositorNodeRLayers")
    glare = ng.nodes.new("CompositorNodeGlare")
    out_node = ng.nodes.new("NodeGroupOutput")

    rl.location = (-300, 0)
    glare.location = (0, 0)
    out_node.location = (300, 0)

    for val in ("Bloom", "BLOOM", "Fog Glow", "FOG_GLOW"):
        try:
            glare.inputs["Type"].default_value = val
            break
        except Exception:
            pass
    try:
        glare.inputs["Quality"].default_value = "High"
    except Exception:
        pass
    glare.inputs["Threshold"].default_value = 1.25
    glare.inputs["Smoothness"].default_value = 0.30
    glare.inputs["Strength"].default_value = 0.44
    glare.inputs["Size"].default_value = 0.62
    glare.inputs["Saturation"].default_value = 1.22

    ng.links.new(rl.outputs["Image"], glare.inputs["Image"])
    ng.links.new(glare.outputs["Image"], out_node.inputs["Image"])
    scene.compositing_node_group = ng
    scene.render.use_compositing = True


def setup_lighting(env_col):
    # Warm key sunlight
    sun_data = bpy.data.lights.new("Key_Sun", type="SUN")
    sun_data.energy = 3.2
    sun_data.color = (1.0, 0.94, 0.84)
    sun_data.angle = math.radians(6.0)
    sun = bpy.data.objects.new("Key_Sun", sun_data)
    sun.rotation_euler = (math.radians(48), math.radians(-22), math.radians(32))
    link_obj(sun, env_col)

    # Soft cool sky fill
    fill_data = bpy.data.lights.new("Fill_SkyArea", type="AREA")
    fill_data.energy = 110.0
    fill_data.color = (0.58, 0.82, 1.0)
    fill_data.size = 5.8
    fill = bpy.data.objects.new("Fill_SkyArea", fill_data)
    fill.location = (-4.8, -3.6, 3.8)
    direction = Vector((0.0, 0.0, 1.6)) - fill.location
    fill.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    link_obj(fill, env_col)

    # Warm amber-gold rim light for glossy heirloom tomato highlights
    rim_data = bpy.data.lights.new("Rim_GoldArea", type="AREA")
    rim_data.energy = 175.0
    rim_data.color = (1.0, 0.78, 0.48)
    rim_data.size = 4.2
    rim = bpy.data.objects.new("Rim_GoldArea", rim_data)
    rim.location = (-1.6, 4.8, 4.2)
    direction = Vector((0.0, 0.0, 1.7)) - rim.location
    rim.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    link_obj(rim, env_col)

    # Lineup key area light so X = 6.5..12.8 reads brightly & clearly
    line_data = bpy.data.lights.new("Lineup_KeyArea", type="AREA")
    line_data.energy = 260.0
    line_data.color = (1.0, 0.95, 0.86)
    line_data.shape = "RECTANGLE"
    line_data.size = 10.0
    line_data.size_y = 3.8
    line_l = bpy.data.objects.new("Lineup_KeyArea", line_data)
    line_l.location = (9.6, -5.8, 4.9)
    direction = Vector((9.6, 0.0, 1.45)) - line_l.location
    line_l.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    link_obj(line_l, env_col)

    # Animated burst point light for Evo 1->2 and 2->3
    burst_data = bpy.data.lights.new("VFX_BurstLight", type="POINT")
    burst_data.energy = 0.0
    burst_data.color = (0.45, 1.0, 0.75)
    burst_data.shadow_soft_size = 0.9
    burst = bpy.data.objects.new("VFX_BurstLight", burst_data)
    burst.location = (0.0, 0.0, 1.7)
    link_obj(burst, env_col)
    return burst


# ---------------------------------------------------------------------------
# Stylized Materials
# ---------------------------------------------------------------------------

def make_principled_mat(
    name,
    color,
    roughness=0.45,
    metallic=0.0,
    coat=0.0,
    coat_rough=0.1,
    sss=0.0,
    sss_scale=0.05,
    emission=None,
    emission_strength=0.0,
    noise_bump=0.0,
    noise_scale=18.0,
    wood_grain=False,
):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Coat Weight"].default_value = coat
    bsdf.inputs["Coat Roughness"].default_value = coat_rough
    bsdf.inputs["Subsurface Weight"].default_value = sss
    bsdf.inputs["Subsurface Scale"].default_value = sss_scale
    if emission is not None:
        bsdf.inputs["Emission Color"].default_value = (*emission, 1.0)
        bsdf.inputs["Emission Strength"].default_value = emission_strength

    if noise_bump > 0.0:
        tc = nt.nodes.new("ShaderNodeTexCoord")
        mapping = nt.nodes.new("ShaderNodeMapping")
        if wood_grain:
            mapping.inputs["Scale"].default_value = (18.0, 18.0, 2.2)
        else:
            mapping.inputs["Scale"].default_value = (1.0, 1.0, 1.0)
        noise = nt.nodes.new("ShaderNodeTexNoise")
        noise.inputs["Scale"].default_value = noise_scale
        noise.inputs["Detail"].default_value = 6.0
        bump = nt.nodes.new("ShaderNodeBump")
        bump.inputs["Strength"].default_value = noise_bump
        bump.inputs["Distance"].default_value = 0.04
        nt.links.new(tc.outputs["Object"], mapping.inputs["Vector"])
        nt.links.new(mapping.outputs["Vector"], noise.inputs["Vector"])
        nt.links.new(noise.outputs["Fac"], bump.inputs["Height"])
        nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
        if wood_grain:
            ramp = nt.nodes.new("ShaderNodeValToRGB")
            ramp.color_ramp.elements[0].position = 0.25
            ramp.color_ramp.elements[0].color = (color[0] * 0.62, color[1] * 0.58, color[2] * 0.52, 1.0)
            ramp.color_ramp.elements[1].position = 0.78
            ramp.color_ramp.elements[1].color = (min(1.0, color[0] * 1.15), min(1.0, color[1] * 1.12), min(1.0, color[2] * 1.08), 1.0)
            nt.links.new(noise.outputs["Fac"], ramp.inputs["Fac"])
            nt.links.new(ramp.outputs["Color"], bsdf.inputs["Base Color"])
    return mat


def make_emissive_mat(name, color, strength=3.0, alpha=1.0):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = (*color, 1.0)
    em.inputs["Strength"].default_value = strength
    if alpha < 0.999:
        if hasattr(mat, "surface_render_method"):
            mat.surface_render_method = "BLENDED"
        trans = nt.nodes.new("ShaderNodeBsdfTransparent")
        mix = nt.nodes.new("ShaderNodeMixShader")
        mix.inputs["Fac"].default_value = alpha
        nt.links.new(trans.outputs["BSDF"], mix.inputs[1])
        nt.links.new(em.outputs["Emission"], mix.inputs[2])
        nt.links.new(mix.outputs["Shader"], out.inputs["Surface"])
    else:
        nt.links.new(em.outputs["Emission"], out.inputs["Surface"])
    return mat


def make_sunbeam_mat(name, color, strength=1.15):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    if hasattr(mat, "surface_render_method"):
        mat.surface_render_method = "BLENDED"
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = (*color, 1.0)
    em.inputs["Strength"].default_value = strength
    trans = nt.nodes.new("ShaderNodeBsdfTransparent")
    mix = nt.nodes.new("ShaderNodeMixShader")

    tc = nt.nodes.new("ShaderNodeTexCoord")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.0
    ramp.color_ramp.elements[0].color = (0.0, 0.0, 0.0, 1.0)
    e1 = ramp.color_ramp.elements.new(0.18)
    e1.color = (0.20, 0.20, 0.20, 1.0)
    e2 = ramp.color_ramp.elements.new(0.65)
    e2.color = (0.10, 0.10, 0.10, 1.0)
    ramp.color_ramp.elements[-1].position = 1.0
    ramp.color_ramp.elements[-1].color = (0.0, 0.0, 0.0, 1.0)

    lw = nt.nodes.new("ShaderNodeLayerWeight")
    lw.inputs["Blend"].default_value = 0.55
    inv = nt.nodes.new("ShaderNodeMath")
    inv.operation = "SUBTRACT"
    inv.inputs[0].default_value = 1.0
    mult = nt.nodes.new("ShaderNodeMath")
    mult.operation = "MULTIPLY"

    nt.links.new(tc.outputs["Generated"], sep.inputs["Vector"])
    nt.links.new(sep.outputs["Z"], ramp.inputs["Fac"])
    nt.links.new(lw.outputs["Facing"], inv.inputs[1])
    nt.links.new(ramp.outputs["Color"], mult.inputs[0])
    nt.links.new(inv.outputs["Value"], mult.inputs[1])
    nt.links.new(mult.outputs["Value"], mix.inputs["Fac"])
    nt.links.new(trans.outputs["BSDF"], mix.inputs[1])
    nt.links.new(em.outputs["Emission"], mix.inputs[2])
    nt.links.new(mix.outputs["Shader"], out.inputs["Surface"])
    return mat


def make_dew_bead_mat(name):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (0.45, 0.88, 1.0, 1.0)
    bsdf.inputs["Roughness"].default_value = 0.04
    bsdf.inputs["Coat Weight"].default_value = 1.0
    bsdf.inputs["Coat Roughness"].default_value = 0.02
    bsdf.inputs["Emission Color"].default_value = (0.24, 0.82, 1.0, 1.0)
    bsdf.inputs["Emission Strength"].default_value = 1.9
    return mat


def build_materials():
    return {
        "stone_base": make_principled_mat("Mat_StoneBase", (0.11, 0.14, 0.16), roughness=0.72, noise_bump=0.22, noise_scale=7.0),
        "stone_rim": make_principled_mat("Mat_StoneRim", (0.17, 0.21, 0.23), roughness=0.58, noise_bump=0.14, noise_scale=12.0),
        "pedestal_glow": make_emissive_mat("Mat_PedestalGlow", (0.20, 0.92, 0.68), strength=2.4),
        "soil": make_principled_mat("Mat_Soil", (0.18, 0.095, 0.048), roughness=0.88, noise_bump=0.48, noise_scale=16.0),
        "moss": make_principled_mat("Mat_Moss", (0.12, 0.36, 0.08), roughness=0.82, noise_bump=0.35, noise_scale=22.0),
        "pebble": make_principled_mat("Mat_Pebble", (0.38, 0.36, 0.33), roughness=0.66, noise_bump=0.25, noise_scale=20.0),
        "grass": make_principled_mat("Mat_Grass", (0.14, 0.56, 0.11), roughness=0.42, sss=0.25, sss_scale=0.06),
        "stake": make_principled_mat("Mat_CedarStake", (0.38, 0.20, 0.095), roughness=0.74, noise_bump=0.35, noise_scale=6.5, wood_grain=True),
        "twine": make_principled_mat("Mat_HempTwine", (0.64, 0.48, 0.26), roughness=0.86, noise_bump=0.32, noise_scale=28.0),
        "stem_fresh": make_principled_mat("Mat_StemFresh", (0.20, 0.62, 0.12), roughness=0.38, sss=0.28, sss_scale=0.05),
        "stem_mature": make_principled_mat("Mat_StemMature", (0.11, 0.42, 0.085), roughness=0.42, sss=0.20, sss_scale=0.05, noise_bump=0.14, noise_scale=22.0),
        "leaf_bright": make_principled_mat("Mat_LeafBright", (0.16, 0.64, 0.11), roughness=0.34, sss=0.30, sss_scale=0.06, coat=0.22, coat_rough=0.26),
        "leaf_deep": make_principled_mat("Mat_LeafDeep", (0.075, 0.38, 0.075), roughness=0.38, sss=0.24, sss_scale=0.06, coat=0.18, coat_rough=0.28),
        "calyx": make_principled_mat("Mat_Calyx", (0.14, 0.56, 0.10), roughness=0.32, sss=0.26, sss_scale=0.04, coat=0.26),
        "tomato_green": make_principled_mat("Mat_TomatoGreen", (0.32, 0.68, 0.11), roughness=0.22, coat=0.70, coat_rough=0.09, sss=0.22, sss_scale=0.08),
        "tomato_blush": make_principled_mat("Mat_TomatoBlush", (0.94, 0.30, 0.06), roughness=0.19, coat=0.80, coat_rough=0.07, sss=0.24, sss_scale=0.08),
        "tomato_ruby": make_principled_mat("Mat_TomatoRuby", (0.80, 0.05, 0.04), roughness=0.16, coat=0.90, coat_rough=0.055, sss=0.28, sss_scale=0.10),
        "blossom_petal": make_principled_mat("Mat_BlossomPetal", (1.0, 0.78, 0.05), roughness=0.34, sss=0.35, sss_scale=0.04, emission=(1.0, 0.72, 0.06), emission_strength=0.16),
        "blossom_center": make_principled_mat("Mat_BlossomCenter", (0.96, 0.44, 0.03), roughness=0.46),
        "bud_glow": make_principled_mat("Mat_BudGlow", (0.42, 0.90, 0.18), roughness=0.24, sss=0.35, emission=(0.35, 0.90, 0.18), emission_strength=0.45),
        "dew_bead": make_dew_bead_mat("Mat_DewBead"),
        # Deeply saturated stylized VFX Materials (avoid AgX blowing out to white!)
        "vfx_dew": make_emissive_mat("Mat_VFX_DewBlue", (0.14, 0.74, 1.0), strength=2.9),
        "vfx_gold": make_emissive_mat("Mat_VFX_GrowthGold", (1.0, 0.62, 0.06), strength=3.1),
        "vfx_leaf": make_emissive_mat("Mat_VFX_LeafEnergy", (0.12, 0.95, 0.30), strength=2.8),
        "vfx_crimson": make_emissive_mat("Mat_VFX_CrimsonBurst", (1.0, 0.08, 0.10), strength=3.4),
        "vfx_sunbeam": make_sunbeam_mat("Mat_VFX_Sunbeam", (0.55, 1.0, 0.50), strength=1.05),
        "vfx_aura_ring": make_emissive_mat("Mat_VFX_AuraRing", (0.16, 0.78, 1.0), strength=2.1),
        "vfx_shock_a": make_emissive_mat("Mat_VFX_ShockwaveA", (0.18, 0.96, 0.42), strength=3.2),
        "vfx_shock_b": make_emissive_mat("Mat_VFX_ShockwaveB", (1.0, 0.66, 0.10), strength=3.5),
    }


# ---------------------------------------------------------------------------
# Procedural Sculpted bmesh Builders
# ---------------------------------------------------------------------------

def eval_catmull_rom(pts, samples_per_seg=8):
    if len(pts) < 2:
        return list(pts)
    ext = [pts[0] + (pts[0] - pts[1])] + list(pts) + [pts[-1] + (pts[-1] - pts[-2])]
    out = []
    for i in range(1, len(ext) - 2):
        p0, p1, p2, p3 = ext[i - 1], ext[i], ext[i + 1], ext[i + 2]
        n = samples_per_seg if i < len(ext) - 3 else samples_per_seg + 1
        for s in range(n):
            t = s / samples_per_seg
            t2, t3 = t * t, t * t * t
            pos = 0.5 * (
                (2 * p1)
                + (-p0 + p2) * t
                + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2
                + (-p0 + 3 * p1 - 3 * p2 + p3) * t3
            )
            out.append(pos)
    return out


def sample_curve_at_z(pts, target_z):
    # Linearly interpolate exact (x, y, z) on a rising curve so every branch/blossom attaches seamlessly!
    best = pts[0]
    for i in range(len(pts) - 1):
        a, b = pts[i], pts[i + 1]
        if (a.z <= target_z <= b.z) or (b.z <= target_z <= a.z):
            dz = b.z - a.z
            t = 0.0 if abs(dz) < 1e-6 else (target_z - a.z) / dz
            return a.lerp(b, max(0.0, min(1.0, t)))
        if abs(a.z - target_z) < abs(best.z - target_z):
            best = a
    return best


def append_bm(dst_bm, src_bm):
    tmp = bpy.data.meshes.new("_tmp_merge")
    src_bm.normal_update()
    src_bm.to_mesh(tmp)
    src_bm.free()
    dst_bm.from_mesh(tmp)
    bpy.data.meshes.remove(tmp)


def make_tapered_tube_bm(pts, radii, sides=10, cap_ends=True):
    bm = bmesh.new()
    rings = []
    prev_up = Vector((0, 1, 0))
    for i, p in enumerate(pts):
        if i == 0:
            tangent = (pts[1] - pts[0]).normalized()
        elif i == len(pts) - 1:
            tangent = (pts[-1] - pts[-2]).normalized()
        else:
            tangent = (pts[i + 1] - pts[i - 1]).normalized()
        if tangent.length < 1e-6:
            tangent = Vector((0, 0, 1))
        if abs(tangent.dot(prev_up)) > 0.96:
            ref = Vector((1, 0, 0))
        else:
            ref = prev_up
        side = tangent.cross(ref).normalized()
        up = side.cross(tangent).normalized()
        prev_up = up

        r = radii[i]
        ring = []
        for k in range(sides):
            ang = 2 * math.pi * k / sides
            offset = (side * math.cos(ang) + up * math.sin(ang)) * r
            ring.append(bm.verts.new(p + offset))
        rings.append(ring)

    for i in range(len(rings) - 1):
        r0, r1 = rings[i], rings[i + 1]
        for k in range(sides):
            kn = (k + 1) % sides
            bm.faces.new((r0[k], r0[kn], r1[kn], r1[k]))
    if cap_ends:
        bm.faces.new(reversed(rings[0]))
        bm.faces.new(rings[-1])
    return bm


def make_soil_mound_bm(radius, height, seed=1):
    rng = random.Random(seed)
    bm = bmesh.new()
    rings_n = 7
    segs = 22
    ring_verts = []
    for ri in range(rings_n):
        t = (ri + 1) / rings_n
        r = radius * math.sin(t * math.pi * 0.5)
        z = height * math.pow(math.cos(t * math.pi * 0.5), 0.72)
        if ri == rings_n - 1:
            z = 0.0
        row = []
        for si in range(segs):
            ang = 2 * math.pi * si / segs
            wob = 1.0 + 0.09 * math.sin(ang * 3 + seed) + 0.05 * math.cos(ang * 5 - seed * 1.3)
            dz = (rng.uniform(-0.025, 0.025) * height) if ri < rings_n - 1 else 0.0
            row.append(bm.verts.new((r * wob * math.cos(ang), r * wob * math.sin(ang), max(0.0, z + dz))))
        ring_verts.append(row)

    top_v = bm.verts.new((0.0, 0.0, height))
    for si in range(segs):
        sn = (si + 1) % segs
        bm.faces.new((top_v, ring_verts[0][si], ring_verts[0][sn]))
    for ri in range(rings_n - 1):
        for si in range(segs):
            sn = (si + 1) % segs
            bm.faces.new((ring_verts[ri][si], ring_verts[ri + 1][si], ring_verts[ri + 1][sn], ring_verts[ri][sn]))
    bm.faces.new(reversed(ring_verts[-1]))
    return bm


def make_moss_patch_bm(radius, height=0.055, seed=1):
    rng = random.Random(seed)
    bm = bmesh.new()
    for i in range(6):
        ang = 2 * math.pi * i / 6 + rng.uniform(-0.2, 0.2)
        rr = radius * rng.uniform(0.76, 0.96)
        pr = radius * rng.uniform(0.18, 0.28)
        patch = bmesh.new()
        bmesh.ops.create_icosphere(patch, subdivisions=1, radius=1.0)
        for v in patch.verts:
            v.co.x *= pr
            v.co.y *= pr * rng.uniform(0.75, 1.15)
            v.co.z = max(0.0, v.co.z * height * rng.uniform(0.8, 1.25))
        bmesh.ops.translate(patch, verts=patch.verts, vec=(rr * math.cos(ang), rr * math.sin(ang), 0.0))
        append_bm(bm, patch)
    return bm


def make_pebble_bm(rx, ry, rz, seed=1):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=1, radius=1.0)
    rng = random.Random(seed)
    for v in bm.verts:
        jitter = rng.uniform(0.84, 1.14)
        v.co.x *= rx * jitter
        v.co.y *= ry * jitter
        v.co.z = max(-rz * 0.35, v.co.z * rz * jitter)
    return bm


def make_grass_tuft_bm(blade_count=6, height=0.34, spread=0.14, seed=1):
    rng = random.Random(seed)
    bm = bmesh.new()
    for i in range(blade_count):
        ang = 2 * math.pi * i / blade_count + rng.uniform(-0.25, 0.25)
        h = height * rng.uniform(0.75, 1.28)
        lean = rng.uniform(0.10, 0.24)
        w0 = 0.048 * (height / 0.34)
        dir_xy = Vector((math.cos(ang), math.sin(ang), 0.0))
        side_xy = Vector((-math.sin(ang), math.cos(ang), 0.0))
        base = dir_xy * rng.uniform(0.02, spread * 0.5)
        segs = 4
        prev_l = prev_r = None
        for s in range(segs + 1):
            t = s / segs
            p = base + dir_xy * (lean * t * t) + Vector((0, 0, h * t - 0.05 * t * t * h))
            w = w0 * (1.0 - t * 0.92)
            if s < segs:
                vl = bm.verts.new(p - side_xy * w)
                vr = bm.verts.new(p + side_xy * w)
                if prev_l is not None:
                    bm.faces.new((prev_l, prev_r, vr, vl))
                prev_l, prev_r = vl, vr
            else:
                tip = bm.verts.new(p)
                bm.faces.new((prev_l, prev_r, tip))
    return bm


def make_plump_leaflet_into_bm(bm, matrix, length=0.48, width=0.34, droop=0.10, thickness=0.028):
    # Lush stylized broad tomato leaflet with slight thickness (never paper-thin edge-on!)
    steps = [
        (0.00, 0.14, 0.00),
        (0.18, 0.88, 0.025),
        (0.36, 0.72, 0.032),
        (0.56, 1.00, 0.015),
        (0.74, 0.76, -0.025),
        (0.88, 0.44, -0.065),
        (1.00, 0.00, -droop),
    ]
    top_rows = []
    bot_rows = []
    for t, wf, zoff in steps:
        y = t * length
        w = wf * width * 0.5
        z_mid_top = zoff + thickness * 0.55 - 0.015 * math.sin(t * math.pi)
        z_mid_bot = zoff - thickness * 0.55 - 0.015 * math.sin(t * math.pi)
        z_edge = zoff + 0.028 * wf
        if wf <= 0.001:
            v = bm.verts.new(matrix @ Vector((0.0, y, zoff)))
            top_rows.append([v])
            bot_rows.append([v])
        else:
            tl = bm.verts.new(matrix @ Vector((-w, y, z_edge)))
            tm = bm.verts.new(matrix @ Vector((0.0, y, z_mid_top)))
            tr = bm.verts.new(matrix @ Vector((w, y, z_edge)))
            bm_v = bm.verts.new(matrix @ Vector((0.0, y, z_mid_bot)))
            top_rows.append([tl, tm, tr])
            bot_rows.append([tl, bm_v, tr])

    for i in range(len(top_rows) - 1):
        t0, t1 = top_rows[i], top_rows[i + 1]
        b0, b1 = bot_rows[i], bot_rows[i + 1]
        if len(t0) == 3 and len(t1) == 3:
            bm.faces.new((t0[0], t0[1], t1[1], t1[0]))
            bm.faces.new((t0[1], t0[2], t1[2], t1[1]))
            bm.faces.new((b0[1], b0[0], b1[0], b1[1]))
            bm.faces.new((b0[2], b0[1], b1[1], b1[2]))
        elif len(t0) == 3 and len(t1) == 1:
            bm.faces.new((t0[0], t0[1], t1[0]))
            bm.faces.new((t0[1], t0[2], t1[0]))
            bm.faces.new((b0[1], b0[0], b1[0]))
            bm.faces.new((b0[2], b0[1], b1[0]))
    # Close base cap cleanly
    r0t, r0b = top_rows[0], bot_rows[0]
    if len(r0t) == 3:
        bm.faces.new((r0t[0], r0t[2], r0t[1]))
        bm.faces.new((r0b[2], r0b[0], r0b[1]))


def make_compound_leaf_bm(length=0.95, leaflet_count=5, width_scale=1.0):
    bm = bmesh.new()
    spine_ctrl = [
        Vector((0.0, 0.0, 0.0)),
        Vector((0.0, length * 0.34, length * 0.11)),
        Vector((0.0, length * 0.68, length * 0.03)),
        Vector((0.0, length * 0.94, -length * 0.12)),
    ]
    pts = eval_catmull_rom(spine_ctrl, 4)
    radii = [0.028 * (1.0 - 0.58 * (i / max(1, len(pts) - 1))) for i in range(len(pts))]
    append_bm(bm, make_tapered_tube_bm(pts, radii, sides=7, cap_ends=True))

    # Broad terminal leaflet tilted subtly outward for great camera silhouettes
    end_p = pts[-1]
    end_tan = (pts[-1] - pts[-2]).normalized()
    end_rot = end_tan.to_track_quat("Y", "Z").to_matrix().to_4x4()
    make_plump_leaflet_into_bm(
        bm,
        Matrix.Translation(end_p) @ end_rot @ Euler((math.radians(-6), 0, 0), "XYZ").to_matrix().to_4x4(),
        length=length * 0.48,
        width=length * 0.38 * width_scale,
        droop=length * 0.10,
        thickness=0.030,
    )

    pairs = (leaflet_count - 1) // 2
    for pi in range(pairs):
        frac = 0.28 + 0.44 * (pi / max(1, pairs - 1)) if pairs > 1 else 0.46
        idx = min(len(pts) - 2, max(1, int(frac * (len(pts) - 1))))
        p = pts[idx]
        s_scale = 0.84 if pi == 0 and pairs > 1 else 0.98
        for side in (-1, 1):
            yaw = math.radians(side * (64 - pi * 10))
            pitch = math.radians(-12 - pi * 6)
            roll = math.radians(side * 14)
            m = Matrix.Translation(p) @ Euler((pitch, roll, yaw), "XYZ").to_matrix().to_4x4()
            make_plump_leaflet_into_bm(
                bm,
                m,
                length=length * 0.38 * s_scale,
                width=length * 0.31 * s_scale * width_scale,
                droop=length * 0.08 * s_scale,
                thickness=0.026,
            )
    return bm


def make_heirloom_tomato_bm(radius=0.28, lobes=6, squash=0.78):
    bm = bmesh.new()
    rings = 16
    segs = 28
    ring_verts = []
    for ri in range(1, rings):
        v = ri / rings
        phi = v * math.pi
        sin_p = math.sin(phi)
        cos_p = math.cos(phi)
        row = []
        for si in range(segs):
            theta = 2 * math.pi * si / segs
            rib = 1.0 + 0.12 * math.sin(phi) ** 1.25 * math.cos(lobes * theta)
            rib += 0.025 * math.cos(3 * theta + 0.5)
            r_xy = radius * sin_p * rib
            z = radius * squash * cos_p
            if phi < 0.85:
                dimple = ((0.85 - phi) / 0.85) ** 2.1
                z -= radius * 0.24 * dimple
            elif phi > math.pi - 0.55:
                navel = ((phi - (math.pi - 0.55)) / 0.55) ** 2.2
                z += radius * 0.09 * navel
            row.append(bm.verts.new((r_xy * math.cos(theta), r_xy * math.sin(theta), z)))
        ring_verts.append(row)

    top_v = bm.verts.new((0, 0, radius * squash - radius * 0.28))
    bot_v = bm.verts.new((0, 0, -radius * squash + radius * 0.11))
    for si in range(segs):
        sn = (si + 1) % segs
        bm.faces.new((top_v, ring_verts[0][sn], ring_verts[0][si]))
        bm.faces.new((bot_v, ring_verts[-1][si], ring_verts[-1][sn]))
    for ri in range(len(ring_verts) - 1):
        for si in range(segs):
            sn = (si + 1) % segs
            bm.faces.new((ring_verts[ri][si], ring_verts[ri][sn], ring_verts[ri + 1][sn], ring_verts[ri + 1][si]))
    return bm


def make_calyx_and_stem_bm(radius=0.28, sepals=5):
    bm = bmesh.new()
    top_z = radius * 0.58
    for i in range(sepals):
        ang = 2 * math.pi * i / sepals + 0.25
        m = Matrix.Translation((0, 0, top_z)) @ Euler((math.radians(-6), 0, ang), "XYZ").to_matrix().to_4x4()
        make_plump_leaflet_into_bm(bm, m, length=radius * 0.92, width=radius * 0.42, droop=radius * 0.16, thickness=radius * 0.085)
    stem_pts = eval_catmull_rom([
        Vector((0, 0, top_z - radius * 0.06)),
        Vector((radius * 0.03, 0, top_z + radius * 0.26)),
        Vector((radius * 0.11, radius * 0.04, top_z + radius * 0.54)),
    ], 4)
    r_list = [radius * 0.105 - radius * 0.032 * (i / max(1, len(stem_pts) - 1)) for i in range(len(stem_pts))]
    append_bm(bm, make_tapered_tube_bm(stem_pts, r_list, sides=8, cap_ends=True))
    return bm


def make_blossom_petals_bm(scale=1.0):
    bm = bmesh.new()
    for i in range(5):
        ang = 2 * math.pi * i / 5
        m = Euler((math.radians(-22), 0, ang), "XYZ").to_matrix().to_4x4()
        make_plump_leaflet_into_bm(bm, m, length=0.22 * scale, width=0.115 * scale, droop=0.05 * scale, thickness=0.018 * scale)
    return bm


def make_blossom_center_bm(scale=1.0):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=8, radius1=0.052 * scale, radius2=0.016 * scale, depth=0.12 * scale)
    bmesh.ops.translate(bm, verts=bm.verts, vec=(0, 0, 0.05 * scale))
    return bm


def make_garden_stake_bm(height=2.8, radius=0.065):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=8, radius1=radius * 1.06, radius2=radius * 0.92, depth=height)
    bmesh.ops.translate(bm, verts=bm.verts, vec=(0, 0, height * 0.5))
    return bm


def make_helical_twine_bm(radius=0.14, turns=2.5, height=0.09, tube_r=0.017):
    pts = []
    steps = 28
    for i in range(steps + 1):
        t = i / steps
        ang = t * turns * 2 * math.pi
        pts.append(Vector((radius * math.cos(ang), radius * math.sin(ang), (t - 0.5) * height)))
    return make_tapered_tube_bm(pts, [tube_r] * len(pts), sides=6, cap_ends=True)


def make_tendril_bm(length=0.45, turns=2.2, max_r=0.09):
    pts = []
    steps = 24
    for i in range(steps + 1):
        t = i / steps
        ang = t * turns * 2 * math.pi
        r = max_r * (0.25 + 0.75 * t)
        pts.append(Vector((r * math.cos(ang), t * length, r * math.sin(ang))))
    radii = [0.020 * (1.0 - 0.65 * (i / steps)) for i in range(steps + 1)]
    return make_tapered_tube_bm(pts, radii, sides=5, cap_ends=True)


def make_dew_drop_bm(scale=1.0):
    bm = bmesh.new()
    rings = 10
    segs = 12
    ring_verts = []
    for ri in range(1, rings):
        t = ri / rings
        r = 0.056 * scale * math.sin(t * math.pi) * (0.45 + 0.85 * t)
        z = (0.10 - 0.17 * t) * scale
        row = [bm.verts.new((r * math.cos(2 * math.pi * si / segs), r * math.sin(2 * math.pi * si / segs), z)) for si in range(segs)]
        ring_verts.append(row)
    top_v = bm.verts.new((0, 0, 0.12 * scale))
    bot_v = bm.verts.new((0, 0, -0.075 * scale))
    for si in range(segs):
        sn = (si + 1) % segs
        bm.faces.new((top_v, ring_verts[0][sn], ring_verts[0][si]))
        bm.faces.new((bot_v, ring_verts[-1][si], ring_verts[-1][sn]))
    for ri in range(len(ring_verts) - 1):
        for si in range(segs):
            sn = (si + 1) % segs
            bm.faces.new((ring_verts[ri][si], ring_verts[ri][sn], ring_verts[ri + 1][sn], ring_verts[ri + 1][si]))
    return bm


def make_star_spark_bm(scale=1.0):
    bm = bmesh.new()
    top = bm.verts.new((0, 0, 0.16 * scale))
    bot = bm.verts.new((0, 0, -0.16 * scale))
    ring = []
    for i in range(8):
        ang = i * math.pi / 4
        r = (0.14 if i % 2 == 0 else 0.032) * scale
        ring.append(bm.verts.new((r * math.cos(ang), r * math.sin(ang), 0)))
    for i in range(8):
        in_ = (i + 1) % 8
        bm.faces.new((top, ring[i], ring[in_]))
        bm.faces.new((bot, ring[in_], ring[i]))
    return bm


def make_shockwave_ring_bm(inner_r=0.55, outer_r=0.82, height=0.055, segs=48):
    bm = bmesh.new()
    ring_ib, ring_ob, ring_it, ring_ot = [], [], [], []
    for i in range(segs):
        ang = 2 * math.pi * i / segs
        c, s = math.cos(ang), math.sin(ang)
        ring_ib.append(bm.verts.new((inner_r * c, inner_r * s, 0.0)))
        ring_ob.append(bm.verts.new((outer_r * c, outer_r * s, 0.0)))
        ring_it.append(bm.verts.new((inner_r * c, inner_r * s, height * 0.35)))
        ring_ot.append(bm.verts.new(((inner_r + outer_r) * 0.5 * c, (inner_r + outer_r) * 0.5 * s, height)))
    for i in range(segs):
        in_ = (i + 1) % segs
        bm.faces.new((ring_ob[i], ring_ob[in_], ring_ot[in_], ring_ot[i]))
        bm.faces.new((ring_ot[i], ring_ot[in_], ring_it[in_], ring_it[i]))
        bm.faces.new((ring_it[i], ring_it[in_], ring_ib[in_], ring_ib[i]))
        bm.faces.new((ring_ib[i], ring_ib[in_], ring_ob[in_], ring_ob[i]))
    return bm


def make_spiral_ribbon_bm(radius_bottom=0.55, radius_top=1.18, height=3.3, turns=1.8, max_width=0.075, phase=0.0):
    bm = bmesh.new()
    steps = 60
    prev_l = prev_r = None
    for i in range(steps + 1):
        t = i / steps
        ang = phase + t * turns * 2 * math.pi
        r = radius_bottom + (radius_top - radius_bottom) * math.sin(t * math.pi * 0.65)
        z = t * height
        w = max_width * math.sin(t * math.pi) ** 0.78
        center = Vector((r * math.cos(ang), r * math.sin(ang), z))
        up = Vector((0.35 * math.cos(ang), 0.35 * math.sin(ang), 0.94)).normalized()
        vl = bm.verts.new(center - up * w)
        vr = bm.verts.new(center + up * w)
        if prev_l is not None:
            bm.faces.new((prev_l, prev_r, vr, vl))
        prev_l, prev_r = vl, vr
    return bm


def make_sunbeam_pillar_bm(r_bottom=0.68, r_top=1.35, height=4.6, segs=32):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=False, cap_tris=False, segments=segs, radius1=r_bottom, radius2=r_top, depth=height)
    bmesh.ops.translate(bm, verts=bm.verts, vec=(0, 0, height * 0.5))
    return bm


# ---------------------------------------------------------------------------
# Stage Pedestal Environment
# ---------------------------------------------------------------------------

def build_pedestal(name_prefix, location, radius, mats, col, glowing_rim=True):
    root = make_empty(f"{name_prefix}_Root", col, location=location)
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=44, radius1=radius * 1.06, radius2=radius, depth=0.32)
    bmesh.ops.translate(bm, verts=bm.verts, vec=(0, 0, -0.16))
    bmesh.ops.bevel(bm, geom=[e for e in bm.edges if abs(e.verts[0].co.z - e.verts[1].co.z) < 0.01], offset=0.045, segments=2, affect="EDGES")
    create_mesh_obj(f"{name_prefix}_Plinth", bm, mats["stone_base"], col, parent=root)

    rim_bm = make_shockwave_ring_bm(inner_r=radius * 0.86, outer_r=radius * 1.02, height=0.055, segs=44)
    create_mesh_obj(f"{name_prefix}_Rim", rim_bm, mats["stone_rim"], col, parent=root, location=(0, 0, -0.01))

    if glowing_rim:
        glow_bm = make_shockwave_ring_bm(inner_r=radius * 0.81, outer_r=radius * 0.85, height=0.022, segs=48)
        create_mesh_obj(f"{name_prefix}_GlowRing", glow_bm, mats["pedestal_glow"], col, parent=root, location=(0, 0, 0.002), shadow=False)
    return root


# ---------------------------------------------------------------------------
# Tomato Stage Factory (Stage 1 / Stage 2 / Stage 3)
# ---------------------------------------------------------------------------

def attach_tomato_fruit(name, parent, pos, radius, mat_fruit, mats, col, rot=(0, 0, 0), add_dew=False, fruit_targets=None):
    pivot = make_empty(f"{name}_Pivot", col, parent=parent, location=pos, size=0.12)
    pivot.rotation_euler = rot
    create_mesh_obj(f"{name}_Body", make_heirloom_tomato_bm(radius=radius), mat_fruit, col, parent=pivot)
    create_mesh_obj(f"{name}_Calyx", make_calyx_and_stem_bm(radius=radius), mats["calyx"], col, parent=pivot)
    if add_dew:
        bead = create_mesh_obj(
            f"{name}_DewBead",
            make_dew_drop_bm(scale=radius * 1.08),
            mats["dew_bead"],
            col,
            parent=pivot,
            location=(radius * 0.62, -radius * 0.56, -radius * 0.14),
            rotation=(math.radians(12), math.radians(-18), 0),
            shadow=False,
        )
        bead.scale = (0.82, 0.82, 0.82)
    if fruit_targets is not None:
        fruit_targets.append(pivot)
    return pivot


def attach_blossom_with_stem(name, parent, vine_pt, blossom_pos, rot, scale, mats, col):
    mid = (vine_pt + blossom_pos) * 0.5 + Vector((0, 0, 0.06))
    s_pts = eval_catmull_rom([vine_pt, mid, blossom_pos], 5)
    s_rad = [0.024 * (1.0 - 0.35 * (i / (len(s_pts) - 1))) for i in range(len(s_pts))]
    create_mesh_obj(f"{name}_Stem", make_tapered_tube_bm(s_pts, s_rad, sides=6), mats["stem_fresh"], col, parent=parent)
    pivot = make_empty(f"{name}_Pivot", col, parent=parent, location=blossom_pos, size=0.08)
    pivot.rotation_euler = rot
    create_mesh_obj(f"{name}_Petals", make_blossom_petals_bm(scale=scale), mats["blossom_petal"], col, parent=pivot)
    create_mesh_obj(f"{name}_Center", make_blossom_center_bm(scale=scale), mats["blossom_center"], col, parent=pivot)
    return pivot


def attach_leaf_frond(name, parent, pos, rot, length, leaflet_count, mat, col, width_scale=1.0, leaf_targets=None):
    obj = create_mesh_obj(
        name,
        make_compound_leaf_bm(length=length, leaflet_count=leaflet_count, width_scale=width_scale),
        mat,
        col,
        parent=parent,
        location=pos,
        rotation=rot,
    )
    if leaf_targets is not None:
        leaf_targets.append(obj)
    return obj


def build_tomato_stage(stage_num, col, root_location, name_prefix, mats):
    root = make_empty(f"{name_prefix}_Root", col, location=root_location, size=0.35)
    sway_pivot = make_empty(f"{name_prefix}_Sway", col, parent=root, location=(0, 0, 0.18), size=0.25)
    fruit_targets = []
    leaf_targets = []

    if stage_num == 1:
        # Stage 1: Lush Vibrant Sprout (~1.28m tall)
        create_mesh_obj(f"{name_prefix}_Mound", make_soil_mound_bm(0.68, 0.24, seed=11), mats["soil"], col, parent=root)
        create_mesh_obj(f"{name_prefix}_Moss", make_moss_patch_bm(0.62, 0.048, seed=12), mats["moss"], col, parent=root)
        for i, (px, py, pz, rx, ry, rz) in enumerate([
            (0.46, 0.18, 0.04, 0.10, 0.08, 0.065),
            (-0.42, -0.22, 0.04, 0.09, 0.075, 0.055),
            (-0.18, 0.44, 0.03, 0.07, 0.06, 0.048),
            (0.22, -0.46, 0.03, 0.08, 0.065, 0.05),
        ]):
            create_mesh_obj(f"{name_prefix}_Pebble_{i}", make_pebble_bm(rx, ry, rz, seed=20 + i), mats["pebble"], col, parent=root, location=(px, py, pz))
        create_mesh_obj(f"{name_prefix}_GrassA", make_grass_tuft_bm(6, 0.30, 0.14, seed=31), mats["grass"], col, parent=root, location=(-0.38, 0.26, 0.06))
        create_mesh_obj(f"{name_prefix}_GrassB", make_grass_tuft_bm(5, 0.26, 0.12, seed=32), mats["grass"], col, parent=root, location=(0.34, -0.28, 0.06))

        stem_pts = eval_catmull_rom([
            Vector((0.0, 0.0, -0.02)),
            Vector((0.05, -0.03, 0.30)),
            Vector((-0.07, 0.04, 0.66)),
            Vector((0.02, 0.0, 0.98)),
        ], 7)
        radii = [0.060 * (1.0 - 0.56 * (i / (len(stem_pts) - 1))) for i in range(len(stem_pts))]
        create_mesh_obj(f"{name_prefix}_Stem", make_tapered_tube_bm(stem_pts, radii, sides=10), mats["stem_fresh"], col, parent=sway_pivot)

        p1 = sample_curve_at_z(stem_pts, 0.44)
        p2 = sample_curve_at_z(stem_pts, 0.68)
        p3 = sample_curve_at_z(stem_pts, 0.86)
        attach_leaf_frond(f"{name_prefix}_LeafA", sway_pivot, p1, (math.radians(16), math.radians(-18), math.radians(-62)), 0.72, 3, mats["leaf_bright"], col, 1.15, leaf_targets)
        attach_leaf_frond(f"{name_prefix}_LeafB", sway_pivot, p2, (math.radians(18), math.radians(18), math.radians(118)), 0.76, 3, mats["leaf_deep"], col, 1.12, leaf_targets)
        attach_leaf_frond(f"{name_prefix}_LeafC", sway_pivot, p3, (math.radians(32), math.radians(8), math.radians(12)), 0.52, 3, mats["leaf_bright"], col, 1.10, leaf_targets)

        create_mesh_obj(f"{name_prefix}_Tendril", make_tendril_bm(0.32, 1.8, 0.065), mats["stem_fresh"], col, parent=sway_pivot, location=sample_curve_at_z(stem_pts, 0.60), rotation=(math.radians(18), 0, math.radians(-140)))

        bud = create_mesh_obj(f"{name_prefix}_Bud", make_heirloom_tomato_bm(radius=0.115, lobes=5, squash=0.92), mats["bud_glow"], col, parent=sway_pivot, location=stem_pts[-1] + Vector((0, 0, 0.05)))
        create_mesh_obj(f"{name_prefix}_BudCalyx", make_calyx_and_stem_bm(radius=0.105, sepals=4), mats["calyx"], col, parent=bud, rotation=(math.radians(180), 0, 0))

    elif stage_num == 2:
        # Stage 2: Trellised Ripening Vine (~2.35m tall)
        create_mesh_obj(f"{name_prefix}_Mound", make_soil_mound_bm(0.94, 0.30, seed=41), mats["soil"], col, parent=root)
        create_mesh_obj(f"{name_prefix}_Moss", make_moss_patch_bm(0.86, 0.055, seed=42), mats["moss"], col, parent=root)
        for i, (px, py, pz, rx, ry, rz) in enumerate([
            (0.68, 0.24, 0.04, 0.12, 0.10, 0.08),
            (-0.66, -0.20, 0.04, 0.11, 0.09, 0.07),
            (0.16, -0.68, 0.04, 0.10, 0.08, 0.065),
            (-0.24, 0.66, 0.04, 0.09, 0.08, 0.06),
            (0.50, -0.48, 0.03, 0.08, 0.07, 0.055),
        ]):
            create_mesh_obj(f"{name_prefix}_Pebble_{i}", make_pebble_bm(rx, ry, rz, seed=50 + i), mats["pebble"], col, parent=root, location=(px, py, pz))
        create_mesh_obj(f"{name_prefix}_GrassA", make_grass_tuft_bm(6, 0.38, 0.18, seed=61), mats["grass"], col, parent=root, location=(-0.56, 0.38, 0.07))
        create_mesh_obj(f"{name_prefix}_GrassB", make_grass_tuft_bm(5, 0.34, 0.16, seed=62), mats["grass"], col, parent=root, location=(0.56, -0.34, 0.07))

        create_mesh_obj(f"{name_prefix}_Stake", make_garden_stake_bm(height=2.08, radius=0.062), mats["stake"], col, parent=root, location=(-0.18, 0.15, 0.05), rotation=(math.radians(-2.5), math.radians(3.0), math.radians(12)))
        create_mesh_obj(f"{name_prefix}_Twine", make_helical_twine_bm(radius=0.145, turns=2.6, height=0.09, tube_r=0.017), mats["twine"], col, parent=root, location=(-0.10, 0.08, 1.05), rotation=(math.radians(8), math.radians(-10), math.radians(24)))

        stem_pts = eval_catmull_rom([
            Vector((0.0, 0.0, -0.02)),
            Vector((0.08, -0.08, 0.50)),
            Vector((-0.09, 0.06, 1.04)),
            Vector((0.12, -0.04, 1.56)),
            Vector((0.02, 0.02, 2.02)),
        ], 8)
        radii = [0.076 * (1.0 - 0.78 * (i / (len(stem_pts) - 1))) for i in range(len(stem_pts))]
        create_mesh_obj(f"{name_prefix}_MainVine", make_tapered_tube_bm(stem_pts, radii, sides=10), mats["stem_mature"], col, parent=sway_pivot)

        # Seamless vine-attached fruit branches
        branches = [
            (0.88, Vector((0.62, -0.22, 0.82)), mats["tomato_green"], 0.22, False),
            (1.28, Vector((-0.60, -0.28, 1.20)), mats["tomato_blush"], 0.25, True),
            (1.62, Vector((0.46, 0.42, 1.56)), mats["tomato_green"], 0.20, False),
        ]
        for bi, (z0, b1, fmat, frad, dew) in enumerate(branches):
            b0 = sample_curve_at_z(stem_pts, z0)
            mid = (b0 + b1) * 0.5 + Vector((0, 0, 0.12))
            b_pts = eval_catmull_rom([b0, mid, b1], 5)
            b_rad = [0.040 * (1.0 - 0.45 * (k / (len(b_pts) - 1))) for k in range(len(b_pts))]
            create_mesh_obj(f"{name_prefix}_Branch_{bi}", make_tapered_tube_bm(b_pts, b_rad, sides=8), mats["stem_fresh"], col, parent=sway_pivot)
            attach_tomato_fruit(f"{name_prefix}_Fruit_{bi}", sway_pivot, b1 + Vector((0, 0, -frad * 0.90 - 0.05)), frad, fmat, mats, col, rot=(0.08, -0.06, bi * 0.9), add_dew=dew, fruit_targets=fruit_targets)

        # Seamless lush compound leaf fronds + crown
        for li, (lz, rot_deg, length, lcnt, mat) in enumerate([
            (0.56, (14, -12, -125), 0.92, 5, mats["leaf_deep"]),
            (1.04, (16, -16, -64), 0.98, 5, mats["leaf_bright"]),
            (1.44, (18, 16, 138), 0.96, 5, mats["leaf_bright"]),
            (1.88, (30, -10, -24), 0.78, 3, mats["leaf_bright"]),
            (1.98, (32, 14, 152), 0.68, 3, mats["leaf_deep"]),
        ]):
            attach_leaf_frond(f"{name_prefix}_Leaf_{li}", sway_pivot, sample_curve_at_z(stem_pts, lz), tuple(math.radians(a) for a in rot_deg), length, lcnt, mat, col, 1.15, leaf_targets)

        create_mesh_obj(f"{name_prefix}_TendrilA", make_tendril_bm(0.42, 2.2, 0.08), mats["stem_fresh"], col, parent=sway_pivot, location=sample_curve_at_z(stem_pts, 1.50), rotation=(math.radians(12), 0, math.radians(-42)))
        create_mesh_obj(f"{name_prefix}_TendrilB", make_tendril_bm(0.36, 2.0, 0.075), mats["stem_fresh"], col, parent=sway_pivot, location=sample_curve_at_z(stem_pts, 0.95), rotation=(math.radians(-8), 0, math.radians(165)))

        # Blossoms connected to exact vine points via curved green pedicels!
        attach_blossom_with_stem(f"{name_prefix}_BlossomA", sway_pivot, sample_curve_at_z(stem_pts, 1.66), Vector((0.30, -0.44, 1.72)), (math.radians(68), math.radians(-12), math.radians(18)), 1.08, mats, col)
        attach_blossom_with_stem(f"{name_prefix}_BlossomB", sway_pivot, sample_curve_at_z(stem_pts, 1.78), Vector((-0.34, -0.26, 1.88)), (math.radians(62), math.radians(20), math.radians(-40)), 0.95, mats, col)

    else:
        # Stage 3: Crowned Heirloom Tomato Bush (~3.45m tall, 7 glossy ribbed ruby tomatoes!)
        create_mesh_obj(f"{name_prefix}_Mound", make_soil_mound_bm(1.26, 0.36, seed=71), mats["soil"], col, parent=root)
        create_mesh_obj(f"{name_prefix}_Moss", make_moss_patch_bm(1.18, 0.068, seed=72), mats["moss"], col, parent=root)
        for i, (px, py, pz, rx, ry, rz) in enumerate([
            (0.92, 0.30, 0.05, 0.14, 0.11, 0.09),
            (-0.90, -0.28, 0.05, 0.13, 0.11, 0.085),
            (0.32, -0.94, 0.05, 0.12, 0.10, 0.075),
            (-0.42, 0.90, 0.04, 0.11, 0.09, 0.07),
            (0.76, -0.62, 0.04, 0.10, 0.08, 0.065),
            (-0.74, 0.56, 0.04, 0.095, 0.085, 0.062),
        ]):
            create_mesh_obj(f"{name_prefix}_Pebble_{i}", make_pebble_bm(rx, ry, rz, seed=80 + i), mats["pebble"], col, parent=root, location=(px, py, pz))
        for gi, (gx, gy, s_h, sd) in enumerate([
            (-0.76, 0.42, 0.44, 91),
            (0.78, -0.34, 0.42, 92),
            (-0.22, -0.82, 0.38, 93),
            (0.34, 0.78, 0.40, 94),
        ]):
            create_mesh_obj(f"{name_prefix}_Grass_{gi}", make_grass_tuft_bm(6, s_h, 0.20, seed=sd), mats["grass"], col, parent=root, location=(gx, gy, 0.08))

        create_mesh_obj(f"{name_prefix}_Stake", make_garden_stake_bm(height=3.08, radius=0.076), mats["stake"], col, parent=root, location=(-0.22, 0.18, 0.06), rotation=(math.radians(-1.5), math.radians(1.8), math.radians(10)))
        create_mesh_obj(f"{name_prefix}_CrossDowel", make_garden_stake_bm(height=1.22, radius=0.044), mats["stake"], col, parent=root, location=(-0.60, 0.18, 2.02), rotation=(0, math.radians(90), math.radians(-8)))
        create_mesh_obj(f"{name_prefix}_TwineLow", make_helical_twine_bm(radius=0.175, turns=2.8, height=0.10, tube_r=0.019), mats["twine"], col, parent=root, location=(-0.10, 0.09, 1.18), rotation=(math.radians(6), math.radians(-10), math.radians(20)))
        create_mesh_obj(f"{name_prefix}_TwineHigh", make_helical_twine_bm(radius=0.16, turns=2.5, height=0.09, tube_r=0.018), mats["twine"], col, parent=root, location=(-0.11, 0.08, 2.04), rotation=(math.radians(-4), math.radians(12), math.radians(-30)))

        main_pts = eval_catmull_rom([
            Vector((0.0, 0.0, -0.02)),
            Vector((0.10, -0.06, 0.62)),
            Vector((-0.11, 0.07, 1.24)),
            Vector((0.14, -0.05, 1.92)),
            Vector((-0.08, 0.04, 2.58)),
            Vector((0.04, -0.02, 3.04)),
        ], 8)
        main_rad = [0.10 * (1.0 - 0.80 * (i / (len(main_pts) - 1))) for i in range(len(main_pts))]
        create_mesh_obj(f"{name_prefix}_MainVine", make_tapered_tube_bm(main_pts, main_rad, sides=12), mats["stem_mature"], col, parent=sway_pivot)

        side_pts = eval_catmull_rom([
            Vector((0.16, -0.08, 0.02)),
            Vector((0.36, -0.18, 0.58)),
            Vector((0.50, -0.14, 1.22)),
            Vector((0.34, 0.08, 1.88)),
            Vector((0.46, 0.14, 2.38)),
        ], 7)
        side_rad = [0.074 * (1.0 - 0.78 * (i / (len(side_pts) - 1))) for i in range(len(side_pts))]
        create_mesh_obj(f"{name_prefix}_SideStalk", make_tapered_tube_bm(side_pts, side_rad, sides=10), mats["stem_fresh"], col, parent=sway_pivot)

        # 7 distinct heirloom ruby-red tomatoes anchored cleanly to exact sampled vine points!
        fruit_specs = [
            (main_pts, 1.04, Vector((-0.86, -0.34, 0.94)), 0.30, True),
            (main_pts, 1.46, Vector((0.32, -0.84, 1.36)), 0.32, True),
            (side_pts, 1.62, Vector((0.92, -0.26, 1.50)), 0.28, True),
            (main_pts, 1.98, Vector((-0.88, 0.28, 1.88)), 0.27, False),
            (side_pts, 2.08, Vector((0.78, 0.44, 1.96)), 0.26, False),
            (main_pts, 2.44, Vector((-0.44, -0.68, 2.32)), 0.29, True),
            (main_pts, 2.74, Vector((0.56, -0.24, 2.64)), 0.24, True),
        ]
        for fi, (curve, z0, b1, frad, dew) in enumerate(fruit_specs):
            b0 = sample_curve_at_z(curve, z0)
            mid = (b0 + b1) * 0.5 + Vector((0, 0, 0.14))
            b_pts = eval_catmull_rom([b0, mid, b1], 5)
            b_rad = [0.044 * (1.0 - 0.44 * (k / (len(b_pts) - 1))) for k in range(len(b_pts))]
            create_mesh_obj(f"{name_prefix}_Branch_{fi}", make_tapered_tube_bm(b_pts, b_rad, sides=8), mats["stem_mature"], col, parent=sway_pivot)
            attach_tomato_fruit(
                f"{name_prefix}_Heirloom_{fi}",
                sway_pivot,
                b1 + Vector((0, 0, -frad * 0.88 - 0.06)),
                frad,
                mats["tomato_ruby"],
                mats,
                col,
                rot=(0.06 * math.sin(fi * 1.4), 0.07 * math.cos(fi * 1.7), fi * 0.85),
                add_dew=dew,
                fruit_targets=fruit_targets,
            )

        # 9 lush broad compound leaf fronds anchored cleanly to main/side vines
        frond_specs = [
            (main_pts, 0.72, (16, -12, -142), 1.08, 5, mats["leaf_deep"]),
            (side_pts, 0.96, (14, -14, -56), 1.12, 5, mats["leaf_bright"]),
            (main_pts, 1.38, (16, 16, 128), 1.18, 5, mats["leaf_deep"]),
            (main_pts, 1.76, (18, -14, -108), 1.14, 5, mats["leaf_bright"]),
            (side_pts, 2.22, (20, 12, 34), 1.06, 5, mats["leaf_bright"]),
            (main_pts, 2.66, (26, -14, 158), 1.02, 5, mats["leaf_deep"]),
            (main_pts, 2.94, (36, 10, -28), 0.86, 5, mats["leaf_bright"]),
            (main_pts, 3.00, (34, -12, 118), 0.82, 3, mats["leaf_bright"]),
            (side_pts, 2.34, (30, -8, -10), 0.78, 3, mats["leaf_deep"]),
        ]
        for li, (curve, lz, rot_deg, length, lcnt, mat) in enumerate(frond_specs):
            attach_leaf_frond(
                f"{name_prefix}_Leaf_{li}",
                sway_pivot,
                sample_curve_at_z(curve, lz),
                tuple(math.radians(a) for a in rot_deg),
                length,
                lcnt,
                mat,
                col,
                1.16,
                leaf_targets,
            )

        # 4 golden-yellow star blossoms seamlessly connected via curved green pedicels!
        for bli, (curve, vz, pos, rot_deg, sc) in enumerate([
            (main_pts, 1.58, Vector((-0.44, -0.50, 1.66)), (70, -14, 12), 1.18),
            (side_pts, 2.02, Vector((0.68, -0.46, 2.12)), (65, 16, -28), 1.08),
            (main_pts, 2.40, Vector((-0.34, 0.36, 2.48)), (68, 12, 130), 1.04),
            (main_pts, 2.78, Vector((0.28, -0.34, 2.86)), (58, -18, -10), 0.98),
        ]):
            attach_blossom_with_stem(f"{name_prefix}_Blossom_{bli}", sway_pivot, sample_curve_at_z(curve, vz), pos, tuple(math.radians(a) for a in rot_deg), sc, mats, col)

        for ti, (curve, tz, rot_deg, ln) in enumerate([
            (side_pts, 1.28, (10, 0, -52), 0.50),
            (main_pts, 1.96, (-12, 0, 158), 0.46),
            (main_pts, 2.60, (16, 0, -135), 0.42),
        ]):
            create_mesh_obj(f"{name_prefix}_Tendril_{ti}", make_tendril_bm(ln, 2.4, 0.095), mats["stem_fresh"], col, parent=sway_pivot, location=sample_curve_at_z(curve, tz), rotation=tuple(math.radians(a) for a in rot_deg))

    return root, sway_pivot, fruit_targets, leaf_targets


# ---------------------------------------------------------------------------
# Animated VFX Rig & Full 240-Frame Evolution Choreography
# ---------------------------------------------------------------------------

def animate_breeze_sway(sway_pivot, start_f, end_f, amp_deg=2.2, period=34):
    for f in range(start_f, end_f + 1, 10):
        phase = (f - start_f) / period * 2 * math.pi
        rx = math.radians(amp_deg * math.sin(phase))
        ry = math.radians(amp_deg * 0.72 * math.cos(phase * 0.8 + 0.5))
        key_rot(sway_pivot, f, (rx, ry, 0.0))


def animate_fruit_breathe(fruit_targets, start_f, end_f, pop_in_start=None):
    for i, fp in enumerate(fruit_targets):
        if pop_in_start is not None:
            pf = pop_in_start + i * 2
            key_scale_vec(fp, 1, 0.001)
            key_scale_vec(fp, pf - 1, 0.001)
            key_scale_vec(fp, pf + 4, 1.24)
            key_scale_vec(fp, pf + 8, 0.94)
            key_scale_vec(fp, pf + 11, 1.0)
            breathe_start = pf + 12
        else:
            breathe_start = start_f
        for f in range(breathe_start, end_f + 1, 14):
            pulse = 1.0 + 0.042 * math.sin((f + i * 7) / 18.0 * 2 * math.pi)
            key_scale_vec(fp, f, (pulse, pulse, 1.0 / math.sqrt(pulse)))


def animate_stage_lifecycle(root, sway_pivot, fruit_targets, s_num):
    if s_num == 1:
        key_hide(root, 1, False)
        key_hide(root, 66, True)
        key_scale_vec(root, 1, (0.01, 0.01, 0.01))
        key_scale_vec(root, 7, (1.16, 1.16, 0.88))
        key_scale_vec(root, 12, (0.95, 0.95, 1.06))
        key_scale_vec(root, 16, (1.0, 1.0, 1.0))
        key_scale_vec(root, 55, (1.0, 1.0, 1.0))
        key_scale_vec(root, 63, (1.28, 1.28, 0.56))
        key_scale_vec(root, 65, (0.001, 0.001, 0.001))
        animate_breeze_sway(sway_pivot, 16, 56, amp_deg=2.8, period=30)

    elif s_num == 2:
        key_hide(root, 1, True)
        key_hide(root, 64, False)
        key_hide(root, 157, True)
        key_scale_vec(root, 1, 0.001)
        key_scale_vec(root, 64, (0.001, 0.001, 0.001))
        key_scale_vec(root, 69, (0.82, 0.82, 1.28))
        key_scale_vec(root, 73, (1.10, 1.10, 0.92))
        key_scale_vec(root, 78, (1.0, 1.0, 1.0))
        key_scale_vec(root, 145, (1.0, 1.0, 1.0))
        key_scale_vec(root, 154, (1.32, 1.32, 0.50))
        key_scale_vec(root, 156, (0.001, 0.001, 0.001))
        animate_breeze_sway(sway_pivot, 78, 146, amp_deg=2.4, period=34)
        animate_fruit_breathe(fruit_targets, 78, 145, pop_in_start=68)

    else:
        key_hide(root, 1, True)
        key_hide(root, 155, False)
        key_scale_vec(root, 1, 0.001)
        key_scale_vec(root, 155, (0.001, 0.001, 0.001))
        key_scale_vec(root, 160, (0.76, 0.76, 1.32))
        key_scale_vec(root, 165, (1.12, 1.12, 0.91))
        key_scale_vec(root, 171, (0.97, 0.97, 1.03))
        key_scale_vec(root, 176, (1.0, 1.0, 1.0))
        key_scale_vec(root, 240, (1.0, 1.0, 1.0))
        animate_breeze_sway(sway_pivot, 176, 240, amp_deg=2.0, period=38)
        animate_fruit_breathe(fruit_targets, 176, 240, pop_in_start=162)


def build_and_animate_vfx(vfx_col, burst_light, mats):
    vfx_root = make_empty("VFX_HeroRig", vfx_col, location=(0, 0, 0), size=0.3)

    # Burst Point Light keyframes (punchy warm rim pulse without washing out the frame!)
    burst_light.data.energy = 0.0
    burst_light.data.keyframe_insert("energy", frame=1)
    burst_light.data.keyframe_insert("energy", frame=61)
    burst_light.data.color = (0.28, 1.0, 0.52)
    burst_light.data.keyframe_insert("color", frame=61)
    burst_light.data.energy = 190.0
    burst_light.data.keyframe_insert("energy", frame=66)
    burst_light.data.energy = 24.0
    burst_light.data.keyframe_insert("energy", frame=82)
    burst_light.data.energy = 0.0
    burst_light.data.keyframe_insert("energy", frame=90)
    burst_light.data.color = (1.0, 0.74, 0.22)
    burst_light.data.keyframe_insert("color", frame=148)
    burst_light.data.energy = 45.0
    burst_light.data.keyframe_insert("energy", frame=152)
    burst_light.data.color = (1.0, 0.45, 0.18)
    burst_light.data.keyframe_insert("color", frame=160)
    burst_light.data.energy = 260.0
    burst_light.data.keyframe_insert("energy", frame=161)
    burst_light.data.energy = 85.0
    burst_light.data.keyframe_insert("energy", frame=175)
    burst_light.data.color = (0.28, 0.85, 1.0)
    burst_light.data.keyframe_insert("color", frame=190)
    burst_light.data.energy = 22.0
    burst_light.data.keyframe_insert("energy", frame=200)
    burst_light.data.energy = 18.0
    burst_light.data.keyframe_insert("energy", frame=240)

    # --- 1) Ground Shockwave Rings ---
    def add_shockwave(name, mat, start_f, end_f, s0, s1, z=0.04, rot_speed=1.2):
        r = create_mesh_obj(name, make_shockwave_ring_bm(0.68, 0.80, 0.048, segs=48), mat, vfx_col, parent=vfx_root, location=(0, 0, z), shadow=False)
        key_hide(r, 1, True)
        key_hide(r, start_f, False)
        key_hide(r, end_f + 1, True)
        key_scale_vec(r, start_f, (s0, s0, 1.4))
        key_scale_vec(r, end_f, (s1, s1, 0.01))
        key_rot(r, start_f, (0, 0, 0))
        key_rot(r, end_f, (0, 0, rot_speed))
        return r

    add_shockwave("VFX_Shock_1to2", mats["vfx_shock_a"], 63, 82, 0.25, 2.65, z=0.045)
    add_shockwave("VFX_ChargeRing_2to3", mats["vfx_gold"], 146, 156, 2.50, 0.30, z=0.06, rot_speed=-2.6)
    add_shockwave("VFX_Shock_2to3_A", mats["vfx_shock_b"], 155, 178, 0.35, 3.35, z=0.05, rot_speed=1.8)
    add_shockwave("VFX_Shock_2to3_B", mats["vfx_crimson"], 158, 182, 0.28, 2.85, z=0.14, rot_speed=-2.1)

    # --- 2) Sleek Saturated Swirling Energy Ribbons ---
    def add_ribbon(name, mat, r_bot, r_top, height, turns, width, phase, start_f, end_f, spin_rad):
        rib = create_mesh_obj(
            name,
            make_spiral_ribbon_bm(r_bot, r_top, height, turns, width, phase),
            mat,
            vfx_col,
            parent=vfx_root,
            location=(0, 0, 0.04),
            shadow=False,
        )
        key_hide(rib, 1, True)
        key_hide(rib, start_f, False)
        key_hide(rib, end_f + 1, True)
        mid_f = (start_f + end_f) // 2
        key_scale_vec(rib, start_f, (0.35, 0.35, 0.05))
        key_scale_vec(rib, start_f + 5, (1.0, 1.0, 1.04))
        key_scale_vec(rib, mid_f + 2, (1.10, 1.10, 1.06))
        key_scale_vec(rib, end_f, (1.38, 1.38, 0.02))
        key_rot(rib, start_f, (0, 0, 0))
        key_rot(rib, end_f, (0, 0, spin_rad))
        return rib

    add_ribbon("VFX_Ribbon_1to2_Leaf", mats["vfx_leaf"], 0.48, 0.96, 2.30, 1.7, 0.058, 0.0, 62, 82, math.radians(260))
    add_ribbon("VFX_Ribbon_1to2_Gold", mats["vfx_gold"], 0.56, 1.04, 2.15, 1.6, 0.050, math.pi, 63, 83, math.radians(240))

    add_ribbon("VFX_Ribbon_2to3_Crimson", mats["vfx_crimson"], 0.62, 1.38, 3.55, 1.9, 0.072, 0.0, 154, 180, math.radians(310))
    add_ribbon("VFX_Ribbon_2to3_Gold", mats["vfx_gold"], 0.70, 1.30, 3.35, 1.8, 0.064, math.radians(120), 155, 181, math.radians(290))
    add_ribbon("VFX_Ribbon_2to3_Dew", mats["vfx_dew"], 0.58, 1.22, 3.15, 1.7, 0.056, math.radians(240), 156, 182, math.radians(275))

    # --- 3) Translucent Soft Sunbeam Light Pillar ---
    beam = create_mesh_obj("VFX_SunbeamPillar", make_sunbeam_pillar_bm(0.68, 1.36, 4.7), mats["vfx_sunbeam"], vfx_col, parent=vfx_root, location=(0, 0, 0.0), shadow=False)
    key_hide(beam, 1, True)
    key_hide(beam, 62, False)
    key_hide(beam, 84, True)
    key_hide(beam, 154, False)
    key_hide(beam, 186, True)
    key_scale_vec(beam, 62, (0.3, 0.3, 0.5))
    key_scale_vec(beam, 66, (0.85, 0.85, 0.85))
    key_scale_vec(beam, 83, (1.15, 1.15, 0.95))
    key_scale_vec(beam, 154, (0.35, 0.35, 0.65))
    key_scale_vec(beam, 160, (1.12, 1.12, 1.02))
    key_scale_vec(beam, 169, (1.06, 1.06, 1.0))
    key_scale_vec(beam, 185, (1.30, 1.30, 1.0))

    # --- 4) Crisp Parabolic Burst Star Sparkles ---
    rng = random.Random(2026)

    def spawn_burst(prefix, count, start_f, dur, base_r, max_r, max_z, mat_choices):
        for i in range(count):
            ang = 2 * math.pi * i / count + rng.uniform(-0.18, 0.18)
            mat = mat_choices[i % len(mat_choices)]
            sc = rng.uniform(0.45, 0.88)
            sp = create_mesh_obj(f"{prefix}_{i}", make_star_spark_bm(sc), mat, vfx_col, parent=vfx_root, shadow=False)
            r1 = base_r + rng.uniform(-0.10, 0.14)
            r2 = max_r + rng.uniform(-0.20, 0.32)
            z0 = rng.uniform(0.30, 0.85)
            zp = max_z * rng.uniform(0.55, 1.08)
            end_f = start_f + dur + rng.randint(-3, 5)
            mid_f = start_f + int((end_f - start_f) * 0.45)

            key_hide(sp, 1, True)
            key_hide(sp, start_f, False)
            key_hide(sp, end_f + 1, True)
            key_loc(sp, start_f, (r1 * math.cos(ang), r1 * math.sin(ang), z0))
            key_loc(sp, mid_f, ((r1 + r2) * 0.55 * math.cos(ang), (r1 + r2) * 0.55 * math.sin(ang), zp))
            key_loc(sp, end_f, (r2 * math.cos(ang), r2 * math.sin(ang), max(0.20, zp * 0.72)))
            key_scale_vec(sp, start_f, 0.01)
            key_scale_vec(sp, start_f + 4, 1.2)
            key_scale_vec(sp, mid_f, 0.92)
            key_scale_vec(sp, end_f, 0.001)
            key_rot(sp, start_f, (0, 0, 0))
            key_rot(sp, end_f, (rng.uniform(-2.5, 2.5), rng.uniform(-2.5, 2.5), rng.uniform(2.5, 5.5)))

    spawn_burst("VFX_Burst12", 14, 63, 18, 0.22, 1.52, 2.45, [mats["vfx_leaf"], mats["vfx_gold"], mats["vfx_dew"]])
    spawn_burst("VFX_Burst23", 20, 155, 24, 0.30, 2.15, 3.65, [mats["vfx_gold"], mats["vfx_crimson"], mats["vfx_dew"], mats["vfx_leaf"]])

    # --- 5) Stage 3 Ambient Aura Ring + Delicate Orbiting Sun-Pollen Motes ---
    aura = create_mesh_obj("VFX_Stage3_AuraRing", make_shockwave_ring_bm(1.34, 1.40, 0.022, segs=56), mats["vfx_aura_ring"], vfx_col, parent=vfx_root, location=(0, 0, 0.022), shadow=False)
    key_hide(aura, 1, True)
    key_hide(aura, 166, False)
    key_scale_vec(aura, 166, (0.2, 0.2, 1.0))
    key_scale_vec(aura, 176, (1.0, 1.0, 1.0))
    key_scale_vec(aura, 208, (1.06, 1.06, 1.0))
    key_scale_vec(aura, 240, (1.0, 1.0, 1.0))
    key_rot(aura, 166, (0, 0, 0))
    key_rot(aura, 240, (0, 0, math.radians(110)))

    orbit_pivot = make_empty("VFX_PollenOrbit", vfx_col, parent=vfx_root, location=(0, 0, 0), size=0.15)
    key_rot(orbit_pivot, 1, (0, 0, 0))
    key_rot(orbit_pivot, 240, (0, 0, math.radians(360)))
    for i in range(10):
        ang = 2 * math.pi * i / 10
        rr = rng.uniform(1.12, 1.68)
        zz = rng.uniform(0.95, 3.15)
        mat = mats["vfx_gold"] if i % 2 == 0 else mats["vfx_dew"]
        mote = create_mesh_obj(f"VFX_PollenMote_{i}", make_star_spark_bm(rng.uniform(0.24, 0.38)), mat, vfx_col, parent=orbit_pivot, location=(rr * math.cos(ang), rr * math.sin(ang), zz), shadow=False)
        key_hide(mote, 1, True)
        key_hide(mote, 168, False)
        for f in range(168, 241, 18):
            dz = 0.16 * math.sin((f + i * 9) / 24.0 * 2 * math.pi)
            key_loc(mote, f, (rr * math.cos(ang), rr * math.sin(ang), zz + dz))
            sc = 0.72 + 0.42 * (0.5 + 0.5 * math.sin((f + i * 11) / 16.0 * 2 * math.pi))
            key_scale_vec(mote, f, sc)

    # --- 6) Signature Falling Aqua Water-Dew Droplets ("TomatoDew" homage!) ---
    dew_positions = [
        (-0.88, -0.36, 0.78),
        (0.32, -0.84, 1.18),
        (0.90, -0.26, 1.32),
        (-0.44, -0.68, 2.12),
        (0.56, -0.24, 2.42),
        (-0.62, 0.30, 1.72),
        (0.68, 0.38, 1.82),
        (0.05, -0.45, 2.86),
    ]
    for di, (dx, dy, dz_top) in enumerate(dew_positions):
        drop = create_mesh_obj(f"VFX_TomatoDew_{di}", make_dew_drop_bm(scale=0.80), mats["vfx_dew"], vfx_col, parent=vfx_root, shadow=False)
        key_hide(drop, 1, True)
        cycle = 28
        offset = (di * 7) % cycle
        for base_f in range(170 - offset, 242, cycle):
            f0 = max(168, base_f)
            f_fall = f0 + 18
            if f_fall > 245:
                continue
            key_hide(drop, f0, False)
            key_loc(drop, f0, (dx, dy, dz_top))
            key_scale_vec(drop, f0, (0.2, 0.2, 0.2))
            key_scale_vec(drop, f0 + 4, (1.0, 1.0, 1.15))
            key_loc(drop, f_fall, (dx, dy, max(0.08, dz_top - 1.08)))
            key_scale_vec(drop, f_fall, (0.65, 0.65, 1.35))
            key_scale_vec(drop, f_fall + 2, (0.01, 0.01, 0.01))
            key_hide(drop, f_fall + 3, True)


# ---------------------------------------------------------------------------
# Cameras & Build All
# ---------------------------------------------------------------------------

def make_camera(name, location, target, lens, col):
    cam_data = bpy.data.cameras.new(name)
    cam_data.lens = lens
    cam_data.clip_start = 0.1
    cam_data.clip_end = 200.0
    cam = bpy.data.objects.new(name, cam_data)
    cam.location = location
    direction = Vector(target) - Vector(location)
    cam.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    link_obj(cam, col)
    return cam


def build_all():
    scene = reset_scene()
    setup_world_and_compositor(scene)
    mats = build_materials()

    env_col = make_collection("Stage_Pedestal_Env")
    hero_col = make_collection("Hero_Evolution")
    lineup_col = make_collection("Stage_Lineup")

    burst_light = setup_lighting(env_col)
    build_pedestal("Hero_Pedestal", (0, 0, 0), 2.55, mats, env_col, glowing_rim=True)

    s1_root, s1_sway, s1_fruits, _ = build_tomato_stage(1, hero_col, (0, 0, 0), "Hero_Tomato_S1", mats)
    s2_root, s2_sway, s2_fruits, _ = build_tomato_stage(2, hero_col, (0, 0, 0), "Hero_Tomato_S2", mats)
    s3_root, s3_sway, s3_fruits, _ = build_tomato_stage(3, hero_col, (0, 0, 0), "Hero_Tomato_S3", mats)

    animate_stage_lifecycle(s1_root, s1_sway, s1_fruits, 1)
    animate_stage_lifecycle(s2_root, s2_sway, s2_fruits, 2)
    animate_stage_lifecycle(s3_root, s3_sway, s3_fruits, 3)

    build_and_animate_vfx(hero_col, burst_light, mats)

    lineup_xs = [(1, 6.5, 1.05), (2, 9.5, 1.32), (3, 12.8, 1.68)]
    for s_num, lx, prad in lineup_xs:
        build_pedestal(f"Lineup_Pedestal_S{s_num}", (lx, 0, 0), prad, mats, lineup_col, glowing_rim=False)
        build_tomato_stage(s_num, lineup_col, (lx, 0, 0), f"Lineup_Tomato_S{s_num}", mats)

    # Pull back both cameras slightly so Stage 3 crown & lineup fit comfortably with headroom!
    cam_hero = make_camera("Camera", (4.2, -7.8, 2.75), (0.0, 0.0, 1.80), 38.0, env_col)
    cam_lineup = make_camera("Camera_Lineup", (9.65, -12.0, 2.90), (9.65, 0.0, 1.60), 38.0, env_col)
    scene.camera = cam_hero

    scene.frame_set(200)
    for area in bpy.context.screen.areas:
        if area.type == "VIEW_3D":
            space = area.spaces.active
            space.shading.type = "RENDERED"
            try:
                space.shading.use_compositor = "ALWAYS"
            except Exception:
                pass
            if space.region_3d:
                space.region_3d.view_perspective = "CAMERA"

    bpy.ops.wm.save_as_mainfile(filepath=BLEND_OUT_PATH)
    return {
        "saved": BLEND_OUT_PATH,
        "hero_objs": len(hero_col.objects),
        "lineup_objs": len(lineup_col.objects),
        "env_objs": len(env_col.objects),
        "total_objs": len(bpy.data.objects),
        "frame_range": [scene.frame_start, scene.frame_end],
    }


result = build_all()
print("BUILD_COMPLETE:", result)
