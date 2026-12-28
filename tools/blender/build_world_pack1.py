"""
Coastline '94 — Blender 5.3 World Asset Pack 1
Exports 8 crisp retro low-poly glTF 2.0 (.glb) assets into assets/models/:
  - fuel_pump.glb            (base origin z=0, height ~1.85m)
  - cargo_crate_standard.glb (centered 1x1x1 unit cube -> scaled by box_size in Godot)
  - cargo_crate_heavy.glb    (centered 1x1x1 unit cube -> scaled by box_size in Godot)
  - cargo_crate_fragile.glb  (centered 1x1x1 unit cube -> scaled by box_size in Godot)
  - tree_olive.glb           (base origin z=0, height ~4.2m)
  - tree_pine.glb            (base origin z=0, height ~6.8m)
  - tree_cypress.glb         (base origin z=0, height ~7.2m)
  - stone_cottage.glb        (base origin z=0 with -0.6m foundation skirt)
Saves assets/blender/coastline94_world_pack1.blend and renders a 2x2 audit PNG.
"""

import math
import os

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

PROJECT_ROOT = r"c:\Users\mehme\OneDrive\Documents\GodotYeniDeneme\coastline-94"
BLEND_PATH = os.path.join(PROJECT_ROOT, "assets", "blender", "coastline94_world_pack1.blend")
MODELS_DIR = os.path.join(PROJECT_ROOT, "assets", "models")
AUDIT_DIR = r"C:\Users\mehme\.gemini\antigravity\brain\57001c5e-58aa-4289-bbbf-5ad0682b4b35\scratch"
AUDIT_PNG = os.path.join(AUDIT_DIR, "blender_world_pack1_audit.png")


def clear_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_material(
    name: str,
    color: tuple[float, float, float, float],
    roughness: float = 0.78,
    metallic: float = 0.0,
    emission_color: tuple[float, float, float, float] | None = None,
    emission_strength: float = 0.0,
) -> bpy.types.Material:
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Base Color"].default_value = color
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    if emission_color is not None and emission_strength > 0.0:
        if "Emission Color" in bsdf.inputs:
            bsdf.inputs["Emission Color"].default_value = emission_color
        if "Emission Strength" in bsdf.inputs:
            bsdf.inputs["Emission Strength"].default_value = emission_strength
    mat.diffuse_color = color
    return mat


def create_materials() -> dict[str, bpy.types.Material]:
    return {
        "pump_red": make_material("Mat_PumpRed", (0.76, 0.24, 0.19, 1.0), roughness=0.58, metallic=0.10),
        "pump_cream": make_material("Mat_PumpCream", (0.88, 0.83, 0.70, 1.0), roughness=0.60),
        "dark": make_material("Mat_Dark", (0.14, 0.14, 0.15, 1.0), roughness=0.86),
        "metal": make_material("Mat_Metal", (0.64, 0.65, 0.67, 1.0), roughness=0.38, metallic=0.72),
        "dial": make_material("Mat_Dial", (0.94, 0.90, 0.78, 1.0), roughness=0.45),
        "concrete": make_material("Mat_Concrete", (0.58, 0.56, 0.52, 1.0), roughness=0.94),
        "rust": make_material("Mat_Rust", (0.42, 0.22, 0.14, 1.0), roughness=0.92),
        "wood_pine": make_material("Mat_WoodPine", (0.70, 0.52, 0.31, 1.0), roughness=0.88),
        "wood_dark": make_material("Mat_WoodDark", (0.36, 0.25, 0.16, 1.0), roughness=0.90),
        "wood_birch": make_material("Mat_WoodBirch", (0.82, 0.72, 0.54, 1.0), roughness=0.86),
        "rope": make_material("Mat_Rope", (0.78, 0.69, 0.48, 1.0), roughness=0.95),
        "fragile_red": make_material("Mat_FragileRed", (0.82, 0.22, 0.18, 1.0), roughness=0.68),
        "olive_bark": make_material("Mat_OliveBark", (0.40, 0.34, 0.27, 1.0), roughness=0.95),
        "olive_leaf_a": make_material("Mat_OliveLeafA", (0.38, 0.49, 0.33, 1.0), roughness=0.90),
        "olive_leaf_b": make_material("Mat_OliveLeafB", (0.46, 0.54, 0.38, 1.0), roughness=0.90),
        "pine_bark": make_material("Mat_PineBark", (0.28, 0.20, 0.14, 1.0), roughness=0.95),
        "pine_leaf_a": make_material("Mat_PineLeafA", (0.12, 0.24, 0.17, 1.0), roughness=0.92),
        "pine_leaf_b": make_material("Mat_PineLeafB", (0.17, 0.30, 0.21, 1.0), roughness=0.92),
        "cypress_leaf": make_material("Mat_CypressLeaf", (0.15, 0.33, 0.21, 1.0), roughness=0.90),
        "stone_wall": make_material("Mat_StoneWall", (0.85, 0.81, 0.73, 1.0), roughness=0.92),
        "stone_base": make_material("Mat_StoneBase", (0.46, 0.44, 0.40, 1.0), roughness=0.95),
        "terracotta": make_material("Mat_Terracotta", (0.72, 0.32, 0.22, 1.0), roughness=0.84),
        "shutter_teal": make_material("Mat_ShutterTeal", (0.22, 0.48, 0.48, 1.0), roughness=0.72),
        "window_glow": make_material(
            "Mat_WindowGlow",
            (1.0, 0.86, 0.56, 1.0),
            roughness=0.25,
            emission_color=(1.0, 0.78, 0.42, 1.0),
            emission_strength=1.55,
        ),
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
        smooth: bool = False,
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
        self._assign_mat(faces, mat_name, smooth=smooth)

    def add_icosphere(
        self,
        center: tuple[float, float, float],
        scale: tuple[float, float, float],
        subdivisions: int,
        mat_name: str,
        rot_euler: tuple[float, float, float] = (0.0, 0.0, 0.0),
        smooth: bool = False,
    ) -> None:
        rot = Euler(rot_euler, "XYZ").to_matrix().to_4x4()
        mat = Matrix.Translation(Vector(center)) @ rot @ Matrix.Diagonal((scale[0], scale[1], scale[2], 1.0))
        res = bmesh.ops.create_icosphere(self.bm, subdivisions=subdivisions, radius=1.0, matrix=mat)
        faces = list({f for v in res["verts"] for f in v.link_faces})
        self._assign_mat(faces, mat_name, smooth=smooth)

    def add_strut(
        self,
        p0: tuple[float, float, float],
        p1: tuple[float, float, float],
        sx: float,
        sy: float,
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
        mat = Matrix.Translation(mid) @ quat.to_matrix().to_4x4() @ Matrix.Diagonal((sx, sy, length, 1.0))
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


def build_fuel_pump(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    mb = MeshBuilder(
        "FuelPump",
        [mats["pump_red"], mats["pump_cream"], mats["dark"], mats["metal"], mats["dial"], mats["concrete"], mats["rust"]],
    )
    # Concrete base plinth
    mb.add_box((0.0, 0.0, 0.08), (0.86, 0.68, 0.16), "Mat_Concrete", bevel_width=0.02)
    # Main weathered red lower cabinet
    mb.add_box((0.0, 0.0, 0.68), (0.66, 0.46, 1.06), "Mat_PumpRed", bevel_width=0.025)
    # Rust scuff at bottom skirt
    mb.add_box((0.0, 0.232, 0.22), (0.48, 0.015, 0.09), "Mat_Rust")
    # Cream upper bezel housing
    mb.add_box((0.0, 0.0, 1.44), (0.68, 0.48, 0.48), "Mat_PumpCream", bevel_width=0.03)
    # Red rounded-ish retro cap + stainless trim band
    mb.add_box((0.0, 0.0, 1.21), (0.70, 0.50, 0.045), "Mat_Metal")
    mb.add_box((0.0, 0.0, 1.74), (0.64, 0.44, 0.13), "Mat_PumpRed", bevel_width=0.035)
    # Front & back recessed analog meter dial panels
    for sy in (-1.0, 1.0):
        mb.add_box((0.0, sy * 0.236, 1.46), (0.48, 0.03, 0.28), "Mat_Dark")
        mb.add_box((0.0, sy * 0.248, 1.49), (0.40, 0.015, 0.11), "Mat_Dial")
        mb.add_box((0.0, sy * 0.248, 1.37), (0.34, 0.015, 0.07), "Mat_Dial")
    # Side hose hook, curved hose loop & nozzle
    mb.add_box((0.365, 0.0, 1.12), (0.07, 0.16, 0.22), "Mat_Metal", bevel_width=0.008)
    # Nozzle resting in side boot
    mb.add_strut((0.40, 0.02, 1.04), (0.42, 0.08, 1.28), 0.045, 0.06, "Mat_Metal")
    mb.add_strut((0.42, 0.08, 1.28), (0.37, 0.12, 1.38), 0.03, 0.03, "Mat_Metal")
    # Curved low-poly rubber fuel hose loop
    hose_pts = [
        (0.36, -0.02, 1.42),
        (0.50, -0.02, 1.28),
        (0.54, 0.0, 0.92),
        (0.49, 0.02, 0.54),
        (0.41, 0.03, 0.72),
        (0.40, 0.02, 1.04),
    ]
    for i in range(len(hose_pts) - 1):
        mb.add_strut(hose_pts[i], hose_pts[i + 1], 0.036, 0.036, "Mat_Dark")
    return mb.finalize()


def build_cargo_crate_standard(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Unit 1x1x1 centered wooden slatted crate with hemp twine cross-straps."""
    mb = MeshBuilder("CargoCrateStandard", [mats["wood_pine"], mats["wood_dark"], mats["rope"]])
    # Recessed inner core
    mb.add_box((0.0, 0.0, 0.0), (0.90, 0.90, 0.90), "Mat_WoodDark")
    # Slatted perimeter boards (6 faces)
    for axis in ("x", "y", "z"):
        for s in (-1.0, 1.0):
            for off in (-0.31, 0.0, 0.31):
                if axis == "x":
                    mb.add_box((s * 0.465, 0.0, off), (0.045, 0.96, 0.25), "Mat_WoodPine")
                elif axis == "y":
                    mb.add_box((0.0, s * 0.465, off), (0.96, 0.045, 0.25), "Mat_WoodPine")
                else:
                    mb.add_box((0.0, off, s * 0.465), (0.96, 0.25, 0.045), "Mat_WoodPine")
    # Corner frame posts
    for sx in (-1.0, 1.0):
        for sy in (-1.0, 1.0):
            mb.add_box((sx * 0.46, sy * 0.46, 0.0), (0.08, 0.08, 1.0), "Mat_WoodPine")
    # Hemp twine strap band (proud of corner posts to prevent z-fighting)
    mb.add_box((0.0, 0.0, 0.0), (1.025, 1.025, 0.10), "Mat_Rope")
    return mb.finalize()


def build_cargo_crate_heavy(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Unit 1x1x1 centered heavy timber crate with steel bands & iron corner brackets."""
    mb = MeshBuilder("CargoCrateHeavy", [mats["wood_dark"], mats["metal"], mats["dark"]])
    mb.add_box((0.0, 0.0, 0.03), (0.92, 0.92, 0.88), "Mat_WoodDark", bevel_width=0.015)
    # Bolted skid feet underneath (stays within -0.5..+0.5)
    for sy in (-0.34, 0.34):
        mb.add_box((0.0, sy, -0.45), (0.98, 0.16, 0.10), "Mat_Dark")
    # Raised timber cross-frame strips
    for s in (-1.0, 1.0):
        mb.add_box((s * 0.47, 0.0, 0.03), (0.04, 0.96, 0.88), "Mat_WoodDark")
        mb.add_box((0.0, s * 0.47, 0.03), (0.96, 0.04, 0.88), "Mat_WoodDark")
    # Steel strapping bands
    for ox in (-0.28, 0.28):
        mb.add_box((ox, 0.0, 0.02), (0.065, 1.00, 0.96), "Mat_Metal")
    # Iron corner brackets
    for sx in (-1.0, 1.0):
        for sy in (-1.0, 1.0):
            for sz in (-0.36, 0.42):
                mb.add_box((sx * 0.455, sy * 0.455, sz), (0.10, 0.10, 0.14), "Mat_Dark")
    return mb.finalize()


def build_cargo_crate_fragile(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Unit 1x1x1 centered pale birch crate with diagonal cross-braces & red fragile corners."""
    mb = MeshBuilder("CargoCrateFragile", [mats["wood_birch"], mats["wood_pine"], mats["fragile_red"]])
    mb.add_box((0.0, 0.0, 0.0), (0.88, 0.88, 0.88), "Mat_WoodBirch")
    # Perimeter frame battens
    for sx in (-1.0, 1.0):
        for sy in (-1.0, 1.0):
            mb.add_box((sx * 0.45, sy * 0.45, 0.0), (0.09, 0.09, 1.0), "Mat_WoodPine")
    for sz in (-0.45, 0.45):
        for sy in (-1.0, 1.0):
            mb.add_box((0.0, sy * 0.45, sz), (1.0, 0.09, 0.09), "Mat_WoodPine")
        for sx in (-1.0, 1.0):
            mb.add_box((sx * 0.45, 0.0, sz), (0.09, 1.0, 0.09), "Mat_WoodPine")
    # Diagonal X-braces on 4 vertical sides
    for s in (-1.0, 1.0):
        mb.add_strut((-0.38, s * 0.46, -0.38), (0.38, s * 0.46, 0.38), 0.06, 0.035, "Mat_WoodPine")
        mb.add_strut((s * 0.46, -0.38, -0.38), (s * 0.46, 0.38, 0.38), 0.035, 0.06, "Mat_WoodPine")
    # Red fragile corner marker caps
    for sx in (-1.0, 1.0):
        for sy in (-1.0, 1.0):
            mb.add_box((sx * 0.45, sy * 0.45, 0.45), (0.12, 0.12, 0.12), "Mat_FragileRed")
    # Fragile stripe band around waist
    mb.add_box((0.0, 0.0, 0.0), (0.98, 0.98, 0.12), "Mat_FragileRed")
    return mb.finalize()


def build_tree_olive(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Gnarled Aegean olive tree (base z=0, height ~4.2m)."""
    mb = MeshBuilder("TreeOlive", [mats["olive_bark"], mats["olive_leaf_a"], mats["olive_leaf_b"]])
    # Root flare & twisted leaning main trunk
    mb.add_cylinder((0.0, 0.0, 0.35), 0.30, 0.21, 0.70, 7, "Mat_OliveBark")
    mb.add_strut((0.0, 0.0, 0.62), (0.18, 0.08, 1.75), 0.26, 0.24, "Mat_OliveBark")
    # 3 spreading gnarled limbs
    mb.add_strut((0.16, 0.06, 1.60), (-0.68, 0.26, 2.55), 0.16, 0.15, "Mat_OliveBark")
    mb.add_strut((0.18, 0.08, 1.65), (0.78, -0.22, 2.75), 0.15, 0.14, "Mat_OliveBark")
    mb.add_strut((0.14, 0.08, 1.68), (0.04, 0.62, 2.65), 0.13, 0.13, "Mat_OliveBark")
    # Faceted asymmetric silvery-olive canopy clusters
    mb.add_icosphere((-0.78, 0.28, 2.92), (1.18, 0.98, 0.68), 1, "Mat_OliveLeafA", rot_euler=(0.12, -0.18, 0.4))
    mb.add_icosphere((0.82, -0.24, 3.08), (1.12, 0.92, 0.66), 1, "Mat_OliveLeafB", rot_euler=(-0.10, 0.16, 1.1))
    mb.add_icosphere((0.05, 0.68, 3.12), (0.98, 0.88, 0.62), 1, "Mat_OliveLeafA", rot_euler=(0.18, 0.08, 2.0))
    mb.add_icosphere((0.08, -0.05, 3.45), (1.28, 1.10, 0.72), 1, "Mat_OliveLeafB", rot_euler=(-0.06, 0.09, 0.7))
    return mb.finalize()


def build_tree_pine(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Twin Peaks Douglas fir with 4 asymmetric drooping jagged needle tiers (base z=0, height ~6.8m)."""
    mb = MeshBuilder("TreePine", [mats["pine_bark"], mats["pine_leaf_a"], mats["pine_leaf_b"]])
    mb.add_cylinder((0.0, 0.0, 1.15), 0.28, 0.14, 2.30, 7, "Mat_PineBark")
    mb.add_cylinder((0.04, 0.02, 3.30), 0.15, 0.06, 2.20, 6, "Mat_PineBark")
    tiers = [
        ((0.0, 0.0, 2.55), 1.95, 0.28, 1.75, 0.0, "Mat_PineLeafA"),
        ((0.05, -0.04, 3.68), 1.56, 0.22, 1.65, 0.42, "Mat_PineLeafB"),
        ((0.02, 0.06, 4.78), 1.16, 0.15, 1.52, 0.90, "Mat_PineLeafA"),
        ((0.06, 0.02, 5.88), 0.74, 0.04, 1.62, 1.35, "Mat_PineLeafB"),
    ]
    for pos, r1, r2, h, rz, mat_n in tiers:
        mb.add_cylinder(pos, r1, r2, h, 7, mat_n, rot_euler=(0.03, -0.02, rz))
    return mb.finalize()


def build_tree_cypress(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Tall Mediterranean coastal cypress spire (base z=0, height ~7.2m)."""
    mb = MeshBuilder("TreeCypress", [mats["pine_bark"], mats["cypress_leaf"], mats["pine_leaf_b"]])
    mb.add_cylinder((0.0, 0.0, 0.75), 0.16, 0.11, 1.50, 6, "Mat_PineBark")
    mb.add_cylinder((0.0, 0.0, 2.45), 0.72, 0.62, 2.20, 7, "Mat_CypressLeaf")
    mb.add_cylinder((0.02, -0.01, 4.30), 0.64, 0.42, 2.40, 7, "Mat_PineLeafB", rot_euler=(0.0, 0.0, 0.45))
    mb.add_cylinder((0.03, 0.01, 6.10), 0.42, 0.04, 2.10, 7, "Mat_CypressLeaf", rot_euler=(0.0, 0.0, 0.92))
    return mb.finalize()


def build_stone_cottage(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Whitewashed Aegean coastal stone cottage with -0.6m foundation skirt for hillside grounding."""
    mb = MeshBuilder(
        "StoneCottage",
        [mats["stone_wall"], mats["stone_base"], mats["terracotta"], mats["wood_dark"], mats["shutter_teal"], mats["window_glow"]],
    )
    # Dark stone foundation skirt (extends to z=-0.6 so slopes never expose air gaps!)
    mb.add_box((0.0, 0.0, -0.15), (5.6, 4.6, 0.90), "Mat_StoneBase")
    # Whitewashed plaster walls
    mb.add_box((0.0, 0.0, 1.95), (5.4, 4.4, 3.30), "Mat_StoneWall", bevel_width=0.04)
    # Pitched overhanging terracotta gable roof (2 angled slabs + gable triangle walls)
    mb.add_box((0.0, 1.24, 4.18), (6.0, 2.90, 0.24), "Mat_Terracotta", rot_euler=(-0.44, 0.0, 0.0))
    mb.add_box((0.0, -1.24, 4.18), (6.0, 2.90, 0.24), "Mat_Terracotta", rot_euler=(0.44, 0.0, 0.0))
    mb.add_box((0.0, 0.0, 4.78), (6.02, 0.34, 0.22), "Mat_Terracotta")
    # Gable filler wedges tucked cleanly underneath the pitched terracotta roof
    for sx in (-2.56, 2.56):
        mb.add_box((sx, 0.0, 3.72), (0.28, 2.75, 0.56), "Mat_StoneWall")
        mb.add_box((sx, 0.0, 4.08), (0.28, 1.25, 0.44), "Mat_StoneWall")
    # Stone chimney rising cleanly from roof
    mb.add_box((1.75, -0.75, 4.95), (0.68, 0.68, 1.85), "Mat_StoneBase")
    mb.add_box((1.75, -0.75, 5.92), (0.82, 0.82, 0.16), "Mat_Terracotta")
    # Front timber door + stone step (facing +Y -> Godot -Z or rotated as needed)
    mb.add_box((-0.95, 2.24, 1.15), (0.98, 0.14, 1.95), "Mat_WoodDark")
    mb.add_box((-0.95, 2.48, 0.16), (1.30, 0.55, 0.32), "Mat_StoneBase")
    # Glowing windows + teal shutters on front and rear walls
    for sy in (-1.0, 1.0):
        wx_list = [1.05] if sy > 0 else [-1.1, 1.1]
        for wx in wx_list:
            mb.add_box((wx, sy * 2.22, 2.02), (0.94, 0.12, 1.02), "Mat_WindowGlow")
            mb.add_box((wx - 0.62, sy * 2.24, 2.02), (0.28, 0.08, 1.04), "Mat_ShutterTeal")
            mb.add_box((wx + 0.62, sy * 2.24, 2.02), (0.28, 0.08, 1.04), "Mat_ShutterTeal")
    return mb.finalize()


def tri_count(obj: bpy.types.Object) -> int:
    deps = bpy.context.evaluated_depsgraph_get()
    eval_obj = obj.evaluated_get(deps)
    mesh = eval_obj.to_mesh()
    mesh.calc_loop_triangles()
    count = len(mesh.loop_triangles)
    eval_obj.to_mesh_clear()
    return count


def export_glb_single(obj: bpy.types.Object, filepath: str) -> None:
    os.makedirs(os.path.dirname(filepath), exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    saved_loc = obj.location.copy()
    obj.location = Vector((0.0, 0.0, 0.0))
    bpy.ops.export_scene.gltf(
        filepath=filepath,
        export_format="GLB",
        use_selection=True,
        export_apply=True,
        export_yup=True,
        export_texcoords=True,
        export_normals=True,
        export_materials="EXPORT",
    )
    obj.location = saved_loc
    print(f"[EXPORT_GLB] {filepath} tris={tri_count(obj)}")


def render_audit_sheet(out_path: str) -> None:
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 20
    scene.cycles.use_denoising = False
    scene.render.resolution_x = 640
    scene.render.resolution_y = 360
    scene.render.image_settings.file_format = "PNG"

    world = bpy.data.worlds.new("PackAuditWorld")
    scene.world = world
    world.use_nodes = True
    bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = (0.76, 0.80, 0.82, 1.0)
    bg.inputs["Strength"].default_value = 0.9

    floor_bm = bmesh.new()
    bmesh.ops.create_grid(floor_bm, x_segments=1, y_segments=1, size=24.0)
    floor_mesh = bpy.data.meshes.new("PackFloor")
    floor_bm.to_mesh(floor_mesh)
    floor_bm.free()
    floor_obj = bpy.data.objects.new("PackFloor", floor_mesh)
    bpy.context.collection.objects.link(floor_obj)
    floor_obj.data.materials.append(make_material("Mat_PackFloor", (0.56, 0.54, 0.49, 1.0), roughness=0.94))

    sun_data = bpy.data.lights.new("PackSun", type="SUN")
    sun_data.energy = 3.0
    sun_data.color = (1.0, 0.94, 0.84)
    sun_obj = bpy.data.objects.new("PackSun", sun_data)
    sun_obj.rotation_euler = (math.radians(48.0), math.radians(14.0), math.radians(36.0))
    bpy.context.collection.objects.link(sun_obj)

    cam_data = bpy.data.cameras.new("PackCam")
    cam_data.lens = 40.0
    cam_obj = bpy.data.objects.new("PackCam", cam_data)
    bpy.context.collection.objects.link(cam_obj)
    scene.camera = cam_obj

    views = [
        ("pump", Vector((2.2, 3.2, 1.55)), Vector((0.0, 0.0, 0.95))),
        ("crates", Vector((4.8, 3.6, 1.85)), Vector((4.6, 0.0, 0.52))),
        ("trees", Vector((12.0, 11.2, 4.2)), Vector((12.0, 0.0, 3.2))),
        ("cottage", Vector((22.0, 10.6, 4.0)), Vector((21.5, 0.0, 2.3))),
    ]
    tmp_paths: list[str] = []
    for label, pos, target in views:
        cam_obj.location = pos
        cam_obj.rotation_euler = (target - pos).to_track_quat("-Z", "Y").to_euler()
        tmp_png = os.path.join(AUDIT_DIR, f"_tmp_pack1_{label}.png")
        scene.render.filepath = tmp_png
        bpy.ops.render.render(write_still=True)
        tmp_paths.append(tmp_png)

    w, h = 640, 360
    sheet = bpy.data.images.new("Pack1AuditSheet", width=w * 2, height=h * 2, alpha=False)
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
    for o in (floor_obj, sun_obj, cam_obj):
        bpy.data.objects.remove(o, do_unlink=True)
    print(f"[AUDIT_SHEET] {out_path}")


def main() -> None:
    clear_scene()
    mats = create_materials()

    assets = [
        (build_fuel_pump(mats), "fuel_pump.glb", Vector((0.0, 0.0, 0.0))),
        (build_cargo_crate_standard(mats), "cargo_crate_standard.glb", Vector((3.2, 0.0, 0.50))),
        (build_cargo_crate_heavy(mats), "cargo_crate_heavy.glb", Vector((4.6, 0.0, 0.50))),
        (build_cargo_crate_fragile(mats), "cargo_crate_fragile.glb", Vector((6.0, 0.0, 0.50))),
        (build_tree_olive(mats), "tree_olive.glb", Vector((9.5, 0.0, 0.0))),
        (build_tree_pine(mats), "tree_pine.glb", Vector((12.4, 0.0, 0.0))),
        (build_tree_cypress(mats), "tree_cypress.glb", Vector((15.0, 0.0, 0.0))),
        (build_stone_cottage(mats), "stone_cottage.glb", Vector((21.5, 0.0, 0.0))),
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
