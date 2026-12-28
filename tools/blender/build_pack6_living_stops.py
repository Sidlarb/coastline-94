"""
Coastline '94 — Pack 6A + 6D Procedural Blender 5.3 Asset Builder
Exports 11 modular glTF 2.0 (.glb) assets (flat-shaded retro low-poly, export_yup=True):
  4 Faceless Minimal-Silhouette Locals (ZERO facial features, feet at z=0, facing +Y -> Godot -Z):
    - npc_mechanic.glb       (Artie: navy overalls, cap, silver wrench)
    - npc_diner_host.glb     (Dale: rust flannel, cream apron, glass coffee carafe)
    - npc_fisherman.glb      (Old Sal: yellow slicker, knit beanie, coiled rope)
    - npc_foreman.glb        (Mack: rust jacket, hard hat, clipboard)
  3 Retro 90s Buildings (facing -X toward parking aprons):
    - korfez_shop_garage.glb     (whitewashed Aegean mini shop + open garage repair bay + tires)
    - pinecrest_diner_annex.glb  (walk-in cozy Twin Peaks diner with counter, red stools, window wall)
    - harbor_fish_shed.glb       (weathered coastal harbor stone/timber shed + buoy + crates)
  4 Special Physical Cargo Props (centered cleanly at origin 0,0,0):
    - cargo_carboy_olive.glb (wicker basket + green glass olive oil carboy)
    - cargo_fish_crate.glb   (blue maritime crate + ice chunks + 3 silver-blue fish)
    - cargo_roof_timber.glb  (strapped bundle of 4 pine timber beams)
    - cargo_surfboard.glb    (cream & Aegean teal striped coastal longboard)

Saves editable assets/blender/coastline94_pack6.blend and renders 2x2 studio audit PNG.
"""

import math
import os

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

PROJECT_ROOT = r"c:\Users\mehme\OneDrive\Documents\GodotYeniDeneme\coastline-94"
BLEND_PATH = os.path.join(PROJECT_ROOT, "assets", "blender", "coastline94_pack6.blend")
MODELS_DIR = os.path.join(PROJECT_ROOT, "assets", "models")
AUDIT_DIR = r"C:\Users\mehme\.gemini\antigravity\brain\57001c5e-58aa-4289-bbbf-5ad0682b4b35\scratch"
AUDIT_PNG = os.path.join(AUDIT_DIR, "blender_pack6_audit.png")


def clear_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_material(
    name: str,
    color: tuple[float, float, float, float],
    roughness: float = 0.78,
    metallic: float = 0.0,
    alpha: float = 1.0,
    emission_color: tuple[float, float, float, float] | None = None,
    emission_strength: float = 0.0,
) -> bpy.types.Material:
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Base Color"].default_value = color
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    if "Alpha" in bsdf.inputs:
        bsdf.inputs["Alpha"].default_value = alpha
    if emission_color is not None and emission_strength > 0.0:
        if "Emission Color" in bsdf.inputs:
            bsdf.inputs["Emission Color"].default_value = emission_color
        if "Emission Strength" in bsdf.inputs:
            bsdf.inputs["Emission Strength"].default_value = emission_strength
    if alpha < 1.0 and hasattr(mat, "use_backface_culling"):
        mat.use_backface_culling = False
    mat.diffuse_color = color
    return mat


def create_materials() -> dict[str, bpy.types.Material]:
    return {
        "skin_silhouette": make_material("Mat_SkinSilhouette", (0.76, 0.66, 0.56, 1.0), roughness=0.90),
        "navy": make_material("Mat_Navy", (0.16, 0.22, 0.34, 1.0), roughness=0.86),
        "slate": make_material("Mat_Slate", (0.28, 0.31, 0.35, 1.0), roughness=0.88),
        "charcoal": make_material("Mat_Charcoal", (0.13, 0.14, 0.16, 1.0), roughness=0.86),
        "boots": make_material("Mat_Boots", (0.18, 0.14, 0.12, 1.0), roughness=0.88),
        "flannel": make_material("Mat_Flannel", (0.56, 0.22, 0.16, 1.0), roughness=0.90),
        "cream": make_material("Mat_Cream", (0.86, 0.82, 0.72, 1.0), roughness=0.82),
        "apron": make_material("Mat_Apron", (0.88, 0.84, 0.74, 1.0), roughness=0.88),
        "slicker": make_material("Mat_Slicker", (0.82, 0.62, 0.16, 1.0), roughness=0.58),
        "beanie": make_material("Mat_Beanie", (0.50, 0.46, 0.36, 1.0), roughness=0.94),
        "rust_jacket": make_material("Mat_RustJacket", (0.66, 0.24, 0.15, 1.0), roughness=0.84),
        "olive": make_material("Mat_Olive", (0.34, 0.36, 0.24, 1.0), roughness=0.88),
        "hardhat": make_material("Mat_HardHat", (0.90, 0.70, 0.16, 1.0), roughness=0.45),
        "metal": make_material("Mat_Metal", (0.72, 0.74, 0.76, 1.0), roughness=0.35, metallic=0.72),
        "rope": make_material("Mat_Rope", (0.68, 0.56, 0.36, 1.0), roughness=0.94),
        "coffee": make_material("Mat_Coffee", (0.12, 0.08, 0.05, 1.0), roughness=0.25),
        "wood": make_material("Mat_Wood", (0.48, 0.32, 0.20, 1.0), roughness=0.86),
        "wood_dark": make_material("Mat_WoodDark", (0.28, 0.19, 0.13, 1.0), roughness=0.90),
        "wood_light": make_material("Mat_WoodLight", (0.74, 0.56, 0.34, 1.0), roughness=0.82),
        "plaster": make_material("Mat_Plaster", (0.88, 0.84, 0.76, 1.0), roughness=0.90),
        "stone": make_material("Mat_Stone", (0.58, 0.55, 0.48, 1.0), roughness=0.94),
        "terracotta": make_material("Mat_Terracotta", (0.72, 0.31, 0.19, 1.0), roughness=0.84),
        "shingle": make_material("Mat_Shingle", (0.26, 0.20, 0.18, 1.0), roughness=0.92),
        "teal": make_material("Mat_Teal", (0.16, 0.54, 0.54, 1.0), roughness=0.68),
        "red_vinyl": make_material("Mat_RedVinyl", (0.74, 0.18, 0.15, 1.0), roughness=0.45),
        "tire": make_material("Mat_Tire", (0.12, 0.12, 0.13, 1.0), roughness=0.95),
        "amber_glow": make_material(
            "Mat_AmberGlow",
            (1.0, 0.66, 0.28, 1.0),
            roughness=0.25,
            emission_color=(1.0, 0.62, 0.24, 1.0),
            emission_strength=1.9,
        ),
        "glass": make_material("Mat_Glass", (0.48, 0.72, 0.80, 1.0), roughness=0.18, metallic=0.05, alpha=0.18),
        "glass_green": make_material("Mat_GlassGreen", (0.18, 0.46, 0.26, 1.0), roughness=0.16, metallic=0.05, alpha=0.86),
        "wicker": make_material("Mat_Wicker", (0.70, 0.54, 0.30, 1.0), roughness=0.92),
        "crate_blue": make_material("Mat_CrateBlue", (0.18, 0.40, 0.68, 1.0), roughness=0.62),
        "ice": make_material("Mat_Ice", (0.86, 0.94, 0.98, 1.0), roughness=0.22),
        "fish_silver": make_material("Mat_FishSilver", (0.56, 0.68, 0.78, 1.0), roughness=0.32, metallic=0.45),
        "buoy_orange": make_material("Mat_BuoyOrange", (0.90, 0.34, 0.14, 1.0), roughness=0.65),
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
                self.bm, geom=edges, offset=bevel_width, segments=1, profile=0.5, affect="EDGES", clamp_overlap=True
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
            self.bm, cap_ends=True, cap_tris=False, segments=segments, radius1=r1, radius2=r2, depth=depth, matrix=mat
        )
        faces = list({f for v in res["verts"] for f in v.link_faces})
        self._assign_mat(faces, mat_name, smooth=False)

    def add_icosphere(
        self,
        center: tuple[float, float, float],
        radius: float,
        subdivisions: int,
        mat_name: str,
        scale: tuple[float, float, float] = (1.0, 1.0, 1.0),
    ) -> None:
        mat = Matrix.Translation(Vector(center)) @ Matrix.Diagonal((scale[0], scale[1], scale[2], 1.0))
        res = bmesh.ops.create_icosphere(self.bm, subdivisions=subdivisions, radius=radius, matrix=mat)
        faces = list({f for v in res["verts"] for f in v.link_faces})
        self._assign_mat(faces, mat_name, smooth=False)

    def add_torus_approx(
        self,
        center: tuple[float, float, float],
        major_r: float,
        minor_r: float,
        segments: int,
        mat_name: str,
        rot_euler: tuple[float, float, float] = (0.0, 0.0, 0.0),
    ) -> None:
        rot = Euler(rot_euler, "XYZ").to_matrix()
        c_vec = Vector(center)
        for i in range(segments):
            a0 = (i / segments) * math.tau
            a1 = ((i + 1) / segments) * math.tau
            p0 = c_vec + rot @ Vector((math.cos(a0) * major_r, math.sin(a0) * major_r, 0.0))
            p1 = c_vec + rot @ Vector((math.cos(a1) * major_r, math.sin(a1) * major_r, 0.0))
            mid = (p0 + p1) * 0.5
            delta = p1 - p0
            quat = Vector((0.0, 0.0, 1.0)).rotation_difference(delta.normalized())
            mat = Matrix.Translation(mid) @ quat.to_matrix().to_4x4() @ Matrix.Diagonal((minor_r * 1.9, minor_r * 1.9, delta.length * 1.12, 1.0))
            res = bmesh.ops.create_cube(self.bm, size=1.0, matrix=mat)
            faces = list({f for v in res["verts"] for f in v.link_faces})
            self._assign_mat(faces, mat_name, smooth=False)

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


# --- 4 FACELESS MINIMAL-SILHOUETTE LOW-POLY NPCs (ZERO FACIAL FEATURES!) ---

def _add_faceless_head_and_neck(mb: MeshBuilder, z_neck: float, lean_y: float = 0.0, scale: float = 1.0) -> None:
    mb.add_cylinder((0.0, lean_y, z_neck + 0.05), 0.068 * scale, 0.062 * scale, 0.12 * scale, 7, "Mat_SkinSilhouette")
    # Smooth, completely faceless stylized low-poly head (zero eyes, nose, mouth, or brows!)
    mb.add_icosphere((0.0, lean_y + 0.01, z_neck + 0.21 * scale), 0.128 * scale, 2, "Mat_SkinSilhouette", (0.90, 1.00, 1.12))


def build_npc_mechanic(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Artie — faceless mechanic in faded navy overalls, cap, and silver wrench."""
    mb = MeshBuilder("NpcMechanic", [mats["skin_silhouette"], mats["navy"], mats["slate"], mats["charcoal"], mats["boots"], mats["metal"]])
    for sx in (-1.0, 1.0):
        mb.add_box((sx * 0.13, 0.03, 0.06), (0.14, 0.26, 0.12), "Mat_Boots", bevel_width=0.018)
        mb.add_box((sx * 0.13, 0.0, 0.48), (0.18, 0.19, 0.74), "Mat_Navy", bevel_width=0.020)
    mb.add_box((0.0, 0.0, 0.90), (0.44, 0.25, 0.16), "Mat_Navy", bevel_width=0.020)
    mb.add_box((0.0, 0.0, 0.92), (0.46, 0.27, 0.05), "Mat_Charcoal")  # belt
    # Torso & bib overalls
    mb.add_box((0.0, 0.0, 1.20), (0.48, 0.28, 0.48), "Mat_Slate", bevel_width=0.028)
    mb.add_box((0.0, 0.11, 1.16), (0.28, 0.09, 0.36), "Mat_Navy", bevel_width=0.014)
    for sx in (-1.0, 1.0):
        mb.add_box((sx * 0.13, 0.0, 1.38), (0.06, 0.29, 0.18), "Mat_Navy")
    # Arms (right arm holding wrench slightly forward)
    mb.add_box((-0.31, -0.01, 1.24), (0.14, 0.15, 0.36), "Mat_Slate", rot_euler=(0.06, 0.0, 0.12), bevel_width=0.018)
    mb.add_box((-0.33, 0.02, 0.96), (0.10, 0.10, 0.26), "Mat_SkinSilhouette", bevel_width=0.014)
    mb.add_box((0.31, 0.06, 1.24), (0.14, 0.15, 0.36), "Mat_Slate", rot_euler=(-0.38, 0.0, -0.10), bevel_width=0.018)
    mb.add_box((0.33, 0.18, 1.02), (0.10, 0.10, 0.26), "Mat_SkinSilhouette", rot_euler=(-0.78, 0.0, 0.0), bevel_width=0.014)
    # Silver wrench
    mb.add_box((0.33, 0.32, 1.02), (0.024, 0.36, 0.042), "Mat_Metal", rot_euler=(0.45, 0.0, 0.0))
    mb.add_box((0.33, 0.45, 1.08), (0.028, 0.09, 0.10), "Mat_Metal", rot_euler=(0.45, 0.0, 0.0))
    _add_faceless_head_and_neck(mb, 1.41, 0.02, 1.0)
    # Tilted navy baseball cap
    mb.add_cylinder((0.0, 0.01, 1.72), 0.132, 0.112, 0.11, 8, "Mat_Navy", rot_euler=(-0.10, 0.0, 0.0))
    mb.add_box((0.0, 0.15, 1.68), (0.20, 0.16, 0.022), "Mat_Charcoal", rot_euler=(0.14, 0.0, 0.0), bevel_width=0.006)
    return mb.finalize()


def build_npc_diner_host(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Dale — slim faceless diner host in rust flannel, cream apron & glass coffee carafe."""
    mb = MeshBuilder("NpcDinerHost", [mats["skin_silhouette"], mats["flannel"], mats["apron"], mats["charcoal"], mats["boots"], mats["glass"], mats["coffee"]])
    for sx in (-1.0, 1.0):
        mb.add_box((sx * 0.11, 0.03, 0.05), (0.12, 0.24, 0.10), "Mat_Boots", bevel_width=0.016)
        mb.add_box((sx * 0.11, 0.0, 0.47), (0.14, 0.15, 0.76), "Mat_Charcoal", bevel_width=0.016)
    mb.add_box((0.0, 0.0, 0.89), (0.36, 0.21, 0.14), "Mat_Charcoal", bevel_width=0.016)
    # Slim slightly hunched torso
    mb.add_box((0.0, 0.02, 1.21), (0.39, 0.23, 0.50), "Mat_Flannel", rot_euler=(0.06, 0.0, 0.0), bevel_width=0.024)
    # Cream waist apron wrapping front
    mb.add_box((0.0, 0.115, 0.76), (0.34, 0.045, 0.54), "Mat_Apron", bevel_width=0.008)
    mb.add_box((0.0, 0.01, 1.00), (0.40, 0.25, 0.045), "Mat_Apron")
    # Arms (right holding coffee carafe)
    mb.add_box((-0.26, 0.02, 1.20), (0.11, 0.12, 0.40), "Mat_Flannel", rot_euler=(0.08, 0.0, 0.08), bevel_width=0.014)
    mb.add_box((-0.27, 0.04, 0.92), (0.085, 0.09, 0.20), "Mat_SkinSilhouette", bevel_width=0.012)
    mb.add_box((0.26, 0.08, 1.22), (0.11, 0.12, 0.36), "Mat_Flannel", rot_euler=(-0.48, 0.0, -0.06), bevel_width=0.014)
    mb.add_box((0.26, 0.24, 1.08), (0.085, 0.09, 0.20), "Mat_SkinSilhouette", rot_euler=(-0.95, 0.0, 0.0), bevel_width=0.012)
    # Vintage glass coffee carafe with dark coffee
    mb.add_cylinder((0.26, 0.38, 1.04), 0.088, 0.062, 0.16, 10, "Mat_Glass")
    mb.add_cylinder((0.26, 0.38, 1.01), 0.076, 0.074, 0.09, 10, "Mat_Coffee")
    mb.add_cylinder((0.26, 0.38, 1.13), 0.066, 0.056, 0.03, 10, "Mat_Charcoal")
    mb.add_box((0.26, 0.29, 1.06), (0.024, 0.06, 0.11), "Mat_Charcoal")
    _add_faceless_head_and_neck(mb, 1.44, 0.05, 0.96)
    return mb.finalize()


def build_npc_fisherman(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Old Sal — broad-shouldered faceless fisherman in yellow slicker & knit beanie."""
    mb = MeshBuilder("NpcFisherman", [mats["skin_silhouette"], mats["slicker"], mats["beanie"], mats["slate"], mats["boots"], mats["rope"]])
    for sx in (-1.0, 1.0):
        mb.add_box((sx * 0.14, 0.03, 0.18), (0.16, 0.26, 0.36), "Mat_Boots", bevel_width=0.018)
        mb.add_box((sx * 0.14, 0.0, 0.56), (0.18, 0.20, 0.44), "Mat_Slate", bevel_width=0.018)
    # Broad yellow-ochre slicker raincoat (extends down over hips)
    mb.add_cylinder((0.0, 0.0, 1.02), 0.31, 0.25, 0.72, 8, "Mat_Slicker")
    mb.add_box((0.0, 0.0, 1.32), (0.50, 0.30, 0.32), "Mat_Slicker", bevel_width=0.030)
    # Folded hood behind neck
    mb.add_box((0.0, -0.14, 1.45), (0.28, 0.14, 0.14), "Mat_Slicker", bevel_width=0.024)
    # Arms + coiled rope on left side
    for sx in (-1.0, 1.0):
        mb.add_box((sx * 0.33, 0.02, 1.18), (0.16, 0.17, 0.42), "Mat_Slicker", rot_euler=(-0.10, 0.0, -sx * 0.12), bevel_width=0.020)
        mb.add_box((sx * 0.36, 0.06, 0.90), (0.10, 0.11, 0.16), "Mat_SkinSilhouette", bevel_width=0.014)
    mb.add_torus_approx((-0.38, 0.10, 0.80), 0.13, 0.028, 10, "Mat_Rope", rot_euler=(0.0, math.pi * 0.5, 0.15))
    _add_faceless_head_and_neck(mb, 1.42, 0.0, 1.02)
    # Ribbed wool knit beanie
    mb.add_cylinder((0.0, 0.0, 1.72), 0.136, 0.118, 0.12, 8, "Mat_Beanie")
    mb.add_cylinder((0.0, 0.0, 1.79), 0.118, 0.060, 0.06, 8, "Mat_Beanie")
    mb.add_cylinder((0.0, 0.0, 1.66), 0.142, 0.140, 0.05, 8, "Mat_Beanie")
    return mb.finalize()


def build_npc_foreman(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Mack — sturdy faceless timber foreman in rust jacket, hard hat & clipboard."""
    mb = MeshBuilder("NpcForeman", [mats["skin_silhouette"], mats["rust_jacket"], mats["olive"], mats["hardhat"], mats["boots"], mats["wood"], mats["cream"]])
    for sx in (-1.0, 1.0):
        mb.add_box((sx * 0.14, 0.03, 0.07), (0.15, 0.27, 0.14), "Mat_Boots", bevel_width=0.018)
        mb.add_box((sx * 0.14, 0.0, 0.50), (0.19, 0.20, 0.72), "Mat_Olive", bevel_width=0.020)
    mb.add_box((0.0, 0.0, 0.90), (0.46, 0.27, 0.16), "Mat_Olive", bevel_width=0.020)
    mb.add_box((0.0, 0.0, 1.22), (0.50, 0.30, 0.50), "Mat_RustJacket", bevel_width=0.028)
    # Arms (left arm holding clipboard)
    mb.add_box((0.33, 0.0, 1.20), (0.15, 0.16, 0.42), "Mat_RustJacket", rot_euler=(0.04, 0.0, -0.10), bevel_width=0.018)
    mb.add_box((0.35, 0.02, 0.90), (0.10, 0.10, 0.18), "Mat_SkinSilhouette", bevel_width=0.014)
    mb.add_box((-0.33, 0.08, 1.22), (0.15, 0.16, 0.36), "Mat_RustJacket", rot_euler=(-0.45, 0.0, 0.10), bevel_width=0.018)
    mb.add_box((-0.32, 0.22, 1.06), (0.10, 0.10, 0.18), "Mat_SkinSilhouette", rot_euler=(-0.92, 0.0, 0.0), bevel_width=0.014)
    # Clipboard + cream paper
    mb.add_box((-0.30, 0.30, 1.12), (0.24, 0.02, 0.32), "Mat_Wood", rot_euler=(-0.38, 0.0, 0.18))
    mb.add_box((-0.30, 0.312, 1.12), (0.20, 0.01, 0.26), "Mat_Cream", rot_euler=(-0.38, 0.0, 0.18))
    _add_faceless_head_and_neck(mb, 1.43, 0.0, 1.03)
    # Yellow hard hat
    mb.add_cylinder((0.0, 0.01, 1.73), 0.140, 0.118, 0.12, 8, "Mat_HardHat")
    mb.add_cylinder((0.0, 0.01, 1.67), 0.165, 0.162, 0.024, 8, "Mat_HardHat")
    mb.add_box((0.0, 0.01, 1.80), (0.045, 0.22, 0.03), "Mat_HardHat")
    return mb.finalize()


# --- 3 RETRO 90s ARCHITECTURAL BUILDINGS (facing -X toward apron) ---

def build_korfez_shop_garage(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Aegean whitewashed stone mini-shop + open garage repair bay + stacked tires."""
    mb = MeshBuilder(
        "KorfezShopGarage",
        [mats["plaster"], mats["stone"], mats["terracotta"], mats["wood"], mats["wood_dark"], mats["teal"], mats["metal"], mats["charcoal"], mats["tire"], mats["red_vinyl"], mats["amber_glow"], mats["glass"]],
    )
    # Footprint X ∈ [-2.4 .. +2.4], Y ∈ [-4.8 .. +4.8]; front faces -X!
    # Concrete apron slab under building
    mb.add_box((0.0, 0.0, 0.04), (5.2, 9.8, 0.08), "Mat_Stone")
    # Left half: Whitewashed Aegean Mini Shop (y ∈ [-4.6 .. +0.2])
    mb.add_box((0.1, -2.2, 0.36), (4.6, 4.8, 0.64), "Mat_Stone")  # stone plinth
    mb.add_box((0.1, -2.2, 1.95), (4.5, 4.7, 2.55), "Mat_Plaster")
    # Shop front door & twin warm amber-lit windows on -X face (x = -2.18)
    mb.add_box((-2.17, -2.2, 1.18), (0.12, 1.05, 2.15), "Mat_WoodDark")
    mb.add_box((-2.20, -2.2, 1.18), (0.08, 0.88, 1.98), "Mat_Wood")
    for wy in (-3.55, -0.85):
        mb.add_box((-2.18, wy, 1.65), (0.10, 1.10, 1.25), "Mat_WoodDark")
        mb.add_box((-2.21, wy, 1.65), (0.06, 0.94, 1.08), "Mat_AmberGlow")
    # Terracotta tiled pitched roof over shop
    mb.add_box((-1.15, -2.2, 3.62), (2.95, 5.2, 0.24), "Mat_Terracotta", rot_euler=(0.0, -0.34, 0.0))
    mb.add_box((1.35, -2.2, 3.62), (2.95, 5.2, 0.24), "Mat_Terracotta", rot_euler=(0.0, 0.34, 0.0))
    mb.add_box((0.1, -2.2, 4.06), (0.40, 5.25, 0.22), "Mat_Terracotta")
    # Shop gable fill tucked cleanly under terracotta roof ridge
    mb.add_box((0.1, -4.52, 3.28), (2.2, 0.16, 0.42), "Mat_Plaster")
    mb.add_box((0.1, 0.12, 3.28), (2.2, 0.16, 0.42), "Mat_Plaster")
    # Outdoor warm porch lantern above door
    mb.add_box((-2.35, -2.2, 2.52), (0.28, 0.18, 0.12), "Mat_Charcoal")
    mb.add_box((-2.40, -2.2, 2.40), (0.16, 0.16, 0.16), "Mat_AmberGlow")

    # Right half: Open Garage Repair Bay (y ∈ [+0.2 .. +4.6])
    mb.add_box((2.2, 2.4, 1.65), (0.32, 4.4, 3.20), "Mat_Plaster")  # back wall
    mb.add_box((0.1, 4.48, 1.65), (4.5, 0.32, 3.20), "Mat_Plaster")  # north wall
    mb.add_box((0.1, 0.32, 1.65), (4.5, 0.28, 3.20), "Mat_Plaster")  # divider wall
    mb.add_box((-2.1, 2.4, 2.86), (0.30, 4.4, 0.76), "Mat_Plaster")  # upper front lintel
    mb.add_box((-2.12, 2.4, 2.42), (0.36, 3.4, 0.22), "Mat_Metal")  # rolled shutter drum
    mb.add_box((-2.12, 4.18, 1.24), (0.34, 0.62, 2.46), "Mat_Plaster")
    mb.add_box((-2.12, 0.62, 1.24), (0.34, 0.62, 2.46), "Mat_Plaster")
    # Terracotta roof over garage (slightly lower step, matches concept art!)
    mb.add_box((-1.15, 2.4, 3.38), (2.95, 4.9, 0.22), "Mat_Terracotta", rot_euler=(0.0, -0.28, 0.0))
    mb.add_box((1.35, 2.4, 3.38), (2.95, 4.9, 0.22), "Mat_Terracotta", rot_euler=(0.0, 0.28, 0.0))
    mb.add_box((0.1, 2.4, 3.74), (0.38, 4.95, 0.20), "Mat_Terracotta")
    # Garage interior workbench & red tool chest
    mb.add_box((1.45, 2.3, 0.88), (0.85, 2.3, 0.08), "Mat_Wood")
    for ly in (1.3, 3.3):
        mb.add_box((1.45, ly, 0.44), (0.76, 0.12, 0.84), "Mat_WoodDark")
    mb.add_box((1.45, 3.85, 0.68), (0.68, 0.88, 1.20), "Mat_RedVinyl")
    mb.add_box((0.0, 2.4, 2.95), (0.60, 1.2, 0.10), "Mat_AmberGlow")  # overhead shop light
    # Neat stack of 4 weathered tires outside right-front corner
    for ti in range(4):
        mb.add_torus_approx((-2.45 + (ti % 2) * 0.04, 4.05, 0.18 + ti * 0.24), 0.30, 0.12, 12, "Mat_Tire")
    # One leaning tire
    mb.add_torus_approx((-2.52, 3.25, 0.34), 0.30, 0.12, 12, "Mat_Tire", rot_euler=(0.0, math.pi * 0.44, 0.2))
    return mb.finalize()


def build_pinecrest_diner_annex(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Walk-in cozy Twin Peaks roadside diner (front faces +X toward lot! open doorway y ∈ [-2.7 .. -1.0])."""
    mb = MeshBuilder(
        "PinecrestDinerAnnex",
        [mats["wood"], mats["wood_dark"], mats["shingle"], mats["cream"], mats["red_vinyl"], mats["metal"], mats["charcoal"], mats["amber_glow"], mats["glass"], mats["plaster"]],
    )
    # Footprint X ∈ [-2.8 .. +2.8], Y ∈ [-3.8 .. +3.8]; wide window & doorway on +X side!
    mb.add_box((0.0, 0.0, 0.04), (5.8, 7.8, 0.08), "Mat_WoodDark")  # floor
    # Solid back (-X), north (+Y), south (-Y) cedar walls
    mb.add_box((-2.72, 0.0, 1.65), (0.24, 7.6, 3.20), "Mat_Wood")
    mb.add_box((0.0, 3.68, 1.65), (5.6, 0.24, 3.20), "Mat_Wood")
    mb.add_box((0.0, -3.68, 1.65), (5.6, 0.24, 3.20), "Mat_Wood")
    # Front (+X) wall: low knee wall + huge panoramic window (y ∈ [-0.8 .. +3.5]) + wide open doorway (y ∈ [-2.7 .. -0.9])
    mb.add_box((2.72, -3.22, 1.65), (0.24, 0.92, 3.20), "Mat_Wood")  # south jamb
    mb.add_box((2.72, -1.80, 2.75), (0.24, 1.92, 1.00), "Mat_Wood")  # doorway header
    mb.add_box((2.72, 1.38, 0.48), (0.24, 4.44, 0.88), "Mat_Wood")  # window knee wall
    mb.add_box((2.72, 1.38, 2.86), (0.24, 4.44, 0.78), "Mat_Wood")  # window header
    # Window mullions & clear glass
    for my in (-0.82, 0.65, 2.12, 3.55):
        mb.add_box((2.72, my, 1.68), (0.18, 0.14, 1.60), "Mat_WoodDark")
    mb.add_box((2.72, 1.38, 1.68), (0.04, 4.28, 1.56), "Mat_Glass")
    # Dark shingle pitched roof + covered front overhang
    mb.add_box((-1.35, 0.0, 3.72), (3.65, 8.3, 0.24), "Mat_Shingle", rot_euler=(0.0, -0.32, 0.0))
    mb.add_box((1.65, 0.0, 3.65), (4.20, 8.3, 0.24), "Mat_Shingle", rot_euler=(0.0, 0.28, 0.0))
    mb.add_box((0.0, 0.0, 4.20), (0.40, 8.35, 0.24), "Mat_Shingle")
    # Overhang posts clear of doorway
    for py in (-3.55, -0.82, 3.55):
        mb.add_box((3.55, py, 1.62), (0.18, 0.18, 3.20), "Mat_WoodDark")
    # Hanging amber porch lamp beside doorway
    mb.add_box((3.22, -1.80, 2.75), (0.16, 0.16, 0.22), "Mat_AmberGlow")

    # Interior retro cream/chrome diner counter along back-left (x = -0.75, y ∈ [-2.0 .. +2.9])
    mb.add_box((-0.85, 0.45, 0.56), (0.72, 4.8, 1.00), "Mat_Cream")
    mb.add_box((-0.82, 0.45, 1.08), (0.88, 4.92, 0.08), "Mat_Metal")
    # 4 classic red vinyl counter stools along +X side of counter
    for sy in (-1.25, -0.15, 0.95, 2.05):
        mb.add_cylinder((0.05, sy, 0.36), 0.05, 0.05, 0.62, 8, "Mat_Metal")
        mb.add_cylinder((0.05, sy, 0.09), 0.22, 0.24, 0.04, 10, "Mat_Metal")
        mb.add_cylinder((0.05, sy, 0.70), 0.22, 0.22, 0.12, 10, "Mat_RedVinyl")
    # Back counter & coffee maker
    mb.add_box((-2.25, 0.45, 0.54), (0.68, 5.2, 0.96), "Mat_WoodDark")
    mb.add_box((-2.22, 1.6, 1.24), (0.42, 0.58, 0.44), "Mat_Metal")
    # Red vinyl booth seats against north window corner
    mb.add_box((1.55, 2.95, 0.42), (1.35, 0.65, 0.72), "Mat_RedVinyl")
    mb.add_box((1.55, 2.15, 0.74), (1.28, 0.76, 0.08), "Mat_Cream")
    mb.add_box((1.55, 2.15, 0.38), (0.14, 0.14, 0.66), "Mat_Metal")
    # Two warm amber pendant lamps inside
    for ly in (-0.9, 1.5):
        mb.add_cylinder((-0.65, ly, 2.86), 0.02, 0.02, 0.92, 6, "Mat_Charcoal")
        mb.add_cylinder((-0.65, ly, 2.38), 0.24, 0.08, 0.18, 8, "Mat_AmberGlow")
    return mb.finalize()


def build_harbor_fish_shed(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Weathered Aegean stone & timber harbor fish shed with life buoy & crates."""
    mb = MeshBuilder(
        "HarborFishShed",
        [mats["stone"], mats["wood"], mats["wood_dark"], mats["teal"], mats["terracotta"], mats["buoy_orange"], mats["cream"], mats["crate_blue"], mats["amber_glow"], mats["charcoal"]],
    )
    mb.add_box((0.0, 0.0, 0.05), (4.6, 3.8, 0.10), "Mat_Stone")
    mb.add_box((0.15, 0.0, 1.38), (3.8, 3.4, 2.58), "Mat_Stone")
    mb.add_box((-1.78, 0.0, 1.15), (0.12, 1.12, 2.12), "Mat_Teal")
    mb.add_box((-1.80, 1.05, 1.55), (0.10, 0.85, 0.85), "Mat_AmberGlow")
    mb.add_box((-1.15, 0.0, 2.98), (3.1, 4.1, 0.20), "Mat_Terracotta", rot_euler=(0.0, -0.30, 0.0))
    mb.add_box((1.15, 0.0, 2.98), (2.7, 4.1, 0.20), "Mat_Terracotta", rot_euler=(0.0, 0.30, 0.0))
    mb.add_box((0.0, 0.0, 3.36), (0.34, 4.15, 0.18), "Mat_Terracotta")
    # Orange life buoy hanging beside door
    mb.add_torus_approx((-1.84, -1.05, 1.55), 0.34, 0.075, 10, "Mat_BuoyOrange", rot_euler=(0.0, math.pi * 0.5, 0.0))
    mb.add_box((-1.84, -1.05, 1.89), (0.10, 0.14, 0.12), "Mat_Cream")
    mb.add_box((-1.84, -1.05, 1.21), (0.10, 0.14, 0.12), "Mat_Cream")
    # Stacked blue fish crates outside
    mb.add_box((-2.15, 1.15, 0.24), (0.58, 0.44, 0.34), "Mat_CrateBlue")
    mb.add_box((-2.12, 1.18, 0.58), (0.58, 0.44, 0.34), "Mat_CrateBlue", rot_euler=(0.0, 0.0, 0.22))
    return mb.finalize()


# --- 4 SPECIAL PHYSICAL CARGO PROPS (centered at origin 0,0,0) ---

def build_cargo_carboy_olive(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    mb = MeshBuilder("CargoCarboyOlive", [mats["wicker"], mats["glass_green"], mats["wood_light"], mats["rope"]])
    mb.add_cylinder((0.0, 0.0, -0.09), 0.17, 0.22, 0.30, 12, "Mat_Wicker")
    mb.add_torus_approx((0.0, 0.0, 0.06), 0.21, 0.022, 12, "Mat_Rope")
    mb.add_icosphere((0.0, 0.0, 0.06), 0.185, 2, "Mat_GlassGreen", (1.0, 1.0, 1.05))
    mb.add_cylinder((0.0, 0.0, 0.24), 0.052, 0.042, 0.10, 10, "Mat_GlassGreen")
    mb.add_cylinder((0.0, 0.0, 0.30), 0.044, 0.038, 0.055, 8, "Mat_WoodLight")
    return mb.finalize()


def build_cargo_fish_crate(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    mb = MeshBuilder("CargoFishCrate", [mats["crate_blue"], mats["ice"], mats["fish_silver"], mats["charcoal"]])
    # Ribbed blue crate tray centered at z=0
    mb.add_box((0.0, 0.0, -0.11), (0.58, 0.42, 0.08), "Mat_CrateBlue")
    for sy in (-0.19, 0.19):
        mb.add_box((0.0, sy, 0.02), (0.58, 0.04, 0.24), "Mat_CrateBlue")
    for sx in (-0.27, 0.27):
        mb.add_box((sx, 0.0, 0.02), (0.04, 0.42, 0.24), "Mat_CrateBlue")
    # Faceted crushed ice bed
    mb.add_box((0.0, 0.0, 0.04), (0.50, 0.34, 0.10), "Mat_Ice")
    for ix, iy in ((-0.16, -0.06), (0.05, 0.08), (0.18, -0.05)):
        mb.add_icosphere((ix, iy, 0.11), 0.065, 1, "Mat_Ice", (1.1, 0.85, 0.55))
    # 3 stylized silver-blue fish resting on the ice
    for fy, rot_z in ((-0.09, 0.12), (0.01, -0.10), (0.10, 0.18)):
        mb.add_icosphere((0.0, fy, 0.115), 0.048, 1, "Mat_FishSilver", (2.6, 0.9, 0.55))
        mb.add_box((0.14, fy, 0.115), (0.08, 0.07, 0.014), "Mat_FishSilver", rot_euler=(0.0, 0.0, rot_z))
    return mb.finalize()


def build_cargo_roof_timber(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    mb = MeshBuilder("CargoRoofTimber", [mats["wood_light"], mats["wood"], mats["charcoal"]])
    # Long 1.76 m pine timber bundle aligned along Blender Y (Godot Z)
    for ox, oz, mname in ((-0.085, -0.055, "Mat_WoodLight"), (0.085, -0.055, "Mat_Wood"), (-0.085, 0.055, "Mat_Wood"), (0.085, 0.055, "Mat_WoodLight")):
        mb.add_box((ox, 0.0, oz), (0.145, 1.76, 0.095), mname, bevel_width=0.008)
    for sy in (-0.52, 0.52):
        mb.add_box((0.0, sy, 0.0), (0.35, 0.055, 0.24), "Mat_Charcoal")
    return mb.finalize()


def build_cargo_surfboard(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    mb = MeshBuilder("CargoSurfboard", [mats["cream"], mats["teal"], mats["buoy_orange"]])
    # Sleek tapered 1.88 m retro coastal longboard aligned along Blender Y (Godot Z)
    mb.add_icosphere((0.0, 0.0, 0.0), 0.25, 2, "Mat_Cream", (1.02, 3.76, 0.20))
    mb.add_box((0.0, 0.0, 0.036), (0.11, 1.70, 0.020), "Mat_Teal")
    mb.add_box((0.0, 0.36, 0.038), (0.30, 0.10, 0.020), "Mat_BuoyOrange")
    # Rear skeg fin underneath
    mb.add_box((0.0, -0.72, -0.09), (0.024, 0.20, 0.15), "Mat_Teal", rot_euler=(0.35, 0.0, 0.0))
    return mb.finalize()


def tri_count(obj: bpy.types.Object) -> int:
    deps = bpy.context.evaluated_depsgraph_get()
    ev = obj.evaluated_get(deps)
    mesh = ev.to_mesh()
    mesh.calc_loop_triangles()
    c = len(mesh.loop_triangles)
    ev.to_mesh_clear()
    return c


def export_glb(obj: bpy.types.Object, filename: str) -> None:
    os.makedirs(MODELS_DIR, exist_ok=True)
    path = os.path.join(MODELS_DIR, filename)
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    saved_loc = obj.location.copy()
    obj.location = Vector((0.0, 0.0, 0.0))
    bpy.ops.export_scene.gltf(
        filepath=path,
        export_format="GLB",
        use_selection=True,
        export_apply=True,
        export_yup=True,
        export_texcoords=True,
        export_normals=True,
        export_materials="EXPORT",
    )
    obj.location = saved_loc
    print(f"[EXPORT_GLB] {filename} tris={tri_count(obj)}")


def render_audit_sheet(out_path: str, objs: dict[str, bpy.types.Object]) -> None:
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 20
    scene.cycles.use_denoising = False
    scene.render.resolution_x = 640
    scene.render.resolution_y = 360
    scene.render.image_settings.file_format = "PNG"

    world = bpy.data.worlds.new("AuditWorld")
    scene.world = world
    world.use_nodes = True
    bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = (0.78, 0.78, 0.76, 1.0)
    bg.inputs["Strength"].default_value = 0.92

    floor_bm = bmesh.new()
    bmesh.ops.create_grid(floor_bm, x_segments=1, y_segments=1, size=40.0, matrix=Matrix.Translation((0.0, 0.0, 0.0)))
    fm = bpy.data.meshes.new("AuditFloor")
    floor_bm.to_mesh(fm)
    floor_bm.free()
    fobj = bpy.data.objects.new("AuditFloor", fm)
    bpy.context.collection.objects.link(fobj)
    fobj.data.materials.append(make_material("Mat_Floor", (0.58, 0.56, 0.52, 1.0), roughness=0.92))

    sun = bpy.data.lights.new("Sun", type="SUN")
    sun.energy = 3.0
    sun.color = (1.0, 0.90, 0.76)
    sun_obj = bpy.data.objects.new("Sun", sun)
    sun_obj.rotation_euler = (math.radians(48.0), math.radians(15.0), math.radians(35.0))
    bpy.context.collection.objects.link(sun_obj)

    cam_data = bpy.data.cameras.new("Cam")
    cam_data.lens = 38.0
    cam_obj = bpy.data.objects.new("Cam", cam_data)
    bpy.context.collection.objects.link(cam_obj)
    scene.camera = cam_obj

    # Stage 4 distinct showcase clusters neatly separated
    objs["mech"].location = Vector((-1.6, 0.0, 0.0))
    objs["host"].location = Vector((-0.55, 0.0, 0.0))
    objs["fish"].location = Vector((0.55, 0.0, 0.0))
    objs["fore"].location = Vector((1.6, 0.0, 0.0))
    objs["shop"].location = Vector((18.0, 0.0, 0.0))
    objs["diner"].location = Vector((18.0, 18.0, 0.0))
    objs["shed"].location = Vector((18.0, 34.0, 0.0))
    objs["carboy"].location = Vector((-18.0, -0.8, 0.25))
    objs["fish_crate"].location = Vector((-18.0, 0.0, 0.17))
    objs["timber"].location = Vector((-19.2, 0.0, 0.12))
    objs["surf"].location = Vector((-16.8, 0.0, 0.12))

    views = [
        ("npcs", Vector((0.0, 4.4, 1.55)), Vector((0.0, 0.0, 0.92))),
        ("shop", Vector((9.2, -5.8, 3.6)), Vector((18.0, 0.0, 1.6))),
        ("diner", Vector((25.8, -5.2 + 18.0, 2.8)), Vector((18.0, 18.0, 1.4))),
        ("cargos", Vector((-18.0, 3.4, 1.35)), Vector((-18.0, 0.0, 0.22))),
    ]

    tmps: list[str] = []
    for label, pos, tgt in views:
        cam_obj.location = pos
        cam_obj.rotation_euler = (tgt - pos).to_track_quat("-Z", "Y").to_euler()
        p = os.path.join(AUDIT_DIR, f"_tmp_p6_{label}.png")
        scene.render.filepath = p
        bpy.ops.render.render(write_still=True)
        tmps.append(p)

    w, h = 640, 360
    sheet = bpy.data.images.new("Pack6Audit", width=w * 2, height=h * 2, alpha=False)
    pixels = [0.0] * (w * 2 * h * 2 * 4)
    for p, (ox, oy) in zip(tmps, [(0, h), (w, h), (0, 0), (w, 0)]):
        img = bpy.data.images.load(p)
        px = list(img.pixels)
        for row in range(h):
            s = row * w * 4
            d = ((oy + row) * (w * 2) + ox) * 4
            pixels[d : d + w * 4] = px[s : s + w * 4]
        bpy.data.images.remove(img)
    sheet.pixels[:] = pixels
    sheet.filepath_raw = out_path
    sheet.file_format = "PNG"
    sheet.save()
    bpy.data.images.remove(sheet)
    for p in tmps:
        if os.path.exists(p):
            os.remove(p)
    for tmp in (fobj, sun_obj, cam_obj):
        bpy.data.objects.remove(tmp, do_unlink=True)
    print(f"[AUDIT_SHEET] {out_path}")


def main() -> None:
    clear_scene()
    mats = create_materials()
    objs = {
        "mech": build_npc_mechanic(mats),
        "host": build_npc_diner_host(mats),
        "fish": build_npc_fisherman(mats),
        "fore": build_npc_foreman(mats),
        "shop": build_korfez_shop_garage(mats),
        "diner": build_pinecrest_diner_annex(mats),
        "shed": build_harbor_fish_shed(mats),
        "carboy": build_cargo_carboy_olive(mats),
        "fish_crate": build_cargo_fish_crate(mats),
        "timber": build_cargo_roof_timber(mats),
        "surf": build_cargo_surfboard(mats),
    }

    export_map = {
        "mech": "npc_mechanic.glb",
        "host": "npc_diner_host.glb",
        "fish": "npc_fisherman.glb",
        "fore": "npc_foreman.glb",
        "shop": "korfez_shop_garage.glb",
        "diner": "pinecrest_diner_annex.glb",
        "shed": "harbor_fish_shed.glb",
        "carboy": "cargo_carboy_olive.glb",
        "fish_crate": "cargo_fish_crate.glb",
        "timber": "cargo_roof_timber.glb",
        "surf": "cargo_surfboard.glb",
    }
    for k, fn in export_map.items():
        export_glb(objs[k], fn)

    render_audit_sheet(AUDIT_PNG, objs)
    os.makedirs(os.path.dirname(BLEND_PATH), exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=BLEND_PATH)
    print(f"[BLEND_SAVED] {BLEND_PATH}")


if __name__ == "__main__":
    main()
