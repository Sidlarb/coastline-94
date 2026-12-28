"""
Coastline '94 — Blender 5.3 World Asset Pack 2
Exports 7 crisp retro low-poly glTF 2.0 (.glb) assets into assets/models/:
  - traffic_sedan.glb   (base z=0, front +Y, arches at y=±1.31)
  - traffic_pickup.glb  (base z=0, front +Y, arches at y=±1.41)
  - traffic_van.glb     (base z=0, front +Y, arches at y=±1.38)
  - job_board.glb       (base z=0, front facing Blender -Y -> Godot +Z)
  - pallet.glb          (centered 2.60 x 1.40 x 0.16 m)
  - workbench.glb       (base z=0, width 7.80m, depth 1.05m, tabletop top at z=0.93m)
  - fishing_boat.glb    (waterline z=0, length ~5.4m along Y, pointed bow +Y)
Saves assets/blender/coastline94_world_pack2.blend and renders a 2x2 audit PNG.
"""

import math
import os

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

PROJECT_ROOT = r"c:\Users\mehme\OneDrive\Documents\GodotYeniDeneme\coastline-94"
BLEND_PATH = os.path.join(PROJECT_ROOT, "assets", "blender", "coastline94_world_pack2.blend")
MODELS_DIR = os.path.join(PROJECT_ROOT, "assets", "models")
AUDIT_DIR = r"C:\Users\mehme\.gemini\antigravity\brain\57001c5e-58aa-4289-bbbf-5ad0682b4b35\scratch"
AUDIT_PNG = os.path.join(AUDIT_DIR, "blender_world_pack2_audit.png")


def clear_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_material(
    name: str,
    color: tuple[float, float, float, float],
    roughness: float = 0.72,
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
        "body": make_material("Mat_Body", (0.76, 0.44, 0.28, 1.0), roughness=0.56, metallic=0.08),
        "trim": make_material("Mat_Trim", (0.87, 0.82, 0.70, 1.0), roughness=0.62),
        "dark": make_material("Mat_Dark", (0.16, 0.16, 0.17, 1.0), roughness=0.86),
        "chrome": make_material("Mat_Chrome", (0.78, 0.80, 0.82, 1.0), roughness=0.30, metallic=0.84),
        "glass": make_material("Mat_Glass", (0.20, 0.31, 0.35, 1.0), roughness=0.18, metallic=0.12),
        "headlight": make_material(
            "Mat_Headlight",
            (1.0, 0.94, 0.76, 1.0),
            roughness=0.20,
            emission_color=(1.0, 0.90, 0.65, 1.0),
            emission_strength=1.2,
        ),
        "taillight": make_material(
            "Mat_Taillight",
            (0.76, 0.14, 0.12, 1.0),
            roughness=0.24,
            emission_color=(1.0, 0.16, 0.12, 1.0),
            emission_strength=0.45,
        ),
        "amber": make_material("Mat_Amber", (0.90, 0.50, 0.12, 1.0), roughness=0.34),
        "wood_pine": make_material("Mat_WoodPine", (0.68, 0.50, 0.30, 1.0), roughness=0.88),
        "wood_dark": make_material("Mat_WoodDark", (0.36, 0.25, 0.16, 1.0), roughness=0.92),
        "shingle": make_material("Mat_Shingle", (0.28, 0.22, 0.19, 1.0), roughness=0.94),
        "cork": make_material("Mat_Cork", (0.58, 0.43, 0.26, 1.0), roughness=0.96),
        "paper_a": make_material("Mat_PaperA", (0.94, 0.90, 0.76, 1.0), roughness=0.88),
        "paper_b": make_material("Mat_PaperB", (0.86, 0.72, 0.54, 1.0), roughness=0.88),
        "paper_c": make_material("Mat_PaperC", (0.72, 0.84, 0.80, 1.0), roughness=0.88),
        "toolbox_red": make_material("Mat_ToolboxRed", (0.76, 0.20, 0.17, 1.0), roughness=0.48, metallic=0.22),
        "oil_jug": make_material("Mat_OilJug", (0.86, 0.66, 0.18, 1.0), roughness=0.58),
        "boat_hull": make_material("Mat_BoatHull", (0.22, 0.48, 0.68, 1.0), roughness=0.68),
        "boat_stripe": make_material("Mat_BoatStripe", (0.82, 0.24, 0.20, 1.0), roughness=0.66),
        "stone_wall": make_material("Mat_StoneWall", (0.86, 0.82, 0.74, 1.0), roughness=0.90),
        "lantern_glow": make_material(
            "Mat_LanternGlow",
            (1.0, 0.92, 0.66, 1.0),
            roughness=0.25,
            emission_color=(1.0, 0.84, 0.48, 1.0),
            emission_strength=2.4,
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

    def add_prism_yz(self, pts_yz: list[tuple[float, float]], x0: float, x1: float, mat_name: str) -> None:
        v_a = [self.bm.verts.new((x0, y, z)) for (y, z) in pts_yz]
        v_b = [self.bm.verts.new((x1, y, z)) for (y, z) in pts_yz]
        faces = [self.bm.faces.new(v_a), self.bm.faces.new(list(reversed(v_b)))]
        n = len(pts_yz)
        for i in range(n):
            j = (i + 1) % n
            faces.append(self.bm.faces.new([v_a[i], v_a[j], v_b[j], v_b[i]]))
        self._assign_mat(faces, mat_name, smooth=False)

    def add_prism_xy(self, pts_xy: list[tuple[float, float]], z0: float, z1: float, mat_name: str) -> None:
        v_bot = [self.bm.verts.new((x, y, z0)) for (x, y) in pts_xy]
        v_top = [self.bm.verts.new((x, y, z1)) for (x, y) in pts_xy]
        faces = [self.bm.faces.new(list(reversed(v_bot))), self.bm.faces.new(v_top)]
        n = len(pts_xy)
        for i in range(n):
            j = (i + 1) % n
            faces.append(self.bm.faces.new([v_bot[i], v_bot[j], v_top[j], v_top[i]]))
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


def _add_vehicle_lower_flanks(mb: MeshBuilder, half_len: float, axle_y: float, belt_z: float) -> None:
    """Builds sculpted lower body with real wheel-arch cutouts & dark liners (wheels at z=0.30)."""
    # Inner chassis pan (clears ground at z=0.28)
    mb.add_box((0.0, 0.0, 0.36), (1.36, half_len * 2.0 - 0.14, 0.16), "Mat_Dark")
    for side in (-1.0, 1.0):
        x_in = side * 0.68
        x_out = side * 0.84
        x0, x1 = (x_out, x_in) if side < 0 else (x_in, x_out)
        # Rear quarter behind rear arch
        mb.add_box((side * 0.76, (-half_len + (-axle_y - 0.36)) * 0.5, (0.34 + belt_z) * 0.5), (0.16, half_len - axle_y - 0.36, belt_z - 0.34), "Mat_Body")
        # Front fender ahead of front arch
        mb.add_box((side * 0.76, (half_len + (axle_y + 0.36)) * 0.5, (0.34 + belt_z) * 0.5), (0.16, half_len - axle_y - 0.36, belt_z - 0.34), "Mat_Body")
        # Center panel between arches
        mb.add_box((side * 0.76, 0.0, (0.30 + belt_z) * 0.5), (0.16, (axle_y - 0.36) * 2.0, belt_z - 0.30), "Mat_Body")
        # Upper arch crowns
        for ay in (-axle_y, axle_y):
            mb.add_box((side * 0.76, ay, (0.64 + belt_z) * 0.5), (0.16, 0.74, belt_z - 0.64), "Mat_Body")
            mb.add_box((side * 0.64, ay, 0.46), (0.04, 0.72, 0.36), "Mat_Dark")
        # Cream beltline trim molding
        mb.add_box((side * 0.848, 0.0, 0.56), (0.02, (axle_y - 0.38) * 2.0, 0.055), "Mat_Trim")
        # Chrome door handles & side mirrors
        mb.add_box((side * 0.85, 0.05, belt_z - 0.11), (0.025, 0.13, 0.03), "Mat_Chrome")
        mb.add_box((side * 0.94, 0.52, belt_z + 0.07), (0.13, 0.06, 0.10), "Mat_Dark", bevel_width=0.01)


def _add_vehicle_fascia(mb: MeshBuilder, half_len: float, belt_z: float) -> None:
    # Front/rear bumpers
    mb.add_box((0.0, half_len + 0.06, 0.38), (1.72, 0.15, 0.14), "Mat_Dark", bevel_width=0.02)
    mb.add_box((0.0, -half_len - 0.06, 0.39), (1.72, 0.15, 0.14), "Mat_Dark", bevel_width=0.02)
    # Front fascia + grille + lamps
    mb.add_box((0.0, half_len - 0.05, (0.42 + belt_z) * 0.5), (1.64, 0.10, belt_z - 0.42), "Mat_Body")
    mb.add_box((0.0, half_len + 0.005, 0.64), (0.76, 0.04, 0.14), "Mat_Dark")
    mb.add_box((0.0, half_len + 0.025, 0.64), (0.72, 0.02, 0.016), "Mat_Chrome")
    for sx in (-1.0, 1.0):
        mb.add_box((sx * 0.54, half_len + 0.032, 0.64), (0.28, 0.035, 0.13), "Mat_Headlight")
        mb.add_box((sx * 0.75, half_len + 0.028, 0.64), (0.12, 0.045, 0.13), "Mat_Amber")
    # Rear fascia + taillights
    mb.add_box((0.0, -half_len + 0.05, (0.42 + belt_z) * 0.5), (1.64, 0.10, belt_z - 0.42), "Mat_Body")
    mb.add_box((0.0, -half_len - 0.01, 0.64), (0.40, 0.02, 0.12), "Mat_Trim")
    for sx in (-1.0, 1.0):
        mb.add_box((sx * 0.62, -half_len - 0.028, 0.66), (0.26, 0.035, 0.16), "Mat_Taillight")


def build_traffic_sedan(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    mb = MeshBuilder(
        "TrafficSedan",
        [mats["body"], mats["trim"], mats["dark"], mats["chrome"], mats["glass"], mats["headlight"], mats["taillight"], mats["amber"]],
    )
    hl = 2.05
    axle_y = 1.31
    belt_z = 0.88
    _add_vehicle_lower_flanks(mb, hl, axle_y, belt_z)
    _add_vehicle_fascia(mb, hl, belt_z)
    # Hood & trunk deck
    mb.add_box((0.0, 1.38, 0.855), (1.60, 1.30, 0.08), "Mat_Body", rot_euler=(-0.03, 0.0, 0.0), bevel_width=0.018)
    mb.add_box((0.0, -1.48, 0.86), (1.60, 1.12, 0.08), "Mat_Body", bevel_width=0.018)
    # Center floor bridge & greenhouse cabin
    mb.add_box((0.0, 0.0, 0.66), (1.44, 2.30, 0.42), "Mat_Body")
    mb.add_box((0.0, -0.08, 1.16), (1.50, 1.98, 0.56), "Mat_Body", bevel_width=0.04)
    mb.add_box((0.0, -0.08, 1.16), (1.53, 1.72, 0.36), "Mat_Glass", bevel_width=0.02)
    mb.add_box((0.0, -0.08, 1.16), (1.30, 2.01, 0.36), "Mat_Glass", bevel_width=0.02)
    mb.add_box((0.0, -0.08, 1.44), (1.44, 1.90, 0.06), "Mat_Body", bevel_width=0.02)
    return mb.finalize()


def build_traffic_pickup(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    mb = MeshBuilder(
        "TrafficPickup",
        [mats["body"], mats["trim"], mats["dark"], mats["chrome"], mats["glass"], mats["headlight"], mats["taillight"], mats["amber"], mats["wood_pine"]],
    )
    hl = 2.20
    axle_y = 1.41
    belt_z = 0.92
    _add_vehicle_lower_flanks(mb, hl, axle_y, belt_z)
    _add_vehicle_fascia(mb, hl, belt_z)
    # Sloped hood
    mb.add_box((0.0, 1.46, 0.895), (1.60, 1.44, 0.08), "Mat_Body", rot_euler=(-0.03, 0.0, 0.0), bevel_width=0.018)
    # Single forward cab
    mb.add_box((0.0, 0.35, 0.70), (1.46, 1.50, 0.44), "Mat_Body")
    mb.add_box((0.0, 0.30, 1.24), (1.52, 1.38, 0.64), "Mat_Body", bevel_width=0.04)
    mb.add_box((0.0, 0.30, 1.24), (1.55, 1.14, 0.40), "Mat_Glass", bevel_width=0.02)
    mb.add_box((0.0, 0.30, 1.24), (1.32, 1.41, 0.40), "Mat_Glass", bevel_width=0.02)
    # Hollow open wooden pickup bed + roll bar + strapped wooden crate!
    mb.add_box((0.0, -1.25, 0.68), (1.44, 1.80, 0.06), "Mat_WoodPine")
    mb.add_strut((-0.68, -0.46, 0.92), (-0.64, -0.46, 1.50), 0.06, 0.06, "Mat_Dark")
    mb.add_strut((0.68, -0.46, 0.92), (0.64, -0.46, 1.50), 0.06, 0.06, "Mat_Dark")
    mb.add_strut((-0.64, -0.46, 1.50), (0.64, -0.46, 1.50), 0.06, 0.06, "Mat_Dark")
    mb.add_box((0.0, -1.10, 0.94), (0.66, 0.56, 0.46), "Mat_WoodPine", bevel_width=0.015)
    mb.add_box((0.0, -1.10, 0.94), (0.68, 0.58, 0.08), "Mat_Trim")
    return mb.finalize()


def build_traffic_van(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    mb = MeshBuilder(
        "TrafficVan",
        [mats["body"], mats["trim"], mats["dark"], mats["chrome"], mats["glass"], mats["headlight"], mats["taillight"], mats["amber"]],
    )
    hl = 2.15
    axle_y = 1.38
    belt_z = 0.96
    _add_vehicle_lower_flanks(mb, hl, axle_y, belt_z)
    _add_vehicle_fascia(mb, hl, belt_z)
    # Short blunt nose + tall boxy two-tone camper/delivery cabin
    mb.add_box((0.0, 1.88, 0.92), (1.60, 0.52, 0.08), "Mat_Body", rot_euler=(-0.18, 0.0, 0.0), bevel_width=0.018)
    mb.add_box((0.0, -0.22, 1.34), (1.60, 3.68, 0.78), "Mat_Body", bevel_width=0.04)
    # Dark sliding-door track on right & rear double-door seam
    mb.add_box((0.81, -0.58, 1.00), (0.02, 1.25, 0.04), "Mat_Dark")
    mb.add_box((0.0, -2.07, 1.18), (0.025, 0.02, 0.96), "Mat_Dark")
    # Cream two-tone roof cap + roof rack bars
    mb.add_box((0.0, -0.22, 1.75), (1.54, 3.60, 0.09), "Mat_Trim", bevel_width=0.025)
    for ry in (-1.35, -0.20, 0.95):
        mb.add_box((0.0, ry, 1.82), (1.42, 0.06, 0.04), "Mat_Dark")
    # Wrap-around front, side & rear glass
    mb.add_box((0.0, -0.05, 1.35), (1.63, 2.90, 0.44), "Mat_Glass", bevel_width=0.02)
    mb.add_box((0.0, 1.62, 1.35), (1.44, 0.06, 0.46), "Mat_Glass")
    mb.add_box((0.0, -2.06, 1.36), (1.34, 0.04, 0.40), "Mat_Glass")
    return mb.finalize()


def build_job_board(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Roofed wooden notice board facing Blender -Y (Godot +Z)."""
    mb = MeshBuilder(
        "JobBoard",
        [mats["wood_dark"], mats["wood_pine"], mats["cork"], mats["shingle"], mats["paper_a"], mats["paper_b"], mats["paper_c"]],
    )
    # Stout vertical posts + ground anchor shoes + knee braces
    for sx in (-0.98, 0.98):
        mb.add_box((sx, 0.0, 1.15), (0.15, 0.15, 2.30), "Mat_WoodDark", bevel_width=0.01)
        mb.add_box((sx, 0.0, 0.08), (0.28, 0.28, 0.16), "Mat_Shingle")
        mb.add_strut((sx, 0.0, 1.75), (sx, -0.45, 2.22), 0.08, 0.08, "Mat_WoodDark")
        mb.add_strut((sx, 0.0, 1.75), (sx, 0.45, 2.22), 0.08, 0.08, "Mat_WoodDark")
    # Framed cork bulletin board backing
    mb.add_box((0.0, 0.0, 1.52), (2.26, 0.14, 1.28), "Mat_WoodPine", bevel_width=0.015)
    mb.add_box((0.0, -0.06, 1.52), (2.06, 0.04, 1.08), "Mat_Cork")
    # Colorful pinned job flyers on the front (-Y) face (below Godot Label3D center)
    flyers = [
        ((-0.68, -0.09, 1.16), (0.30, 0.015, 0.34), (0.0, 0.06, 0.0), "Mat_PaperA"),
        ((-0.24, -0.09, 1.14), (0.28, 0.015, 0.30), (0.0, -0.05, 0.0), "Mat_PaperB"),
        ((0.26, -0.09, 1.15), (0.32, 0.015, 0.32), (0.0, 0.04, 0.0), "Mat_PaperC"),
        ((0.72, -0.09, 1.18), (0.26, 0.015, 0.34), (0.0, -0.07, 0.0), "Mat_PaperA"),
    ]
    for pos, sz, rot, mname in flyers:
        mb.add_box(pos, sz, mname, rot_euler=rot)
    # Pitched shingled overhanging rain roof
    mb.add_box((0.0, -0.28, 2.34), (2.68, 0.72, 0.09), "Mat_Shingle", rot_euler=(0.34, 0.0, 0.0), bevel_width=0.01)
    mb.add_box((0.0, 0.28, 2.34), (2.68, 0.72, 0.09), "Mat_Shingle", rot_euler=(-0.34, 0.0, 0.0), bevel_width=0.01)
    mb.add_box((0.0, 0.0, 2.47), (2.70, 0.16, 0.08), "Mat_WoodDark")
    return mb.finalize()


def build_pallet(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Centered slatted wooden Euro pallet (2.60 x 1.40 x 0.16 m)."""
    mb = MeshBuilder("Pallet", [mats["wood_pine"], mats["wood_dark"]])
    for sy in (-0.58, 0.0, 0.58):
        mb.add_box((0.0, sy, 0.0), (2.56, 0.14, 0.10), "Mat_WoodDark")
    for i in range(7):
        px = -1.14 + float(i) * 0.38
        mb.add_box((px, 0.0, 0.065), (0.28, 1.38, 0.032), "Mat_WoodPine")
    for sx in (-1.12, 0.0, 1.12):
        mb.add_box((sx, 0.0, -0.064), (0.18, 1.38, 0.028), "Mat_WoodPine")
    return mb.finalize()


def build_workbench(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Heavy mechanic workbench (width 7.80m, depth 1.05m, tabletop top z=0.93m)."""
    mb = MeshBuilder("Workbench", [mats["wood_pine"], mats["wood_dark"], mats["dark"], mats["toolbox_red"], mats["oil_jug"], mats["chrome"]])
    # Planked tabletop (top at z = 0.86 + 0.07 = 0.93m)
    for py in (-0.34, 0.0, 0.34):
        mb.add_box((0.0, py, 0.86), (7.80, 0.32, 0.14), "Mat_WoodPine", bevel_width=0.01)
    # 3 pairs of stout legs + crossbars
    for lx in (-3.55, 0.0, 3.55):
        for ly in (-0.38, 0.38):
            mb.add_box((lx, ly, 0.40), (0.16, 0.16, 0.80), "Mat_WoodDark")
        mb.add_box((lx, 0.0, 0.24), (0.12, 0.72, 0.09), "Mat_WoodDark")
    # Lower full-length storage shelf
    mb.add_box((0.0, 0.0, 0.29), (7.28, 0.80, 0.06), "Mat_WoodPine")
    # Red metal toolbox & yellow oil jug on the lower shelf
    mb.add_box((-2.25, 0.05, 0.44), (0.64, 0.34, 0.26), "Mat_ToolboxRed", bevel_width=0.015)
    mb.add_box((-2.25, 0.05, 0.59), (0.28, 0.04, 0.04), "Mat_Chrome")
    mb.add_box((2.10, -0.05, 0.46), (0.26, 0.22, 0.30), "Mat_OilJug", bevel_width=0.02)
    mb.add_box((2.10, -0.05, 0.63), (0.08, 0.08, 0.05), "Mat_Dark")
    # Small dark metal bench vise at far right edge (clear of ShopPart items at x=-3.1..+3.1)
    mb.add_box((3.70, -0.32, 0.99), (0.22, 0.24, 0.13), "Mat_Dark", bevel_width=0.01)
    mb.add_box((3.70, -0.45, 0.99), (0.26, 0.03, 0.03), "Mat_Chrome")
    return mb.finalize()


def build_fishing_boat(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Curved-bow Aegean wooden fishing boat (taka), waterline z=0, pointed prow +Y."""
    mb = MeshBuilder(
        "FishingBoat",
        [mats["boat_hull"], mats["boat_stripe"], mats["trim"], mats["wood_pine"], mats["stone_wall"], mats["glass"], mats["dark"], mats["lantern_glow"]],
    )
    # Tapered hull profile (pointed bow +Y, flat transom -Y)
    hull_xy = [
        (-0.92, -2.55),
        (0.92, -2.55),
        (1.18, -0.90),
        (1.14, 0.85),
        (0.58, 2.05),
        (0.0, 2.75),
        (-0.58, 2.05),
        (-1.14, 0.85),
        (-1.18, -0.90),
    ]
    mb.add_prism_xy(hull_xy, -0.52, 0.48, "Mat_BoatHull")
    # Subtle red waterline stripe
    stripe_xy = [(x * 1.02, y * 1.01) for (x, y) in hull_xy]
    mb.add_prism_xy(stripe_xy, 0.06, 0.24, "Mat_BoatStripe")
    # Cream gunwale cap rail
    mb.add_prism_xy(stripe_xy, 0.47, 0.56, "Mat_Trim")
    # Planked wooden deck
    deck_xy = [(x * 0.90, y * 0.90) for (x, y) in hull_xy]
    mb.add_prism_xy(deck_xy, 0.46, 0.53, "Mat_WoodPine")
    # Raised bow cap
    mb.add_box((0.0, 1.85, 0.62), (1.05, 0.85, 0.14), "Mat_Trim", bevel_width=0.02)
    # Whitewashed wheelhouse cabin + dark tinted windows + blue roof overhang
    mb.add_box((0.0, -0.55, 1.16), (1.42, 1.72, 1.24), "Mat_StoneWall", bevel_width=0.02)
    mb.add_box((0.0, -0.55, 1.38), (1.46, 1.36, 0.44), "Mat_Glass")
    mb.add_box((0.0, -0.55, 1.82), (1.58, 1.92, 0.12), "Mat_BoatHull", bevel_width=0.02)
    # Red-and-white life buoy ring mounted on right side of cabin
    mb.add_cylinder((0.75, -0.55, 0.98), 0.24, 0.24, 0.08, 10, "Mat_BoatStripe", rot_euler=(0.0, math.pi * 0.5, 0.0))
    mb.add_cylinder((0.77, -0.55, 0.98), 0.13, 0.13, 0.09, 10, "Mat_StoneWall", rot_euler=(0.0, math.pi * 0.5, 0.0))
    # Wooden mast + cross spar + glowing brass lantern
    mb.add_cylinder((0.0, 0.42, 2.35), 0.06, 0.04, 2.50, 6, "Mat_WoodPine")
    mb.add_box((0.0, 0.42, 3.12), (0.86, 0.06, 0.06), "Mat_WoodPine")
    mb.add_cylinder((0.0, 0.42, 3.66), 0.10, 0.08, 0.22, 8, "Mat_LanternGlow")
    mb.add_cylinder((0.0, 0.42, 3.80), 0.12, 0.04, 0.08, 8, "Mat_Dark")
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

    world = bpy.data.worlds.new("Pack2AuditWorld")
    scene.world = world
    world.use_nodes = True
    bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = (0.76, 0.80, 0.82, 1.0)
    bg.inputs["Strength"].default_value = 0.9

    floor_bm = bmesh.new()
    bmesh.ops.create_grid(floor_bm, x_segments=1, y_segments=1, size=40.0)
    floor_mesh = bpy.data.meshes.new("Pack2Floor")
    floor_bm.to_mesh(floor_mesh)
    floor_bm.free()
    floor_obj = bpy.data.objects.new("Pack2Floor", floor_mesh)
    bpy.context.collection.objects.link(floor_obj)
    floor_obj.data.materials.append(make_material("Mat_Pack2Floor", (0.56, 0.54, 0.49, 1.0), roughness=0.94))

    sun_data = bpy.data.lights.new("Pack2Sun", type="SUN")
    sun_data.energy = 3.0
    sun_data.color = (1.0, 0.94, 0.84)
    sun_obj = bpy.data.objects.new("Pack2Sun", sun_data)
    sun_obj.rotation_euler = (math.radians(48.0), math.radians(14.0), math.radians(36.0))
    bpy.context.collection.objects.link(sun_obj)

    cam_data = bpy.data.cameras.new("Pack2Cam")
    cam_data.lens = 38.0
    cam_obj = bpy.data.objects.new("Pack2Cam", cam_data)
    bpy.context.collection.objects.link(cam_obj)
    scene.camera = cam_obj

    views = [
        ("traffic", Vector((6.2, 8.8, 3.2)), Vector((2.6, 0.0, 0.95))),
        ("board", Vector((12.4, -4.6, 1.95)), Vector((12.5, 0.4, 1.15))),
        ("bench", Vector((22.0, -7.2, 2.2)), Vector((22.0, 0.0, 0.55))),
        ("boat", Vector((35.5, 6.2, 2.4)), Vector((31.0, 0.0, 1.15))),
    ]
    tmp_paths: list[str] = []
    for label, pos, target in views:
        cam_obj.location = pos
        cam_obj.rotation_euler = (target - pos).to_track_quat("-Z", "Y").to_euler()
        tmp_png = os.path.join(AUDIT_DIR, f"_tmp_pack2_{label}.png")
        scene.render.filepath = tmp_png
        bpy.ops.render.render(write_still=True)
        tmp_paths.append(tmp_png)

    w, h = 640, 360
    sheet = bpy.data.images.new("Pack2AuditSheet", width=w * 2, height=h * 2, alpha=False)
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
        (build_traffic_sedan(mats), "traffic_sedan.glb", Vector((0.0, 0.0, 0.0))),
        (build_traffic_pickup(mats), "traffic_pickup.glb", Vector((2.6, 0.0, 0.0))),
        (build_traffic_van(mats), "traffic_van.glb", Vector((5.2, 0.0, 0.0))),
        (build_job_board(mats), "job_board.glb", Vector((12.5, 0.0, 0.0))),
        (build_pallet(mats), "pallet.glb", Vector((12.5, -1.9, 0.08))),
        (build_workbench(mats), "workbench.glb", Vector((22.0, 0.0, 0.0))),
        (build_fishing_boat(mats), "fishing_boat.glb", Vector((31.0, 0.0, 0.52))),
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
