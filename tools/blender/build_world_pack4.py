"""
Coastline '94 — Blender 5.3 World Asset Pack 4 (Autumn Tunnel, Undergrowth, Walls & Guardrails)
Locked 4-Family Color Palette:
  1. Warm Ochre:        #D9B675 -> #C88D2B -> #9E7F3E
  2. Rust & Terracotta: #C65D28 -> #8F321E -> #B45136
  3. Pine & Teal:       #1FBDB8 -> #2D7B78 -> #1F3B2E
  4. Stone & Slate:     #DDD3BE -> #6E7464 -> #2C3036 -> #242E42

Exports 7 crisp flat-shaded low-poly glTF 2.0 (.glb) assets into assets/models/:
  - tree_autumn_gold.glb   (base z=0, root sunk -0.25, trunk clear to z~4.0, crown leans +X ~1.5m)
  - tree_autumn_rust.glb   (base z=0, root sunk -0.25, trunk clear to z~3.8, crown leans +X ~1.4m)
  - bush_autumn.glb        (base z=0, sunk -0.12, ~1.9 x 1.5 x 1.05m undergrowth cluster)
  - bush_mediterranean.glb (base z=0, sunk -0.12, ~1.8 x 1.4 x 0.92m Aegean scrub cluster)
  - roadside_boulder.glb   (base z=0, sunk -0.20, ~1.9 x 1.5 x 1.15m 3-stone organic cluster)
  - stone_wall_low.glb     (length 6.0m along Y->Godot Z, width 0.60m, h=0.90m, sunk -0.30)
  - wood_guardrail.glb     (length 6.0m along Y->Godot Z, h=0.92m, posts sunk -0.40)

Saves assets/blender/coastline94_world_pack4.blend and renders two 2x2 Cycles audit sheets.
"""

import math
import os
import random

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

PROJECT_ROOT = r"c:\Users\mehme\OneDrive\Documents\GodotYeniDeneme\coastline-94"
BLEND_PATH = os.path.join(PROJECT_ROOT, "assets", "blender", "coastline94_world_pack4.blend")
MODELS_DIR = os.path.join(PROJECT_ROOT, "assets", "models")
AUDIT_DIR = r"C:\Users\mehme\.gemini\antigravity\brain\57001c5e-58aa-4289-bbbf-5ad0682b4b35\scratch"
AUDIT_PNG_A = os.path.join(AUDIT_DIR, "blender_world_pack4_audit_a.png")
AUDIT_PNG_B = os.path.join(AUDIT_DIR, "blender_world_pack4_audit_b.png")


def hex_rgba(hex_str: str, alpha: float = 1.0) -> tuple[float, float, float, float]:
    h = hex_str.lstrip("#")
    # Convert sRGB hex to linear for Blender Principled BSDF Base Color accuracy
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
    roughness: float = 0.88,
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
        "bark_dark": make_material("Mat_BarkDark", "#3E2B1E", roughness=0.94),
        "bark_mid": make_material("Mat_BarkMid", "#523826", roughness=0.92),
        # Warm Ochre family
        "gold_sun": make_material("Mat_GoldSun", "#D9A748", roughness=0.88),
        "gold_ochre": make_material("Mat_GoldOchre", "#C88D2B", roughness=0.90),
        "burnt_amber": make_material("Mat_BurntAmber", "#B86B22", roughness=0.90),
        "dry_gold": make_material("Mat_DryGold", "#9E7F3E", roughness=0.92),
        # Rust & Terracotta family
        "burnt_orange": make_material("Mat_BurntOrange", "#C65D28", roughness=0.90),
        "terracotta": make_material("Mat_Terracotta", "#B45136", roughness=0.90),
        "russet_red": make_material("Mat_RussetRed", "#8F321E", roughness=0.92),
        # Aegean / Pine family
        "olive_sage": make_material("Mat_OliveSage", "#5E6B3A", roughness=0.90),
        "cypress_deep": make_material("Mat_CypressDeep", "#2A4A34", roughness=0.90),
        # Stone & Slate family
        "stone_cream": make_material("Mat_StoneCream", "#B8B09E", roughness=0.92),
        "stone_warm": make_material("Mat_StoneWarm", "#B5AC9A", roughness=0.92),
        "stone_slate": make_material("Mat_StoneSlate", "#7D7C72", roughness=0.94),
        "stone_boulder": make_material("Mat_StoneBoulder", "#7C7A70", roughness=0.94),
        "moss_cap": make_material("Mat_MossCap", "#6E7464", roughness=0.94),
        # Timber & Iron
        "wood_cedar": make_material("Mat_WoodCedar", "#6E5136", roughness=0.90),
        "wood_dark": make_material("Mat_WoodDark", "#463322", roughness=0.94),
        "iron_dark": make_material("Mat_IronDark", "#2C3036", roughness=0.58, metallic=0.55),
    }


class MeshBuilder:
    def __init__(self, name: str, mat_list: list[bpy.types.Material]) -> None:
        self.name = name
        self.mat_list = mat_list
        self.mat_index = {m.name: i for i, m in enumerate(mat_list)}
        self.bm = bmesh.new()

    def _assign_mat(self, faces: list[bmesh.types.BMFace], mat_name: str, smooth: bool = False) -> None:
        idx = self.mat_index[mat_name]
        for f in faces:
            if f.is_valid:
                f.material_index = idx
                f.smooth = smooth

    def add_box(
        self,
        center: tuple[float, float, float],
        size: tuple[float, float, float],
        mat_name: str,
        rot_euler: tuple[float, float, float] = (0.0, 0.0, 0.0),
        bevel_width: float = 0.0,
    ) -> None:
        rot = Euler(rot_euler, "XYZ").to_matrix().to_4x4()
        mat = Matrix.Translation(Vector(center)) @ rot @ Matrix.Diagonal((size[0], size[1], size[2], 1.0))
        res = bmesh.ops.create_cube(self.bm, size=1.0, matrix=mat)
        verts = res["verts"]
        faces = list({f for v in verts for f in v.link_faces})
        self._assign_mat(faces, mat_name, smooth=False)
        if bevel_width > 0.0:
            edges = list({e for v in verts for e in v.link_edges})
            b_res = bmesh.ops.bevel(
                self.bm,
                geom=edges,
                offset=bevel_width,
                segments=1,
                profile=0.5,
                affect="EDGES",
                clamp_overlap=True,
            )
            b_faces = [g for g in b_res["faces"] if isinstance(g, bmesh.types.BMFace)]
            self._assign_mat(b_faces, mat_name, smooth=False)

    def add_cylinder(
        self,
        center: tuple[float, float, float],
        r1: float,
        r2: float,
        depth: float,
        segments: int,
        mat_name: str,
        rot_euler: tuple[float, float, float] = (0.0, 0.0, 0.0),
    ) -> None:
        rot = Euler(rot_euler, "XYZ").to_matrix().to_4x4()
        mat = Matrix.Translation(Vector(center)) @ rot
        res = bmesh.ops.create_cone(
            self.bm,
            cap_ends=True,
            cap_tris=False,
            segments=segments,
            radius1=r1,
            radius2=r2,
            depth=depth,
            matrix=mat,
        )
        faces = list({f for v in res["verts"] for f in v.link_faces})
        self._assign_mat(faces, mat_name, smooth=False)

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
        self._assign_mat(faces, mat_name, smooth=False)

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
        top_nz: float = 0.52,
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
        self._assign_mat(faces, mat_name, smooth=False)
        if top_mat_name is not None:
            for f in faces:
                if f.is_valid:
                    f.normal_update()
                    if f.normal.z >= top_nz:
                        f.material_index = self.mat_index[top_mat_name]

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


def build_tree_autumn_gold(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Tall golden ochre canopy tree leaning asymmetrically ~+1.5m along +X for overhanging tunnel."""
    mb = MeshBuilder(
        "TreeAutumnGold",
        [mats["bark_dark"], mats["gold_ochre"], mats["gold_sun"], mats["burnt_amber"]],
    )
    # Root flare sunk to z=-0.25 for safe slope seating
    mb.add_tapered_limb((0.0, 0.0, -0.25), (0.04, 0.0, 0.85), 0.56, 0.34, 7, "Mat_BarkDark")
    # Main trunk rising cleanly to z~4.1m with subtle natural bow toward +X
    mb.add_tapered_limb((0.04, 0.0, 0.80), (0.24, 0.04, 2.55), 0.34, 0.27, 7, "Mat_BarkDark")
    mb.add_tapered_limb((0.24, 0.04, 2.48), (0.62, -0.02, 4.18), 0.27, 0.20, 6, "Mat_BarkDark")
    # 3 spreading limbs reaching up and arching slightly toward +X (road centerline)
    mb.add_tapered_limb((0.55, 0.0, 3.85), (1.72, 0.42, 5.75), 0.17, 0.10, 6, "Mat_BarkDark")
    mb.add_tapered_limb((0.58, -0.04, 3.92), (1.28, -0.95, 6.15), 0.16, 0.09, 6, "Mat_BarkDark")
    mb.add_tapered_limb((0.52, 0.04, 4.00), (0.35, 0.65, 6.85), 0.15, 0.09, 6, "Mat_BarkDark")

    # 6 overlapping crisp faceted icosphere foliage puffs (crown reaches z~9.8m, leans +X ~1.5m)
    puffs = [
        ((1.88, 0.52, 6.25), (1.85, 1.65, 1.38), "Mat_GoldOchre", (0.12, 0.20, 0.35), 0.14, 101),
        ((1.42, -1.02, 6.45), (1.68, 1.55, 1.32), "Mat_BurntAmber", (-0.15, 0.10, 1.15), 0.15, 102),
        ((2.28, -0.18, 7.10), (1.58, 1.48, 1.25), "Mat_GoldSun", (0.22, -0.14, 0.72), 0.14, 103),
        ((0.45, 0.68, 7.35), (1.78, 1.62, 1.42), "Mat_GoldOchre", (-0.08, -0.18, 2.05), 0.13, 104),
        ((1.05, 0.08, 8.28), (1.86, 1.72, 1.52), "Mat_GoldSun", (0.14, 0.08, 0.45), 0.13, 105),
        ((0.18, -0.58, 6.72), (1.42, 1.34, 1.18), "Mat_BurntAmber", (0.10, 0.24, 1.60), 0.14, 106),
    ]
    for center, scale_xyz, mat_name, rot, jit, seed in puffs:
        mb.add_faceted_puff(center, scale_xyz, mat_name, rot_euler=rot, subdivisions=1, jitter=jit, seed=seed)

    return mb.finalize()


def build_tree_autumn_rust(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Distinct burnt-orange / russet autumn maple tree leaning ~+1.4m along +X."""
    mb = MeshBuilder(
        "TreeAutumnRust",
        [mats["bark_mid"], mats["burnt_orange"], mats["russet_red"], mats["gold_ochre"]],
    )
    mb.add_tapered_limb((0.0, 0.0, -0.25), (0.02, -0.02, 0.80), 0.54, 0.32, 7, "Mat_BarkMid")
    mb.add_tapered_limb((0.02, -0.02, 0.76), (0.28, -0.06, 2.40), 0.32, 0.25, 7, "Mat_BarkMid")
    mb.add_tapered_limb((0.28, -0.06, 2.34), (0.58, 0.04, 3.92), 0.25, 0.19, 6, "Mat_BarkMid")
    mb.add_tapered_limb((0.52, 0.02, 3.68), (1.68, -0.45, 5.55), 0.16, 0.09, 6, "Mat_BarkMid")
    mb.add_tapered_limb((0.54, 0.06, 3.76), (1.18, 0.92, 5.95), 0.15, 0.09, 6, "Mat_BarkMid")
    mb.add_tapered_limb((0.46, -0.04, 3.85), (0.30, -0.45, 6.65), 0.14, 0.08, 6, "Mat_BarkMid")

    # 6 overlapping faceted puffs (slightly wider/lower maple crown reaching z~9.4m)
    puffs = [
        ((1.84, -0.52, 5.98), (1.82, 1.62, 1.32), "Mat_BurntOrange", (0.18, -0.10, 0.65), 0.15, 201),
        ((1.24, 1.02, 6.22), (1.62, 1.52, 1.28), "Mat_RussetRed", (-0.12, 0.22, 1.40), 0.15, 202),
        ((2.12, 0.34, 6.95), (1.52, 1.42, 1.22), "Mat_GoldOchre", (0.08, 0.14, 2.25), 0.14, 203),
        ((0.22, -0.52, 6.98), (1.72, 1.58, 1.35), "Mat_RussetRed", (0.20, 0.05, 0.95), 0.14, 204),
        ((0.98, -0.06, 7.98), (1.84, 1.68, 1.42), "Mat_BurntOrange", (-0.14, -0.12, 1.85), 0.13, 205),
        ((0.12, 0.62, 6.52), (1.38, 1.32, 1.14), "Mat_GoldOchre", (-0.08, 0.18, 0.30), 0.14, 206),
    ]
    for center, scale_xyz, mat_name, rot, jit, seed in puffs:
        mb.add_faceted_puff(center, scale_xyz, mat_name, rot_euler=rot, subdivisions=1, jitter=jit, seed=seed)

    return mb.finalize()


def build_bush_autumn(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Low autumn undergrowth cluster (~1.9 x 1.5 x 1.05m, base sunk -0.12)."""
    mb = MeshBuilder(
        "BushAutumn",
        [mats["bark_dark"], mats["russet_red"], mats["terracotta"], mats["burnt_orange"]],
    )
    mb.add_tapered_limb((0.0, 0.0, -0.12), (0.06, 0.02, 0.36), 0.12, 0.06, 5, "Mat_BarkDark")
    mb.add_tapered_limb((-0.18, 0.12, -0.12), (-0.28, 0.16, 0.30), 0.09, 0.05, 5, "Mat_BarkDark")

    puffs = [
        ((0.0, 0.0, 0.48), (0.64, 0.56, 0.48), "Mat_RussetRed", (0.1, 0.2, 0.3), 0.18, 301),
        ((0.52, 0.22, 0.38), (0.46, 0.42, 0.36), "Mat_BurntOrange", (-0.1, 0.1, 1.2), 0.18, 302),
        ((-0.48, 0.20, 0.40), (0.48, 0.44, 0.38), "Mat_Terracotta", (0.2, -0.2, 2.0), 0.18, 303),
        ((0.08, -0.40, 0.36), (0.44, 0.38, 0.34), "Mat_BurntOrange", (-0.2, 0.1, 0.9), 0.16, 304),
    ]
    for center, scale_xyz, mat_name, rot, jit, seed in puffs:
        mb.add_faceted_puff(center, scale_xyz, mat_name, rot_euler=rot, subdivisions=1, jitter=jit, seed=seed)

    return mb.finalize()


def build_bush_mediterranean(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Low sunlit Aegean scrub cluster (~1.8 x 1.4 x 0.92m, base sunk -0.12)."""
    mb = MeshBuilder(
        "BushMediterranean",
        [mats["bark_mid"], mats["olive_sage"], mats["cypress_deep"], mats["dry_gold"]],
    )
    mb.add_tapered_limb((0.0, 0.0, -0.12), (-0.04, 0.04, 0.32), 0.11, 0.05, 5, "Mat_BarkMid")
    puffs = [
        ((0.0, 0.0, 0.42), (0.62, 0.52, 0.42), "Mat_OliveSage", (0.05, 0.15, 0.5), 0.18, 401),
        ((0.50, -0.18, 0.34), (0.46, 0.40, 0.34), "Mat_CypressDeep", (-0.15, 0.12, 1.4), 0.18, 402),
        ((-0.46, 0.16, 0.36), (0.44, 0.42, 0.34), "Mat_DryGold", (0.18, -0.10, 2.3), 0.17, 403),
        ((0.08, 0.38, 0.32), (0.40, 0.36, 0.30), "Mat_CypressDeep", (0.12, 0.18, 0.8), 0.17, 404),
    ]
    for center, scale_xyz, mat_name, rot, jit, seed in puffs:
        mb.add_faceted_puff(center, scale_xyz, mat_name, rot_euler=rot, subdivisions=1, jitter=jit, seed=seed)

    return mb.finalize()


def build_roadside_boulder(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Organic 3-stone faceted boulder cluster (~1.9 x 1.5 x 1.15m, sunk -0.20, mossy tops)."""
    mb = MeshBuilder(
        "RoadsideBoulder",
        [mats["stone_boulder"], mats["stone_warm"], mats["moss_cap"]],
    )
    stones = [
        ((-0.12, 0.04, 0.40), (0.68, 0.56, 0.56), "Mat_StoneBoulder", (0.14, 0.22, 0.4), 0.20, 501),
        ((0.52, -0.22, 0.26), (0.44, 0.38, 0.40), "Mat_StoneWarm", (-0.20, 0.12, 1.3), 0.20, 502),
        ((-0.58, -0.24, 0.20), (0.38, 0.34, 0.34), "Mat_StoneBoulder", (0.10, -0.25, 2.2), 0.22, 503),
    ]
    for center, scale_xyz, mat_name, rot, jit, seed in stones:
        mb.add_faceted_puff(
            center,
            scale_xyz,
            mat_name,
            rot_euler=rot,
            subdivisions=1,
            jitter=jit,
            seed=seed,
            top_mat_name="Mat_MossCap",
            top_nz=0.55,
        )
    return mb.finalize()


def build_stone_wall_low(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Dry-stacked mossy low stone wall (6.0m along Y->Godot Z, 0.60m wide, h=0.90m, sunk -0.30)."""
    mb = MeshBuilder(
        "StoneWallLow",
        [mats["stone_cream"], mats["stone_slate"], mats["moss_cap"]],
    )
    rng = random.Random(604)

    # Sunk foundation mortar plinth so sloped terrain never exposes floating gaps
    mb.add_box((0.0, 0.0, -0.10), (0.62, 6.02, 0.40), "Mat_StoneSlate")

    # Course 1 (z = 0.08..0.38)
    y = -3.0
    course_idx = 0
    while y < 2.95:
        seg_len = min(3.0 - y, rng.uniform(0.68, 1.05))
        if seg_len < 0.35:
            seg_len = 3.0 - y
        mat_name = "Mat_StoneCream" if (course_idx % 3 != 1) else "Mat_StoneSlate"
        mb.add_box(
            (rng.uniform(-0.02, 0.02), y + seg_len * 0.5, 0.22),
            (0.58 + rng.uniform(-0.03, 0.04), seg_len - 0.03, 0.30 + rng.uniform(-0.02, 0.02)),
            mat_name,
            rot_euler=(rng.uniform(-0.02, 0.02), rng.uniform(-0.02, 0.02), rng.uniform(-0.03, 0.03)),
            bevel_width=0.0,
        )
        y += seg_len
        course_idx += 1

    # Course 2 staggered (z = 0.36..0.64)
    y = -3.0
    course_idx = 1
    while y < 2.95:
        seg_len = min(3.0 - y, rng.uniform(0.58, 0.96))
        if seg_len < 0.35:
            seg_len = 3.0 - y
        mat_name = "Mat_StoneSlate" if (course_idx % 2 == 0) else "Mat_StoneCream"
        mb.add_box(
            (rng.uniform(-0.025, 0.025), y + seg_len * 0.5, 0.50),
            (0.54 + rng.uniform(-0.03, 0.03), seg_len - 0.03, 0.28 + rng.uniform(-0.02, 0.02)),
            mat_name,
            rot_euler=(rng.uniform(-0.025, 0.025), rng.uniform(-0.02, 0.02), rng.uniform(-0.035, 0.035)),
            bevel_width=0.0,
        )
        y += seg_len
        course_idx += 1

    # Course 3 flat mossy capstones (z = 0.64..0.90)
    y = -3.0
    course_idx = 0
    while y < 2.95:
        seg_len = min(3.0 - y, rng.uniform(0.75, 1.18))
        if seg_len < 0.40:
            seg_len = 3.0 - y
        mat_name = "Mat_MossCap" if (course_idx % 3 != 2) else "Mat_StoneCream"
        mb.add_box(
            (rng.uniform(-0.02, 0.02), y + seg_len * 0.5, 0.77),
            (0.60 + rng.uniform(-0.02, 0.03), seg_len - 0.04, 0.24 + rng.uniform(-0.02, 0.02)),
            mat_name,
            rot_euler=(rng.uniform(-0.02, 0.02), rng.uniform(-0.025, 0.025), rng.uniform(-0.02, 0.02)),
            bevel_width=0.0,
        )
        y += seg_len
        course_idx += 1

    return mb.finalize()


def build_wood_guardrail(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Rustic 1994 timber coastal guardrail (6.0m along Y->Godot Z, h=0.92m, sunk -0.40)."""
    mb = MeshBuilder(
        "WoodGuardrail",
        [mats["wood_cedar"], mats["wood_dark"], mats["iron_dark"]],
    )
    # 3 chamfered vertical posts sunk down to z=-0.40
    for py in (-2.4, 0.0, 2.4):
        mb.add_box((0.0, py, 0.26), (0.18, 0.18, 1.32), "Mat_WoodDark")
        mb.add_box((0.0, py, 0.91), (0.21, 0.21, 0.05), "Mat_WoodCedar")

    # 2 weathered horizontal timber rails running the full 6.0m span
    for rz in (0.44, 0.76):
        mb.add_box((0.11, 0.0, rz), (0.08, 6.02, 0.17), "Mat_WoodCedar")
        for py in (-2.4, 0.0, 2.4):
            # Dark iron bolt heads securing rail to posts
            mb.add_box((0.155, py - 0.04, rz), (0.025, 0.045, 0.045), "Mat_IronDark")
            mb.add_box((0.155, py + 0.04, rz), (0.025, 0.045, 0.045), "Mat_IronDark")

    return mb.finalize()


def tri_count(obj: bpy.types.Object) -> int:
    deps = bpy.context.evaluated_depsgraph_get()
    ev = obj.evaluated_get(deps)
    mesh = ev.to_mesh()
    mesh.calc_loop_triangles()
    n = len(mesh.loop_triangles)
    ev.to_mesh_clear()
    return n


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


def render_audit_sheets(out_a: str, out_b: str) -> None:
    os.makedirs(AUDIT_DIR, exist_ok=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 18
    scene.cycles.use_denoising = False
    scene.render.resolution_x = 640
    scene.render.resolution_y = 360
    scene.render.image_settings.file_format = "PNG"

    world = bpy.data.worlds.new("Pack4AuditWorld")
    scene.world = world
    world.use_nodes = True
    bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = (0.78, 0.80, 0.83, 1.0)
    bg.inputs["Strength"].default_value = 0.82

    floor_bm = bmesh.new()
    bmesh.ops.create_grid(floor_bm, x_segments=1, y_segments=1, size=240.0)
    floor_mesh = bpy.data.meshes.new("Pack4Floor")
    floor_bm.to_mesh(floor_mesh)
    floor_bm.free()
    floor_obj = bpy.data.objects.new("Pack4Floor", floor_mesh)
    bpy.context.collection.objects.link(floor_obj)
    floor_obj.data.materials.append(make_material("Mat_Pack4Floor", "#8C8272", roughness=0.94))

    sun_data = bpy.data.lights.new("Pack4Sun", type="SUN")
    sun_data.energy = 3.2
    sun_data.color = (1.0, 0.93, 0.80)
    sun_obj = bpy.data.objects.new("Pack4Sun", sun_data)
    sun_obj.rotation_euler = (math.radians(46.0), math.radians(10.0), math.radians(-38.0))
    bpy.context.collection.objects.link(sun_obj)

    cam_data = bpy.data.cameras.new("Pack4Cam")
    cam_data.lens = 35.0
    cam_obj = bpy.data.objects.new("Pack4Cam", cam_data)
    bpy.context.collection.objects.link(cam_obj)
    scene.camera = cam_obj

    views_a = [
        ("tree_gold", Vector((1.0, -14.5, 5.2)), Vector((0.8, 0.0, 4.9))),
        ("tree_rust", Vector((15.0, -14.5, 5.0)), Vector((14.8, 0.0, 4.7))),
        ("stone_wall", Vector((25.5, -6.8, 2.3)), Vector((28.0, 0.0, 0.55))),
        ("wood_guardrail", Vector((35.5, -6.8, 2.2)), Vector((38.0, 0.0, 0.55))),
    ]
    tmp_a: list[str] = []
    for label, pos, target in views_a:
        cam_obj.location = pos
        cam_obj.rotation_euler = (target - pos).to_track_quat("-Z", "Y").to_euler()
        tmp_png = os.path.join(AUDIT_DIR, f"_tmp_pack4_{label}.png")
        scene.render.filepath = tmp_png
        bpy.ops.render.render(write_still=True)
        tmp_a.append(tmp_png)
    _stitch_2x2(tmp_a, out_a, "Pack4AuditSheetA")

    views_b = [
        ("bush_autumn", Vector((48.0, -4.6, 1.8)), Vector((48.0, 0.0, 0.45))),
        ("bush_med", Vector((54.0, -4.6, 1.8)), Vector((54.0, 0.0, 0.42))),
        ("boulder", Vector((60.0, -4.6, 1.8)), Vector((60.0, 0.0, 0.42))),
        ("family_lineup", Vector((31.0, -24.0, 6.2)), Vector((30.0, 0.0, 2.6))),
    ]
    tmp_b: list[str] = []
    for label, pos, target in views_b:
        cam_obj.location = pos
        cam_obj.rotation_euler = (target - pos).to_track_quat("-Z", "Y").to_euler()
        tmp_png = os.path.join(AUDIT_DIR, f"_tmp_pack4_{label}.png")
        scene.render.filepath = tmp_png
        bpy.ops.render.render(write_still=True)
        tmp_b.append(tmp_png)
    _stitch_2x2(tmp_b, out_b, "Pack4AuditSheetB")

    for o in (floor_obj, sun_obj, cam_obj):
        bpy.data.objects.remove(o, do_unlink=True)


def main() -> None:
    clear_scene()
    mats = create_materials()

    assets = [
        (build_tree_autumn_gold(mats), "tree_autumn_gold.glb", Vector((0.0, 0.0, 0.0))),
        (build_tree_autumn_rust(mats), "tree_autumn_rust.glb", Vector((14.0, 0.0, 0.0))),
        (build_stone_wall_low(mats), "stone_wall_low.glb", Vector((28.0, 0.0, 0.0))),
        (build_wood_guardrail(mats), "wood_guardrail.glb", Vector((38.0, 0.0, 0.0))),
        (build_bush_autumn(mats), "bush_autumn.glb", Vector((48.0, 0.0, 0.0))),
        (build_bush_mediterranean(mats), "bush_mediterranean.glb", Vector((54.0, 0.0, 0.0))),
        (build_roadside_boulder(mats), "roadside_boulder.glb", Vector((60.0, 0.0, 0.0))),
    ]

    for obj, filename, showcase_loc in assets:
        export_glb_single(obj, os.path.join(MODELS_DIR, filename))
        obj.location = showcase_loc

    render_audit_sheets(AUDIT_PNG_A, AUDIT_PNG_B)

    os.makedirs(os.path.dirname(BLEND_PATH), exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=BLEND_PATH)
    print(f"[BLEND_SAVED] {BLEND_PATH}")


if __name__ == "__main__":
    main()
