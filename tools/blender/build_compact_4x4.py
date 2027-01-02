"""
Coastline '94 — Procedural Retro Low-Poly Compact 90s 4x4 (Fiat Panda 4x4 / Lada Niva vibe)
Exports modular glTF 2.0 (.glb) assets aligned to CarSpec "compact_4x4" pivots:
  - assets/models/compact4x4_body.glb
  - assets/models/compact4x4_hood.glb
  - assets/models/compact4x4_tailgate.glb
  - assets/models/compact4x4_door_fl.glb (includes child DriverWindowGlass)
  - assets/models/compact4x4_door_fr.glb
  - assets/models/compact4x4_wheel.glb (chunky knobby tire, radius 0.33 m, outer face -X)

Coordinate mapping (Blender -> Godot export_yup=True):
  Blender (bx, by, bz) -> Godot (gx, gy, gz) = (bx, bz, -by)
  +X = Right | +Y = Front (Godot -Z) | +Z = Up (Godot +Y)
"""

import math
import os
import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

PROJECT_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
BLEND_PATH = os.path.join(PROJECT_ROOT, "assets", "blender", "coastline94_compact4x4.blend")
MODELS_DIR = os.path.join(PROJECT_ROOT, "assets", "models")
AUDIT_DIR = os.environ.get(
    "AUDIT_DIR",
    r"C:\Users\SUHABAYAR\.gemini\antigravity\brain\b0b62916-2293-4f6c-85fb-2b601e175161\scratch",
)
AUDIT_PNG = os.path.join(AUDIT_DIR, "blender_compact4x4_audit.png")

HOOD_PIVOT = Vector((0.0, 0.68, 0.66))
TAILGATE_PIVOT = Vector((0.0, -1.72, 0.24))
DOOR_FL_PIVOT = Vector((-0.74, 0.60, 0.36))
DOOR_FR_PIVOT = Vector((0.74, 0.60, 0.36))
WHEELS = [
    ("FL", Vector((-0.75, 1.12, 0.04)), False),
    ("FR", Vector((0.75, 1.12, 0.04)), True),
    ("RL", Vector((-0.75, -1.12, 0.04)), False),
    ("RR", Vector((0.75, -1.12, 0.04)), True),
]
WHEEL_RADIUS = 0.33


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
        "body": make_material("Mat_Body", (0.78, 0.60, 0.16, 1.0), roughness=0.46, metallic=0.10),
        "trim": make_material("Mat_Trim", (0.86, 0.83, 0.74, 1.0), roughness=0.62, metallic=0.02),
        "dark": make_material("Mat_Dark", (0.14, 0.14, 0.16, 1.0), roughness=0.90, metallic=0.04),
        "rollbar": make_material("Mat_RollBar", (0.11, 0.115, 0.125, 1.0), roughness=0.42, metallic=0.55),
        "chrome": make_material("Mat_Chrome", (0.82, 0.84, 0.86, 1.0), roughness=0.28, metallic=0.86),
        "glass": make_material("Mat_Glass", (0.46, 0.70, 0.78, 1.0), roughness=0.10, metallic=0.08, alpha=0.34),
        "interior": make_material("Mat_Interior", (0.34, 0.30, 0.24, 1.0), roughness=0.92),
        "carpet": make_material("Mat_Carpet", (0.13, 0.13, 0.13, 1.0), roughness=0.96),
        "headlight": make_material(
            "Mat_Headlight",
            (0.96, 0.93, 0.80, 1.0),
            roughness=0.18,
            emission_color=(1.0, 0.92, 0.72, 1.0),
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
        "tire": make_material("Mat_Tire", (0.10, 0.10, 0.11, 1.0), roughness=0.96),
        "rim": make_material("Mat_Rim", (0.76, 0.76, 0.74, 1.0), roughness=0.40, metallic=0.42),
    }


class MB:
    def __init__(self, name: str, mats: dict[str, bpy.types.Material]) -> None:
        self.name = name
        self.mat_list = list(mats.values())
        self.mat_idx = {m.name: i for i, m in enumerate(self.mat_list)}
        self.mats = mats
        self.bm = bmesh.new()

    def _assign(self, faces: list[bmesh.types.BMFace], key: str, smooth: bool = False) -> None:
        idx = self.mat_idx[self.mats[key].name]
        for f in faces:
            if f.is_valid:
                f.material_index = idx
                f.smooth = smooth

    def box(
        self,
        center: tuple[float, float, float],
        size: tuple[float, float, float],
        key: str,
        rot: tuple[float, float, float] = (0.0, 0.0, 0.0),
        bevel: float = 0.0,
        segments: int = 2,
        smooth: bool = False,
    ) -> None:
        m = Matrix.Translation(Vector(center)) @ Euler(rot, "XYZ").to_matrix().to_4x4() @ Matrix.Diagonal((*size, 1.0))
        res = bmesh.ops.create_cube(self.bm, size=1.0, matrix=m)
        verts = res["verts"]
        faces = list({f for v in verts for f in v.link_faces})
        self._assign(faces, key, smooth)
        if bevel > 0.0:
            edges = list({e for v in verts for e in v.link_edges})
            bres = bmesh.ops.bevel(self.bm, geom=edges, offset=bevel, segments=segments, profile=0.5, affect="EDGES", clamp_overlap=True)
            bfaces = [g for g in bres.get("faces", []) if isinstance(g, bmesh.types.BMFace)]
            self._assign(bfaces, key, smooth)

    def loft_rings(
        self,
        ring_a: list[tuple[float, float, float]],
        ring_b: list[tuple[float, float, float]],
        key: str,
        cap_ends: bool = True,
        smooth: bool = True,
    ) -> None:
        va = [self.bm.verts.new(p) for p in ring_a]
        vb = [self.bm.verts.new(p) for p in ring_b]
        faces = []
        n = len(ring_a)
        for i in range(n):
            j = (i + 1) % n
            faces.append(self.bm.faces.new([va[i], va[j], vb[j], vb[i]]))
        if cap_ends:
            faces.append(self.bm.faces.new(list(reversed(va))))
            faces.append(self.bm.faces.new(vb))
        self._assign(faces, key, smooth)

    def add_strut(
        self,
        p0: tuple[float, float, float],
        p1: tuple[float, float, float],
        sx: float,
        sy: float,
        key: str,
        bevel: float = 0.003,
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
        self._assign(faces, key, False)
        if bevel > 0.0:
            edges = list({e for v in verts for e in v.link_edges})
            bres = bmesh.ops.bevel(self.bm, geom=edges, offset=bevel, segments=1, profile=0.5, affect="EDGES", clamp_overlap=True)
            bfaces = [g for g in bres.get("faces", []) if isinstance(g, bmesh.types.BMFace)]
            self._assign(bfaces, key, False)

    def add_tubular_roll_bar(
        self,
        y_pos: float,
        base_x: float = 0.692,
        top_x: float = 0.615,
        base_z: float = 0.665,
        top_z: float = 1.215,
        radius: float = 0.032,
        corner_r: float = 0.14,
        tube_segs: int = 12,
        arc_segs: int = 6,
        key: str = "rollbar",
    ) -> None:
        # Clean XZ-plane U-shaped hoop with curved upper corners (zero twist!)
        pts: list[Vector] = [Vector((-base_x, y_pos, base_z))]
        lc = Vector((-top_x + corner_r, y_pos, top_z - corner_r))
        for i in range(arc_segs + 1):
            ang = math.pi - (math.pi * 0.5) * (float(i) / float(arc_segs))
            pts.append(lc + Vector((math.cos(ang) * corner_r, 0.0, math.sin(ang) * corner_r)))
        rc = Vector((top_x - corner_r, y_pos, top_z - corner_r))
        for i in range(arc_segs + 1):
            ang = math.pi * 0.5 - (math.pi * 0.5) * (float(i) / float(arc_segs))
            pts.append(rc + Vector((math.cos(ang) * corner_r, 0.0, math.sin(ang) * corner_r)))
        pts.append(Vector((base_x, y_pos, base_z)))

        b_axis = Vector((0.0, 1.0, 0.0))
        rings: list[list[bmesh.types.BMVert]] = []
        for idx, p in enumerate(pts):
            if idx == 0:
                t_vec = (pts[1] - pts[0]).normalized()
            elif idx == len(pts) - 1:
                t_vec = (pts[-1] - pts[-2]).normalized()
            else:
                t_vec = ((pts[idx + 1] - pts[idx]).normalized() + (pts[idx] - pts[idx - 1]).normalized()).normalized()
            n_vec = b_axis.cross(t_vec).normalized()
            ring = []
            for s in range(tube_segs):
                theta = (2.0 * math.pi * float(s)) / float(tube_segs)
                offset = n_vec * (math.cos(theta) * radius) + b_axis * (math.sin(theta) * radius)
                ring.append(self.bm.verts.new(tuple(p + offset)))
            rings.append(ring)

        tube_faces: list[bmesh.types.BMFace] = []
        for ri in range(len(rings) - 1):
            ra, rb = rings[ri], rings[ri + 1]
            for s in range(tube_segs):
                sn = (s + 1) % tube_segs
                tube_faces.append(self.bm.faces.new([ra[s], ra[sn], rb[sn], rb[s]]))
        tube_faces.append(self.bm.faces.new(list(reversed(rings[0]))))
        tube_faces.append(self.bm.faces.new(rings[-1]))
        self._assign(tube_faces, key, smooth=True)

        # Bolted square mounting footplates seated directly on top tub rails
        for sx in (-1.0, 1.0):
            self.box((sx * base_x, y_pos, base_z + 0.011), (0.082, 0.092, 0.022), "dark", bevel=0.004)
            for bx_o in (-0.026, 0.026):
                for by_o in (-0.028, 0.028):
                    self.cyl((sx * base_x + bx_o, y_pos + by_o, base_z + 0.024), 0.006, 0.006, 0.008, 6, "chrome")

    def cyl(
        self,
        center: tuple[float, float, float],
        r1: float,
        r2: float,
        depth: float,
        segs: int,
        key: str,
        rot: tuple[float, float, float] = (0.0, 0.0, 0.0),
        smooth: bool = False,
    ) -> None:
        m = Matrix.Translation(Vector(center)) @ Euler(rot, "XYZ").to_matrix().to_4x4()
        res = bmesh.ops.create_cone(
            self.bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r1, radius2=r2, depth=depth, matrix=m
        )
        faces = list({f for v in res["verts"] for f in v.link_faces})
        self._assign(faces, key, smooth)

    def prism_yz(self, pts_yz: list[tuple[float, float]], x0: float, x1: float, key: str, smooth: bool = False) -> None:
        fv = [self.bm.verts.new((x0, y, z)) for (y, z) in pts_yz]
        bv = [self.bm.verts.new((x1, y, z)) for (y, z) in pts_yz]
        faces = [self.bm.faces.new(fv), self.bm.faces.new(list(reversed(bv)))]
        n = len(pts_yz)
        for i in range(n):
            j = (i + 1) % n
            faces.append(self.bm.faces.new([fv[i], fv[j], bv[j], bv[i]]))
        self._assign(faces, key, smooth)

    def slab(self, corners: list[tuple[float, float, float]], thickness: float, key: str, smooth: bool = False) -> None:
        v0, v1, v2, v3 = [Vector(c) for c in corners]
        n = (v1 - v0).cross(v3 - v0)
        if n.length_squared < 1e-8:
            return
        n = n.normalized() * (thickness * 0.5)
        va = [self.bm.verts.new(tuple(v - n)) for v in (v0, v1, v2, v3)]
        vb = [self.bm.verts.new(tuple(v + n)) for v in (v0, v1, v2, v3)]
        faces = [self.bm.faces.new(list(reversed(va))), self.bm.faces.new(vb)]
        for i in range(4):
            j = (i + 1) % 4
            faces.append(self.bm.faces.new([va[i], va[j], vb[j], vb[i]]))
        self._assign(faces, key, smooth)

    def finalize(self, loc: Vector = Vector((0.0, 0.0, 0.0))) -> bpy.types.Object:
        bmesh.ops.recalc_face_normals(self.bm, faces=self.bm.faces)
        mesh = bpy.data.meshes.new(self.name)
        self.bm.to_mesh(mesh)
        self.bm.free()
        for m in self.mat_list:
            mesh.materials.append(m)
        obj = bpy.data.objects.new(self.name, mesh)
        obj.location = loc
        bpy.context.collection.objects.link(obj)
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


def _build_side_wall(mb: MB, side: float) -> None:
    x_out = side * 0.745
    x_in = side * 0.655
    x0, x1 = (x_out, x_in) if side < 0 else (x_in, x_out)

    # Front fender (short boxy nose y=0.60 to 1.76, raised arch over 0.33m tire at y=1.12)
    front_pts = [
        (0.60, 0.06), (0.68, 0.06), (0.68, 0.30), (0.86, 0.45), (1.38, 0.45),
        (1.56, 0.30), (1.56, 0.06), (1.76, 0.06), (1.76, 0.60), (0.60, 0.66),
    ]
    mb.prism_yz(front_pts, x0, x1, "body")

    # Rear quarter panel (door back edge y=-0.34 to tail y=-1.74, arch at y=-1.12)
    rear_pts = [
        (-0.34, 0.06), (-0.68, 0.06), (-0.68, 0.30), (-0.86, 0.45), (-1.38, 0.45),
        (-1.56, 0.30), (-1.56, 0.06), (-1.74, 0.06), (-1.74, 0.66), (-0.34, 0.66),
    ]
    mb.prism_yz(rear_pts, x0, x1, "body")

    # Matte dark lower off-road cladding (strictly non-overlapping with front door y=-0.34..+0.60!)
    mb.box((side * 0.735, 0.13, 0.12), (0.055, 1.06, 0.14), "dark", bevel=0.006)
    mb.box((side * 0.75, -0.525, 0.16), (0.04, 0.35, 0.22), "dark", bevel=0.008)
    mb.box((side * 0.75, -1.65, 0.18), (0.04, 0.22, 0.24), "dark", bevel=0.008)
    mb.box((side * 0.75, 1.66, 0.18), (0.04, 0.22, 0.24), "dark", bevel=0.008)

    # Chunky matte dark wheel arch flares
    for ay in (1.12, -1.12):
        mb.box((side * 0.765, ay, 0.455), (0.055, 0.56, 0.045), "dark", bevel=0.008)
        mb.box((side * 0.765, ay + 0.36, 0.31), (0.055, 0.045, 0.30), "dark", rot=(0.52, 0.0, 0.0))
        mb.box((side * 0.765, ay - 0.36, 0.31), (0.055, 0.045, 0.30), "dark", rot=(-0.52, 0.0, 0.0))
        mb.box((side * 0.60, ay, 0.26), (0.04, 0.88, 0.42), "dark")


def build_body(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    mb = MB("Compact4x4Body", mats)

    # Raised floor pan & skid plate
    mb.box((0.0, -0.02, 0.08), (1.30, 3.38, 0.10), "dark", bevel=0.015)
    mb.box((0.0, -0.04, 0.14), (1.26, 2.86, 0.04), "carpet")
    mb.box((0.0, 1.72, 0.08), (0.94, 0.44, 0.04), "chrome", rot=(0.35, 0.0, 0.0)) # Front skid plate

    # Engine bay lower floor & firewall (compact height raised for tall 4x4 clearance)
    mb.box((0.0, 1.24, 0.14), (1.16, 1.02, 0.05), "dark")
    mb.box((0.0, 0.68, 0.38), (1.40, 0.08, 0.52), "body", bevel=0.01) # Firewall
    mb.box((0.0, 1.74, 0.34), (1.40, 0.08, 0.44), "body", bevel=0.01) # Front core support

    # Rear cargo sill
    mb.box((0.0, -1.72, 0.28), (1.44, 0.08, 0.38), "body", bevel=0.01)

    _build_side_wall(mb, -1.0)
    _build_side_wall(mb, 1.0)

    # --- OPEN-TOP SAFARI CONVERSION (zero roof, zero rear pillars, zero rear side windows) ---
    # Finished matte-dark protective top rail caps & inner side liners along open rear tub
    for s in (-1.0, 1.0):
        mb.box((s * 0.700, -1.04, 0.668), (0.098, 1.40, 0.022), "dark", bevel=0.006)
        mb.box((s * 0.652, -1.04, 0.410), (0.018, 1.38, 0.50), "body", bevel=0.003)
    # Finished dark rear cargo sill top trim
    mb.box((0.0, -1.72, 0.240), (1.42, 0.090, 0.022), "dark", bevel=0.004)

    # Solid beveled front windshield frame (A-pillars + top header bar + dark weatherstrip)
    for s in (-1.0, 1.0):
        mb.slab(
            [
                (s * 0.704, 0.64, 0.65), (s * 0.638, 0.64, 0.65),
                (s * 0.580, 0.44, 1.205), (s * 0.642, 0.44, 1.205),
            ],
            0.060, "body",
        )
        # Inner dark weatherstrip along each A-pillar
        mb.add_strut((s * 0.636, 0.635, 0.662), (s * 0.580, 0.445, 1.182), 0.022, 0.026, "dark", bevel=0.002)
    # Solid beveled body-colored top windshield header bar (supports rearview mirror + '37' air freshener)
    mb.box((0.0, 0.44, 1.205), (1.29, 0.070, 0.062), "body", bevel=0.012, segments=2, smooth=True)
    # Bottom & top windshield dark rubber weatherstrip trim
    mb.box((0.0, 0.635, 0.662), (1.30, 0.042, 0.024), "dark", bevel=0.004)
    mb.box((0.0, 0.445, 1.178), (1.18, 0.036, 0.022), "dark", bevel=0.004)

    # Steep upright windshield glass
    mb.slab(
        [(-0.64, 0.63, 0.665), (0.64, 0.63, 0.665), (0.585, 0.44, 1.182), (-0.585, 0.44, 1.182)],
        0.024, "glass",
    )

    # EXACTLY 2 smooth matte-black tubular Safari roll bars (NO roof, NO canvas, NO extra bars!)
    # Bar 1 (Main Hoop): B-pillar line directly behind front seats
    mb.add_tubular_roll_bar(y_pos=-0.36, base_x=0.692, top_x=0.615, base_z=0.665, top_z=1.215, radius=0.032, corner_r=0.14)
    # Bar 2 (Rear Hoop): Rear cargo bed corners
    mb.add_tubular_roll_bar(y_pos=-1.62, base_x=0.692, top_x=0.615, base_z=0.665, top_z=1.215, radius=0.032, corner_r=0.14)

    # Interior: boxy dash with genuine hollow recessed glovebox cavity (x=0.15..0.53, z=0.505..0.635, y=0.35..0.56)
    mb.box((-0.25, 0.50, 0.58), (0.80, 0.30, 0.22), "dark", bevel=0.015)
    mb.box((0.59, 0.50, 0.58), (0.12, 0.30, 0.22), "dark", bevel=0.012)
    mb.box((0.34, 0.50, 0.6625), (0.38, 0.30, 0.055), "dark", bevel=0.008)
    mb.box((0.34, 0.50, 0.4875), (0.38, 0.30, 0.035), "dark", bevel=0.006)
    # Recessed hollow inner liner
    mb.box((0.34, 0.605, 0.57), (0.38, 0.09, 0.135), "carpet")
    mb.box((0.34, 0.455, 0.510), (0.36, 0.21, 0.012), "carpet")
    mb.box((0.34, 0.455, 0.630), (0.36, 0.21, 0.012), "carpet")
    mb.box((0.156, 0.455, 0.57), (0.012, 0.21, 0.13), "carpet")
    mb.box((0.524, 0.455, 0.57), (0.012, 0.21, 0.13), "carpet")
    mb.box((0.0, 0.10, 0.26), (0.18, 0.80, 0.18), "dark", bevel=0.01)
    for s in (-1.0, 1.0):
        mb.box((s * 0.34, -0.04, 0.26), (0.44, 0.44, 0.12), "interior", bevel=0.02)
        mb.box((s * 0.34, -0.24, 0.53), (0.42, 0.11, 0.52), "interior", rot=(math.radians(8.0), 0.0, 0.0), bevel=0.02)
        mb.box((s * 0.34, -0.30, 0.84), (0.21, 0.09, 0.15), "interior", bevel=0.015)
    # Clean flat rear cargo deck panel spanning behind front seats to tailgate sill
    mb.box((0.0, -1.04, 0.155), (1.24, 1.32, 0.03), "carpet", bevel=0.005)
    for rx in (-0.42, -0.14, 0.14, 0.42):
        mb.box((rx, -1.04, 0.172), (0.025, 1.20, 0.012), "dark")

    # Cohesive interior rearview mirror & air freshener are built in Godot

    # Front fascia: matte dark rugged grille with round Lada Niva/Panda headlights
    mb.box((0.0, 1.79, 0.46), (1.38, 0.07, 0.24), "dark", bevel=0.012)
    for gx in (-0.24, -0.14, -0.04, 0.06, 0.16, 0.26):
        mb.box((gx, 1.828, 0.46), (0.025, 0.02, 0.18), "trim")
    for s in (-1.0, 1.0):
        mb.cyl((s * 0.48, 1.825, 0.46), 0.10, 0.10, 0.045, 16, "headlight", rot=(math.pi * 0.5, 0.0, 0.0))
        mb.box((s * 0.62, 1.815, 0.54), (0.09, 0.06, 0.055), "amber", bevel=0.006)

    # Rugged boxy bumpers
    mb.box((0.0, 1.85, 0.22), (1.52, 0.18, 0.18), "dark", bevel=0.025)
    mb.box((0.0, 1.94, 0.22), (0.38, 0.02, 0.11), "trim")
    mb.box((0.0, -1.81, 0.24), (1.52, 0.18, 0.18), "dark", bevel=0.025)

    # Vertical boxy taillights in rear corners
    for s in (-1.0, 1.0):
        mb.box((s * 0.66, -1.755, 0.48), (0.12, 0.06, 0.24), "taillight", bevel=0.008)
        mb.box((s * 0.66, -1.76, 0.61), (0.12, 0.06, 0.08), "amber", bevel=0.006)
    mb.cyl((-0.40, -1.78, 0.14), 0.036, 0.036, 0.22, 10, "chrome", rot=(math.pi * 0.5, 0.0, 0.0))

    # Fuel filler cap area right rear
    mb.box((0.755, -1.28, 0.54), (0.02, 0.12, 0.12), "dark", bevel=0.005)

    obj = mb.finalize()
    apply_smooth_polish(obj, angle_deg=38.0)
    return obj


def build_hood(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    mb = MB("Compact4x4Hood", mats)
    # Local origin at HOOD_PIVOT (0.0, 0.68, 0.66) -> forward +Y to +1.10
    # Raised boxy hood seated cleanly on front radiator support
    mb.box((0.0, 0.55, -0.022), (1.36, 1.10, 0.055), "body", rot=(-0.035, 0.0, 0.0), bevel=0.020, segments=2, smooth=True)
    mb.box((0.0, 0.54, 0.012), (0.72, 0.84, 0.03), "body", rot=(-0.035, 0.0, 0.0), bevel=0.014, segments=2, smooth=True)
    # Classic retro dark hood air scoop vent
    mb.box((0.0, 0.26, 0.036), (0.38, 0.16, 0.022), "dark", bevel=0.005)
    # Underside pad & X-bracing
    mb.box((0.0, 0.54, -0.055), (1.16, 0.90, 0.015), "dark", rot=(-0.035, 0.0, 0.0))
    obj = mb.finalize(HOOD_PIVOT)
    apply_smooth_polish(obj, angle_deg=38.0)
    return obj


def build_tailgate(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    mb = MB("Compact4x4Tailgate", mats)
    # Local origin at bottom-hinged TAILGATE_PIVOT (0.0, -1.72, 0.24) -> extends UP +Z to +0.42 (world 0.66)
    mb.box((0.0, -0.02, 0.21), (1.28, 0.072, 0.42), "body", bevel=0.014, segments=2, smooth=True)
    # Protective matte-dark top rail cap matching tub side rails
    mb.box((0.0, -0.02, 0.428), (1.28, 0.085, 0.022), "dark", bevel=0.005)
    # Tailgate license plate & handle
    mb.box((-0.30, -0.06, 0.18), (0.36, 0.024, 0.12), "trim")
    mb.box((-0.30, -0.06, 0.32), (0.18, 0.030, 0.040), "dark", bevel=0.004)
    # External rear-mounted spare tire (iconic compact 4x4 safari silhouette!)
    mb.cyl((0.26, -0.17, 0.24), 0.28, 0.28, 0.18, 16, "tire", rot=(math.pi * 0.5, 0.0, 0.0))
    mb.cyl((0.26, -0.25, 0.24), 0.15, 0.15, 0.04, 12, "rim", rot=(math.pi * 0.5, 0.0, 0.0))
    obj = mb.finalize(TAILGATE_PIVOT)
    apply_smooth_polish(obj, angle_deg=38.0)
    return obj


def build_front_door(mats: dict[str, bpy.types.Material], side: float) -> bpy.types.Object:
    is_left = side < 0.0
    name = "Compact4x4DoorFL" if is_left else "Compact4x4DoorFR"
    pivot = DOOR_FL_PIVOT if is_left else DOOR_FR_PIVOT
    px, py, pz = pivot.x, pivot.y, pivot.z
    mb = MB(name, mats)

    def rel(wx: float, wy: float, wz: float) -> tuple[float, float, float]:
        return (wx - px, wy - py, wz - pz)

    # Flush outer door skin (world x ∈ [0.672 .. 0.742], 3 mm inset vs flank ±0.745)
    mb.box(rel(side * 0.707, 0.13, 0.3775), (0.070, 0.93, 0.575), "body", bevel=0.014, segments=2, smooth=True)
    # Lower dark cladding matching body (flush with ±0.770 cladding)
    mb.box(rel(side * 0.748, 0.13, 0.18), (0.028, 0.93, 0.19), "dark")
    mb.box(rel(side * 0.754, -0.18, 0.54), (0.024, 0.12, 0.032), "dark", bevel=0.004)
    # Interior card & armrest
    mb.box(rel(side * 0.664, 0.13, 0.38), (0.025, 0.86, 0.50), "interior")
    mb.box(rel(side * 0.636, 0.15, 0.44), (0.055, 0.44, 0.05), "dark", bevel=0.008)

    # Sleek matte-dark rubber window belt-seal along top door edge (frameless open-top Safari door)
    mb.box(rel(side * 0.705, 0.13, 0.668), (0.074, 0.93, 0.018), "dark", bevel=0.004)

    # Sleek 90s oval recessed side mirror angled inward toward the driver (L: +22°, R: -35°)
    mirror_rim_world = (side * 0.895, 0.44, 0.735)
    stalk_base_world = (side * 0.715, 0.490, 0.665)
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
    mb.box(rel(*stalk_base_world), (0.026, 0.095, 0.068), "dark", bevel=0.006, segments=2, smooth=True)
    stalk_end = _m_pt(-side * rx * 0.68, 0.024, -rz * 0.36)
    mb.add_strut(rel(*stalk_base_world), stalk_end, 0.022, 0.020, "dark", bevel=0.004)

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
    shell_faces.append(mb.bm.faces.new(list(reversed(rings[0]))))
    shell_faces.append(mb.bm.faces.new(rings[-1]))
    bmesh.ops.recalc_face_normals(mb.bm, faces=shell_faces)
    mb._assign(shell_faces, "dark", smooth=True)

    glass_pts = [
        (side * 0.698, 0.560, 0.672),
        (side * 0.700, -0.315, 0.672),
        (side * 0.634, -0.315, 1.142),
        (side * 0.634, 0.442, 1.148),
    ]
    door_obj = mb.finalize(pivot)
    apply_smooth_polish(door_obj, angle_deg=38.0)

    glass_name = "DriverWindowGlass" if is_left else "PassengerWindowGlass"
    glass_origin_world = Vector((side * 0.700, 0.13, 0.670))
    gmb = MB(glass_name, mats)
    gmb.slab(
        [(x - glass_origin_world.x, y - glass_origin_world.y, z - glass_origin_world.z) for (x, y, z) in glass_pts],
        0.018, "glass",
    )
    glass_obj = gmb.finalize(Vector(rel(glass_origin_world.x, glass_origin_world.y, glass_origin_world.z)))
    glass_obj.parent = door_obj

    return door_obj


def build_wheel(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    mb = MB("Compact4x4Wheel", mats)
    # Chunky off-road tire (radius 0.33, width 0.25)
    mb.cyl((0.0, 0.0, 0.0), WHEEL_RADIUS, WHEEL_RADIUS, 0.25, 16, "tire", rot=(0.0, math.pi * 0.5, 0.0))
    # Subtle tread lugs around perimeter
    for i in range(12):
        ang = i * (2.0 * math.pi / 12.0)
        ty = math.cos(ang) * (WHEEL_RADIUS - 0.008)
        tz = math.sin(ang) * (WHEEL_RADIUS - 0.008)
        mb.box((0.0, ty, tz), (0.26, 0.06, 0.032), "tire", rot=(ang, 0.0, 0.0))
    # Rugged steelie rim
    mb.cyl((-0.02, 0.0, 0.0), 0.17, 0.17, 0.22, 12, "rim", rot=(0.0, math.pi * 0.5, 0.0))
    mb.cyl((-0.115, 0.0, 0.0), 0.072, 0.072, 0.04, 10, "dark", rot=(0.0, math.pi * 0.5, 0.0))
    for i in range(5):
        ang = i * (2.0 * math.pi / 5.0)
        mb.box((-0.125, math.cos(ang) * 0.046, math.sin(ang) * 0.046), (0.02, 0.02, 0.02), "chrome")
    return mb.finalize()


def export_glb(obj: bpy.types.Object, filepath: str) -> None:
    os.makedirs(os.path.dirname(filepath), exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    for c in obj.children_recursive:
        c.select_set(True)
    bpy.context.view_layer.objects.active = obj
    saved_loc, saved_rot = obj.location.copy(), obj.rotation_euler.copy()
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
    obj.location, obj.rotation_euler = saved_loc, saved_rot
    print(f"[EXPORT_GLB] {filepath}")


def render_audit(out_path: str, hood: bpy.types.Object, gate: bpy.types.Object, dfl: bpy.types.Object, dfr: bpy.types.Object) -> None:
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = 20
    sc.cycles.use_denoising = False
    sc.render.resolution_x, sc.render.resolution_y = 640, 360
    sc.render.image_settings.file_format = "PNG"

    world = bpy.data.worlds.new("AuditWorld")
    sc.world = world
    world.use_nodes = True
    bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = (0.76, 0.79, 0.82, 1.0)
    bg.inputs["Strength"].default_value = 0.90

    fbm = bmesh.new()
    bmesh.ops.create_grid(fbm, x_segments=1, y_segments=1, size=14.0, matrix=Matrix.Translation((0.0, 0.0, -0.29)))
    fm = bpy.data.meshes.new("Floor")
    fbm.to_mesh(fm)
    fbm.free()
    fobj = bpy.data.objects.new("Floor", fm)
    bpy.context.collection.objects.link(fobj)
    fobj.data.materials.append(make_material("Mat_Floor", (0.55, 0.53, 0.50, 1.0), roughness=0.92))

    sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", type="SUN"))
    sun.data.energy = 3.2
    sun.rotation_euler = (math.radians(48.0), math.radians(16.0), math.radians(38.0))
    bpy.context.collection.objects.link(sun)

    fill = bpy.data.objects.new("Fill", bpy.data.lights.new("Fill", type="SUN"))
    fill.data.energy = 1.1
    fill.data.color = (0.75, 0.86, 1.0)
    fill.rotation_euler = (math.radians(65.0), 0.0, math.radians(-140.0))
    bpy.context.collection.objects.link(fill)

    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    cam.data.lens = 45.0
    bpy.context.collection.objects.link(cam)
    sc.camera = cam

    views = [
        ("front34", Vector((-4.1, 4.3, 1.6)), Vector((0.0, 0.0, 0.52)), False),
        ("rear34", Vector((4.0, -4.3, 1.6)), Vector((0.0, -0.2, 0.52)), False),
        ("side", Vector((-6.2, 0.0, 0.55)), Vector((0.0, 0.0, 0.52)), False),
        ("open", Vector((-3.6, 3.8, 1.9)), Vector((0.0, 0.2, 0.55)), True),
    ]
    tmps = []
    for lbl, pos, tgt, opn in views:
        hood.rotation_euler = (math.radians(52.0), 0.0, 0.0) if opn else (0.0, 0.0, 0.0)
        gate.rotation_euler = (math.radians(86.0), 0.0, 0.0) if opn else (0.0, 0.0, 0.0)
        dfl.rotation_euler = (0.0, 0.0, math.radians(-58.0)) if opn else (0.0, 0.0, 0.0)
        dfr.rotation_euler = (0.0, 0.0, math.radians(58.0)) if opn else (0.0, 0.0, 0.0)
        cam.location = pos
        cam.rotation_euler = (tgt - pos).to_track_quat("-Z", "Y").to_euler()
        p = os.path.join(AUDIT_DIR, f"_tmp_4x4_{lbl}.png")
        sc.render.filepath = p
        bpy.ops.render.render(write_still=True)
        tmps.append(p)

    hood.rotation_euler = gate.rotation_euler = dfl.rotation_euler = dfr.rotation_euler = (0.0, 0.0, 0.0)
    w, h = 640, 360
    sheet = bpy.data.images.new("Compact4x4Sheet", width=w * 2, height=h * 2, alpha=False)
    px_out = [0.0] * (w * 2 * h * 2 * 4)
    for p, (ox, oy) in zip(tmps, [(0, h), (w, h), (0, 0), (w, 0)]):
        img = bpy.data.images.load(p)
        px = list(img.pixels)
        for row in range(h):
            s = row * w * 4
            d = ((oy + row) * (w * 2) + ox) * 4
            px_out[d : d + w * 4] = px[s : s + w * 4]
        bpy.data.images.remove(img)
        os.remove(p)
    sheet.pixels[:] = px_out
    sheet.filepath_raw = out_path
    sheet.file_format = "PNG"
    sheet.save()
    bpy.data.images.remove(sheet)
    for o in (fobj, sun, fill, cam):
        bpy.data.objects.remove(o, do_unlink=True)
    print(f"[AUDIT_SHEET] {out_path}")


def main() -> None:
    clear_scene()
    mats = create_materials()
    body = build_body(mats)
    hood = build_hood(mats)
    gate = build_tailgate(mats)
    dfl = build_front_door(mats, -1.0)
    dfr = build_front_door(mats, 1.0)
    wheel = build_wheel(mats)

    export_glb(body, os.path.join(MODELS_DIR, "compact4x4_body.glb"))
    export_glb(hood, os.path.join(MODELS_DIR, "compact4x4_hood.glb"))
    export_glb(gate, os.path.join(MODELS_DIR, "compact4x4_tailgate.glb"))
    export_glb(dfl, os.path.join(MODELS_DIR, "compact4x4_door_fl.glb"))
    export_glb(dfr, os.path.join(MODELS_DIR, "compact4x4_door_fr.glb"))
    export_glb(wheel, os.path.join(MODELS_DIR, "compact4x4_wheel.glb"))

    wheel.location = WHEELS[0][1]
    for sfx, pos, flp in WHEELS[1:]:
        inst = wheel.copy()
        inst.name = f"Compact4x4Wheel_{sfx}"
        inst.location = pos
        if flp:
            inst.rotation_euler = (0.0, 0.0, math.pi)
        bpy.context.collection.objects.link(inst)

    render_audit(AUDIT_PNG, hood, gate, dfl, dfr)
    os.makedirs(os.path.dirname(BLEND_PATH), exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=BLEND_PATH)
    print(f"[BLEND_SAVED] {BLEND_PATH}")


if __name__ == "__main__":
    main()
