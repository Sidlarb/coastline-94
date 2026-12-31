"""
Coastline '94 — Procedural Retro Low-Poly Volvo 240 Estate (Wagon v2.1)
True long, low-slung station wagon proportions (~4.78 m long × ~1.33 m tall, L/H ≈ 3.59,
wheelbase 2.64 m) matching real Volvo 240 Estate silhouette with:
  - Smooth body-colored wheel arches (zero chunky Jeep/SUV fender flares)
  - Clean sleek roof with thin chrome drip rails (SUV roof rack only via in-game upgrade)
  - Long front hood overhang (~1.06 m) & massive panoramic rear cargo window (C -> D)
  - Signature two-tone white/amber wrap-around front corner lamps & diagonal grille slash
  - Silver recessed 4-slot Volvo steelie wheels with center hubcaps
  - 3-tier vertical stacked rear taillights (Amber / Reverse White / Red)

Exports 4 modular glTF 2.0 (.glb) assets with exact Godot pivot origins:
  - assets/models/wagon_body.glb      (origin 0,0,0)
  - assets/models/wagon_hood.glb      (origin at HoodPivot: Godot 0, 0.56, -0.86)
  - assets/models/wagon_tailgate.glb  (origin at TrunkLidPivot: Godot 0, 1.04, 2.14)
  - assets/models/wagon_wheel.glb     (origin at wheel center; outer face toward -X)
Saves editable assets/blender/coastline94_wagon.blend and renders a 2x2 studio audit PNG.

Coordinate mapping (Blender -> Godot glTF export_yup=True):
  Blender (bx, by, bz) -> Godot (gx, gy, gz) = (bx, bz, -by)
  +X = Right | +Y = Front (Godot -Z) | +Z = Up (Godot +Y)
"""

import math
import os

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

PROJECT_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
BLEND_PATH = os.path.join(PROJECT_ROOT, "assets", "blender", "coastline94_wagon.blend")
MODELS_DIR = os.path.join(PROJECT_ROOT, "assets", "models")
AUDIT_DIR = os.environ.get(
    "AUDIT_DIR",
    r"C:\Users\SUHABAYAR\.gemini\antigravity\brain\b0b62916-2293-4f6c-85fb-2b601e175161\scratch",
)
AUDIT_PNG = os.path.join(AUDIT_DIR, "blender_wagon_v2_1_audit.png")

# Exact Godot pivot correspondence: (bx, by, bz) -> (bx, bz, -by)
HOOD_PIVOT_BLENDER = Vector((0.0, 0.86, 0.56))
TAILGATE_PIVOT_BLENDER = Vector((0.0, -2.14, 1.04))
DOOR_FL_PIVOT_BLENDER = Vector((-0.79, 0.76, 0.30))
DOOR_FR_PIVOT_BLENDER = Vector((0.79, 0.76, 0.30))
WHEEL_POSITIONS_BLENDER = [
    ("FL", Vector((-0.79, 1.34, 0.04)), False),
    ("FR", Vector((0.79, 1.34, 0.04)), True),
    ("RL", Vector((-0.79, -1.30, 0.04)), False),
    ("RR", Vector((0.79, -1.30, 0.04)), True),
]

FRONT_AXLE_Y = 1.34
REAR_AXLE_Y = -1.30
WHEEL_RADIUS = 0.30
ARCH_HALF_SPAN = 0.40  # wheel arch opening width = 0.80 m around 0.60 m tire
ARCH_CENTER_Z = 0.04


def clear_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_material(
    name: str,
    color: tuple[float, float, float, float],
    roughness: float = 0.55,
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
    if alpha < 1.0:
        if hasattr(mat, "blend_method"):
            try:
                mat.blend_method = "BLEND"
            except Exception:
                pass
        if hasattr(mat, "use_backface_culling"):
            mat.use_backface_culling = False
    mat.diffuse_color = color
    return mat


def create_materials() -> dict[str, bpy.types.Material]:
    return {
        "body": make_material("Mat_Body", (0.24, 0.54, 0.53, 1.0), roughness=0.46, metallic=0.12),
        "trim": make_material("Mat_Trim", (0.88, 0.85, 0.76, 1.0), roughness=0.60, metallic=0.02),
        "dark": make_material("Mat_Dark", (0.13, 0.13, 0.15, 1.0), roughness=0.86, metallic=0.04),
        "chrome": make_material("Mat_Chrome", (0.84, 0.86, 0.88, 1.0), roughness=0.24, metallic=0.88),
        "glass": make_material("Mat_Glass", (0.48, 0.72, 0.80, 1.0), roughness=0.10, metallic=0.08, alpha=0.34),
        "interior": make_material("Mat_Interior", (0.42, 0.31, 0.22, 1.0), roughness=0.90, metallic=0.0),
        "carpet": make_material("Mat_Carpet", (0.14, 0.13, 0.13, 1.0), roughness=0.96, metallic=0.0),
        "headlight": make_material(
            "Mat_Headlight",
            (0.96, 0.93, 0.80, 1.0),
            roughness=0.18,
            emission_color=(1.0, 0.93, 0.72, 1.0),
            emission_strength=0.28,
        ),
        "taillight": make_material(
            "Mat_Taillight",
            (0.78, 0.12, 0.11, 1.0),
            roughness=0.24,
            emission_color=(1.0, 0.18, 0.12, 1.0),
            emission_strength=0.48,
        ),
        "amber": make_material("Mat_Amber", (0.94, 0.48, 0.08, 1.0), roughness=0.30),
        "tire": make_material("Mat_Tire", (0.11, 0.11, 0.12, 1.0), roughness=0.94),
        "rim": make_material("Mat_Rim", (0.80, 0.81, 0.82, 1.0), roughness=0.34, metallic=0.55),
        "engine": make_material("Mat_EngineMetal", (0.28, 0.30, 0.32, 1.0), roughness=0.62, metallic=0.56),
        "battery": make_material("Mat_Battery", (0.16, 0.22, 0.38, 1.0), roughness=0.66),
        "rust": make_material("Mat_Rust", (0.44, 0.20, 0.12, 1.0), roughness=0.92, metallic=0.05),
        "sticker": make_material("Mat_Sticker", (0.92, 0.72, 0.22, 1.0), roughness=0.65, metallic=0.0),
    }


class MeshBuilder:
    """Clean bmesh helper collecting multi-material sculpted low-poly geometry."""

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
        bevel_segments: int = 1,
        smooth: bool = False,
    ) -> None:
        rot = Euler(rot_euler, "XYZ").to_matrix().to_4x4()
        mat = Matrix.Translation(Vector(center)) @ rot @ Matrix.Diagonal((size[0], size[1], size[2], 1.0))
        res = bmesh.ops.create_cube(self.bm, size=1.0, matrix=mat)
        verts = res["verts"]
        faces = list({f for v in verts for f in v.link_faces})
        self._assign_mat(faces, mat_name, smooth=smooth)
        if bevel_width > 0.0:
            edges = list({e for v in verts for e in v.link_edges})
            b_res = bmesh.ops.bevel(
                self.bm,
                geom=edges,
                offset=bevel_width,
                segments=bevel_segments,
                profile=0.5,
                affect="EDGES",
                clamp_overlap=True,
            )
            b_faces = [g for g in b_res["faces"] if isinstance(g, bmesh.types.BMFace)]
            self._assign_mat(b_faces, mat_name, smooth=smooth)

    def add_cylinder(
        self,
        center: tuple[float, float, float],
        radius1: float,
        radius2: float,
        depth: float,
        segments: int,
        mat_name: str,
        rot_euler: tuple[float, float, float] = (0.0, 0.0, 0.0),
        smooth: bool = False,
        cap_ends: bool = True,
    ) -> None:
        rot = Euler(rot_euler, "XYZ").to_matrix().to_4x4()
        mat = Matrix.Translation(Vector(center)) @ rot
        res = bmesh.ops.create_cone(
            self.bm,
            cap_ends=cap_ends,
            cap_tris=False,
            segments=segments,
            radius1=radius1,
            radius2=radius2,
            depth=depth,
            matrix=mat,
        )
        faces = list({f for v in res["verts"] for f in v.link_faces})
        self._assign_mat(faces, mat_name, smooth=smooth)

    def add_loft_rings(
        self,
        ring_a: list[tuple[float, float, float]],
        ring_b: list[tuple[float, float, float]],
        mat_name: str,
        cap_ends: bool = True,
        smooth: bool = False,
    ) -> None:
        va = [self.bm.verts.new(p) for p in ring_a]
        vb = [self.bm.verts.new(p) for p in ring_b]
        faces: list[bmesh.types.BMFace] = []
        n = len(ring_a)
        for i in range(n):
            j = (i + 1) % n
            faces.append(self.bm.faces.new([va[i], va[j], vb[j], vb[i]]))
        if cap_ends:
            faces.append(self.bm.faces.new(list(reversed(va))))
            faces.append(self.bm.faces.new(vb))
        self._assign_mat(faces, mat_name, smooth=smooth)

    def add_prism_yz(
        self,
        pts_yz: list[tuple[float, float]],
        x0: float,
        x1: float,
        mat_name: str,
        smooth: bool = False,
    ) -> None:
        front_verts = [self.bm.verts.new((x0, y, z)) for (y, z) in pts_yz]
        back_verts = [self.bm.verts.new((x1, y, z)) for (y, z) in pts_yz]
        faces = [self.bm.faces.new(front_verts), self.bm.faces.new(list(reversed(back_verts)))]
        n = len(pts_yz)
        for i in range(n):
            j = (i + 1) % n
            faces.append(self.bm.faces.new([front_verts[i], front_verts[j], back_verts[j], back_verts[i]]))
        self._assign_mat(faces, mat_name, smooth=smooth)

    def add_slab_4pt(
        self,
        corners: list[tuple[float, float, float]],
        thickness: float,
        mat_name: str,
        smooth: bool = False,
    ) -> None:
        """Create a thin solid quad slab spanning 4 exact 3D corners (no floating gaps)."""
        v0, v1, v2, v3 = [Vector(c) for c in corners]
        n = (v1 - v0).cross(v3 - v0)
        if n.length_squared < 1e-8:
            return
        n = n.normalized() * (thickness * 0.5)
        ring_a = [tuple(v - n) for v in (v0, v1, v2, v3)]
        ring_b = [tuple(v + n) for v in (v0, v1, v2, v3)]
        self.add_loft_rings(ring_a, ring_b, mat_name, cap_ends=True, smooth=smooth)

    def add_strut(
        self,
        p0: tuple[float, float, float],
        p1: tuple[float, float, float],
        sx: float,
        sy: float,
        mat_name: str,
        bevel_width: float = 0.005,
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


def apply_smooth_polish(obj: bpy.types.Object, angle_deg: float = 38.0) -> None:
    """Apply smooth shading with sharp crease preservation and Weighted Normal modifier."""
    if obj.type != "MESH" or obj.data is None:
        return
    mesh = obj.data
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bm.edges.ensure_lookup_table()
    bm.faces.ensure_lookup_table()
    thresh = math.radians(angle_deg)
    for f in bm.faces:
        f.smooth = True
    for e in bm.edges:
        if len(e.link_faces) == 2:
            f0, f1 = e.link_faces[0], e.link_faces[1]
            ang = e.calc_face_angle(0.0)
            is_sharp = (f0.material_index != f1.material_index) or (ang > thresh)
            e.smooth = not is_sharp
        else:
            e.smooth = False
    bm.to_mesh(mesh)
    bm.free()
    mesh.update()
    try:
        mod = obj.modifiers.new(name="WeightedNormal", type="WEIGHTED_NORMAL")
        mod.keep_sharp = True
        mod.weight = 50
    except Exception as exc:
        print(f"[WARN] WeightedNormal unavailable on {obj.name}: {exc}")


def _outer_x_at_z(z: float, y: float = 0.0) -> float:
    """Sculpted Volvo 240 low-slung 3-tier side profile with subtle nose/tail taper."""
    # Gentle plan-view taper at front nose (y > 1.85) and rear tail (y < -1.85)
    taper = 0.0
    if y > 1.85:
        taper = 0.032 * min(1.0, (y - 1.85) / 0.48)
    elif y < -1.85:
        taper = 0.022 * min(1.0, (-1.85 - y) / 0.43)

    if z <= 0.08:
        t = max(0.0, min(1.0, (z + 0.02) / 0.10))
        base = 0.748 + 0.056 * t
    elif z <= 0.36:
        t = (z - 0.08) / 0.28
        base = 0.804 + 0.016 * t
    elif z <= 0.46:
        t = (z - 0.36) / 0.10
        base = 0.820 - 0.008 * t
    else:
        t = max(0.0, min(1.0, (z - 0.46) / 0.10))
        base = 0.812 - 0.040 * t
    return base - taper


def _beltline_z_at_y(y: float) -> float:
    """Volvo 240 crisp horizontal beltline dipping subtly only toward the front headlamp edge."""
    if y > 1.78:
        return 0.56 - 0.055 * min(1.0, (y - 1.78) / 0.55)
    return 0.56


def _add_sculpted_side_band(
    mb: MeshBuilder,
    side: float,
    y0: float,
    y1: float,
    z_bot: float,
    z_top_0: float | None = None,
    z_top_1: float | None = None,
    mat_name: str = "Mat_Body",
) -> None:
    """Loft a sculpted 3-tier flank segment between y0..y1 using exact inner & outer cross-sections."""
    zt0 = _beltline_z_at_y(y0) if z_top_0 is None else z_top_0
    zt1 = _beltline_z_at_y(y1) if z_top_1 is None else z_top_1

    def make_ring(yv: float, zt: float) -> list[tuple[float, float, float]]:
        z_levels = [z_bot]
        for zm in (0.08, 0.36, 0.46):
            if z_bot + 0.025 < zm < zt - 0.025:
                z_levels.append(zm)
        z_levels.append(zt)
        # Keep constant 5-vert outer profile via linear lerp when fewer interior stops exist
        pts: list[tuple[float, float, float]] = [(side * 0.67, yv, z_bot)]
        for frac in (0.0, 0.25, 0.55, 0.80, 1.0):
            zl = z_bot + (zt - z_bot) * frac
            pts.append((side * _outer_x_at_z(zl, yv), yv, zl))
        pts.append((side * 0.67, yv, zt))
        return pts

    mb.add_loft_rings(make_ring(y0, zt0), make_ring(y1, zt1), mat_name, cap_ends=True, smooth=False)


def build_side_wall_with_arches(mb: MeshBuilder, side: float) -> None:
    """Clean Volvo 240 flank with smooth body-colored wheel arches (zero chunky Jeep flares!)."""
    # Rear quarter section behind rear arch: y = -2.28 .. -1.70
    _add_sculpted_side_band(mb, side, -2.28, -1.70, 0.04, 0.56, 0.56, "Mat_Body")
    # Rear door band behind front door opening: y = -0.90 .. -0.14
    _add_sculpted_side_band(mb, side, -0.90, -0.14, 0.00, 0.56, 0.56, "Mat_Body")
    # Front door lower rocker sill (clean opening above y = -0.14 .. +0.76, z = 0.075 .. 0.56!)
    _add_sculpted_side_band(mb, side, -0.14, 0.76, 0.00, 0.075, 0.075, "Mat_Body")
    # Front cowl/fender stub ahead of front door hinge: y = +0.76 .. +0.94
    _add_sculpted_side_band(mb, side, 0.76, 0.94, 0.00, 0.56, 0.56, "Mat_Body")
    # Long front fender ahead of front arch: y = +1.74 .. +2.33 (slight nose dip!)
    _add_sculpted_side_band(mb, side, 1.74, 2.33, 0.08, 0.56, 0.50, "Mat_Body")

    # Crisp dark charcoal lower rocker skirt along doors & behind rear wheel (matches reference!)
    mb.add_box((side * 0.775, 0.02, 0.020), (0.075, 1.86, 0.088), "Mat_Dark", bevel_width=0.008)
    mb.add_box((side * 0.768, -1.99, 0.065), (0.070, 0.58, 0.078), "Mat_Dark", bevel_width=0.008)

    # Smooth body-colored 6-segment wheel arches (exact clean Volvo 240 lip, NO black SUV flare!)
    for ay in (REAR_AXLE_Y, FRONT_AXLE_Y):
        arch_r_y = ARCH_HALF_SPAN  # 0.40 m half-width
        arch_r_z = 0.375  # apex at z = 0.04 + 0.375 = 0.415 m (tight sleek clearance over 0.34 m tire!)
        top_z = 0.56 if ay < 1.5 else 0.56
        # Fill smooth solid body-colored arch spandrels from top beltline down to curved arch edge
        n_seg = 6
        pts_arch: list[tuple[float, float]] = []
        for i in range(n_seg + 1):
            ang = math.pi * (1.0 - i / n_seg)  # pi (rear) -> 0 (front)
            py = ay + math.cos(ang) * arch_r_y
            pz = ARCH_CENTER_Z + math.sin(ang) * arch_r_z
            pts_arch.append((py, max(0.04, pz)))

        for i in range(n_seg):
            y_a, z_a = pts_arch[i]
            y_b, z_b = pts_arch[i + 1]
            # Outer sculpted body panel bridging arch curve up to beltline
            x_top_a = _outer_x_at_z(top_z, y_a)
            x_top_b = _outer_x_at_z(top_z, y_b)
            x_out_a = _outer_x_at_z(z_a, y_a)
            x_out_b = _outer_x_at_z(z_b, y_b)
            ring_a = [
                (side * 0.66, y_a, z_a),
                (side * x_out_a, y_a, z_a),
                (side * x_top_a, y_a, top_z),
                (side * 0.66, y_a, top_z),
            ]
            ring_b = [
                (side * 0.66, y_b, z_b),
                (side * x_out_b, y_b, z_b),
                (side * x_top_b, y_b, top_z),
                (side * 0.66, y_b, top_z),
            ]
            mb.add_loft_rings(ring_a, ring_b, "Mat_Body", cap_ends=True, smooth=False)
            # Subtle rolled body-colored arch lip (only 1.8 cm proud — crisp estate look!)
            mb.add_strut(
                (side * (x_out_a + 0.008), y_a, z_a),
                (side * (x_out_b + 0.008), y_b, z_b),
                0.022,
                0.028,
                "Mat_Body",
                bevel_width=0.004,
            )

        # Dark recessed inner wheel well tub (tucked safely inside body skin so zero poking!)
        mb.add_box((side * 0.61, ay, 0.24), (0.04, 0.76, 0.34), "Mat_Dark")
        mb.add_box((side * 0.68, ay, 0.415), (0.16, 0.64, 0.028), "Mat_Dark")
        mb.add_box((side * 0.68, ay - 0.38, 0.21), (0.15, 0.026, 0.31), "Mat_Dark")
        mb.add_box((side * 0.68, ay + 0.38, 0.21), (0.15, 0.026, 0.31), "Mat_Dark")

        # Angled crisp vintage rubber mudflap behind each wheel
        mb.add_box((side * 0.76, ay - 0.415, 0.00), (0.18, 0.020, 0.16), "Mat_Dark", rot_euler=(-0.18, 0.0, 0.0))

    # Continuous thin Volvo upper waistline rub strip following body taper cleanly (split around front door!)
    rub_segments = [
        (-2.22, -1.85),
        (-1.85, -0.145),
        (0.765, 1.85),
        (1.85, 2.22),
    ]
    for sy0, sy1 in rub_segments:
        x0 = _outer_x_at_z(0.445, sy0)
        x1 = _outer_x_at_z(0.445, sy1)
        mb.add_strut((side * (x0 + 0.002), sy0, 0.445), (side * (x1 + 0.002), sy1, 0.445), 0.016, 0.032, "Mat_Dark", bevel_width=0.002)
        mb.add_strut((side * (x0 + 0.008), sy0, 0.445), (side * (x1 + 0.008), sy1, 0.445), 0.008, 0.012, "Mat_Chrome", bevel_width=0.0)

    # Subtle front fender Volvo emblem badge ahead of front door hinge
    mb.add_box((side * 0.816, 0.85, 0.395), (0.008, 0.13, 0.018), "Mat_Chrome")

    # Subtle vertical rear door panel seam line (front door seams are now real physical openings!)
    for dy in (-0.96,):
        dx = _outer_x_at_z(0.32, dy)
        mb.add_box((side * (dx + 0.001), dy, 0.31), (0.006, 0.008, 0.46), "Mat_Dark")

    # Classic recessed black/chrome horizontal rear door handle (front handle lives on hinged door GLB)
    for hy in (-0.80,):
        hx = _outer_x_at_z(0.495, hy)
        mb.add_box((side * (hx + 0.006), hy, 0.495), (0.018, 0.135, 0.034), "Mat_Dark", bevel_width=0.003)
        mb.add_box((side * (hx + 0.014), hy, 0.495), (0.008, 0.095, 0.014), "Mat_Chrome")

    # Fuel filler door recess on right rear quarter (matches InteractFuelCap at y = -1.88!)
    if side > 0:
        fx = _outer_x_at_z(0.43, -1.88)
        mb.add_box((side * (fx + 0.002), -1.88, 0.43), (0.012, 0.16, 0.12), "Mat_Dark", bevel_width=0.003)


def build_wagon_body(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    mat_list = [
        mats["body"],
        mats["trim"],
        mats["dark"],
        mats["chrome"],
        mats["glass"],
        mats["interior"],
        mats["carpet"],
        mats["headlight"],
        mats["taillight"],
        mats["amber"],
        mats["engine"],
        mats["battery"],
        mats["rust"],
        mats["sticker"],
    ]
    mb = MeshBuilder("WagonBody", mat_list)

    # Underbody chassis floorpan (y ∈ [-2.26 .. +2.28], z ∈ [-0.02 .. +0.08])
    mb.add_box((0.0, 0.01, 0.03), (1.34, 4.54, 0.10), "Mat_Dark", bevel_width=0.012)
    # Cabin floor & cargo bay carpet
    mb.add_box((0.0, 0.02, 0.08), (1.42, 1.72, 0.04), "Mat_Body")
    mb.add_box((0.0, -1.51, 0.09), (1.40, 1.40, 0.04), "Mat_Carpet")

    # Sculpted clean Volvo 240 flanks with smooth body-colored arches
    build_side_wall_with_arches(mb, -1.0)
    build_side_wall_with_arches(mb, 1.0)

    # --- ICONIC VOLVO 240 FRONT NOSE (y = +2.26 .. +2.42) ---
    # Lower front painted valance & top nose header
    mb.add_box((0.0, 2.29, 0.155), (1.56, 0.10, 0.14), "Mat_Body", rot_euler=(-0.08, 0.0, 0.0), bevel_width=0.012)
    mb.add_box((0.0, 2.29, 0.478), (1.50, 0.09, 0.055), "Mat_Body", rot_euler=(-0.10, 0.0, 0.0), bevel_width=0.008)
    # Dark lower front air dam under bumper
    mb.add_box((0.0, 2.30, 0.08), (1.44, 0.08, 0.09), "Mat_Dark", rot_euler=(0.14, 0.0, 0.0))

    # Slanted matte-black slatted radiator grille + chrome outer frame + diagonal Volvo slash
    mb.add_box((0.0, 2.305, 0.355), (0.68, 0.075, 0.195), "Mat_Dark")
    for gx in (-0.26, -0.19, -0.12, -0.05, 0.05, 0.12, 0.19, 0.26):
        mb.add_box((gx, 2.344, 0.355), (0.014, 0.016, 0.175), "Mat_Dark")
    mb.add_box((0.0, 2.348, 0.450), (0.68, 0.016, 0.014), "Mat_Chrome")
    mb.add_box((0.0, 2.348, 0.260), (0.68, 0.016, 0.014), "Mat_Chrome")
    mb.add_strut((-0.31, 2.350, 0.275), (0.31, 2.350, 0.435), 0.016, 0.014, "Mat_Chrome", bevel_width=0.0)
    mb.add_box((0.0, 2.356, 0.355), (0.068, 0.020, 0.058), "Mat_Chrome", bevel_width=0.004)

    # Twin recessed rectangular headlamps + two-tone wrap-around White/Amber corner lamps!
    for sx in (-1.0, 1.0):
        mb.add_box((sx * 0.56, 2.295, 0.355), (0.40, 0.10, 0.195), "Mat_Dark")
        mb.add_box((sx * 0.52, 2.342, 0.355), (0.26, 0.032, 0.155), "Mat_Headlight", bevel_width=0.006)
        mb.add_box((sx * 0.52, 2.356, 0.435), (0.27, 0.010, 0.012), "Mat_Chrome")
        mb.add_box((sx * 0.52, 2.356, 0.275), (0.27, 0.010, 0.012), "Mat_Chrome")
        mb.add_box((sx * 0.708, 2.292, 0.415), (0.122, 0.108, 0.085), "Mat_Headlight", bevel_width=0.005)
        mb.add_box((sx * 0.708, 2.292, 0.315), (0.122, 0.108, 0.095), "Mat_Amber", bevel_width=0.005)

    # Protruding classic black rubber Volvo 240 impact bumper + chrome top trim + wrap corners
    mb.add_box((0.0, 2.37, 0.19), (1.62, 0.12, 0.105), "Mat_Dark", bevel_width=0.018)
    mb.add_box((0.0, 2.375, 0.246), (1.58, 0.09, 0.014), "Mat_Chrome")
    for sx in (-1.0, 1.0):
        mb.add_box((sx * 0.785, 2.20, 0.19), (0.075, 0.32, 0.102), "Mat_Dark", bevel_width=0.014)
        mb.add_box((sx * 0.795, 2.20, 0.245), (0.055, 0.30, 0.012), "Mat_Chrome")
    mb.add_box((0.0, 2.435, 0.175), (0.42, 0.018, 0.115), "Mat_Trim")

    # Subtle lived-in coastal scuff / rust character kisses
    mb.add_box((0.70, 2.425, 0.19), (0.14, 0.014, 0.036), "Mat_Rust", rot_euler=(0.0, 0.05, 0.0))
    mb.add_box((0.818, -0.84, 0.12), (0.010, 0.14, 0.052), "Mat_Rust")
    mb.add_box((-0.818, 1.78, 0.14), (0.010, 0.12, 0.048), "Mat_Rust")

    # --- REAR END & ICONIC 3-TIER STACKED TAILLIGHTS (y = -2.26 .. -2.38) ---
    # Lower rear sill (trunk opening clear x ∈ [-0.62..+0.62], z ∈ [0.24..1.01])
    mb.add_box((0.0, -2.25, 0.16), (1.54, 0.11, 0.16), "Mat_Body", bevel_width=0.010)
    # Protruding black rubber rear impact bumper + chrome top trim + wrap corners + exhaust pipe
    mb.add_box((0.0, -2.33, 0.19), (1.62, 0.12, 0.105), "Mat_Dark", bevel_width=0.018)
    mb.add_box((0.0, -2.335, 0.246), (1.58, 0.09, 0.014), "Mat_Chrome")
    for sx in (-1.0, 1.0):
        mb.add_box((sx * 0.785, -2.16, 0.19), (0.075, 0.30, 0.102), "Mat_Dark", bevel_width=0.014)
        mb.add_box((sx * 0.795, -2.16, 0.245), (0.055, 0.28, 0.012), "Mat_Chrome")
    # Single classic chrome exhaust pipe & muffler tucked cleanly underneath floorpan (z <= -0.02)
    mb.add_cylinder((0.44, -1.96, -0.068), 0.042, 0.042, 0.36, 10, "Mat_Dark", rot_euler=(math.pi * 0.5, 0.0, 0.0), smooth=True)
    mb.add_cylinder((0.44, -2.28, -0.055), 0.028, 0.028, 0.34, 10, "Mat_Chrome", rot_euler=(math.pi * 0.5, 0.0, 0.0), smooth=True)
    mb.add_cylinder((0.44, -2.445, -0.055), 0.030, 0.030, 0.05, 10, "Mat_Rust", rot_euler=(math.pi * 0.5, 0.0, 0.0), smooth=True)

    # Vertical 3-tier stacked Volvo taillights (Amber / Reverse White / Red!)
    for sx in (-1.0, 1.0):
        mb.add_box((sx * 0.71, -2.265, 0.40), (0.140, 0.095, 0.30), "Mat_Dark", bevel_width=0.007)
        mb.add_box((sx * 0.71, -2.312, 0.505), (0.118, 0.030, 0.072), "Mat_Amber", bevel_width=0.004)
        mb.add_box((sx * 0.71, -2.312, 0.428), (0.118, 0.030, 0.060), "Mat_Trim", bevel_width=0.004)
        mb.add_box((sx * 0.71, -2.312, 0.328), (0.118, 0.030, 0.125), "Mat_Taillight", bevel_width=0.005)

    # --- LONG ENGINE BAY INTERIOR (y = +0.88 .. +2.26) ---
    # Replaced by modular assets/models/wagon_engine_bay.glb (tools/blender/build_engine_bay.py)

    # --- SLEEK LOW-SLUNG 3-WINDOW ESTATE GREENHOUSE (z = 0.56 .. 1.08) ---
    # 12° inward tumblehome: beltline x = ±0.770 -> roof edge x = ±0.645
    for sx in (-1.0, 1.0):
        # Raked A-pillar (44° sleek Volvo windshield rake!)
        mb.add_strut((sx * 0.762, 0.86, 0.555), (sx * 0.642, 0.38, 1.045), 0.060, 0.060, "Mat_Body", bevel_width=0.006)
        # Thin dark B-pillar (y = -0.14)
        mb.add_strut((sx * 0.766, -0.14, 0.555), (sx * 0.644, -0.14, 1.045), 0.052, 0.064, "Mat_Dark", bevel_width=0.004)
        # Crisp slightly raked C-pillar (y = -0.99 -> -0.96)
        mb.add_strut((sx * 0.766, -0.99, 0.555), (sx * 0.644, -0.96, 1.045), 0.052, 0.072, "Mat_Dark", bevel_width=0.004)
        # Gently forward-raked estate D-pillar (y = -2.24 -> -2.12)
        mb.add_strut((sx * 0.755, -2.24, 0.555), (sx * 0.642, -2.12, 1.045), 0.074, 0.088, "Mat_Body", bevel_width=0.007)

        # Crisp thin chrome windowsill trim strip split around openable front door!
        mb.add_box((sx * 0.772, -1.18, 0.565), (0.044, 2.08, 0.018), "Mat_Chrome")
        mb.add_box((sx * 0.768, -1.185, 0.555), (0.052, 2.09, 0.014), "Mat_Dark")
        mb.add_box((sx * 0.772, 0.80, 0.565), (0.044, 0.08, 0.018), "Mat_Chrome")
        mb.add_box((sx * 0.768, 0.805, 0.555), (0.052, 0.09, 0.014), "Mat_Dark")

        # MASSIVE iconic Volvo 240 panoramic rear cargo side window (C -> D, 1.14 m wide!)
        mb.add_slab_4pt(
            [
                (sx * 0.754, -2.16, 0.580),
                (sx * 0.760, -1.03, 0.580),
                (sx * 0.648, -1.00, 1.015),
                (sx * 0.646, -2.06, 1.015),
            ],
            0.020,
            "Mat_Glass",
        )
        # Black rubber frame around rear cargo glass
        mb.add_strut((sx * 0.650, -0.98, 1.022), (sx * 0.648, -2.08, 1.022), 0.024, 0.026, "Mat_Dark", bevel_width=0.002)

    # Flush raked front windshield spanning A-pillars cleanly
    mb.add_slab_4pt(
        [
            (-0.750, 0.85, 0.565),
            (0.750, 0.85, 0.565),
            (0.634, 0.39, 1.032),
            (-0.634, 0.39, 1.032),
        ],
        0.022,
        "Mat_Glass",
    )

    # Upper roof side rails + front/rear headers (smoothly curved bevelled edges)
    mb.add_box((0.0, 0.38, 1.036), (1.29, 0.072, 0.046), "Mat_Body", bevel_width=0.014, bevel_segments=2, smooth=True)
    mb.add_box((0.0, -2.12, 1.036), (1.29, 0.076, 0.046), "Mat_Body", bevel_width=0.014, bevel_segments=2, smooth=True)
    for sx in (-1.0, 1.0):
        mb.add_strut((sx * 0.642, 0.38, 1.038), (sx * 0.642, -2.12, 1.038), 0.052, 0.048, "Mat_Body", bevel_width=0.012)
        # Crisp vintage chrome rain-gutter drip rail running full roof edge
        mb.add_box((sx * 0.668, -0.87, 1.042), (0.022, 2.54, 0.016), "Mat_Chrome")

    # Smooth domed Volvo 240 roof cap with curved brow transitions (replaces sharp 4-pt wedge)
    roof_pts = [
        (-0.654, 1.036),
        (-0.616, 1.064),
        (-0.520, 1.082),
        (-0.260, 1.090),
        (0.260, 1.090),
        (0.520, 1.082),
        (0.616, 1.064),
        (0.654, 1.036),
    ]
    roof_y_slices = [
        (-2.14, 0.992, -0.012),
        (-2.06, 1.00, 0.0),
        (-0.87, 1.00, 0.0),
        (0.32, 1.00, 0.0),
        (0.40, 0.992, -0.012),
    ]
    rings = [
        [(x * x_scl, yv, z + z_off) for (x, z) in roof_pts]
        for (yv, x_scl, z_off) in roof_y_slices
    ]
    for i in range(len(rings) - 1):
        mb.add_loft_rings(rings[i], rings[i + 1], "Mat_Body", cap_ends=(i == 0 or i == len(rings) - 2), smooth=True)
    # Subtle vintage short chrome radio antenna stub near front roof edge
    mb.add_box((0.0, 0.30, 1.096), (0.026, 0.044, 0.022), "Mat_Dark")
    mb.add_strut((0.0, 0.30, 1.102), (0.0, 0.14, 1.24), 0.007, 0.007, "Mat_Chrome", bevel_width=0.0)

    # Interior dark headliner + rearview mirror mount (for hanging pine air freshener!)
    mb.add_box((0.0, -0.87, 1.022), (1.22, 2.44, 0.018), "Mat_Dark")
    mb.add_box((0.0, 0.44, 1.010), (0.05, 0.05, 0.036), "Mat_Dark")
    mb.add_box((0.0, 0.48, 0.960), (0.17, 0.036, 0.052), "Mat_Dark", bevel_width=0.005)

    # --- LOWERED RETRO 90s INTERIOR with genuine hollow recessed glovebox cavity (x=0.19..0.57, z=0.385..0.510, y=0.53..0.75) ---
    mb.add_box((-0.26, 0.70, 0.48), (0.90, 0.34, 0.22), "Mat_Dark", bevel_width=0.014)  # Left/center dash
    mb.add_box((0.64, 0.70, 0.48), (0.14, 0.34, 0.22), "Mat_Dark", bevel_width=0.012)   # Far-right bolster
    mb.add_box((0.38, 0.70, 0.550), (0.38, 0.34, 0.080), "Mat_Dark", bevel_width=0.008) # Upper dash cap
    mb.add_box((0.38, 0.70, 0.3775), (0.38, 0.34, 0.015), "Mat_Dark", bevel_width=0.004) # Lower dash lip
    # Recessed hollow inner liner
    mb.add_box((0.38, 0.81, 0.448), (0.38, 0.12, 0.130), "Mat_Carpet")
    mb.add_box((0.38, 0.64, 0.391), (0.36, 0.22, 0.012), "Mat_Carpet")
    mb.add_box((0.38, 0.64, 0.506), (0.36, 0.22, 0.012), "Mat_Carpet")
    mb.add_box((0.196, 0.64, 0.448), (0.012, 0.22, 0.125), "Mat_Carpet")
    mb.add_box((0.564, 0.64, 0.448), (0.012, 0.22, 0.125), "Mat_Carpet")
    mb.add_box((-0.36, 0.67, 0.595), (0.42, 0.22, 0.07), "Mat_Dark", bevel_width=0.010)  # Gauge binnacle
    mb.add_box((0.0, 0.53, 0.44), (0.26, 0.055, 0.12), "Mat_Chrome", bevel_width=0.004)  # Stereo bezel
    mb.add_box((0.0, 0.36, 0.18), (0.20, 0.46, 0.14), "Mat_Dark", bevel_width=0.012)  # Center console
    mb.add_strut((0.0, 0.30, 0.22), (0.0, 0.28, 0.42), 0.020, 0.020, "Mat_Chrome", bevel_width=0.0)  # Shifter
    mb.add_cylinder((0.0, 0.28, 0.435), 0.028, 0.022, 0.042, 8, "Mat_Dark")
    # Steering column & wheel stub (matches SteeringWheelPivot)
    mb.add_strut((-0.36, 0.58, 0.49), (-0.36, 0.38, 0.56), 0.042, 0.042, "Mat_Dark", bevel_width=0.004)

    # Vintage tan bucket seats with iconic open Volvo headrests
    for sx in (-1.0, 1.0):
        mb.add_box((sx * 0.35, -0.02, 0.20), (0.46, 0.46, 0.12), "Mat_Interior", bevel_width=0.018)
        mb.add_box((sx * 0.35, -0.24, 0.47), (0.44, 0.11, 0.48), "Mat_Interior", rot_euler=(0.16, 0.0, 0.0), bevel_width=0.018)
        # Open-frame headrest bar
        mb.add_box((sx * 0.35, -0.30, 0.78), (0.22, 0.075, 0.11), "Mat_Interior", bevel_width=0.012)
        for hx in (-0.06, 0.06):
            mb.add_strut((sx * 0.35 + hx, -0.28, 0.68), (sx * 0.35 + hx, -0.30, 0.75), 0.018, 0.018, "Mat_Dark", bevel_width=0.0)

    # Rear bench seat separating cabin from huge 1.40 m cargo bay
    mb.add_box((0.0, -0.78, 0.20), (1.38, 0.44, 0.12), "Mat_Interior", bevel_width=0.016)
    mb.add_box((0.0, -0.96, 0.44), (1.38, 0.10, 0.40), "Mat_Interior", rot_euler=(0.12, 0.0, 0.0), bevel_width=0.014)

    obj = mb.finalize()
    apply_smooth_polish(obj, angle_deg=38.0)
    return obj


def build_wagon_hood(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Long sculpted Volvo 240 hood with origin at HoodPivot (0, +0.86, 0.56)."""
    mb = MeshBuilder("WagonHood", [mats["body"], mats["dark"], mats["chrome"], mats["rust"]])
    # Long sleek hood slab (local y = 0.00 .. +1.46 -> world y = +0.86 .. +2.32!)
    mb.add_box(
        (0.0, 0.73, -0.025),
        (1.48, 1.46, 0.048),
        "Mat_Body",
        rot_euler=(-0.045, 0.0, 0.0),
        bevel_width=0.018,
        bevel_segments=2,
        smooth=True,
    )
    # Iconic raised central Volvo hood crown plateau
    mb.add_box(
        (0.0, 0.70, 0.006),
        (0.70, 1.36, 0.028),
        "Mat_Body",
        rot_euler=(-0.045, 0.0, 0.0),
        bevel_width=0.016,
        bevel_segments=2,
        smooth=True,
    )
    # Dark cowl vents near windshield base
    for sx in (-0.34, 0.34):
        mb.add_box((sx, 0.10, 0.014), (0.34, 0.085, 0.016), "Mat_Dark", bevel_width=0.004)
    # Front chrome nose lip + subtle coastal chip rust kiss
    mb.add_box((0.0, 1.455, -0.062), (1.44, 0.028, 0.020), "Mat_Chrome")
    mb.add_box((-0.24, 1.435, -0.050), (0.32, 0.030, 0.010), "Mat_Rust")

    # Underside dark insulation pad & subtle X-rib bracing recessed cleanly along -0.045 rad hood slope
    # Local z stays just under the -0.048 slab underside so closed hood clears all engine bay parts.
    def _hood_under_z(ly: float, drop: float = 0.0) -> float:
        return -0.025 + (ly - 0.73) * math.tan(-0.045) - 0.024 - drop

    pad_y0, pad_y1 = 0.24, 1.20
    pad_ym = (pad_y0 + pad_y1) * 0.5
    mb.add_box(
        (0.0, pad_ym, _hood_under_z(pad_ym, 0.008)),
        (1.06, pad_y1 - pad_y0, 0.014),
        "Mat_Dark",
        rot_euler=(-0.045, 0.0, 0.0),
        bevel_width=0.003,
    )
    # Perimeter frame ribs
    frame_y0, frame_y1, frame_x = 0.19, 1.25, 0.56
    mb.add_strut((-frame_x, frame_y0, _hood_under_z(frame_y0, 0.015)), (frame_x, frame_y0, _hood_under_z(frame_y0, 0.015)), 0.036, 0.016, "Mat_Body", bevel_width=0.002)
    mb.add_strut((-frame_x, frame_y1, _hood_under_z(frame_y1, 0.015)), (frame_x, frame_y1, _hood_under_z(frame_y1, 0.015)), 0.036, 0.016, "Mat_Body", bevel_width=0.002)
    mb.add_strut((-frame_x, frame_y0, _hood_under_z(frame_y0, 0.015)), (-frame_x, frame_y1, _hood_under_z(frame_y1, 0.015)), 0.036, 0.016, "Mat_Body", bevel_width=0.002)
    mb.add_strut((frame_x, frame_y0, _hood_under_z(frame_y0, 0.015)), (frame_x, frame_y1, _hood_under_z(frame_y1, 0.015)), 0.036, 0.016, "Mat_Body", bevel_width=0.002)
    # Classic X-rib bracing across the insulation pad
    mb.add_strut((-frame_x, frame_y0, _hood_under_z(frame_y0, 0.018)), (frame_x, frame_y1, _hood_under_z(frame_y1, 0.018)), 0.034, 0.012, "Mat_Body", bevel_width=0.002)
    mb.add_strut((frame_x, frame_y0, _hood_under_z(frame_y0, 0.018)), (-frame_x, frame_y1, _hood_under_z(frame_y1, 0.018)), 0.034, 0.012, "Mat_Body", bevel_width=0.002)
    # Center striker loop near front latch (aligns with radiator support latch at world y=2.22)
    mb.add_box((0.0, 1.36, _hood_under_z(1.36, 0.022)), (0.06, 0.04, 0.032), "Mat_Chrome", bevel_width=0.003)
    obj = mb.finalize()
    apply_smooth_polish(obj, angle_deg=38.0)
    return obj


def build_wagon_tailgate(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Sleek tapered Volvo 240 tailgate with origin at TrunkLidPivot (0, -2.14, 1.04)."""
    mb = MeshBuilder(
        "WagonTailgate",
        [mats["body"], mats["glass"], mats["trim"], mats["chrome"], mats["dark"], mats["sticker"], mats["rust"]],
    )
    # Upper rail matching narrow roof hinge width (±0.63)
    mb.add_box((0.0, -0.012, -0.035), (1.27, 0.068, 0.062), "Mat_Body", bevel_width=0.007)
    # Gently forward-raked side window frames matching D-pillar tumblehome
    for sx in (-1.0, 1.0):
        mb.add_strut((sx * 0.620, -0.016, -0.040), (sx * 0.725, -0.105, -0.46), 0.070, 0.068, "Mat_Body", bevel_width=0.006)
    # Wide trapezoidal rear estate window
    mb.add_slab_4pt(
        [
            (-0.695, -0.098, -0.44),
            (0.695, -0.098, -0.44),
            (0.590, -0.018, -0.05),
            (-0.590, -0.018, -0.05),
        ],
        0.022,
        "Mat_Glass",
    )
    # Rear wiper blade
    mb.add_box((0.12, -0.122, -0.39), (0.42, 0.016, 0.018), "Mat_Dark")
    mb.add_cylinder((0.0, -0.122, -0.41), 0.020, 0.020, 0.028, 8, "Mat_Dark", rot_euler=(math.pi * 0.5, 0.0, 0.0))
    # Lower sculpted tailgate panel (local z = -0.46 .. -0.80 -> world z = 0.58 .. 0.24)
    mb.add_box((0.0, -0.108, -0.63), (1.42, 0.088, 0.34), "Mat_Body", bevel_width=0.016, bevel_segments=2, smooth=True)
    # Recessed license plate pocket, cream plate & chrome handle bar
    mb.add_box((0.0, -0.148, -0.64), (0.48, 0.024, 0.155), "Mat_Dark")
    mb.add_box((0.0, -0.160, -0.64), (0.40, 0.018, 0.118), "Mat_Trim")
    mb.add_box((0.0, -0.156, -0.505), (0.28, 0.032, 0.030), "Mat_Chrome", bevel_width=0.004)
    # Coastal travel bumper sticker + subtle bottom edge rust kiss
    mb.add_box((-0.46, -0.154, -0.70), (0.22, 0.010, 0.082), "Mat_Sticker", rot_euler=(0.0, -0.06, 0.0))
    mb.add_box((-0.46, -0.157, -0.70), (0.18, 0.008, 0.022), "Mat_Body", rot_euler=(0.0, -0.06, 0.0))
    mb.add_box((0.44, -0.152, -0.785), (0.20, 0.012, 0.026), "Mat_Rust")
    obj = mb.finalize()
    apply_smooth_polish(obj, angle_deg=38.0)
    return obj


def build_wagon_front_door(mats: dict[str, bpy.types.Material], side: float) -> bpy.types.Object:
    """Openable hinged Volvo 240 front door with origin at exact front hinge pivot."""
    pivot = DOOR_FL_PIVOT_BLENDER if side < 0 else DOOR_FR_PIVOT_BLENDER
    px, py, pz = pivot.x, pivot.y, pivot.z
    name = "WagonDoorFL" if side < 0 else "WagonDoorFR"
    mb = MeshBuilder(name, [mats["body"], mats["dark"], mats["chrome"], mats["glass"], mats["interior"]])

    def rel(x: float, y: float, z: float) -> tuple[float, float, float]:
        return (x - px, y - py, z - pz)

    # Sculpted outer & inner door skin inset slightly (-0.004 m) for crisp flush panel gap
    def door_ring(yv: float) -> list[tuple[float, float, float]]:
        pts: list[tuple[float, float, float]] = [rel(side * 0.715, yv, 0.078)]
        for frac in (0.0, 0.25, 0.55, 0.80, 1.0):
            zl = 0.078 + (0.560 - 0.078) * frac
            pts.append(rel(side * (_outer_x_at_z(zl, yv) - 0.004), yv, zl))
        pts.append(rel(side * 0.715, yv, 0.560))
        return pts

    mb.add_loft_rings(door_ring(-0.135), door_ring(0.755), "Mat_Body", cap_ends=True, smooth=True)

    # Interior vintage tan door card + dark armrest & grab handle
    mb.add_box(rel(side * 0.706, 0.31, 0.32), (0.022, 0.85, 0.44), "Mat_Interior", bevel_width=0.005)
    mb.add_box(rel(side * 0.678, 0.32, 0.30), (0.044, 0.36, 0.045), "Mat_Dark", bevel_width=0.006)
    mb.add_box(rel(side * 0.686, 0.54, 0.43), (0.022, 0.12, 0.032), "Mat_Chrome", bevel_width=0.003)

    # Waistline black + chrome rub strip on door
    x0 = _outer_x_at_z(0.445, -0.135)
    x1 = _outer_x_at_z(0.445, 0.755)
    mb.add_strut(rel(side * (x0 + 0.002), -0.135, 0.445), rel(side * (x1 + 0.002), 0.755, 0.445), 0.016, 0.032, "Mat_Dark", bevel_width=0.002)
    mb.add_strut(rel(side * (x0 + 0.008), -0.135, 0.445), rel(side * (x1 + 0.008), 0.755, 0.445), 0.008, 0.012, "Mat_Chrome", bevel_width=0.0)

    # Recessed outer black/chrome horizontal door handle
    hy = 0.02
    hx = _outer_x_at_z(0.495, hy)
    mb.add_box(rel(side * (hx + 0.006), hy, 0.495), (0.018, 0.135, 0.034), "Mat_Dark", bevel_width=0.003)
    mb.add_box(rel(side * (hx + 0.014), hy, 0.495), (0.008, 0.095, 0.014), "Mat_Chrome")

    # Sleek 90s oval recessed side mirror angled inward toward the driver (L: +22°, R: -35°)
    mirror_rim_world = (side * 0.925, 0.59, 0.635)
    stalk_base_world = (side * 0.762, 0.635, 0.565)
    cant_deg = 22.0 if side < 0 else -35.0
    cant_rad = math.radians(cant_deg)
    rx, rz = 0.082, 0.052
    cos_c, sin_c = math.cos(cant_rad), math.sin(cant_rad)

    def _m_pt(mx: float, my: float, mz: float) -> tuple[float, float, float]:
        wx = mirror_rim_world[0] + mx * cos_c - my * sin_c
        wy = mirror_rim_world[1] + mx * sin_c + my * cos_c
        wz = mirror_rim_world[2] + mz
        return rel(wx, wy, wz)

    # Flush door sail pad & contoured slim stalk entering inner-bottom of oval shell
    mb.add_box(rel(*stalk_base_world), (0.026, 0.095, 0.068), "Mat_Dark", bevel_width=0.006, bevel_segments=2, smooth=True)
    stalk_end = _m_pt(-side * rx * 0.68, 0.024, -rz * 0.36)
    mb.add_strut(rel(*stalk_base_world), stalk_end, 0.022, 0.020, "Mat_Dark", bevel_width=0.004)

    # 16-segment lofted oval recessed shell (recessed cup at y_m=0.000..+0.015, domed cap to +0.056)
    segs = 16
    ring_defs = [
        (0.855, 0.015),  # 0: recessed backplate rim
        (0.855, 0.002),  # 1: inner recessed wall
        (0.880, 0.000),  # 2: inner bezel lip
        (1.000, 0.000),  # 3: outer bezel rim
        (1.020, 0.014),  # 4: outer shoulder
        (0.920, 0.034),  # 5: aero taper mid
        (0.680, 0.049),  # 6: aero dome ring
        (0.320, 0.056),  # 7: front dome cap
    ]
    rings = []
    for scl, ym in ring_defs:
        rings.append([
            mb.bm.verts.new(_m_pt(rx * scl * math.cos(2.0 * math.pi * i / segs), ym, rz * scl * math.sin(2.0 * math.pi * i / segs)))
            for i in range(segs)
        ])
    shell_faces = []
    for r_i in range(len(rings) - 1):
        ra, rb = rings[r_i], rings[r_i + 1]
        for i in range(segs):
            j = (i + 1) % segs
            shell_faces.append(mb.bm.faces.new([ra[i], ra[j], rb[j], rb[i]]))
    shell_faces.append(mb.bm.faces.new(list(reversed(rings[0]))))  # dark recessed backplate
    shell_faces.append(mb.bm.faces.new(rings[-1]))  # front dome center cap
    bmesh.ops.recalc_face_normals(mb.bm, faces=shell_faces)
    mb._assign_mat(shell_faces, "Mat_Dark", smooth=True)

    # Door windowsill chrome + dark weatherstrip
    mb.add_box(rel(side * 0.772, 0.31, 0.565), (0.044, 0.89, 0.018), "Mat_Chrome")
    mb.add_box(rel(side * 0.768, 0.31, 0.555), (0.052, 0.89, 0.014), "Mat_Dark")

    # Upper framed door window surround matching Volvo 240 tumblehome & A-pillar rake
    mb.add_strut(rel(side * 0.760, 0.74, 0.560), rel(side * 0.646, 0.37, 1.028), 0.036, 0.036, "Mat_Dark", bevel_width=0.003)
    mb.add_strut(rel(side * 0.646, 0.37, 1.028), rel(side * 0.648, -0.135, 1.028), 0.038, 0.036, "Mat_Body", bevel_width=0.004)
    mb.add_strut(rel(side * 0.764, -0.135, 0.560), rel(side * 0.648, -0.135, 1.028), 0.036, 0.036, "Mat_Dark", bevel_width=0.003)

    # Flush tinted front door window glass
    glass_pts = [
        (-0.754 * (-side), -0.125, 0.575),
        (-0.750 * (-side), 0.720, 0.575),
        (-0.648 * (-side), 0.365, 1.012),
        (-0.650 * (-side), -0.125, 1.012),
    ]
    if side < 0:
        door_obj = mb.finalize()
        apply_smooth_polish(door_obj, angle_deg=38.0)
        glass_origin_world = Vector((-0.752, 0.30, 0.568))
        glass_mb = MeshBuilder("DriverWindowGlass", [mats["glass"]])
        glass_mb.add_slab_4pt(
            [
                (x - glass_origin_world.x, y - glass_origin_world.y, z - glass_origin_world.z)
                for (x, y, z) in glass_pts
            ],
            0.018,
            "Mat_Glass",
        )
        glass_obj = glass_mb.finalize()
        glass_obj.parent = door_obj
        glass_obj.location = Vector(rel(glass_origin_world.x, glass_origin_world.y, glass_origin_world.z))
        return door_obj

    mb.add_slab_4pt(
        [
            rel(side * 0.754, -0.125, 0.575),
            rel(side * 0.750, 0.720, 0.575),
            rel(side * 0.648, 0.365, 1.012),
            rel(side * 0.650, -0.125, 1.012),
        ],
        0.018,
        "Mat_Glass",
    )
    door_obj = mb.finalize()
    apply_smooth_polish(door_obj, angle_deg=38.0)
    return door_obj


def build_wagon_wheel(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Classic Volvo 240 silver recessed 4-slot steelie wheel (radius 0.30 m matching physics!)."""
    mb = MeshBuilder("WagonWheel", [mats["tire"], mats["rim"], mats["chrome"], mats["dark"]])
    # Tire carcass (radius 0.30 m, width 0.21 m)
    mb.add_cylinder((0.0, 0.0, 0.0), WHEEL_RADIUS, WHEEL_RADIUS, 0.20, 16, "Mat_Tire", rot_euler=(0.0, math.pi * 0.5, 0.0), smooth=True)
    for sx in (-1.0, 1.0):
        mb.add_cylinder(
            (sx * 0.106, 0.0, 0.0),
            0.278 if sx < 0 else WHEEL_RADIUS,
            WHEEL_RADIUS if sx < 0 else 0.278,
            0.028,
            16,
            "Mat_Tire",
            rot_euler=(0.0, math.pi * 0.5, 0.0),
            smooth=True,
        )
    # Bright silver Volvo steelie outer rim lip + recessed dark backing + 4 crisp dish cutouts
    mb.add_cylinder((-0.104, 0.0, 0.0), 0.198, 0.198, 0.026, 16, "Mat_Rim", rot_euler=(0.0, math.pi * 0.5, 0.0), smooth=True)
    mb.add_cylinder((-0.114, 0.0, 0.0), 0.168, 0.168, 0.018, 16, "Mat_Dark", rot_euler=(0.0, math.pi * 0.5, 0.0), smooth=False)
    # 4 crisp radial silver dish spokes (creates authentic Volvo 4-slot steelie contrast!)
    for i in range(4):
        ang = (i / 4.0) * math.tau + math.pi * 0.25
        sy = math.cos(ang) * 0.118
        sz = math.sin(ang) * 0.118
        mb.add_box((-0.126, sy, sz), (0.022, 0.112, 0.048), "Mat_Rim", rot_euler=(ang, 0.0, 0.0), bevel_width=0.004)
    # Outer bright silver lip ring accents framing the dark slots
    for i in range(8):
        ang = (i / 8.0) * math.tau
        ry = math.cos(ang) * 0.178
        rz = math.sin(ang) * 0.178
        mb.add_box((-0.124, ry, rz), (0.020, 0.044, 0.145), "Mat_Rim", rot_euler=(ang, 0.0, 0.0), bevel_width=0.003)
    # Center silver hub dish + chrome cap + 5 lug nuts
    mb.add_cylinder((-0.130, 0.0, 0.0), 0.098, 0.098, 0.022, 12, "Mat_Rim", rot_euler=(0.0, math.pi * 0.5, 0.0), smooth=True)
    mb.add_cylinder((-0.142, 0.0, 0.0), 0.044, 0.052, 0.020, 12, "Mat_Chrome", rot_euler=(0.0, math.pi * 0.5, 0.0), smooth=True)
    for i in range(5):
        ang = (i / 5.0) * math.tau
        ly = math.cos(ang) * 0.072
        lz = math.sin(ang) * 0.072
        mb.add_cylinder((-0.140, ly, lz), 0.011, 0.011, 0.016, 6, "Mat_Dark", rot_euler=(0.0, math.pi * 0.5, 0.0))
    # Inner brake backing plate
    mb.add_cylinder((0.090, 0.0, 0.0), 0.178, 0.178, 0.036, 12, "Mat_Dark", rot_euler=(0.0, math.pi * 0.5, 0.0), smooth=True)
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
    for child in obj.children_recursive:
        child.select_set(True)
    bpy.context.view_layer.objects.active = obj
    saved_loc = obj.location.copy()
    saved_rot = obj.rotation_euler.copy()
    obj.location = Vector((0.0, 0.0, 0.0))
    obj.rotation_euler = (0.0, 0.0, 0.0)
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
    obj.rotation_euler = saved_rot
    total_tris = tri_count(obj) + sum(tri_count(c) for c in obj.children_recursive if c.type == "MESH")
    print(f"[EXPORT_GLB] {filepath} tris={total_tris}")


def render_audit_sheet(
    out_path: str,
    hood: bpy.types.Object,
    tailgate: bpy.types.Object,
    door_fl: bpy.types.Object,
    door_fr: bpy.types.Object,
) -> None:
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 24
    scene.cycles.use_denoising = False
    scene.render.resolution_x = 640
    scene.render.resolution_y = 360
    scene.render.image_settings.file_format = "PNG"

    world = bpy.data.worlds.new("AuditWorld")
    scene.world = world
    world.use_nodes = True
    bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = (0.76, 0.79, 0.82, 1.0)
    bg.inputs["Strength"].default_value = 0.90

    floor_bm = bmesh.new()
    # Ground touches bottom of tires (wheel center z=0.04, radius 0.30 -> ground z=-0.26)
    bmesh.ops.create_grid(floor_bm, x_segments=1, y_segments=1, size=14.0, matrix=Matrix.Translation((0.0, 0.0, -0.26)))
    floor_mesh = bpy.data.meshes.new("AuditFloor")
    floor_bm.to_mesh(floor_mesh)
    floor_bm.free()
    floor_obj = bpy.data.objects.new("AuditFloor", floor_mesh)
    bpy.context.collection.objects.link(floor_obj)
    floor_obj.data.materials.append(make_material("Mat_AuditFloor", (0.56, 0.54, 0.50, 1.0), roughness=0.92))

    sun_data = bpy.data.lights.new("AuditSun", type="SUN")
    sun_data.energy = 3.3
    sun_data.color = (1.0, 0.94, 0.84)
    sun_obj = bpy.data.objects.new("AuditSun", sun_data)
    sun_obj.rotation_euler = (math.radians(48.0), math.radians(16.0), math.radians(38.0))
    bpy.context.collection.objects.link(sun_obj)

    fill_data = bpy.data.lights.new("AuditFill", type="SUN")
    fill_data.energy = 1.0
    fill_data.color = (0.74, 0.86, 1.0)
    fill_obj = bpy.data.objects.new("AuditFill", fill_data)
    fill_obj.rotation_euler = (math.radians(65.0), 0.0, math.radians(-140.0))
    bpy.context.collection.objects.link(fill_obj)

    cam_data = bpy.data.cameras.new("AuditCam")
    cam_data.lens = 45.0
    cam_obj = bpy.data.objects.new("AuditCam", cam_data)
    bpy.context.collection.objects.link(cam_obj)
    scene.camera = cam_obj

    views = [
        ("front34", Vector((-4.6, 5.0, 1.65)), Vector((0.0, 0.1, 0.42)), False),
        ("rear34", Vector((4.5, -5.0, 1.65)), Vector((0.0, -0.1, 0.45)), False),
        ("side", Vector((-7.2, 0.0, 0.55)), Vector((0.0, 0.0, 0.44)), False),
        ("open_bay", Vector((-4.0, 4.4, 1.95)), Vector((0.0, 0.4, 0.50)), True),
    ]

    temp_paths: list[str] = []
    for label, pos, target, open_lids in views:
        if open_lids:
            hood.rotation_euler = (math.radians(52.0), 0.0, 0.0)
            tailgate.rotation_euler = (math.radians(-105.0), 0.0, 0.0)
            door_fl.rotation_euler = (0.0, 0.0, math.radians(-58.0))
            door_fr.rotation_euler = (0.0, 0.0, math.radians(58.0))
        else:
            hood.rotation_euler = (0.0, 0.0, 0.0)
            tailgate.rotation_euler = (0.0, 0.0, 0.0)
            door_fl.rotation_euler = (0.0, 0.0, 0.0)
            door_fr.rotation_euler = (0.0, 0.0, 0.0)
        cam_obj.location = pos
        cam_obj.rotation_euler = (target - pos).to_track_quat("-Z", "Y").to_euler()
        tmp_png = os.path.join(AUDIT_DIR, f"_tmp_wagon_v2_1_{label}.png")
        scene.render.filepath = tmp_png
        bpy.ops.render.render(write_still=True)
        temp_paths.append(tmp_png)

    hood.rotation_euler = (0.0, 0.0, 0.0)
    tailgate.rotation_euler = (0.0, 0.0, 0.0)
    door_fl.rotation_euler = (0.0, 0.0, 0.0)
    door_fr.rotation_euler = (0.0, 0.0, 0.0)

    w, h = 640, 360
    sheet = bpy.data.images.new("WagonV21AuditSheet", width=w * 2, height=h * 2, alpha=False)
    out_pixels = [0.0] * (w * 2 * h * 2 * 4)
    offsets = [(0, h), (w, h), (0, 0), (w, 0)]
    for tmp_png, (ox, oy) in zip(temp_paths, offsets):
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

    for p in temp_paths:
        if os.path.exists(p):
            os.remove(p)
    for tmp_obj in (floor_obj, sun_obj, fill_obj, cam_obj):
        bpy.data.objects.remove(tmp_obj, do_unlink=True)
    print(f"[AUDIT_SHEET] {out_path}")


def main() -> None:
    clear_scene()
    mats = create_materials()

    body = build_wagon_body(mats)
    hood = build_wagon_hood(mats)
    tailgate = build_wagon_tailgate(mats)
    door_fl = build_wagon_front_door(mats, -1.0)
    door_fr = build_wagon_front_door(mats, 1.0)
    wheel = build_wagon_wheel(mats)

    export_glb_single(body, os.path.join(MODELS_DIR, "wagon_body.glb"))
    export_glb_single(hood, os.path.join(MODELS_DIR, "wagon_hood.glb"))
    export_glb_single(tailgate, os.path.join(MODELS_DIR, "wagon_tailgate.glb"))
    export_glb_single(door_fl, os.path.join(MODELS_DIR, "wagon_door_fl.glb"))
    export_glb_single(door_fr, os.path.join(MODELS_DIR, "wagon_door_fr.glb"))
    export_glb_single(wheel, os.path.join(MODELS_DIR, "wagon_wheel.glb"))

    hood.location = HOOD_PIVOT_BLENDER
    tailgate.location = TAILGATE_PIVOT_BLENDER
    door_fl.location = DOOR_FL_PIVOT_BLENDER
    door_fr.location = DOOR_FR_PIVOT_BLENDER
    wheel.name = "WagonWheel_FL"
    wheel.location = WHEEL_POSITIONS_BLENDER[0][1]
    for suffix, pos, flip_z in WHEEL_POSITIONS_BLENDER[1:]:
        inst = wheel.copy()
        inst.name = f"WagonWheel_{suffix}"
        inst.location = pos
        if flip_z:
            inst.rotation_euler = (0.0, 0.0, math.pi)
        bpy.context.collection.objects.link(inst)

    total_tris = (
        tri_count(body)
        + tri_count(hood)
        + tri_count(tailgate)
        + tri_count(door_fl)
        + tri_count(door_fr)
        + tri_count(wheel) * 4
    )
    print(f"[WAGON_TOTAL_TRIS] {total_tris}")

    render_audit_sheet(AUDIT_PNG, hood, tailgate, door_fl, door_fr)

    os.makedirs(os.path.dirname(BLEND_PATH), exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=BLEND_PATH)
    print(f"[BLEND_SAVED] {BLEND_PATH}")


if __name__ == "__main__":
    main()
