"""
Coastline '94 — Procedural Retro Low-Poly 90s Touring Sedan (BMW E30 / Legacy GT vibe)
Exports modular glTF 2.0 (.glb) assets aligned to CarSpec "touring_sedan" pivots:
  - assets/models/sedan_body.glb
  - assets/models/sedan_hood.glb
  - assets/models/sedan_trunk.glb
  - assets/models/sedan_door_fl.glb (includes child DriverWindowGlass)
  - assets/models/sedan_door_fr.glb
  - assets/models/sedan_wheel.glb (radius 0.29 m, outer face toward -X)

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
BLEND_PATH = os.path.join(PROJECT_ROOT, "assets", "blender", "coastline94_sedan.blend")
MODELS_DIR = os.path.join(PROJECT_ROOT, "assets", "models")
AUDIT_DIR = os.environ.get(
    "AUDIT_DIR",
    r"C:\Users\SUHABAYAR\.gemini\antigravity\brain\b0b62916-2293-4f6c-85fb-2b601e175161\scratch",
)
AUDIT_PNG = os.path.join(AUDIT_DIR, "blender_sedan_audit.png")

HOOD_PIVOT = Vector((0.0, 0.82, 0.51))
TRUNK_PIVOT = Vector((0.0, -1.26, 0.55))
DOOR_FL_PIVOT = Vector((-0.78, 0.72, 0.25))
DOOR_FR_PIVOT = Vector((0.78, 0.72, 0.25))
WHEELS = [
    ("FL", Vector((-0.78, 1.29, 0.01)), False),
    ("FR", Vector((0.78, 1.29, 0.01)), True),
    ("RL", Vector((-0.78, -1.29, 0.01)), False),
    ("RR", Vector((0.78, -1.29, 0.01)), True),
]
WHEEL_RADIUS = 0.29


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
        "body": make_material("Mat_Body", (0.46, 0.14, 0.17, 1.0), roughness=0.40, metallic=0.18),
        "trim": make_material("Mat_Trim", (0.86, 0.83, 0.76, 1.0), roughness=0.58, metallic=0.05),
        "dark": make_material("Mat_Dark", (0.12, 0.12, 0.14, 1.0), roughness=0.84, metallic=0.05),
        "chrome": make_material("Mat_Chrome", (0.85, 0.87, 0.89, 1.0), roughness=0.22, metallic=0.90),
        "glass": make_material("Mat_Glass", (0.44, 0.68, 0.76, 1.0), roughness=0.08, metallic=0.10, alpha=0.34),
        "interior": make_material("Mat_Interior", (0.28, 0.24, 0.22, 1.0), roughness=0.90),
        "carpet": make_material("Mat_Carpet", (0.13, 0.12, 0.13, 1.0), roughness=0.96),
        "headlight": make_material(
            "Mat_Headlight",
            (0.96, 0.93, 0.82, 1.0),
            roughness=0.16,
            emission_color=(1.0, 0.92, 0.72, 1.0),
            emission_strength=0.30,
        ),
        "taillight": make_material(
            "Mat_Taillight",
            (0.78, 0.11, 0.10, 1.0),
            roughness=0.22,
            emission_color=(1.0, 0.18, 0.12, 1.0),
            emission_strength=0.50,
        ),
        "amber": make_material("Mat_Amber", (0.94, 0.48, 0.08, 1.0), roughness=0.28),
        "tire": make_material("Mat_Tire", (0.10, 0.10, 0.11, 1.0), roughness=0.94),
        "rim": make_material("Mat_Rim", (0.82, 0.83, 0.85, 1.0), roughness=0.28, metallic=0.72),
        "engine": make_material("Mat_EngineMetal", (0.28, 0.30, 0.32, 1.0), roughness=0.60, metallic=0.55),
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
    x_out = side * 0.785
    x_in = side * 0.695
    x0, x1 = (x_out, x_in) if side < 0 else (x_in, x_out)

    # Front fender (ahead of A-pillar door opening y=0.72, over front arch y=1.29)
    front_pts = [
        (0.72, -0.02), (0.87, -0.02), (0.87, 0.22), (1.03, 0.36), (1.55, 0.36),
        (1.71, 0.22), (1.71, -0.02), (2.18, -0.02), (2.18, 0.44), (0.72, 0.51),
    ]
    mb.prism_yz(front_pts, x0, x1, "body")

    # Lower sill rocker below front door (extends cleanly inside front/rear fenders — zero corner holes!)
    mb.box((side * 0.735, 0.25, 0.018), (0.088, 1.16, 0.078), "dark", bevel=0.008)

    # Rear quarter panel (behind front door y=-0.22 to rear bumper y=-2.18, over rear arch y=-1.29)
    # Includes rear passenger door area integrated cleanly as 3-box sedan side
    rear_pts = [
        (-0.22, -0.02), (-0.87, -0.02), (-0.87, 0.22), (-1.03, 0.36), (-1.55, 0.36),
        (-1.71, 0.22), (-1.71, -0.02), (-2.16, -0.02), (-2.16, 0.48), (-1.26, 0.53), (-0.22, 0.51),
    ]
    mb.prism_yz(rear_pts, x0, x1, "body")

    # Lower rub strip & subtle rear passenger door seam align strictly behind front door edge (y = -0.23)
    mb.box((side * 0.79, 1.88, 0.16), (0.024, 0.48, 0.045), "dark")
    mb.box((side * 0.79, -0.55, 0.16), (0.024, 0.62, 0.045), "dark")
    mb.box((side * 0.79, -1.94, 0.16), (0.024, 0.44, 0.045), "dark")

    # Rear passenger door seam & handle (visual 4-door E30 vibe)
    mb.box((side * 0.792, -0.52, 0.25), (0.012, 0.018, 0.48), "dark")
    mb.box((side * 0.795, -0.78, 0.41), (0.024, 0.12, 0.03), "dark", bevel=0.004)

    # Smooth subtle fender arch flare trims
    for ay in (1.29, -1.29):
        mb.box((side * 0.792, ay, 0.368), (0.028, 0.54, 0.026), "body", bevel=0.006)
        mb.box((side * 0.792, ay + 0.34, 0.24), (0.028, 0.03, 0.26), "body", rot=(0.45, 0.0, 0.0))
        mb.box((side * 0.792, ay - 0.34, 0.24), (0.028, 0.03, 0.26), "body", rot=(-0.45, 0.0, 0.0))

    # Rear dark inner wheel wells
    for ay in (1.29, -1.29):
        mb.box((side * 0.64, ay, 0.18), (0.04, 0.84, 0.38), "dark")


def build_body(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    mb = MB("SedanBody", mats)

    # Main floor pan (split cleanly so trunk drops into a deep usable tub!)
    mb.box((0.0, 0.53, -0.01), (1.36, 3.14, 0.09), "dark", bevel=0.015)
    mb.box((0.0, 0.15, 0.05), (1.34, 1.88, 0.04), "carpet")

    # Deepened recessed trunk tub (top carpet z = +0.025 -> ~0.50 m vertical depth under closed lid!)
    mb.box((0.0, -1.58, -0.025), (1.18, 1.08, 0.045), "dark", bevel=0.01)
    mb.box((0.0, -1.58, 0.012), (1.14, 1.04, 0.026), "carpet")
    mb.box((0.0, -1.04, 0.27), (1.38, 0.07, 0.50), "dark") # Rear seat bulkhead
    for s in (-1.0, 1.0):
        mb.box((s * 0.58, -1.58, 0.27), (0.05, 1.06, 0.50), "carpet") # Inner trunk wall / wheel well tub
    mb.box((0.0, -2.14, 0.26), (1.52, 0.09, 0.50), "body", bevel=0.015) # Rear tail panel
    mb.box((0.0, -1.16, 0.53), (1.42, 0.28, 0.05), "body", bevel=0.012) # Parcel deck bridge

    # Engine bay lower floor & firewall (plenty of clear depth for wagon_engine_bay.glb + turbo!)
    mb.box((0.0, 1.48, 0.02), (1.22, 1.24, 0.05), "dark")
    mb.box((0.0, 0.82, 0.27), (1.48, 0.08, 0.50), "body", bevel=0.01) # Firewall
    mb.box((0.0, 2.12, 0.23), (1.48, 0.09, 0.40), "body", bevel=0.01) # Radiator support wall

    # Side walls (left & right)
    _build_side_wall(mb, -1.0)
    _build_side_wall(mb, 1.0)

    # Smooth curved domed roof loft (replaces flat sharp boxy roof slab)
    roof_pts = [
        (-0.640, 0.945),
        (-0.580, 0.978),
        (-0.460, 0.996),
        (-0.220, 1.002),
        (0.220, 1.002),
        (0.460, 0.996),
        (0.580, 0.978),
        (0.640, 0.945),
    ]
    roof_y_slices = [
        (-0.94, 0.995, -0.010),
        (-0.84, 1.00, 0.0),
        (-0.18, 1.00, 0.0),
        (0.44, 1.00, 0.0),
        (0.54, 0.995, -0.010),
    ]
    rings = [
        [(x * x_scl, yv, z + z_off) for (x, z) in roof_pts]
        for (yv, x_scl, z_off) in roof_y_slices
    ]
    for i in range(len(rings) - 1):
        mb.loft_rings(rings[i], rings[i + 1], "body", cap_ends=(i == 0 or i == len(rings) - 2), smooth=True)
    # Chrome rain drip rails
    for s in (-1.0, 1.0):
        mb.box((s * 0.625, -0.18, 0.952), (0.022, 1.54, 0.020), "chrome", bevel=0.004)

    # Pillars: A, B, C (sporty raked windshield + angled C-pillar tucked cleanly into curved roof)
    for s in (-1.0, 1.0):
        # A-pillar from cowl (y=0.78, z=0.51) to roof front (y=0.50, z=0.955)
        mb.slab(
            [
                (s * 0.72, 0.78, 0.50), (s * 0.66, 0.78, 0.50),
                (s * 0.585, 0.50, 0.950), (s * 0.640, 0.50, 0.950),
            ],
            0.052, "body",
        )
        # B-pillar
        mb.slab(
            [
                (s * 0.74, -0.22, 0.50), (s * 0.68, -0.22, 0.50),
                (s * 0.595, -0.20, 0.950), (s * 0.638, -0.20, 0.950),
            ],
            0.056, "dark",
        )
        # C-pillar (classic E30 wide angled rear pillar)
        mb.slab(
            [
                (s * 0.74, -1.24, 0.52), (s * 0.66, -1.24, 0.52),
                (s * 0.575, -0.90, 0.950), (s * 0.638, -0.90, 0.950),
            ],
            0.080, "body",
        )
        # Rear passenger side fixed window
        mb.slab(
            [
                (s * 0.70, -0.25, 0.52), (s * 0.70, -0.96, 0.53),
                (s * 0.62, -0.88, 0.93), (s * 0.62, -0.23, 0.93),
            ],
            0.02, "glass",
        )
        # Window beltline chrome trim
        mb.box((s * 0.745, -0.58, 0.525), (0.02, 0.74, 0.018), "chrome")

    # Windshield & rear backlight glass
    mb.slab(
        [(-0.67, 0.77, 0.51), (0.67, 0.77, 0.51), (0.59, 0.52, 0.95), (-0.59, 0.52, 0.95)],
        0.025, "glass",
    )
    mb.slab(
        [(-0.65, -1.22, 0.53), (0.65, -1.22, 0.53), (0.58, -0.91, 0.95), (-0.58, -0.91, 0.95)],
        0.025, "glass",
    )

    # Interior: dashboard cowl with genuine hollow recessed glovebox cavity (x=0.17..0.55, z=0.365..0.495, y=0.44..0.66)
    mb.box((-0.255, 0.62, 0.44), (0.85, 0.36, 0.24), "dark", bevel=0.015)
    mb.box((0.615, 0.62, 0.44), (0.13, 0.36, 0.24), "dark", bevel=0.012)
    mb.box((0.36, 0.62, 0.5275), (0.38, 0.36, 0.065), "dark", bevel=0.008)
    mb.box((0.36, 0.62, 0.3425), (0.38, 0.36, 0.045), "dark", bevel=0.006)
    # Recessed hollow inner liner (back wall, floor, left, right, ceiling)
    mb.box((0.36, 0.73, 0.43), (0.38, 0.14, 0.135), "carpet")
    mb.box((0.36, 0.55, 0.370), (0.36, 0.22, 0.012), "carpet")
    mb.box((0.36, 0.55, 0.490), (0.36, 0.22, 0.012), "carpet")
    mb.box((0.176, 0.55, 0.43), (0.012, 0.22, 0.13), "carpet")
    mb.box((0.544, 0.55, 0.43), (0.012, 0.22, 0.13), "carpet")
    mb.box((0.0, 0.14, 0.18), (0.20, 0.96, 0.20), "dark", bevel=0.015)
    for s in (-1.0, 1.0):
        # Sporty bolstered front bucket seats (natural ~99° backward recline)
        mb.box((s * 0.36, 0.02, 0.14), (0.46, 0.46, 0.11), "interior", bevel=0.02)
        mb.box((s * 0.36, -0.20, 0.42), (0.44, 0.11, 0.52), "interior", rot=(0.16, 0.0, 0.0), bevel=0.02)
        mb.box((s * 0.36, -0.26, 0.72), (0.22, 0.09, 0.15), "interior", bevel=0.015)
    # Rear bench seat (natural backward recline)
    mb.box((0.0, -0.72, 0.16), (1.26, 0.42, 0.14), "interior", bevel=0.02)
    mb.box((0.0, -0.94, 0.42), (1.26, 0.12, 0.46), "interior", rot=(0.14, 0.0, 0.0), bevel=0.02)

    # Interior rearview mirror (mounted high center windshield)
    mb.box((0.0, 0.48, 0.935), (0.02, 0.03, 0.06), "dark")
    mb.box((0.0, 0.47, 0.90), (0.22, 0.03, 0.068), "dark", bevel=0.008)

    # Front fascia: E30-inspired black slatted grille + twin retro round headlights + corner blinkers
    mb.box((0.0, 2.18, 0.34), (1.46, 0.07, 0.20), "dark", bevel=0.01)
    # Iconic small central twin-kidney chrome frame
    for s in (-1.0, 1.0):
        mb.box((s * 0.085, 2.215, 0.34), (0.13, 0.03, 0.16), "chrome", bevel=0.006)
        mb.box((s * 0.085, 2.222, 0.34), (0.10, 0.02, 0.13), "dark")
        # Quad round headlights (outer + inner)
        mb.cyl((s * 0.44, 2.21, 0.34), 0.075, 0.075, 0.04, 14, "headlight", rot=(math.pi * 0.5, 0.0, 0.0))
        mb.cyl((s * 0.60, 2.21, 0.34), 0.075, 0.075, 0.04, 14, "headlight", rot=(math.pi * 0.5, 0.0, 0.0))
        mb.box((s * 0.72, 2.19, 0.34), (0.09, 0.07, 0.11), "amber", bevel=0.008)

    # Front sporty bumper & chin air dam
    mb.box((0.0, 2.24, 0.12), (1.60, 0.18, 0.15), "dark", bevel=0.02)
    mb.box((0.0, 2.20, 0.01), (1.52, 0.16, 0.11), "body", bevel=0.012)
    mb.box((0.0, 2.33, 0.11), (0.42, 0.02, 0.11), "trim") # Front plate

    # Rear bumper & crisp horizontal E30-style taillights
    mb.box((0.0, -2.23, 0.13), (1.60, 0.18, 0.16), "dark", bevel=0.02)
    mb.box((0.0, -2.29, 0.34), (0.42, 0.02, 0.12), "trim") # Rear plate
    for s in (-1.0, 1.0):
        mb.box((s * 0.56, -2.19, 0.36), (0.36, 0.06, 0.14), "taillight", bevel=0.008)
        mb.box((s * 0.66, -2.195, 0.41), (0.14, 0.06, 0.055), "amber", bevel=0.005)
        mb.box((s * 0.48, -2.195, 0.41), (0.12, 0.06, 0.055), "trim", bevel=0.005)
    # Single chrome exhaust tip tucked cleanly under deepened left rear floorpan
    mb.cyl((-0.45, -2.22, -0.045), 0.032, 0.032, 0.24, 10, "chrome", rot=(math.pi * 0.5, 0.0, 0.0), smooth=True)

    # Fuel filler flap on right rear quarter
    mb.box((0.795, -1.52, 0.40), (0.015, 0.14, 0.11), "body", bevel=0.004)

    obj = mb.finalize()
    apply_smooth_polish(obj, angle_deg=38.0)
    return obj


def build_hood(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    mb = MB("SedanHood", mats)
    # Local origin at HOOD_PIVOT (0.0, 0.82, 0.51) -> extends forward +Y to +1.34
    # Subtle sporty center power bulge & clean outer bevel, pitched slightly down toward grille
    mb.box((0.0, 0.67, -0.025), (1.42, 1.34, 0.045), "body", rot=(-0.035, 0.0, 0.0), bevel=0.018, segments=2, smooth=True)
    mb.box((0.0, 0.66, 0.005), (0.64, 1.06, 0.025), "body", rot=(-0.035, 0.0, 0.0), bevel=0.015, segments=2, smooth=True)
    # Underside insulation pad & X-rib bracing
    mb.box((0.0, 0.66, -0.052), (1.22, 1.10, 0.015), "dark", rot=(-0.035, 0.0, 0.0))
    mb.box((0.0, 0.66, -0.058), (0.06, 1.14, 0.018), "dark", rot=(-0.035, 0.0, 0.65))
    mb.box((0.0, 0.66, -0.058), (0.06, 1.14, 0.018), "dark", rot=(-0.035, 0.0, -0.65))
    obj = mb.finalize(HOOD_PIVOT)
    apply_smooth_polish(obj, angle_deg=38.0)
    return obj


def build_trunk(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    mb = MB("SedanTrunk", mats)
    # Local origin at TRUNK_PIVOT (0.0, -1.26, 0.55) -> extends rearward -Y to -0.88
    mb.box((0.0, -0.44, -0.02), (1.36, 0.88, 0.045), "body", rot=(0.04, 0.0, 0.0), bevel=0.018, segments=2, smooth=True)
    # Subtle retro 90s trunk lip spoiler (E30 M-Tech vibe)
    mb.box((0.0, -0.86, 0.025), (1.38, 0.11, 0.06), "dark", rot=(-0.18, 0.0, 0.0), bevel=0.014, segments=2, smooth=True)
    # Trunk badge trim
    mb.box((0.0, -0.88, -0.025), (0.28, 0.02, 0.03), "chrome")
    obj = mb.finalize(TRUNK_PIVOT)
    apply_smooth_polish(obj, angle_deg=38.0)
    return obj


def build_front_door(mats: dict[str, bpy.types.Material], side: float) -> bpy.types.Object:
    is_left = side < 0.0
    name = "SedanDoorFL" if is_left else "SedanDoorFR"
    pivot = DOOR_FL_PIVOT if is_left else DOOR_FR_PIVOT
    px, py, pz = pivot.x, pivot.y, pivot.z
    mb = MB(name, mats)

    def rel(wx: float, wy: float, wz: float) -> tuple[float, float, float]:
        return (wx - px, wy - py, wz - pz)

    # Flush outer door skin (world x ∈ [0.708 .. 0.782], 3 mm inset vs flank ±0.785)
    mb.box(rel(side * 0.745, 0.25, 0.26), (0.074, 0.93, 0.51), "body", bevel=0.014, segments=2, smooth=True)
    # Rub strip & exterior door handle (flush with body rub strip ±0.802)
    mb.box(rel(side * 0.788, 0.25, 0.16), (0.022, 0.90, 0.045), "dark")
    mb.box(rel(side * 0.794, -0.06, 0.41), (0.024, 0.13, 0.032), "dark", bevel=0.004)
    # Interior door card & armrest
    mb.box(rel(side * 0.702, 0.25, 0.27), (0.025, 0.86, 0.44), "interior")
    mb.box(rel(side * 0.674, 0.27, 0.31), (0.055, 0.46, 0.05), "dark", bevel=0.008)

    # Tapered upper window frame matching exact A/B pillar & roof tumblehome (zero protrusion!)
    mb.add_strut(rel(side * 0.742, 0.690, 0.515), rel(side * 0.634, 0.485, 0.942), 0.034, 0.036, "dark", bevel=0.003)
    mb.add_strut(rel(side * 0.634, 0.485, 0.942), rel(side * 0.634, -0.210, 0.942), 0.034, 0.034, "dark", bevel=0.003)
    mb.add_strut(rel(side * 0.744, -0.210, 0.515), rel(side * 0.634, -0.210, 0.942), 0.034, 0.036, "dark", bevel=0.003)

    # Sleek 90s oval recessed side mirror (painted outer cap, dark bezel/recess; L: +22°, R: -35°)
    mirror_rim_world = (side * 0.935, 0.56, 0.570)
    stalk_base_world = (side * 0.752, 0.605, 0.515)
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
        (0.855, 0.015),  # 0: recessed backplate rim (dark)
        (0.855, 0.002),  # 1: inner recessed wall (dark)
        (0.880, 0.000),  # 2: inner bezel lip (dark)
        (1.000, 0.000),  # 3: outer bezel rim (body painted)
        (1.020, 0.014),  # 4: outer shoulder (body painted)
        (0.920, 0.034),  # 5: aero taper mid (body painted)
        (0.680, 0.049),  # 6: aero dome ring (body painted)
        (0.320, 0.056),  # 7: front dome cap (body painted)
    ]
    rings = []
    for scl, ym in ring_defs:
        rings.append([
            mb.bm.verts.new(_m_pt(rx * scl * math.cos(2.0 * math.pi * i / segs), ym, rz * scl * math.sin(2.0 * math.pi * i / segs)))
            for i in range(segs)
        ])
    shell_dark_faces = []
    shell_body_faces = []
    for r_i in range(len(rings) - 1):
        ra, rb = rings[r_i], rings[r_i + 1]
        target_list = shell_dark_faces if r_i < 3 else shell_body_faces
        for i in range(segs):
            j = (i + 1) % segs
            target_list.append(mb.bm.faces.new([ra[i], ra[j], rb[j], rb[i]]))
    shell_dark_faces.append(mb.bm.faces.new(list(reversed(rings[0]))))
    shell_body_faces.append(mb.bm.faces.new(rings[-1]))
    bmesh.ops.recalc_face_normals(mb.bm, faces=shell_dark_faces + shell_body_faces)
    mb._assign(shell_dark_faces, "dark", smooth=True)
    mb._assign(shell_body_faces, "body", smooth=True)

    glass_pts = [
        (side * 0.738, 0.665, 0.525),
        (side * 0.740, -0.195, 0.525),
        (side * 0.636, -0.195, 0.928),
        (side * 0.636, 0.475, 0.928),
    ]
    if not is_left:
        mb.slab([rel(x, y, z) for (x, y, z) in glass_pts], 0.018, "glass")
    door_obj = mb.finalize(pivot)
    apply_smooth_polish(door_obj, angle_deg=38.0)

    if is_left:
        # Separate child DriverWindowGlass with origin on door beltline so rolling down shrinks cleanly into door
        glass_origin_world = Vector((-0.740, 0.25, 0.520))
        gmb = MB("DriverWindowGlass", mats)
        gmb.slab(
            [(x - glass_origin_world.x, y - glass_origin_world.y, z - glass_origin_world.z) for (x, y, z) in glass_pts],
            0.018, "glass",
        )
        glass_obj = gmb.finalize(Vector(rel(glass_origin_world.x, glass_origin_world.y, glass_origin_world.z)))
        glass_obj.parent = door_obj

    return door_obj


def build_wheel(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    mb = MB("SedanWheel", mats)
    # Tire (radius 0.29, width 0.21)
    mb.cyl((0.0, 0.0, 0.0), WHEEL_RADIUS, WHEEL_RADIUS, 0.21, 18, "tire", rot=(0.0, math.pi * 0.5, 0.0))
    # Recessed rim barrel
    mb.cyl((-0.02, 0.0, 0.0), 0.185, 0.185, 0.19, 14, "rim", rot=(0.0, math.pi * 0.5, 0.0))
    mb.cyl((-0.088, 0.0, 0.0), 0.165, 0.165, 0.04, 14, "dark", rot=(0.0, math.pi * 0.5, 0.0))
    # Sporty 5-spoke touring face facing -X (placed cleanly outboard of dark recessed barrel)
    for i in range(5):
        ang = i * (2.0 * math.pi / 5.0)
        sy = math.cos(ang) * 0.095
        sz = math.sin(ang) * 0.095
        mb.box((-0.114, sy, sz), (0.024, 0.16, 0.038), "rim", rot=(ang, 0.0, 0.0))
    # Outer silver rim lip ring effect & center cap
    mb.cyl((-0.122, 0.0, 0.0), 0.048, 0.048, 0.032, 10, "chrome", rot=(0.0, math.pi * 0.5, 0.0))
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


def render_audit(out_path: str, hood: bpy.types.Object, trunk: bpy.types.Object, dfl: bpy.types.Object, dfr: bpy.types.Object) -> None:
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
    bmesh.ops.create_grid(fbm, x_segments=1, y_segments=1, size=14.0, matrix=Matrix.Translation((0.0, 0.0, -0.28)))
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
        ("front34", Vector((-4.4, 4.7, 1.5)), Vector((0.0, 0.1, 0.38)), False),
        ("rear34", Vector((4.3, -4.7, 1.5)), Vector((0.0, -0.1, 0.38)), False),
        ("side", Vector((-6.8, 0.0, 0.45)), Vector((0.0, 0.0, 0.38)), False),
        ("open", Vector((-3.8, 4.1, 1.8)), Vector((0.0, 0.3, 0.44)), True),
    ]
    tmps = []
    for lbl, pos, tgt, opn in views:
        hood.rotation_euler = (math.radians(52.0), 0.0, 0.0) if opn else (0.0, 0.0, 0.0)
        trunk.rotation_euler = (math.radians(-55.0), 0.0, 0.0) if opn else (0.0, 0.0, 0.0)
        dfl.rotation_euler = (0.0, 0.0, math.radians(-58.0)) if opn else (0.0, 0.0, 0.0)
        dfr.rotation_euler = (0.0, 0.0, math.radians(58.0)) if opn else (0.0, 0.0, 0.0)
        cam.location = pos
        cam.rotation_euler = (tgt - pos).to_track_quat("-Z", "Y").to_euler()
        p = os.path.join(AUDIT_DIR, f"_tmp_sedan_{lbl}.png")
        sc.render.filepath = p
        bpy.ops.render.render(write_still=True)
        tmps.append(p)

    hood.rotation_euler = trunk.rotation_euler = dfl.rotation_euler = dfr.rotation_euler = (0.0, 0.0, 0.0)
    w, h = 640, 360
    sheet = bpy.data.images.new("SedanSheet", width=w * 2, height=h * 2, alpha=False)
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
    trunk = build_trunk(mats)
    dfl = build_front_door(mats, -1.0)
    dfr = build_front_door(mats, 1.0)
    wheel = build_wheel(mats)

    export_glb(body, os.path.join(MODELS_DIR, "sedan_body.glb"))
    export_glb(hood, os.path.join(MODELS_DIR, "sedan_hood.glb"))
    export_glb(trunk, os.path.join(MODELS_DIR, "sedan_trunk.glb"))
    export_glb(dfl, os.path.join(MODELS_DIR, "sedan_door_fl.glb"))
    export_glb(dfr, os.path.join(MODELS_DIR, "sedan_door_fr.glb"))
    export_glb(wheel, os.path.join(MODELS_DIR, "sedan_wheel.glb"))

    wheel.location = WHEELS[0][1]
    for sfx, pos, flp in WHEELS[1:]:
        inst = wheel.copy()
        inst.name = f"SedanWheel_{sfx}"
        inst.location = pos
        if flp:
            inst.rotation_euler = (0.0, 0.0, math.pi)
        bpy.context.collection.objects.link(inst)

    render_audit(AUDIT_PNG, hood, trunk, dfl, dfr)
    os.makedirs(os.path.dirname(BLEND_PATH), exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=BLEND_PATH)
    print(f"[BLEND_SAVED] {BLEND_PATH}")


if __name__ == "__main__":
    main()
