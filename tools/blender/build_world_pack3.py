"""
Coastline '94 — Blender 5.3 World Asset Pack 3 (Hero Landmarks & Roadside Structures)
Exports 9 crisp retro low-poly glTF 2.0 (.glb) assets into assets/models/:
  - gas_canopy.glb       (base z=0, 4 pillars at x=±3.1, y=±4.5, fascia x∈[-3.73..+3.73])
  - motel_building.glb   (base z=0, footprint x∈[-3.25..+3.25], y∈[-8.0..+8.0], front -X)
  - motel_neon_sign.glb  (base z=0, front -Y -> Godot +Z, sign cabinet centered z=6.25)
  - timber_mill.glb      (base z=0, footprint x∈[-3.75..+3.75], y∈[-8.25..+8.25], front -X)
  - log_stack.glb        (base z=0, 6 strapped pine logs along Y length 5.4..5.9m)
  - lighthouse_tower.glb (base z=0, open lantern bay z=16.3..18.35 for BeaconRotor at y=17.3)
  - coffee_kiosk.glb     (base z=0, front -Y -> Godot +Z, 2.1 x 1.55 x 2.55m)
  - stone_well.glb       (base z=0, 10-sided stone drum + pitched terracotta mini-roof)
  - harbor_tavern.glb    (base z=0, footprint x∈[-3.4..+3.4], y∈[-6.5..+6.5], front -X)
Saves assets/blender/coastline94_world_pack3.blend and renders two 2x2 Cycles audit sheets.
"""

import math
import os

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

PROJECT_ROOT = r"c:\Users\mehme\OneDrive\Documents\GodotYeniDeneme\coastline-94"
BLEND_PATH = os.path.join(PROJECT_ROOT, "assets", "blender", "coastline94_world_pack3.blend")
MODELS_DIR = os.path.join(PROJECT_ROOT, "assets", "models")
AUDIT_DIR = r"C:\Users\mehme\.gemini\antigravity\brain\57001c5e-58aa-4289-bbbf-5ad0682b4b35\scratch"
AUDIT_PNG_A = os.path.join(AUDIT_DIR, "blender_world_pack3_audit_a.png")
AUDIT_PNG_B = os.path.join(AUDIT_DIR, "blender_world_pack3_audit_b.png")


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
        "stone_cream": make_material("Mat_StoneCream", (0.87, 0.82, 0.73, 1.0), roughness=0.90),
        "stone_dark": make_material("Mat_StoneDark", (0.50, 0.48, 0.44, 1.0), roughness=0.94),
        "concrete": make_material("Mat_Concrete", (0.64, 0.62, 0.58, 1.0), roughness=0.92),
        "teal": make_material("Mat_Teal", (0.14, 0.44, 0.46, 1.0), roughness=0.62, metallic=0.08),
        "aegean_blue": make_material("Mat_AegeanBlue", (0.18, 0.42, 0.66, 1.0), roughness=0.68),
        "terracotta": make_material("Mat_Terracotta", (0.72, 0.34, 0.22, 1.0), roughness=0.84),
        "crimson": make_material("Mat_Crimson", (0.76, 0.19, 0.16, 1.0), roughness=0.66),
        "pine_green": make_material("Mat_PineGreen", (0.18, 0.33, 0.24, 1.0), roughness=0.78),
        "safety_yellow": make_material("Mat_SafetyYellow", (0.90, 0.68, 0.16, 1.0), roughness=0.58),
        "wood_cedar": make_material("Mat_WoodCedar", (0.58, 0.39, 0.23, 1.0), roughness=0.88),
        "wood_dark": make_material("Mat_WoodDark", (0.31, 0.21, 0.14, 1.0), roughness=0.92),
        "wood_cut": make_material("Mat_WoodCut", (0.80, 0.67, 0.46, 1.0), roughness=0.88),
        "shingle": make_material("Mat_Shingle", (0.24, 0.20, 0.18, 1.0), roughness=0.94),
        "metal_dark": make_material("Mat_MetalDark", (0.19, 0.20, 0.22, 1.0), roughness=0.56, metallic=0.58),
        "roof_metal": make_material("Mat_RoofMetal", (0.38, 0.41, 0.43, 1.0), roughness=0.64, metallic=0.42),
        "brick": make_material("Mat_Brick", (0.56, 0.25, 0.19, 1.0), roughness=0.92),
        "chrome": make_material("Mat_Chrome", (0.80, 0.82, 0.84, 1.0), roughness=0.26, metallic=0.86),
        "brass": make_material("Mat_Brass", (0.80, 0.64, 0.28, 1.0), roughness=0.34, metallic=0.78),
        "chalk": make_material("Mat_Chalk", (0.14, 0.16, 0.15, 1.0), roughness=0.92),
        "water_dark": make_material("Mat_WaterDark", (0.09, 0.19, 0.23, 1.0), roughness=0.16, metallic=0.05),
        "window_glow": make_material(
            "Mat_WindowGlow",
            (1.0, 0.86, 0.56, 1.0),
            roughness=0.24,
            emission_color=(1.0, 0.78, 0.42, 1.0),
            emission_strength=1.7,
        ),
        "light_panel": make_material(
            "Mat_LightPanel",
            (1.0, 0.95, 0.80, 1.0),
            roughness=0.22,
            emission_color=(1.0, 0.90, 0.66, 1.0),
            emission_strength=2.2,
        ),
        "neon_red": make_material(
            "Mat_NeonRed",
            (1.0, 0.22, 0.18, 1.0),
            roughness=0.20,
            emission_color=(1.0, 0.20, 0.16, 1.0),
            emission_strength=3.0,
        ),
        "neon_warm": make_material(
            "Mat_NeonWarm",
            (1.0, 0.88, 0.56, 1.0),
            roughness=0.22,
            emission_color=(1.0, 0.82, 0.44, 1.0),
            emission_strength=1.9,
        ),
        "cup_paper": make_material("Mat_CupPaper", (0.93, 0.89, 0.81, 1.0), roughness=0.86),
        "rope": make_material("Mat_Rope", (0.70, 0.58, 0.36, 1.0), roughness=0.96),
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
        cap_mat_name: str | None = None,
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
        if cap_mat_name is None:
            self._assign_mat(faces, mat_name, smooth=smooth)
        else:
            side_faces = [f for f in faces if len(f.verts) == 4]
            cap_faces = [f for f in faces if len(f.verts) != 4]
            self._assign_mat(side_faces, mat_name, smooth=smooth)
            self._assign_mat(cap_faces, cap_mat_name, smooth=False)

    def add_prism_xz(self, pts_xz: list[tuple[float, float]], y0: float, y1: float, mat_name: str) -> None:
        v_a = [self.bm.verts.new((x, y0, z)) for (x, z) in pts_xz]
        v_b = [self.bm.verts.new((x, y1, z)) for (x, z) in pts_xz]
        faces = [self.bm.faces.new(list(reversed(v_a))), self.bm.faces.new(v_b)]
        n = len(pts_xz)
        for i in range(n):
            j = (i + 1) % n
            faces.append(self.bm.faces.new([v_a[i], v_a[j], v_b[j], v_b[i]]))
        self._assign_mat(faces, mat_name, smooth=False)

    def add_prism_yz(self, pts_yz: list[tuple[float, float]], x0: float, x1: float, mat_name: str) -> None:
        v_a = [self.bm.verts.new((x0, y, z)) for (y, z) in pts_yz]
        v_b = [self.bm.verts.new((x1, y, z)) for (y, z) in pts_yz]
        faces = [self.bm.faces.new(v_a), self.bm.faces.new(list(reversed(v_b)))]
        n = len(pts_yz)
        for i in range(n):
            j = (i + 1) % n
            faces.append(self.bm.faces.new([v_a[i], v_a[j], v_b[j], v_b[i]]))
        self._assign_mat(faces, mat_name, smooth=False)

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


def build_gas_canopy(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Körfez Benzinlik retro 90s Aegean gas canopy. Left fascia ends at x=-3.73."""
    mb = MeshBuilder(
        "GasCanopy",
        [
            mats["stone_cream"],
            mats["concrete"],
            mats["safety_yellow"],
            mats["teal"],
            mats["metal_dark"],
            mats["roof_metal"],
            mats["light_panel"],
        ],
    )
    # 4 pillars at exact (±3.1, ±4.5) layout
    for sx in (-3.1, 3.1):
        for sy in (-4.5, 4.5):
            mb.add_box((sx, sy, 0.325), (0.58, 0.58, 0.65), "Mat_Concrete", bevel_width=0.025)
            mb.add_box((sx, sy, 0.56), (0.60, 0.60, 0.14), "Mat_SafetyYellow")
            mb.add_box((sx, sy, 2.30), (0.34, 0.34, 3.30), "Mat_StoneCream", bevel_width=0.015)
            # Fluted corner pilasters
            for dx in (-0.16, 0.16):
                mb.add_box((sx + dx, sy, 2.30), (0.05, 0.38, 3.18), "Mat_Concrete")
            mb.add_box((sx, sy, 3.90), (0.54, 0.54, 0.14), "Mat_MetalDark")
            # Diagonal top gussets inward along X and Y
            gx_dir = -1.0 if sx > 0 else 1.0
            gy_dir = -1.0 if sy > 0 else 1.0
            mb.add_strut((sx, sy, 3.32), (sx + gx_dir * 0.58, sy, 3.95), 0.10, 0.10, "Mat_MetalDark")
            mb.add_strut((sx, sy, 3.32), (sx, sy + gy_dir * 0.58, 3.95), 0.10, 0.10, "Mat_MetalDark")

    # Main ceiling soffit & recessed outer fascia (x in [-3.73..+3.73], y in [-5.6..+5.6])
    mb.add_box((0.0, 0.0, 4.30), (7.46, 11.20, 0.64), "Mat_Teal", bevel_width=0.02)
    # Upper & lower cream trim rails wrapping canopy perimeter
    mb.add_box((0.0, 0.0, 3.96), (7.50, 11.24, 0.09), "Mat_StoneCream")
    mb.add_box((0.0, 0.0, 4.62), (7.50, 11.24, 0.10), "Mat_StoneCream")
    # Dark corrugated roof cap
    mb.add_box((0.0, 0.0, 4.71), (7.10, 10.80, 0.09), "Mat_RoofMetal")
    for ry in (-4.4, -2.2, 0.0, 2.2, 4.4):
        mb.add_box((0.0, ry, 4.77), (7.02, 0.16, 0.05), "Mat_MetalDark")

    # Subtle vertical ribs on -X and +X fascia ends (leaving center clear for label)
    for sx in (-3.735, 3.735):
        for ry in (-5.0, -4.2, 4.2, 5.0):
            mb.add_box((sx, ry, 4.30), (0.02, 0.12, 0.56), "Mat_StoneCream")

    # Under-canopy recessed coffers + 4 warm emissive light strips
    for lx in (-1.55, 1.55):
        for ly in (-2.75, 2.75):
            mb.add_box((lx, ly, 3.95), (1.35, 2.35, 0.06), "Mat_MetalDark")
            mb.add_box((lx, ly, 3.91), (1.16, 2.12, 0.04), "Mat_LightPanel")

    # Subtle overhead vintage signboard bracket backing on -X side (behind Label3D at -3.86)
    mb.add_box((-3.75, 0.0, 4.30), (0.04, 6.20, 0.44), "Mat_Teal")
    return mb.finalize()


def build_motel_building(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Twin Peaks Pinecrest Motel lodge. Footprint x∈[-3.25..+3.25], y∈[-8.0..+8.0], front -X."""
    mb = MeshBuilder(
        "MotelBuilding",
        [
            mats["stone_dark"],
            mats["stone_cream"],
            mats["wood_cedar"],
            mats["wood_dark"],
            mats["shingle"],
            mats["pine_green"],
            mats["window_glow"],
            mats["brass"],
            mats["light_panel"],
        ],
    )
    # Stone foundation plinth (tucked slightly inside -X wall so doors stand cleanly on porch deck)
    mb.add_box((0.04, 0.0, 0.24), (6.46, 16.08, 0.48), "Mat_StoneDark")
    # Cedar lower wainscot (reaches porch deck z=0.16) + cream stucco upper walls
    mb.add_box((0.0, 0.0, 1.00), (6.50, 16.00, 1.68), "Mat_WoodCedar")
    mb.add_box((0.0, 0.0, 2.72), (6.50, 16.00, 1.76), "Mat_StoneCream")
    # Corner timber trim boards
    for sx in (-3.25, 3.25):
        for sy in (-7.98, 7.98):
            mb.add_box((sx, sy, 2.02), (0.14, 0.14, 3.16), "Mat_WoodDark")
    # Horizontal belt rail
    mb.add_box((0.0, 0.0, 1.84), (6.58, 16.08, 0.09), "Mat_WoodDark")

    # Pitched dark-shingle gable roof (z = 3.55..5.65)
    gable_pts = [(-3.26, 3.55), (3.26, 3.55), (0.0, 5.55)]
    mb.add_prism_xz(gable_pts, -7.99, 7.99, "Mat_WoodCedar")
    mb.add_box((-1.88, 0.0, 4.55), (4.20, 16.85, 0.16), "Mat_Shingle", rot_euler=(0.0, -0.54, 0.0), bevel_width=0.015)
    mb.add_box((1.88, 0.0, 4.55), (4.20, 16.85, 0.16), "Mat_Shingle", rot_euler=(0.0, 0.54, 0.0), bevel_width=0.015)
    mb.add_box((0.0, 0.0, 5.66), (0.28, 16.90, 0.16), "Mat_WoodDark")

    # Stone chimney
    mb.add_box((1.8, -4.2, 5.50), (1.05, 1.05, 2.65), "Mat_StoneDark", bevel_width=0.02)
    mb.add_box((1.8, -4.2, 6.88), (1.22, 1.22, 0.18), "Mat_StoneCream")

    # Front (-X) overhanging timber porch roof (x=-4.60..-3.20, z=3.00..3.45)
    mb.add_box((-3.92, 0.0, 3.22), (1.50, 16.40, 0.14), "Mat_Shingle", rot_euler=(0.0, -0.18, 0.0))
    mb.add_box((-4.60, 0.0, 3.06), (0.10, 16.44, 0.18), "Mat_WoodDark")
    # Timber porch walkway deck slightly raised
    mb.add_box((-3.92, 0.0, 0.09), (1.42, 16.20, 0.18), "Mat_WoodDark")
    # Porch posts positioned clear of MotelDoor (by=+5.8) and room doors
    for py in (-7.5, -4.5, -1.0, 2.6, 7.2):
        mb.add_box((-4.40, py, 1.60), (0.15, 0.15, 2.95), "Mat_WoodDark", bevel_width=0.01)
        mb.add_box((-4.40, py, 0.24), (0.24, 0.24, 0.16), "Mat_StoneDark")
        mb.add_strut((-4.40, py, 2.55), (-4.05, py, 3.05), 0.07, 0.07, "Mat_WoodDark")

    # 4 warm glowing curtained windows with pine-green shutters on -X facade
    for wy in (-5.4, -1.9, 1.6, 3.6):
        mb.add_box((-3.27, wy, 2.12), (0.08, 1.32, 1.18), "Mat_WindowGlow")
        mb.add_box((-3.30, wy, 2.12), (0.04, 0.06, 1.22), "Mat_WoodDark")
        mb.add_box((-3.30, wy, 2.12), (0.04, 1.36, 0.06), "Mat_WoodDark")
        mb.add_box((-3.32, wy, 1.50), (0.14, 1.48, 0.08), "Mat_WoodDark")
        for sy_off in (-0.82, 0.82):
            mb.add_box((-3.28, wy + sy_off, 2.12), (0.05, 0.26, 1.16), "Mat_PineGreen")

    # 3 guest room doors with brass plaques (standing cleanly above porch deck z=0.18)
    for dy in (-6.8, -3.3, 0.2):
        mb.add_box((-3.26, dy, 1.26), (0.07, 0.96, 2.16), "Mat_PineGreen")
        mb.add_box((-3.30, dy - 0.49, 1.26), (0.07, 0.08, 2.24), "Mat_WoodDark")
        mb.add_box((-3.30, dy + 0.49, 1.26), (0.07, 0.08, 2.24), "Mat_WoodDark")
        mb.add_box((-3.30, dy, 2.38), (0.09, 1.08, 0.10), "Mat_WoodDark")
        mb.add_box((-3.32, dy + 0.30, 1.18), (0.04, 0.08, 0.08), "Mat_Brass")
        mb.add_box((-3.31, dy, 1.88), (0.03, 0.16, 0.10), "Mat_Brass")

    # Decorative framed doorway surround flush with -X at by=+5.8 for Godot MotelDoor
    mb.add_box((-3.27, 5.8 - 0.72, 1.28), (0.10, 0.14, 2.40), "Mat_WoodDark")
    mb.add_box((-3.27, 5.8 + 0.72, 1.28), (0.10, 0.14, 2.40), "Mat_WoodDark")
    mb.add_box((-3.29, 5.8, 2.50), (0.14, 1.62, 0.18), "Mat_WoodDark")
    # Warm porch sconce above MotelDoor
    mb.add_box((-3.36, 5.8, 2.74), (0.16, 0.20, 0.18), "Mat_LightPanel")
    mb.add_box((-3.34, 5.8, 2.86), (0.20, 0.24, 0.06), "Mat_WoodDark")

    # 2 side windows on south (-Y) gable wall facing approaching road
    for wx in (-1.2, 1.2):
        mb.add_box((wx, -8.02, 2.12), (1.10, 0.08, 1.08), "Mat_WindowGlow")
        mb.add_box((wx, -8.05, 1.54), (1.22, 0.14, 0.08), "Mat_WoodDark")
    return mb.finalize()


def build_motel_neon_sign(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Iconic 90s Twin Peaks Pinecrest Motel neon pylon sign. Front faces -Y (Godot +Z)."""
    mb = MeshBuilder(
        "MotelNeonSign",
        [
            mats["concrete"],
            mats["metal_dark"],
            mats["stone_cream"],
            mats["crimson"],
            mats["neon_red"],
            mats["neon_warm"],
            mats["chrome"],
        ],
    )
    # Concrete footing plinth
    mb.add_box((0.0, 0.0, 0.225), (3.60, 0.90, 0.45), "Mat_Concrete", bevel_width=0.03)
    # Twin steel pylon posts + X-bracing struts
    for sx in (-1.40, 1.40):
        mb.add_box((sx, 0.0, 3.05), (0.22, 0.22, 5.20), "Mat_MetalDark", bevel_width=0.015)
        mb.add_box((sx, 0.0, 0.52), (0.36, 0.36, 0.14), "Mat_MetalDark")
    for z0, z1 in ((1.0, 2.4), (2.4, 3.8)):
        mb.add_strut((-1.32, 0.0, z0), (1.32, 0.0, z1), 0.07, 0.07, "Mat_MetalDark")
        mb.add_strut((1.32, 0.0, z0), (-1.32, 0.0, z1), 0.07, 0.07, "Mat_MetalDark")
    mb.add_box((0.0, 0.0, 3.82), (2.96, 0.14, 0.12), "Mat_MetalDark")

    # Main beveled dark-steel neon cabinet centered at z=6.25 (backing at by=-0.20, rim at -0.24)
    mb.add_box((0.0, 0.0, 6.25), (5.00, 0.40, 1.55), "Mat_MetalDark", bevel_width=0.03)
    # Dark-crimson recessed backing panel inside front neon frame (high contrast for Label3D)
    mb.add_box((0.0, -0.205, 6.25), (4.56, 0.02, 1.12), "Mat_Crimson")
    mb.add_box((0.0, 0.205, 6.25), (4.56, 0.02, 1.12), "Mat_StoneCream")
    # Glowing crimson neon border tubes proud on front & back
    for sy in (-0.23, 0.23):
        mb.add_box((0.0, sy, 6.91), (4.76, 0.05, 0.09), "Mat_NeonRed")
        mb.add_box((0.0, sy, 5.59), (4.76, 0.05, 0.09), "Mat_NeonRed")
        mb.add_box((-2.34, sy, 6.25), (0.09, 0.05, 1.38), "Mat_NeonRed")
        mb.add_box((2.34, sy, 6.25), (0.09, 0.05, 1.38), "Mat_NeonRed")

    # Vintage diamond/star crown finial atop cabinet
    mb.add_box((0.0, 0.0, 7.12), (0.14, 0.14, 0.30), "Mat_Chrome")
    mb.add_box((0.0, 0.0, 7.45), (0.58, 0.14, 0.58), "Mat_NeonWarm", rot_euler=(0.0, math.pi * 0.25, 0.0))
    mb.add_box((0.0, -0.09, 7.45), (0.34, 0.04, 0.34), "Mat_NeonRed", rot_euler=(0.0, math.pi * 0.25, 0.0))

    # Smaller suspended "VACANCY" neon box underneath
    mb.add_strut((-0.95, 0.0, 5.20), (-0.95, 0.0, 5.50), 0.06, 0.06, "Mat_Chrome")
    mb.add_strut((0.95, 0.0, 5.20), (0.95, 0.0, 5.50), 0.06, 0.06, "Mat_Chrome")
    mb.add_box((0.0, 0.0, 4.95), (2.40, 0.32, 0.52), "Mat_MetalDark", bevel_width=0.02)
    mb.add_box((0.0, -0.17, 4.95), (2.18, 0.03, 0.32), "Mat_NeonWarm")
    mb.add_box((0.0, 0.17, 4.95), (2.18, 0.03, 0.32), "Mat_NeonWarm")
    return mb.finalize()


def build_timber_mill(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Kereste Deposu rustic saw-mill barn. Footprint x∈[-3.75..+3.75], y∈[-8.25..+8.25]."""
    mb = MeshBuilder(
        "TimberMill",
        [
            mats["concrete"],
            mats["wood_cedar"],
            mats["wood_dark"],
            mats["roof_metal"],
            mats["metal_dark"],
            mats["brick"],
            mats["stone_cream"],
            mats["window_glow"],
            mats["safety_yellow"],
        ],
    )
    # Concrete/timber sill
    mb.add_box((0.0, 0.0, 0.225), (7.62, 16.62, 0.45), "Mat_Concrete")
    # Vertical weathered plank barn body
    mb.add_box((0.0, 0.0, 2.525), (7.50, 16.50, 4.15), "Mat_WoodCedar")
    # External timber buttresses along side walls
    for by in (-7.9, -4.0, 0.0, 4.0, 7.9):
        for sx in (-3.80, 3.80):
            if sx < 0 and abs(by) < 3.5:
                continue
            mb.add_box((sx, by, 2.50), (0.18, 0.24, 4.15), "Mat_WoodDark")

    # Pitched corrugated weathered-metal gable roof (z=4.5..7.2)
    gable_pts = [(-3.76, 4.55), (3.76, 4.55), (0.0, 7.10)]
    mb.add_prism_xz(gable_pts, -8.24, 8.24, "Mat_WoodCedar")
    mb.add_box((-2.15, 0.0, 5.85), (4.85, 17.30, 0.16), "Mat_RoofMetal", rot_euler=(0.0, -0.58, 0.0))
    mb.add_box((2.15, 0.0, 5.85), (4.85, 17.30, 0.16), "Mat_RoofMetal", rot_euler=(0.0, 0.58, 0.0))

    # Raised clerestory ridge monitor
    mb.add_box((0.0, 0.0, 7.25), (1.70, 9.60, 0.72), "Mat_WoodDark")
    mb.add_box((0.0, 0.0, 7.66), (2.05, 10.0, 0.12), "Mat_RoofMetal")
    for sy in (-3.4, -1.1, 1.1, 3.4):
        mb.add_box((-0.87, sy, 7.26), (0.04, 1.45, 0.34), "Mat_WindowGlow")
        mb.add_box((0.87, sy, 7.26), (0.04, 1.45, 0.34), "Mat_WindowGlow")

    # Tall tapered brick-and-iron smokestack
    mb.add_box((2.6, 6.5, 0.90), (1.45, 1.45, 1.80), "Mat_Concrete")
    mb.add_cylinder((2.6, 6.5, 6.50), 0.62, 0.42, 9.40, 8, "Mat_Brick")
    mb.add_cylinder((2.6, 6.5, 11.15), 0.52, 0.48, 0.25, 8, "Mat_MetalDark")
    for hz in (4.5, 7.5, 10.2):
        mb.add_cylinder((2.6, 6.5, hz), 0.58 - (hz - 4.5) * 0.02, 0.58 - (hz - 4.5) * 0.02, 0.14, 8, "Mat_MetalDark")

    # Wide recessed dark loading bay on -X facade (by in [-3.6..+3.6], z=0..3.1) with rolling slats
    mb.add_box((-3.77, 0.0, 1.56), (0.10, 7.20, 3.06), "Mat_MetalDark")
    for sz in (0.62, 1.24, 1.86, 2.48):
        mb.add_box((-3.83, 0.0, sz), (0.03, 7.08, 0.05), "Mat_RoofMetal")
    mb.add_box((-3.82, -3.65, 1.58), (0.22, 0.22, 3.16), "Mat_WoodDark")
    mb.add_box((-3.82, 3.65, 1.58), (0.22, 0.22, 3.16), "Mat_WoodDark")
    mb.add_box((-3.82, 0.0, 3.16), (0.24, 7.52, 0.22), "Mat_WoodDark")
    # Protruding steel hoist I-beam
    mb.add_box((-4.45, 0.0, 3.35), (1.55, 0.18, 0.22), "Mat_SafetyYellow")
    mb.add_strut((-3.80, 0.0, 2.75), (-4.75, 0.0, 3.30), 0.08, 0.08, "Mat_MetalDark")

    # Flat cream fascia signboard strip at bx=-3.78, z=3.90 (proud label at -3.90)
    mb.add_box((-3.78, 0.0, 3.90), (0.04, 5.80, 0.62), "Mat_StoneCream")
    # 2 warm glowing loft windows flanking loading bay
    for wy in (-5.8, 5.8):
        mb.add_box((-3.77, wy, 2.70), (0.08, 1.60, 1.20), "Mat_WindowGlow")
        mb.add_box((-3.81, wy, 2.70), (0.04, 0.07, 1.24), "Mat_WoodDark")
        mb.add_box((-3.81, wy, 2.70), (0.04, 1.64, 0.07), "Mat_WoodDark")
    return mb.finalize()


def build_log_stack(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Strapped pyramid of 6 octagonal pine logs along Y (length 5.4..5.9m)."""
    mb = MeshBuilder(
        "LogStack",
        [mats["wood_dark"], mats["wood_cut"], mats["metal_dark"]],
    )
    # Two ground sleepers & four vertical side chock stakes
    for sy in (-2.0, 2.0):
        mb.add_box((0.0, sy, 0.09), (3.10, 0.22, 0.18), "Mat_WoodDark")
        for sx in (-1.48, 1.48):
            mb.add_box((sx, sy, 0.68), (0.12, 0.14, 1.18), "Mat_MetalDark")

    # 3 bottom, 2 middle, 1 top logs
    log_specs = [
        (-0.88, 0.0, 0.56, 0.39, 5.75),
        (0.0, 0.08, 0.56, 0.40, 5.90),
        (0.88, -0.06, 0.56, 0.38, 5.60),
        (-0.44, 0.05, 1.22, 0.38, 5.65),
        (0.44, -0.04, 1.22, 0.39, 5.80),
        (0.0, 0.02, 1.88, 0.39, 5.50),
    ]
    for lx, ly, lz, rad, length in log_specs:
        mb.add_cylinder(
            (lx, ly, lz),
            rad,
            rad * 0.96,
            length,
            8,
            "Mat_WoodDark",
            cap_mat_name="Mat_WoodCut",
            rot_euler=(math.pi * 0.5, 0.0, 0.0),
        )
    # Iron strapping bands hugging outside of log pyramid cleanly
    for sy in (-1.45, 1.45):
        mb.add_strut((-1.32, sy, 0.36), (-0.18, sy, 2.34), 0.06, 0.09, "Mat_MetalDark")
        mb.add_strut((1.32, sy, 0.36), (0.18, sy, 2.34), 0.06, 0.09, "Mat_MetalDark")
        mb.add_box((0.0, sy, 2.34), (0.42, 0.09, 0.06), "Mat_MetalDark")
        mb.add_box((0.0, sy, 0.22), (2.68, 0.09, 0.06), "Mat_MetalDark")
    return mb.finalize()


def build_lighthouse_tower(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Striped Aegean lighthouse tower. Leaves z=16.3..18.35 open radially for BeaconRotor."""
    mb = MeshBuilder(
        "LighthouseTower",
        [
            mats["stone_dark"],
            mats["stone_cream"],
            mats["crimson"],
            mats["metal_dark"],
            mats["wood_dark"],
            mats["brass"],
            mats["window_glow"],
        ],
    )
    # Stepped octagonal stone plinth (0..1.4m)
    mb.add_cylinder((0.0, 0.0, 0.38), 2.95, 2.86, 0.76, 8, "Mat_StoneDark")
    mb.add_cylinder((0.0, 0.0, 1.08), 2.74, 2.65, 0.66, 12, "Mat_StoneDark")

    # 5 alternating whitewashed-stone & crimson-red shaft bands (1.4..15.8m)
    band_h = 2.88
    for i in range(5):
        z0 = 1.40 + float(i) * band_h
        z1 = z0 + band_h
        r0 = 2.60 - (2.60 - 1.58) * (float(i) / 5.0)
        r1 = 2.60 - (2.60 - 1.58) * (float(i + 1) / 5.0)
        mname = "Mat_Crimson" if i % 2 == 1 else "Mat_StoneCream"
        mb.add_cylinder((0.0, 0.0, (z0 + z1) * 0.5), r0, r1, band_h, 12, mname)
        if i > 0:
            mb.add_cylinder((0.0, 0.0, z0), r0 + 0.05, r0 + 0.05, 0.14, 12, "Mat_StoneDark")

    # Arched coastal entrance porch facing Blender -Y (Godot +Z)
    mb.add_box((0.0, -2.55, 1.32), (1.72, 1.40, 2.64), "Mat_StoneCream", bevel_width=0.02)
    mb.add_box((0.0, -2.55, 2.72), (1.92, 1.58, 0.22), "Mat_Crimson")
    mb.add_box((0.0, -3.26, 1.06), (0.94, 0.08, 1.98), "Mat_WoodDark")
    mb.add_box((0.0, -3.40, 0.14), (1.68, 0.42, 0.28), "Mat_StoneDark")
    mb.add_box((0.72, -3.32, 1.72), (0.14, 0.14, 0.22), "Mat_WindowGlow")

    # 3 brass-rimmed glowing portholes climbing the tower
    for idx, pz in enumerate((5.4, 9.4, 13.0)):
        ang = math.radians(-90.0 + idx * 55.0)
        t = (pz - 1.40) / (15.80 - 1.40)
        rad = 2.60 - (2.60 - 1.58) * t
        px = math.cos(ang) * (rad + 0.02)
        py = math.sin(ang) * (rad + 0.02)
        rot = (0.0, math.pi * 0.5, ang)
        mb.add_cylinder((px, py, pz), 0.34, 0.34, 0.12, 8, "Mat_Brass", rot_euler=rot)
        mb.add_cylinder((px + math.cos(ang) * 0.03, py + math.sin(ang) * 0.03, pz), 0.23, 0.23, 0.12, 8, "Mat_WindowGlow", rot_euler=rot)

    # Corbelled gallery deck (15.8..16.25)
    mb.add_cylinder((0.0, 0.0, 15.86), 1.66, 2.28, 0.32, 12, "Mat_StoneDark")
    mb.add_cylinder((0.0, 0.0, 16.14), 2.30, 2.30, 0.22, 12, "Mat_MetalDark")
    # 12 railing posts & top handrail ring (z=16.25..17.15, r=2.20)
    for i in range(12):
        a0 = (float(i) / 12.0) * math.tau
        a1 = (float(i + 1) / 12.0) * math.tau
        p0 = (math.cos(a0) * 2.18, math.sin(a0) * 2.18, 16.25)
        p1 = (math.cos(a0) * 2.18, math.sin(a0) * 2.18, 17.15)
        p2 = (math.cos(a1) * 2.18, math.sin(a1) * 2.18, 17.15)
        mb.add_strut(p0, p1, 0.06, 0.06, "Mat_MetalDark")
        mb.add_strut(p1, p2, 0.06, 0.06, "Mat_MetalDark")

    # 6 thin vertical iron lantern mullions at r=1.52 (leaves BeaconRotor r=1.15 completely open!)
    for i in range(6):
        ang = (float(i) / 6.0) * math.tau + 0.26
        mx = math.cos(ang) * 1.52
        my = math.sin(ang) * 1.52
        mb.add_strut((mx, my, 16.24), (mx, my, 18.38), 0.07, 0.07, "Mat_MetalDark")

    # Conical crimson lantern dome (18.35..20.5) + brass finial & lightning rod
    mb.add_cylinder((0.0, 0.0, 18.42), 1.98, 1.98, 0.18, 12, "Mat_MetalDark")
    mb.add_cylinder((0.0, 0.0, 19.48), 1.95, 0.16, 2.04, 12, "Mat_Crimson")
    mb.add_cylinder((0.0, 0.0, 20.66), 0.24, 0.24, 0.34, 8, "Mat_Brass")
    mb.add_cylinder((0.0, 0.0, 21.12), 0.04, 0.015, 0.62, 6, "Mat_Brass")
    return mb.finalize()


def build_coffee_kiosk(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Cozy roadside coffee stand facing Blender -Y (Godot +Z), 2.1 x 1.55 x 2.55m."""
    mb = MeshBuilder(
        "CoffeeKiosk",
        [
            mats["teal"],
            mats["wood_cedar"],
            mats["wood_dark"],
            mats["terracotta"],
            mats["stone_cream"],
            mats["shingle"],
            mats["chrome"],
            mats["crimson"],
            mats["cup_paper"],
            mats["chalk"],
            mats["light_panel"],
        ],
    )
    # Lower painted Aegean-teal booth (z=0..1.02)
    mb.add_box((0.0, 0.0, 0.51), (2.10, 1.55, 1.02), "Mat_Teal", bevel_width=0.02)
    mb.add_box((0.0, 0.0, 0.08), (2.16, 1.61, 0.16), "Mat_WoodDark")
    # Front timber slat accent
    for sx in (-0.82, -0.41, 0.0, 0.41, 0.82):
        mb.add_box((sx, -0.785, 0.54), (0.06, 0.03, 0.78), "Mat_WoodDark")
    # Wood serving ledge (protrudes forward to by=-0.95)
    mb.add_box((0.0, -0.82, 1.05), (2.22, 0.42, 0.07), "Mat_WoodCedar", bevel_width=0.01)

    # Rear wall & corner posts framing open front serving window (z=1.02..2.02)
    mb.add_box((0.0, 0.72, 1.58), (2.10, 0.12, 1.14), "Mat_Teal")
    for sx in (-0.98, 0.98):
        mb.add_box((sx, 0.0, 1.58), (0.14, 1.55, 1.14), "Mat_WoodDark")
    # Warm interior back-shelf glow
    mb.add_box((0.0, 0.62, 1.88), (1.76, 0.08, 0.24), "Mat_LightPanel")
    mb.add_box((0.0, 0.46, 1.38), (1.76, 0.28, 0.05), "Mat_WoodCedar")

    # Striped terracotta & cream sloped front awning
    for i in range(7):
        ax = -0.90 + float(i) * 0.30
        mname = "Mat_Terracotta" if i % 2 == 0 else "Mat_StoneCream"
        mb.add_box((ax, -1.06, 2.18), (0.30, 0.78, 0.07), mname, rot_euler=(0.36, 0.0, 0.0))
    # Pitched shingle roof
    mb.add_box((0.0, -0.44, 2.38), (2.36, 1.12, 0.10), "Mat_Shingle", rot_euler=(0.30, 0.0, 0.0))
    mb.add_box((0.0, 0.44, 2.38), (2.36, 1.12, 0.10), "Mat_Shingle", rot_euler=(-0.30, 0.0, 0.0))
    mb.add_box((0.0, 0.0, 2.55), (2.38, 0.18, 0.08), "Mat_WoodDark")

    # Countertop hero props: chrome espresso machine + red accent + cup stacks + chalkboard
    mb.add_box((0.48, -0.35, 1.28), (0.48, 0.36, 0.38), "Mat_Chrome", bevel_width=0.02)
    mb.add_box((0.48, -0.54, 1.34), (0.38, 0.05, 0.18), "Mat_Crimson")
    mb.add_box((0.48, -0.58, 1.18), (0.06, 0.10, 0.06), "Mat_WoodDark")
    for cx, cy, h in ((-0.12, -0.78, 0.22), (-0.28, -0.80, 0.17)):
        mb.add_cylinder((cx, cy, 1.085 + h * 0.5), 0.055, 0.07, h, 8, "Mat_CupPaper")
    # Leaning wood-framed chalkboard menu sign on front-left corner
    mb.add_box((-0.72, -0.82, 1.34), (0.46, 0.04, 0.56), "Mat_WoodDark", rot_euler=(0.18, 0.0, 0.14))
    mb.add_box((-0.72, -0.845, 1.34), (0.38, 0.02, 0.48), "Mat_Chalk", rot_euler=(0.18, 0.0, 0.14))
    return mb.finalize()


def build_stone_well(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Traditional Aegean circular stonework well (Taş Kuyu) with pitched terracotta roof."""
    mb = MeshBuilder(
        "StoneWell",
        [
            mats["stone_dark"],
            mats["stone_cream"],
            mats["water_dark"],
            mats["wood_dark"],
            mats["wood_cedar"],
            mats["terracotta"],
            mats["metal_dark"],
            mats["rope"],
        ],
    )
    # 10-sided stone well drum + coping rim + dark water disc
    mb.add_cylinder((0.0, 0.0, 0.475), 0.96, 0.90, 0.95, 10, "Mat_StoneCream")
    mb.add_cylinder((0.0, 0.0, 0.99), 1.04, 1.04, 0.14, 10, "Mat_StoneDark")
    mb.add_cylinder((0.0, 0.0, 1.06), 0.78, 0.78, 0.03, 10, "Mat_WaterDark")

    # Twin timber posts + knee braces
    for sx in (-0.92, 0.92):
        mb.add_box((sx, 0.0, 1.58), (0.14, 0.14, 1.24), "Mat_WoodDark", bevel_width=0.01)
        mb.add_strut((sx, 0.0, 1.88), (sx * 0.62, 0.0, 2.18), 0.07, 0.07, "Mat_WoodDark")
    # Pitched terracotta mini-roof
    mb.add_box((0.0, -0.44, 2.40), (2.34, 1.08, 0.11), "Mat_Terracotta", rot_euler=(0.56, 0.0, 0.0))
    mb.add_box((0.0, 0.44, 2.40), (2.34, 1.08, 0.11), "Mat_Terracotta", rot_euler=(-0.56, 0.0, 0.0))
    mb.add_box((0.0, 0.0, 2.74), (2.38, 0.18, 0.10), "Mat_WoodDark")

    # Windlass drum, crank handle, rope & bucket on rim
    mb.add_cylinder((0.0, 0.0, 1.58), 0.12, 0.12, 1.72, 8, "Mat_WoodCedar", rot_euler=(0.0, math.pi * 0.5, 0.0))
    mb.add_cylinder((0.0, 0.0, 1.58), 0.145, 0.145, 0.36, 8, "Mat_Rope", rot_euler=(0.0, math.pi * 0.5, 0.0))
    mb.add_strut((0.96, 0.0, 1.58), (1.16, 0.0, 1.58), 0.05, 0.05, "Mat_MetalDark")
    mb.add_strut((1.16, 0.0, 1.58), (1.16, 0.0, 1.86), 0.05, 0.05, "Mat_MetalDark")
    mb.add_strut((1.16, 0.0, 1.86), (1.34, 0.0, 1.86), 0.05, 0.05, "Mat_WoodCedar")
    mb.add_cylinder((0.0, 0.0, 1.32), 0.02, 0.02, 0.52, 6, "Mat_Rope")
    mb.add_cylinder((0.28, -0.78, 1.22), 0.16, 0.19, 0.32, 8, "Mat_WoodCedar")
    mb.add_cylinder((0.28, -0.78, 1.15), 0.175, 0.175, 0.04, 8, "Mat_MetalDark")
    mb.add_cylinder((0.28, -0.78, 1.30), 0.19, 0.19, 0.04, 8, "Mat_MetalDark")
    return mb.finalize()


def build_harbor_tavern(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Eski Liman lime-washed Aegean stone customs/tavern building. Footprint x∈[-3.4..+3.4], y∈[-6.5..+6.5]."""
    mb = MeshBuilder(
        "HarborTavern",
        [
            mats["stone_dark"],
            mats["stone_cream"],
            mats["terracotta"],
            mats["aegean_blue"],
            mats["wood_dark"],
            mats["wood_cedar"],
            mats["window_glow"],
            mats["metal_dark"],
        ],
    )
    # Stone base plinth + lime-washed walls
    mb.add_box((0.0, 0.0, 0.275), (6.88, 13.08, 0.55), "Mat_StoneDark")
    mb.add_box((0.0, 0.0, 2.45), (6.80, 13.00, 3.80), "Mat_StoneCream")
    # Corner stone quoins
    for sx in (-3.39, 3.39):
        for sy in (-6.46, 6.46):
            for qz in (0.95, 1.75, 2.55, 3.35, 4.05):
                mb.add_box((sx, sy, qz), (0.24, 0.24, 0.34), "Mat_StoneDark")

    # Pitched terracotta gable roof (z=4.30..6.25)
    gable_pts = [(-3.40, 4.30), (3.40, 4.30), (0.0, 6.18)]
    mb.add_prism_xz(gable_pts, -6.49, 6.49, "Mat_StoneCream")
    mb.add_box((-1.95, 0.0, 5.26), (4.35, 13.85, 0.18), "Mat_Terracotta", rot_euler=(0.0, -0.50, 0.0))
    mb.add_box((1.95, 0.0, 5.26), (4.35, 13.85, 0.18), "Mat_Terracotta", rot_euler=(0.0, 0.50, 0.0))
    mb.add_box((0.0, 0.0, 6.26), (0.30, 13.90, 0.16), "Mat_StoneCream")

    # Whitewashed chimney
    mb.add_box((1.8, 4.2, 6.25), (0.95, 0.95, 1.85), "Mat_StoneCream", bevel_width=0.02)
    mb.add_box((1.8, 4.2, 7.22), (1.12, 1.12, 0.16), "Mat_Terracotta")

    # Main -X facade: arched double door at y=0 proud of plinth (leaves blank fascia at z=3.1..4.15 for ESKİ LİMAN label)
    mb.add_box((-3.46, 0.0, 1.24), (0.10, 1.56, 2.28), "Mat_WoodDark")
    mb.add_box((-3.52, 0.0, 1.24), (0.04, 0.06, 2.24), "Mat_StoneDark")
    mb.add_box((-3.58, 0.0, 0.12), (0.48, 1.92, 0.24), "Mat_StoneDark")
    mb.add_box((-3.80, 0.0, 2.66), (0.86, 2.35, 0.12), "Mat_Terracotta", rot_euler=(0.0, -0.28, 0.0))
    # 4 warm glowing windows flanked by Aegean-blue shutters
    for wy in (-4.6, -2.5, 2.5, 4.6):
        mb.add_box((-3.42, wy, 2.08), (0.08, 1.18, 1.26), "Mat_WindowGlow")
        mb.add_box((-3.45, wy, 2.08), (0.04, 0.05, 1.26), "Mat_WoodDark")
        mb.add_box((-3.45, wy, 2.08), (0.04, 1.18, 0.05), "Mat_WoodDark")
        mb.add_box((-3.48, wy, 1.40), (0.16, 1.36, 0.10), "Mat_StoneDark")
        for sy_off in (-0.76, 0.76):
            mb.add_box((-3.44, wy + sy_off, 2.08), (0.05, 0.30, 1.26), "Mat_AegeanBlue")

    # Small dockside wooden barrel & crate tucked at corner
    mb.add_cylinder((-3.82, -5.65, 0.44), 0.28, 0.30, 0.86, 8, "Mat_WoodCedar")
    mb.add_cylinder((-3.82, -5.65, 0.22), 0.30, 0.30, 0.05, 8, "Mat_MetalDark")
    mb.add_cylinder((-3.82, -5.65, 0.66), 0.30, 0.30, 0.05, 8, "Mat_MetalDark")
    mb.add_box((-3.78, -4.95, 0.28), (0.56, 0.56, 0.56), "Mat_WoodCedar", bevel_width=0.015)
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

    world = bpy.data.worlds.new("Pack3AuditWorld")
    scene.world = world
    world.use_nodes = True
    bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = (0.76, 0.79, 0.82, 1.0)
    bg.inputs["Strength"].default_value = 0.85

    floor_bm = bmesh.new()
    bmesh.ops.create_grid(floor_bm, x_segments=1, y_segments=1, size=420.0)
    floor_mesh = bpy.data.meshes.new("Pack3Floor")
    floor_bm.to_mesh(floor_mesh)
    floor_bm.free()
    floor_obj = bpy.data.objects.new("Pack3Floor", floor_mesh)
    bpy.context.collection.objects.link(floor_obj)
    floor_obj.data.materials.append(make_material("Mat_Pack3Floor", (0.54, 0.52, 0.48, 1.0), roughness=0.94))

    sun_data = bpy.data.lights.new("Pack3Sun", type="SUN")
    sun_data.energy = 3.0
    sun_data.color = (1.0, 0.94, 0.84)
    sun_obj = bpy.data.objects.new("Pack3Sun", sun_data)
    sun_obj.rotation_euler = (math.radians(48.0), math.radians(12.0), math.radians(-42.0))
    bpy.context.collection.objects.link(sun_obj)

    cam_data = bpy.data.cameras.new("Pack3Cam")
    cam_data.lens = 35.0
    cam_obj = bpy.data.objects.new("Pack3Cam", cam_data)
    bpy.context.collection.objects.link(cam_obj)
    scene.camera = cam_obj

    views_a = [
        ("canopy", Vector((-11.5, -10.5, 4.8)), Vector((0.0, 0.0, 2.5))),
        ("motel", Vector((9.5, -13.5, 5.4)), Vector((24.0, 0.0, 2.7))),
        ("mill", Vector((35.0, -13.5, 6.2)), Vector((50.0, 0.0, 3.8))),
        ("lighthouse", Vector((55.0, -34.0, 11.5)), Vector((76.0, 0.0, 10.6))),
    ]
    tmp_a: list[str] = []
    for label, pos, target in views_a:
        cam_obj.location = pos
        cam_obj.rotation_euler = (target - pos).to_track_quat("-Z", "Y").to_euler()
        tmp_png = os.path.join(AUDIT_DIR, f"_tmp_pack3_{label}.png")
        scene.render.filepath = tmp_png
        bpy.ops.render.render(write_still=True)
        tmp_a.append(tmp_png)
    _stitch_2x2(tmp_a, out_a, "Pack3AuditSheetA")

    views_b = [
        ("neon_sign", Vector((96.0, -10.5, 5.2)), Vector((100.0, 0.0, 4.5))),
        ("tavern", Vector((109.5, -11.5, 4.6)), Vector((122.0, 0.0, 2.6))),
        ("logs_well", Vector((141.0, -9.2, 3.4)), Vector((146.5, 0.0, 1.1))),
        ("kiosk", Vector((160.2, -5.2, 2.0)), Vector((162.0, 0.0, 1.25))),
    ]
    tmp_b: list[str] = []
    for label, pos, target in views_b:
        cam_obj.location = pos
        cam_obj.rotation_euler = (target - pos).to_track_quat("-Z", "Y").to_euler()
        tmp_png = os.path.join(AUDIT_DIR, f"_tmp_pack3_{label}.png")
        scene.render.filepath = tmp_png
        bpy.ops.render.render(write_still=True)
        tmp_b.append(tmp_png)
    _stitch_2x2(tmp_b, out_b, "Pack3AuditSheetB")

    for o in (floor_obj, sun_obj, cam_obj):
        bpy.data.objects.remove(o, do_unlink=True)


def main() -> None:
    clear_scene()
    mats = create_materials()

    assets = [
        (build_gas_canopy(mats), "gas_canopy.glb", Vector((0.0, 0.0, 0.0))),
        (build_motel_building(mats), "motel_building.glb", Vector((24.0, 0.0, 0.0))),
        (build_timber_mill(mats), "timber_mill.glb", Vector((50.0, 0.0, 0.0))),
        (build_lighthouse_tower(mats), "lighthouse_tower.glb", Vector((76.0, 0.0, 0.0))),
        (build_motel_neon_sign(mats), "motel_neon_sign.glb", Vector((100.0, 0.0, 0.0))),
        (build_harbor_tavern(mats), "harbor_tavern.glb", Vector((122.0, 0.0, 0.0))),
        (build_log_stack(mats), "log_stack.glb", Vector((144.0, 0.0, 0.0))),
        (build_stone_well(mats), "stone_well.glb", Vector((149.2, 0.0, 0.0))),
        (build_coffee_kiosk(mats), "coffee_kiosk.glb", Vector((162.0, 0.0, 0.0))),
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
