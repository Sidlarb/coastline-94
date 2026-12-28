"""
Coastline '94 — Blender 5.3 World Asset Pack 5 (4 Distinct Biome Tree Silhouettes)
Exports 4 crisp flat-shaded low-poly glTF 2.0 (.glb) assets into assets/models/:
  - tree_umbrella_pine.glb  (Aegean stone pine, base z=0, root sunk -0.35, wide flat canopy ~6.6m wide, z=5.4..8.6m)
  - tree_redwood.glb        (Twin Peaks colossal conifer, base z=0, root sunk -0.35, z=0..15.4m, 5 staggered tiers)
  - tree_birch_autumn.glb   (Autumn white-barked birch with dark bark notches, base z=0, root sunk -0.35, z=0..9.4m)
  - tree_desert_juniper.glb (Canyon gnarled windswept juniper, base z=0, root sunk -0.35, z=0..4.5m)

Material naming convention for Godot MultiMesh foliage tinting:
  - Bark / trunk materials start with "Mat_Bark" (skipped by vertex_color_use_as_albedo)
  - Canopy / leaf materials start with "Mat_Leaf" (tinted subtly per MultiMesh instance)

Saves assets/blender/coastline94_world_pack5_flora.blend and renders a 2x2 Cycles audit sheet.
"""

import math
import os
import random

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

PROJECT_ROOT = r"c:\Users\mehme\OneDrive\Documents\GodotYeniDeneme\coastline-94"
BLEND_PATH = os.path.join(PROJECT_ROOT, "assets", "blender", "coastline94_world_pack5_flora.blend")
MODELS_DIR = os.path.join(PROJECT_ROOT, "assets", "models")
AUDIT_DIR = r"C:\Users\mehme\.gemini\antigravity\brain\57001c5e-58aa-4289-bbbf-5ad0682b4b35\scratch"
AUDIT_PNG = os.path.join(AUDIT_DIR, "blender_world_pack5_flora_audit.png")


def hex_rgba(hex_str: str, alpha: float = 1.0) -> tuple[float, float, float, float]:
    h = hex_str.lstrip("#")

    def s2l(c: float) -> float:
        return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4

    r = s2l(int(h[0:2], 16) / 255.0)
    g = s2l(int(h[2:4], 16) / 255.0)
    b = s2l(int(h[4:6], 16) / 255.0)
    return (r, g, b, alpha)


def clear_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_material(
    name: str,
    color_hex: str,
    roughness: float = 0.90,
    metallic: float = 0.0,
) -> bpy.types.Material:
    rgba = hex_rgba(color_hex)
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Base Color"].default_value = rgba
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    mat.diffuse_color = rgba
    return mat


def create_materials() -> dict[str, bpy.types.Material]:
    return {
        # Bark / trunk materials (all prefixed Mat_Bark so Godot preserves bark color)
        "bark_warm": make_material("Mat_BarkWarm", "#6B4C35", roughness=0.94),
        "bark_redwood": make_material("Mat_BarkRedwood", "#5C2F22", roughness=0.95),
        "bark_birch": make_material("Mat_BarkBirch", "#EAE4D8", roughness=0.88),
        "bark_notch": make_material("Mat_BarkNotch", "#2A2622", roughness=0.94),
        "bark_bleached": make_material("Mat_BarkBleached", "#8A7B68", roughness=0.95),
        # Umbrella Pine canopy
        "leaf_umb_deep": make_material("Mat_LeafUmbrellaDeep", "#284A30", roughness=0.90),
        "leaf_umb_mid": make_material("Mat_LeafUmbrellaMid", "#355E3B", roughness=0.89),
        "leaf_umb_sun": make_material("Mat_LeafUmbrellaSun", "#4B7542", roughness=0.88),
        # Redwood canopy
        "leaf_rw_dark": make_material("Mat_LeafRedwoodDark", "#183024", roughness=0.92),
        "leaf_rw_deep": make_material("Mat_LeafRedwoodDeep", "#1F3D2E", roughness=0.91),
        "leaf_rw_mid": make_material("Mat_LeafRedwoodMid", "#2C543E", roughness=0.90),
        # Birch Autumn canopy
        "leaf_birch_lemon": make_material("Mat_LeafBirchLemon", "#E6B83A", roughness=0.88),
        "leaf_birch_gold": make_material("Mat_LeafBirchGold", "#D99326", roughness=0.89),
        "leaf_birch_apricot": make_material("Mat_LeafBirchApricot", "#C96A28", roughness=0.90),
        # Desert Juniper canopy
        "leaf_jun_deep": make_material("Mat_LeafJuniperDeep", "#55613E", roughness=0.92),
        "leaf_jun_sage": make_material("Mat_LeafJuniperSage", "#6B784E", roughness=0.91),
        "leaf_jun_dust": make_material("Mat_LeafJuniperDust", "#848C5E", roughness=0.91),
    }


class MeshBuilder:
    def __init__(self, name: str, mat_list: list[bpy.types.Material]) -> None:
        self.name = name
        self.mat_list = mat_list
        self.mat_index = {m.name: i for i, m in enumerate(mat_list)}
        self.bm = bmesh.new()

    def _assign_mat(self, faces: list[bmesh.types.BMFace], mat_name: str) -> None:
        idx = self.mat_index[mat_name]
        for f in faces:
            if f.is_valid:
                f.material_index = idx
                f.smooth = False

    def add_tapered_limb(
        self,
        p0: tuple[float, float, float],
        p1: tuple[float, float, float],
        r1: float,
        r2: float,
        segments: int,
        mat_name: str,
    ) -> None:
        v0 = Vector(p0)
        v1 = Vector(p1)
        delta = v1 - v0
        length = delta.length
        if length < 1e-4:
            return
        mid = (v0 + v1) * 0.5
        quat = Vector((0.0, 0.0, 1.0)).rotation_difference(delta.normalized())
        mat = Matrix.Translation(mid) @ quat.to_matrix().to_4x4()
        res = bmesh.ops.create_cone(
            self.bm,
            cap_ends=True,
            cap_tris=False,
            segments=segments,
            radius1=r1,
            radius2=r2,
            depth=length,
            matrix=mat,
        )
        faces = list({f for v in res["verts"] for f in v.link_faces})
        self._assign_mat(faces, mat_name)

    def add_faceted_puff(
        self,
        center: tuple[float, float, float],
        scale_xyz: tuple[float, float, float],
        mat_name: str,
        rot_euler: tuple[float, float, float] = (0.0, 0.0, 0.0),
        subdivisions: int = 1,
        jitter: float = 0.14,
        seed: int = 1,
        top_mat_name: str | None = None,
        top_nz: float = 0.42,
    ) -> None:
        rng = random.Random(seed)
        rot = Euler(rot_euler, "XYZ").to_matrix().to_4x4()
        mat = Matrix.Translation(Vector(center)) @ rot @ Matrix.Diagonal((scale_xyz[0], scale_xyz[1], scale_xyz[2], 1.0))
        res = bmesh.ops.create_icosphere(self.bm, subdivisions=subdivisions, radius=1.0, matrix=mat)
        verts = res["verts"]
        c_vec = Vector(center)
        for v in verts:
            if jitter > 0.0:
                offset = v.co - c_vec
                f = 1.0 + rng.uniform(-jitter, jitter)
                v.co = c_vec + offset * f
        faces = list({f for v in verts for f in v.link_faces})
        self._assign_mat(faces, mat_name)
        if top_mat_name is not None:
            for f in faces:
                if f.is_valid:
                    f.normal_update()
                    if f.normal.z >= top_nz:
                        f.material_index = self.mat_index[top_mat_name]

    def add_bough_tier(
        self,
        center: tuple[float, float, float],
        radius: float,
        height: float,
        segments: int,
        mat_name: str,
        rot_euler: tuple[float, float, float] = (0.0, 0.0, 0.0),
        jitter_xy: float = 0.14,
        jitter_z: float = 0.12,
        seed: int = 1,
        top_mat_name: str | None = None,
    ) -> None:
        rng = random.Random(seed)
        rot = Euler(rot_euler, "XYZ").to_matrix().to_4x4()
        mat = Matrix.Translation(Vector(center)) @ rot
        res = bmesh.ops.create_cone(
            self.bm,
            cap_ends=True,
            cap_tris=False,
            segments=segments,
            radius1=radius,
            radius2=radius * 0.20,
            depth=height,
            matrix=mat,
        )
        verts = res["verts"]
        c_vec = Vector(center)
        for v in verts:
            rel = v.co - c_vec
            if rel.z < 0.0:
                rel.x *= 1.0 + rng.uniform(-jitter_xy, jitter_xy)
                rel.y *= 1.0 + rng.uniform(-jitter_xy, jitter_xy)
                rel.z += rng.uniform(-jitter_z, jitter_z)
            v.co = c_vec + rel
        faces = list({f for v in verts for f in v.link_faces})
        self._assign_mat(faces, mat_name)
        if top_mat_name is not None:
            for f in faces:
                if f.is_valid:
                    f.normal_update()
                    if f.normal.z >= 0.45:
                        f.material_index = self.mat_index[top_mat_name]

    def add_ring_notch(
        self,
        center: tuple[float, float, float],
        radius: float,
        height: float,
        mat_name: str,
        rot_euler: tuple[float, float, float] = (0.0, 0.0, 0.0),
    ) -> None:
        rot = Euler(rot_euler, "XYZ").to_matrix().to_4x4()
        mat = Matrix.Translation(Vector(center)) @ rot
        res = bmesh.ops.create_cone(
            self.bm,
            cap_ends=True,
            cap_tris=False,
            segments=7,
            radius1=radius,
            radius2=radius,
            depth=height,
            matrix=mat,
        )
        faces = list({f for v in res["verts"] for f in v.link_faces})
        self._assign_mat(faces, mat_name)

    def finalize(self) -> bpy.types.Object:
        bmesh.ops.recalc_face_normals(self.bm, faces=self.bm.faces)
        mesh = bpy.data.meshes.new(self.name)
        self.bm.to_mesh(mesh)
        self.bm.free()
        obj = bpy.data.objects.new(self.name, mesh)
        bpy.context.collection.objects.link(obj)
        for m in self.mat_list:
            obj.data.materials.append(m)
        if not obj.data.uv_layers:
            obj.data.uv_layers.new(name="UVMap")
        return obj


def build_tree_umbrella_pine(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Iconic Mediterranean stone pine: curved tall trunk, 4 splayed boughs, wide flat umbrella crown."""
    mb = MeshBuilder(
        "TreeUmbrellaPine",
        [mats["bark_warm"], mats["leaf_umb_deep"], mats["leaf_umb_mid"], mats["leaf_umb_sun"]],
    )
    # Flared root & gently sweeping trunk (-0.35 -> 5.6m)
    mb.add_tapered_limb((0.0, 0.0, -0.35), (0.06, -0.02, 1.0), 0.56, 0.36, 7, "Mat_BarkWarm")
    mb.add_tapered_limb((0.06, -0.02, 0.95), (0.28, 0.08, 3.05), 0.36, 0.29, 7, "Mat_BarkWarm")
    mb.add_tapered_limb((0.28, 0.08, 2.95), (0.14, 0.14, 5.10), 0.29, 0.23, 7, "Mat_BarkWarm")
    mb.add_tapered_limb((0.14, 0.14, 5.02), (0.05, 0.06, 5.65), 0.23, 0.19, 6, "Mat_BarkWarm")

    # 4 splayed upper branches supporting the wide parasol crown
    branches = [
        ((0.08, 0.08, 5.05), (2.05, 0.72, 6.45), 0.17, 0.10),
        ((0.06, 0.08, 5.12), (-1.92, 0.88, 6.38), 0.17, 0.10),
        ((0.08, 0.06, 5.08), (-1.35, -1.78, 6.30), 0.16, 0.09),
        ((0.10, 0.06, 5.15), (1.42, -1.52, 6.42), 0.16, 0.09),
    ]
    for p0, p1, r1, r2 in branches:
        mb.add_tapered_limb(p0, p1, r1, r2, 6, "Mat_BarkWarm")

    # Wide flat-topped layered umbrella canopy (~6.6m diameter, z=5.4..8.6m)
    puffs = [
        ((0.05, 0.05, 7.35), (2.75, 2.55, 1.05), "Mat_LeafUmbrellaMid", "Mat_LeafUmbrellaSun", 11),
        ((1.85, 0.68, 6.72), (1.78, 1.56, 0.78), "Mat_LeafUmbrellaDeep", "Mat_LeafUmbrellaMid", 12),
        ((-1.80, 0.78, 6.68), (1.72, 1.52, 0.76), "Mat_LeafUmbrellaDeep", "Mat_LeafUmbrellaMid", 13),
        ((-1.25, -1.65, 6.62), (1.66, 1.48, 0.74), "Mat_LeafUmbrellaDeep", "Mat_LeafUmbrellaMid", 14),
        ((1.36, -1.45, 6.75), (1.68, 1.50, 0.76), "Mat_LeafUmbrellaDeep", "Mat_LeafUmbrellaSun", 15),
        ((0.0, 0.10, 7.98), (1.85, 1.65, 0.64), "Mat_LeafUmbrellaSun", None, 16),
    ]
    for center, scale_xyz, base_m, top_m, sd in puffs:
        mb.add_faceted_puff(
            center,
            scale_xyz,
            base_m,
            rot_euler=(0.0, 0.0, sd * 0.45),
            subdivisions=1,
            jitter=0.11,
            seed=sd,
            top_mat_name=top_m,
            top_nz=0.38,
        )
    return mb.finalize()


def build_tree_redwood(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Towering Twin Peaks colossal conifer: flared buttress trunk, 5 staggered bough tiers, 15.4m tall."""
    mb = MeshBuilder(
        "TreeRedwood",
        [mats["bark_redwood"], mats["leaf_rw_dark"], mats["leaf_rw_deep"], mats["leaf_rw_mid"]],
    )
    # Buttressed root ribs for massive scale
    mb.add_tapered_limb((0.0, 0.0, -0.35), (0.0, 0.0, 2.2), 0.86, 0.56, 8, "Mat_BarkRedwood")
    for ri in range(4):
        ang = ri * math.pi * 0.5 + 0.35
        mb.add_tapered_limb(
            (math.cos(ang) * 0.68, math.sin(ang) * 0.68, -0.35),
            (math.cos(ang) * 0.34, math.sin(ang) * 0.34, 1.85),
            0.30,
            0.14,
            6,
            "Mat_BarkRedwood",
        )
    # Colossal straight rising trunk
    mb.add_tapered_limb((0.0, 0.0, 2.0), (0.08, -0.05, 8.6), 0.56, 0.36, 8, "Mat_BarkRedwood")
    mb.add_tapered_limb((0.08, -0.05, 8.4), (0.02, 0.04, 13.8), 0.36, 0.16, 7, "Mat_BarkRedwood")

    # 5 staggered asymmetrical bough tiers starting at z=4.2m tapering to a sharp needle spire
    tiers = [
        ((0.12, -0.08, 5.55), 3.15, 2.95, 8, "Mat_LeafRedwoodDark", "Mat_LeafRedwoodDeep", (0.04, -0.03, 0.12), 21),
        ((-0.08, 0.10, 7.75), 2.75, 2.85, 8, "Mat_LeafRedwoodDeep", "Mat_LeafRedwoodMid", (-0.04, 0.04, 0.58), 22),
        ((0.10, 0.05, 9.85), 2.26, 2.70, 7, "Mat_LeafRedwoodDark", "Mat_LeafRedwoodDeep", (0.03, 0.04, 1.05), 23),
        ((-0.05, -0.06, 11.85), 1.72, 2.55, 7, "Mat_LeafRedwoodDeep", "Mat_LeafRedwoodMid", (-0.03, -0.02, 1.62), 24),
        ((0.02, 0.03, 13.85), 1.15, 3.10, 7, "Mat_LeafRedwoodDeep", "Mat_LeafRedwoodMid", (0.01, 0.02, 2.15), 25),
    ]
    for center, rad, h, segs, base_m, top_m, rot_e, sd in tiers:
        mb.add_bough_tier(
            center,
            rad,
            h,
            segs,
            base_m,
            rot_euler=rot_e,
            jitter_xy=0.16,
            jitter_z=0.18,
            seed=sd,
            top_mat_name=top_m,
        )
    return mb.finalize()


def build_tree_birch_autumn(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Slender white-barked birch with dark horizontal bark notches & airy golden/lemon crown."""
    mb = MeshBuilder(
        "TreeBirchAutumn",
        [
            mats["bark_birch"],
            mats["bark_notch"],
            mats["leaf_birch_lemon"],
            mats["leaf_birch_gold"],
            mats["leaf_birch_apricot"],
        ],
    )
    # Slender curving white trunk (-0.35 -> 5.0m)
    mb.add_tapered_limb((0.0, 0.0, -0.35), (0.06, 0.02, 1.85), 0.28, 0.20, 7, "Mat_BarkBirch")
    mb.add_tapered_limb((0.06, 0.02, 1.78), (-0.06, 0.05, 3.55), 0.20, 0.16, 7, "Mat_BarkBirch")
    # Twin graceful upper forks
    mb.add_tapered_limb((-0.05, 0.04, 3.40), (-0.82, 0.34, 5.45), 0.14, 0.07, 6, "Mat_BarkBirch")
    mb.add_tapered_limb((-0.04, 0.04, 3.45), (0.76, -0.28, 5.65), 0.14, 0.07, 6, "Mat_BarkBirch")
    mb.add_tapered_limb((-0.42, 0.18, 4.42), (-0.18, -0.58, 6.25), 0.09, 0.05, 5, "Mat_BarkBirch")

    # Signature dark charcoal horizontal bark notch bands
    notches = [
        ((0.02, 0.01, 0.65), 0.255, 0.09, (0.0, 0.04, 0.2)),
        ((0.05, 0.02, 1.38), 0.228, 0.07, (0.04, 0.0, 1.0)),
        ((0.01, 0.03, 2.25), 0.196, 0.09, (-0.03, 0.05, 0.6)),
        ((-0.04, 0.04, 3.05), 0.175, 0.07, (0.02, -0.04, 1.8)),
    ]
    for pos, r, h, rot_e in notches:
        mb.add_ring_notch(pos, r, h, "Mat_BarkNotch", rot_euler=rot_e)

    # Airy sunlit golden-lemon & warm apricot faceted crown puffs (z=4.5..9.4m)
    puffs = [
        ((-0.92, 0.38, 6.05), (1.35, 1.24, 1.48), "Mat_LeafBirchGold", "Mat_LeafBirchLemon", 31),
        ((0.88, -0.32, 6.25), (1.38, 1.28, 1.56), "Mat_LeafBirchApricot", "Mat_LeafBirchGold", 32),
        ((-0.12, -0.62, 6.85), (1.28, 1.18, 1.38), "Mat_LeafBirchGold", "Mat_LeafBirchLemon", 33),
        ((0.18, 0.42, 7.65), (1.36, 1.26, 1.45), "Mat_LeafBirchLemon", None, 34),
        ((-0.34, 0.05, 8.35), (1.08, 1.02, 1.12), "Mat_LeafBirchLemon", None, 35),
        ((0.55, 0.12, 5.45), (0.96, 0.92, 0.98), "Mat_LeafBirchApricot", "Mat_LeafBirchGold", 36),
    ]
    for center, scale_xyz, base_m, top_m, sd in puffs:
        mb.add_faceted_puff(
            center,
            scale_xyz,
            base_m,
            rot_euler=(0.0, 0.0, sd * 0.55),
            subdivisions=1,
            jitter=0.14,
            seed=sd,
            top_mat_name=top_m,
            top_nz=0.35,
        )
    return mb.finalize()


def build_tree_desert_juniper(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Low gnarled windswept canyon juniper: twisted sun-bleached multi-stem trunk, flat sage pads."""
    mb = MeshBuilder(
        "TreeDesertJuniper",
        [mats["bark_bleached"], mats["leaf_jun_deep"], mats["leaf_jun_sage"], mats["leaf_jun_dust"]],
    )
    # Gnarled twisted root & multi-stem trunk (-0.35 -> ~3.3m)
    mb.add_tapered_limb((0.0, 0.0, -0.35), (0.22, -0.06, 0.92), 0.44, 0.30, 7, "Mat_BarkBleached")
    mb.add_tapered_limb((0.20, -0.05, 0.82), (0.86, 0.24, 1.98), 0.26, 0.16, 6, "Mat_BarkBleached")
    mb.add_tapered_limb((0.82, 0.22, 1.90), (1.38, 0.36, 2.86), 0.16, 0.09, 6, "Mat_BarkBleached")
    mb.add_tapered_limb((0.18, -0.04, 0.86), (-0.78, -0.28, 1.84), 0.22, 0.13, 6, "Mat_BarkBleached")
    mb.add_tapered_limb((-0.74, -0.26, 1.78), (-1.28, 0.18, 2.62), 0.13, 0.08, 6, "Mat_BarkBleached")
    mb.add_tapered_limb((0.22, 0.02, 0.98), (0.04, -0.68, 2.28), 0.18, 0.09, 5, "Mat_BarkBleached")

    # Flat windswept dusty sage & arid olive foliage tufts (z=2.2..4.5m)
    puffs = [
        ((1.48, 0.38, 3.12), (1.42, 1.12, 0.62), "Mat_LeafJuniperDeep", "Mat_LeafJuniperDust", 41),
        ((0.46, 0.18, 3.78), (1.58, 1.24, 0.72), "Mat_LeafJuniperSage", "Mat_LeafJuniperDust", 42),
        ((-1.26, 0.22, 2.86), (1.28, 1.06, 0.58), "Mat_LeafJuniperDeep", "Mat_LeafJuniperSage", 43),
        ((0.02, -0.78, 2.52), (1.18, 0.96, 0.54), "Mat_LeafJuniperDeep", "Mat_LeafJuniperSage", 44),
        ((0.92, -0.22, 3.55), (1.02, 0.92, 0.52), "Mat_LeafJuniperDust", None, 45),
    ]
    for center, scale_xyz, base_m, top_m, sd in puffs:
        mb.add_faceted_puff(
            center,
            scale_xyz,
            base_m,
            rot_euler=(0.04, -0.06, sd * 0.42),
            subdivisions=1,
            jitter=0.16,
            seed=sd,
            top_mat_name=top_m,
            top_nz=0.35,
        )
    return mb.finalize()


def tri_count(obj: bpy.types.Object) -> int:
    deps = bpy.context.evaluated_depsgraph_get()
    eval_obj = obj.evaluated_get(deps)
    mesh = eval_obj.to_mesh()
    mesh.calc_loop_triangles()
    cnt = len(mesh.loop_triangles)
    eval_obj.to_mesh_clear()
    return cnt


def export_glb_single(obj: bpy.types.Object, filepath: str) -> None:
    os.makedirs(os.path.dirname(filepath), exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    saved_loc = obj.location.copy()
    obj.location = Vector((0.0, 0.0, 0.0))
    bpy.ops.export_scene.gltf(
        filepath=filepath,
        use_selection=True,
        export_format="GLB",
        export_apply=True,
        export_yup=True,
        export_texcoords=True,
        export_normals=True,
        export_materials="EXPORT",
    )
    obj.location = saved_loc
    print(f"[EXPORT_GLB] {filepath} tris={tri_count(obj)}")


def _stitch_2x2(tmp_paths: list[str], out_path: str, name: str) -> None:
    w, h = 640, 360
    sheet = bpy.data.images.new(name, width=w * 2, height=h * 2, alpha=False)
    out_pixels = [0.0] * (w * 2 * h * 2 * 4)
    offsets = [(0, h), (w, h), (0, 0), (w, 0)]
    for tmp_png, (ox, oy) in zip(tmp_paths, offsets):
        img = bpy.data.images.load(tmp_png)
        px = list(img.pixels)
        for row in range(h):
            s = row * w * 4
            d = ((oy + row) * (w * 2) + ox) * 4
            out_pixels[d : d + w * 4] = px[s : s + w * 4]
        bpy.data.images.remove(img)
    sheet.pixels[:] = out_pixels
    sheet.filepath_raw = out_path
    sheet.file_format = "PNG"
    sheet.save()
    bpy.data.images.remove(sheet)
    for p in tmp_paths:
        if os.path.exists(p):
            os.remove(p)
    print(f"[AUDIT_SHEET] {out_path}")


def render_audit_sheet(out_png: str) -> None:
    os.makedirs(AUDIT_DIR, exist_ok=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 18
    scene.cycles.use_denoising = False
    scene.render.resolution_x = 640
    scene.render.resolution_y = 360
    scene.render.image_settings.file_format = "PNG"

    world = bpy.data.worlds.new("Pack5AuditWorld")
    scene.world = world
    world.use_nodes = True
    bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = (0.76, 0.80, 0.86, 1.0)
    bg.inputs["Strength"].default_value = 0.86

    floor_bm = bmesh.new()
    bmesh.ops.create_grid(floor_bm, x_segments=1, y_segments=1, size=240.0)
    floor_mesh = bpy.data.meshes.new("Pack5Floor")
    floor_bm.to_mesh(floor_mesh)
    floor_bm.free()
    floor_obj = bpy.data.objects.new("Pack5Floor", floor_mesh)
    bpy.context.collection.objects.link(floor_obj)
    floor_obj.data.materials.append(make_material("Mat_Pack5Floor", "#8C8272", roughness=0.94))

    sun_data = bpy.data.lights.new("Pack5Sun", type="SUN")
    sun_data.energy = 3.2
    sun_data.color = (1.0, 0.93, 0.80)
    sun_obj = bpy.data.objects.new("Pack5Sun", sun_data)
    sun_obj.rotation_euler = (math.radians(44.0), math.radians(12.0), math.radians(-38.0))
    bpy.context.collection.objects.link(sun_obj)

    cam_data = bpy.data.cameras.new("Pack5Cam")
    cam_data.lens = 35.0
    cam_obj = bpy.data.objects.new("Pack5Cam", cam_data)
    bpy.context.collection.objects.link(cam_obj)
    scene.camera = cam_obj

    views = [
        ("umbrella_pine", Vector((0.0, -14.5, 5.2)), Vector((0.0, 0.0, 4.4))),
        ("redwood", Vector((18.0, -24.5, 8.2)), Vector((18.0, 0.0, 7.6))),
        ("birch_autumn", Vector((36.0, -15.0, 5.2)), Vector((36.0, 0.0, 4.7))),
        ("desert_juniper", Vector((52.0, -9.8, 3.0)), Vector((52.0, 0.0, 2.2))),
    ]
    tmp_paths: list[str] = []
    for label, pos, target in views:
        cam_obj.location = pos
        cam_obj.rotation_euler = (target - pos).to_track_quat("-Z", "Y").to_euler()
        tmp_png = os.path.join(AUDIT_DIR, f"_tmp_pack5_{label}.png")
        scene.render.filepath = tmp_png
        bpy.ops.render.render(write_still=True)
        tmp_paths.append(tmp_png)
    _stitch_2x2(tmp_paths, out_png, "Pack5FloraAuditSheet")

    for o in (floor_obj, sun_obj, cam_obj):
        bpy.data.objects.remove(o, do_unlink=True)


def main() -> None:
    clear_scene()
    mats = create_materials()

    assets = [
        (build_tree_umbrella_pine(mats), "tree_umbrella_pine.glb", Vector((0.0, 0.0, 0.0))),
        (build_tree_redwood(mats), "tree_redwood.glb", Vector((18.0, 0.0, 0.0))),
        (build_tree_birch_autumn(mats), "tree_birch_autumn.glb", Vector((36.0, 0.0, 0.0))),
        (build_tree_desert_juniper(mats), "tree_desert_juniper.glb", Vector((52.0, 0.0, 0.0))),
    ]

    for obj, filename, showcase_loc in assets:
        export_glb_single(obj, os.path.join(MODELS_DIR, filename))
        obj.location = showcase_loc

    render_audit_sheet(AUDIT_PNG)

    os.makedirs(os.path.dirname(BLEND_PATH), exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=BLEND_PATH)
    print(f"[BLEND_SAVED] {BLEND_PATH}")


if __name__ == "__main__":
    main()
