"""
Coastline '94 — Detailed Retro 1990s Low-Poly Volvo 240 Engine Bay (Blender 5.3.1)
Builds modular engine bay visuals fitting strictly inside wagon_body.glb & wagon_hood.glb
and exports assets/models/wagon_engine_bay.glb (+Y Up, Apply Rotation & Scale).

Object hierarchy inside wagon_engine_bay.glb:
  - Bay_Static              (origin 0,0,0: bay floor, inner fenders, strut towers, firewall,
                             coolant expansion tank, washer reservoir, battery + cables,
                             front radiator support, hood latch, warning decal)
  - Hood_PropRod            (origin at Blender (0.56, 1.34, 0.468); stowed forward along right rail,
                             swings up in Godot to prop open hood at exact frame rail contact)
  - Engine_Core             (origin at Blender (0.0, 1.58, 0.31) = Godot (0.0, 0.31, -1.58);
                             Volvo Redblock inline-4, alloy valve cover, dipstick, oil cap,
                             rusty 4-runner exhaust manifold, alloy intake manifold, distributor
                             + 4 red spark plug wires, V-belt)
      - Anim_Fan            (child of Engine_Core, origin on fan axis (0.0, 1.965, 0.355))
      - Anim_Pulleys        (empty child of Engine_Core at (0,0,0))
          - Anim_Pulley_Crank      (origin (0.0, 1.91, 0.255))
          - Anim_Pulley_WaterPump  (origin (0.0, 1.91, 0.355))
          - Anim_Pulley_Alt        (origin (0.18, 1.91, 0.325))
      - Stock_AirFilter     (child of Engine_Core: round vintage black air cleaner + snorkel)
  - Stock_Radiator          (origin 0,0,0: matte dark radiator core at y=2.09 + shroud +
                             curved black upper/lower hoses with metallic hose clamps)
  - Upgraded_SiliconeHoses  (origin 0,0,0: curved blue silicone upper/lower hoses + clamps
                             bridging Pack 12A InstalledAluRadiator to Engine_Core)
  - Upgraded_TurboPiping    (origin 0,0,0: red silicone turbo charge pipe + clamps bridging
                             Pack 12A InstalledTurboManifold to intake)

Coordinate mapping (Blender -> Godot glTF export_yup=True):
  Blender (bx, by, bz) -> Godot (gx, gy, gz) = (bx, bz, -by)
  +X = Right | +Y = Front (Godot -Z) | +Z = Up (Godot +Y)
"""

import math
import os

import bmesh
import bpy
from mathutils import Matrix, Vector

PROJECT_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
BLEND_PATH = os.path.join(PROJECT_ROOT, "assets", "blender", "coastline94_engine_bay.blend")
MODELS_DIR = os.path.join(PROJECT_ROOT, "assets", "models")
OUT_GLB = os.path.join(MODELS_DIR, "wagon_engine_bay.glb")
WAGON_BLEND_PATH = os.path.join(PROJECT_ROOT, "assets", "blender", "coastline94_wagon.blend")
AUDIT_DIR = os.environ.get(
    "AUDIT_DIR",
    r"C:\Users\SUHABAYAR\.gemini\antigravity\brain\b0b62916-2293-4f6c-85fb-2b601e175161\scratch",
)
AUDIT_PNG = os.path.join(AUDIT_DIR, "blender_engine_bay_audit.png")

# Exact world pivot for Engine_Core (Godot: (0.0, 0.31, -1.58))
ENGINE_CORE_ORIGIN = Vector((0.0, 1.58, 0.31))
# Exact world pivots for animated parts
FAN_WORLD_POS = Vector((0.0, 1.965, 0.355))
PULLEY_CRANK_WORLD = Vector((0.0, 1.912, 0.255))
PULLEY_WPUMP_WORLD = Vector((0.0, 1.912, 0.355))
PULLEY_ALT_WORLD = Vector((0.18, 1.912, 0.325))
# Exact world pivot for Hood_PropRod (meets open hood frame rail at Godot (0.56, 1.110, -1.208))
PROP_ROD_PIVOT = Vector((0.56, 1.34, 0.468))
PROP_ROD_LENGTH = 0.655


def clear_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_material(
    name: str,
    color: tuple[float, float, float, float],
    roughness: float = 0.52,
    metallic: float = 0.0,
    alpha: float = 1.0,
) -> bpy.types.Material:
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Base Color"].default_value = color
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    if alpha < 1.0 and "Alpha" in bsdf.inputs:
        bsdf.inputs["Alpha"].default_value = alpha
        if hasattr(mat, "blend_method"):
            try:
                mat.blend_method = "BLEND"
            except Exception:
                pass
    mat.diffuse_color = color
    return mat


def create_materials() -> dict[str, bpy.types.Material]:
    return {
        "dark": make_material("Mat_BayDark", (0.14, 0.14, 0.16, 1.0), roughness=0.84, metallic=0.12),
        "metal_bay": make_material("Mat_BaySteel", (0.20, 0.24, 0.25, 1.0), roughness=0.68, metallic=0.25),
        "redblock": make_material("Mat_Redblock", (0.56, 0.16, 0.13, 1.0), roughness=0.62, metallic=0.18),
        "valve_alloy": make_material("Mat_ValveAlloy", (0.68, 0.70, 0.72, 1.0), roughness=0.44, metallic=0.72),
        "chrome": make_material("Mat_BayChrome", (0.84, 0.86, 0.88, 1.0), roughness=0.24, metallic=0.88),
        "rust": make_material("Mat_BayRust", (0.42, 0.20, 0.12, 1.0), roughness=0.86, metallic=0.22),
        "rubber": make_material("Mat_Rubber", (0.10, 0.10, 0.11, 1.0), roughness=0.90, metallic=0.02),
        "yellow": make_material("Mat_CapYellow", (0.94, 0.74, 0.14, 1.0), roughness=0.42, metallic=0.04),
        "red_accent": make_material("Mat_WireRed", (0.80, 0.14, 0.12, 1.0), roughness=0.46, metallic=0.04),
        "blue_cap": make_material("Mat_CapBlue", (0.14, 0.44, 0.86, 1.0), roughness=0.38, metallic=0.05),
        "silicone_blue": make_material("Mat_BaySiliconeBlue", (0.12, 0.42, 0.82, 1.0), roughness=0.46, metallic=0.05),
        "silicone_red": make_material("Mat_BaySiliconeRed", (0.80, 0.16, 0.14, 1.0), roughness=0.46, metallic=0.05),
        "bakelite": make_material("Mat_Bakelite", (0.60, 0.24, 0.10, 1.0), roughness=0.38, metallic=0.04),
        "battery_case": make_material("Mat_BatteryCase", (0.14, 0.16, 0.20, 1.0), roughness=0.66, metallic=0.05),
        "plastic_white": make_material("Mat_PlasticWhite", (0.86, 0.86, 0.82, 1.0), roughness=0.48, metallic=0.0),
        "coolant_tank": make_material("Mat_CoolantTank", (0.84, 0.88, 0.84, 1.0), roughness=0.36, metallic=0.0, alpha=0.52),
        "coolant_liquid": make_material("Mat_CoolantLiquid", (0.28, 0.76, 0.50, 1.0), roughness=0.30, metallic=0.0),
        "rad_dark": make_material("Mat_RadDark", (0.16, 0.16, 0.18, 1.0), roughness=0.64, metallic=0.45),
    }


class MeshBuilder:
    def __init__(self, name: str, mats: list[bpy.types.Material], origin: Vector = Vector((0.0, 0.0, 0.0))) -> None:
        self.name = name
        self.origin = origin.copy()
        self.bm = bmesh.new()
        self.mats = mats
        self.mat_idx = {m.name: i for i, m in enumerate(mats)}

    def _local(self, p: tuple[float, float, float]) -> Vector:
        return Vector(p) - self.origin

    def _finish(self, faces: list, mat_name: str, smooth: bool = False) -> None:
        idx = self.mat_idx[mat_name]
        for f in faces:
            if isinstance(f, bmesh.types.BMFace) and f.is_valid:
                f.material_index = idx
                f.smooth = smooth

    def add_box(
        self,
        center: tuple[float, float, float],
        size: tuple[float, float, float],
        mat_name: str,
        rot_euler: tuple[float, float, float] = (0.0, 0.0, 0.0),
        bevel_width: float = 0.0,
        smooth: bool = False,
    ) -> None:
        c = self._local(center)
        mat = (
            Matrix.Translation(c)
            @ Matrix.Rotation(rot_euler[2], 4, "Z")
            @ Matrix.Rotation(rot_euler[1], 4, "Y")
            @ Matrix.Rotation(rot_euler[0], 4, "X")
            @ Matrix.Diagonal((size[0], size[1], size[2], 1.0))
        )
        res = bmesh.ops.create_cube(self.bm, size=1.0, matrix=mat)
        verts = res["verts"]
        faces = list({f for v in verts for f in v.link_faces})
        self._finish(faces, mat_name, smooth=smooth)
        if bevel_width > 0.0:
            edges = list({e for v in verts for e in v.link_edges})
            bev = bmesh.ops.bevel(
                self.bm,
                geom=edges,
                offset=bevel_width,
                segments=1,
                affect="EDGES",
                clamp_overlap=True,
            )
            self._finish(list(bev.get("faces", [])), mat_name, smooth=smooth)

    def add_cylinder(
        self,
        center: tuple[float, float, float],
        r_bottom: float,
        r_top: float,
        depth: float,
        segs: int,
        mat_name: str,
        rot_euler: tuple[float, float, float] = (0.0, 0.0, 0.0),
        smooth: bool = False,
    ) -> None:
        c = self._local(center)
        mat = (
            Matrix.Translation(c)
            @ Matrix.Rotation(rot_euler[2], 4, "Z")
            @ Matrix.Rotation(rot_euler[1], 4, "Y")
            @ Matrix.Rotation(rot_euler[0], 4, "X")
        )
        res = bmesh.ops.create_cone(
            self.bm,
            cap_ends=True,
            cap_tris=False,
            segments=segs,
            radius1=r_bottom,
            radius2=r_top,
            depth=depth,
            matrix=mat,
        )
        faces = list({f for v in res["verts"] for f in v.link_faces})
        self._finish(faces, mat_name, smooth=smooth)

    def add_strut(
        self,
        p0: tuple[float, float, float],
        p1: tuple[float, float, float],
        width: float,
        height: float,
        mat_name: str,
        bevel_width: float = 0.0,
    ) -> None:
        v0 = self._local(p0)
        v1 = self._local(p1)
        delta = v1 - v0
        length = delta.length
        if length < 1e-4:
            return
        mid = (v0 + v1) * 0.5
        quat = delta.normalized().to_track_quat("Y", "Z")
        mat = Matrix.Translation(mid) @ quat.to_matrix().to_4x4() @ Matrix.Diagonal((width, length, height, 1.0))
        res = bmesh.ops.create_cube(self.bm, size=1.0, matrix=mat)
        verts = res["verts"]
        faces = list({f for v in verts for f in v.link_faces})
        self._finish(faces, mat_name, smooth=False)
        if bevel_width > 0.0:
            edges = list({e for v in verts for e in v.link_edges})
            bev = bmesh.ops.bevel(
                self.bm,
                geom=edges,
                offset=bevel_width,
                segments=1,
                affect="EDGES",
                clamp_overlap=True,
            )
            self._finish(list(bev.get("faces", [])), mat_name, smooth=False)

    def add_tube(
        self,
        points: list[tuple[float, float, float]],
        radius: float,
        segs: int,
        mat_name: str,
        smooth: bool = True,
        add_clamp_at_ends: bool = False,
        clamp_mat: str = "Mat_BayChrome",
    ) -> None:
        if len(points) < 2:
            return
        pts = [self._local(p) for p in points]
        rings: list[list[bmesh.types.BMVert]] = []
        up_ref = Vector((0.0, 0.0, 1.0))
        for i, p in enumerate(pts):
            if i == 0:
                tangent = (pts[1] - pts[0]).normalized()
            elif i == len(pts) - 1:
                tangent = (pts[-1] - pts[-2]).normalized()
            else:
                t0 = (pts[i] - pts[i - 1]).normalized()
                t1 = (pts[i + 1] - pts[i]).normalized()
                tangent = (t0 + t1)
                if tangent.length < 1e-4:
                    tangent = t1
                else:
                    tangent.normalize()
            ref = up_ref if abs(tangent.dot(up_ref)) < 0.92 else Vector((1.0, 0.0, 0.0))
            side = tangent.cross(ref).normalized()
            binorm = side.cross(tangent).normalized()
            ring: list[bmesh.types.BMVert] = []
            for s in range(segs):
                ang = (s / segs) * math.tau
                offset = side * (math.cos(ang) * radius) + binorm * (math.sin(ang) * radius)
                ring.append(self.bm.verts.new(p + offset))
            rings.append(ring)

        created_faces: list[bmesh.types.BMFace] = []
        for i in range(len(rings) - 1):
            r0 = rings[i]
            r1 = rings[i + 1]
            for s in range(segs):
                sn = (s + 1) % segs
                try:
                    created_faces.append(self.bm.faces.new((r0[s], r0[sn], r1[sn], r1[s])))
                except ValueError:
                    pass
        try:
            created_faces.append(self.bm.faces.new(list(reversed(rings[0]))))
            created_faces.append(self.bm.faces.new(rings[-1]))
        except ValueError:
            pass
        self._finish(created_faces, mat_name, smooth=smooth)

        if add_clamp_at_ends:
            for idx_pair in ((0, 1), (-1, -2)):
                p_end = Vector(points[idx_pair[0]])
                p_in = Vector(points[idx_pair[1]])
                d = (p_in - p_end).normalized()
                c_pos = p_end + d * min(0.025, (p_in - p_end).length * 0.45)
                quat = d.to_track_quat("Z", "Y")
                rot = quat.to_euler()
                self.add_cylinder(
                    tuple(c_pos),
                    radius + 0.006,
                    radius + 0.006,
                    0.016,
                    segs,
                    clamp_mat,
                    rot_euler=(rot.x, rot.y, rot.z),
                    smooth=False,
                )

    def build_object(self, parent: bpy.types.Object | None = None) -> bpy.types.Object:
        bmesh.ops.recalc_face_normals(self.bm, faces=list(self.bm.faces))
        mesh = bpy.data.meshes.new(self.name)
        self.bm.to_mesh(mesh)
        self.bm.free()
        for m in self.mats:
            mesh.materials.append(m)
        obj = bpy.data.objects.new(self.name, mesh)
        if parent is not None:
            p_origin = Vector((0.0, 0.0, 0.0))
            cur = parent
            while cur is not None:
                p_origin += Vector(cur.location)
                cur = cur.parent
            obj.parent = parent
            obj.location = self.origin - p_origin
        else:
            obj.location = self.origin
        bpy.context.collection.objects.link(obj)
        if not obj.data.uv_layers:
            obj.data.uv_layers.new(name="UVMap")
        return obj


def build_bay_static(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    used = [
        mats["dark"],
        mats["metal_bay"],
        mats["chrome"],
        mats["rubber"],
        mats["yellow"],
        mats["red_accent"],
        mats["blue_cap"],
        mats["battery_case"],
        mats["plastic_white"],
        mats["coolant_tank"],
        mats["coolant_liquid"],
        mats["rust"],
    ]
    mb = MeshBuilder("Bay_Static", used, origin=Vector((0.0, 0.0, 0.0)))

    # Floor pan & longitudinal frame rails
    mb.add_box((0.0, 1.56, 0.165), (1.22, 1.32, 0.032), "Mat_BayDark")
    for sx in (-1.0, 1.0):
        mb.add_box((sx * 0.34, 1.56, 0.195), (0.085, 1.28, 0.055), "Mat_BaySteel", bevel_width=0.005)
        # Inner fender apron walls (x = +-0.60, y = 0.92..2.22, z = 0.16..0.468)
        mb.add_box((sx * 0.605, 1.57, 0.315), (0.036, 1.30, 0.305), "Mat_BaySteel", bevel_width=0.005)
        # Upper fender rail lip
        mb.add_box((sx * 0.59, 1.57, 0.466), (0.068, 1.30, 0.022), "Mat_BaySteel", bevel_width=0.004)
        # Round strut tower at axle (y=1.34) with top plate, 3 lug bolts & center shock nut
        mb.add_cylinder((sx * 0.50, 1.34, 0.335), 0.155, 0.118, 0.25, 12, "Mat_BaySteel")
        mb.add_cylinder((sx * 0.50, 1.34, 0.462), 0.095, 0.092, 0.018, 12, "Mat_BayDark")
        mb.add_cylinder((sx * 0.50, 1.34, 0.474), 0.018, 0.018, 0.018, 6, "Mat_BayChrome")
        for bi in range(3):
            ang = bi * (math.tau / 3.0) + (0.45 if sx > 0 else -0.45)
            bx = sx * 0.50 + math.cos(ang) * 0.064
            by = 1.34 + math.sin(ang) * 0.064
            mb.add_cylinder((bx, by, 0.473), 0.010, 0.010, 0.014, 6, "Mat_BayChrome")

    # Detailed firewall backdrop (y = 0.91..0.95)
    mb.add_box((0.0, 0.92, 0.33), (1.24, 0.048, 0.34), "Mat_BaySteel", bevel_width=0.005)
    # Upper cowl shelf lip
    mb.add_box((0.0, 0.955, 0.478), (1.22, 0.075, 0.026), "Mat_BayDark", bevel_width=0.004)
    # Stamped vertical firewall stiffening ribs
    for rx in (-0.42, -0.14, 0.0, 0.14, 0.32, 0.46):
        mb.add_box((rx, 0.948, 0.31), (0.026, 0.018, 0.25), "Mat_BayDark", bevel_width=0.002)
    # Brake booster drum + master cylinder & reservoir on driver side (-X)
    mb.add_cylinder((-0.30, 0.99, 0.35), 0.105, 0.102, 0.088, 12, "Mat_Rubber", rot_euler=(math.pi * 0.5, 0.0, 0.0))
    mb.add_cylinder((-0.30, 1.075, 0.35), 0.026, 0.024, 0.11, 10, "Mat_BayChrome", rot_euler=(math.pi * 0.5, 0.0, 0.0))
    mb.add_box((-0.30, 1.08, 0.405), (0.062, 0.078, 0.048), "Mat_PlasticWhite", bevel_width=0.005)
    mb.add_cylinder((-0.30, 1.08, 0.435), 0.020, 0.020, 0.016, 8, "Mat_CapYellow")
    # Heater core rubber hoses + wiring loom grommet on passenger side (+X)
    mb.add_cylinder((0.24, 0.955, 0.36), 0.028, 0.028, 0.028, 8, "Mat_Rubber", rot_euler=(math.pi * 0.5, 0.0, 0.0))
    mb.add_tube([(0.20, 0.95, 0.32), (0.19, 1.12, 0.33), (0.14, 1.28, 0.35)], 0.013, 6, "Mat_Rubber", add_clamp_at_ends=True)
    mb.add_tube([(0.25, 0.95, 0.30), (0.24, 1.10, 0.30), (0.16, 1.25, 0.31)], 0.013, 6, "Mat_Rubber", add_clamp_at_ends=True)
    # Main horizontal wiring harness trunk across firewall
    mb.add_tube([(-0.56, 0.96, 0.42), (-0.18, 0.96, 0.43), (0.24, 0.96, 0.42), (0.56, 0.96, 0.40)], 0.011, 6, "Mat_Rubber")

    # Left side (-X): Translucent coolant expansion tank + green liquid inside + dark cap
    mb.add_box((-0.44, 1.66, 0.355), (0.135, 0.145, 0.135), "Mat_CoolantTank", bevel_width=0.014)
    mb.add_box((-0.44, 1.66, 0.320), (0.112, 0.122, 0.056), "Mat_CoolantLiquid", bevel_width=0.008)
    mb.add_cylinder((-0.44, 1.66, 0.432), 0.032, 0.030, 0.026, 10, "Mat_BayDark")
    # Mounting bracket & thin overflow hose toward radiator neck
    mb.add_box((-0.515, 1.66, 0.34), (0.022, 0.10, 0.09), "Mat_BayChrome")
    mb.add_tube([(-0.42, 1.72, 0.415), (-0.34, 1.88, 0.405), (-0.22, 2.04, 0.415)], 0.008, 6, "Mat_Rubber")

    # Left side front (-X): Windshield washer reservoir with bright blue cap
    mb.add_box((-0.45, 1.97, 0.32), (0.145, 0.175, 0.165), "Mat_PlasticWhite", bevel_width=0.014)
    mb.add_cylinder((-0.44, 1.95, 0.418), 0.032, 0.032, 0.028, 10, "Mat_PlasticWhite")
    mb.add_cylinder((-0.44, 1.95, 0.438), 0.038, 0.036, 0.020, 10, "Mat_CapBlue")
    # Thin washer pump hose heading back toward cowl
    mb.add_tube([(-0.50, 1.88, 0.39), (-0.54, 1.48, 0.42), (-0.50, 0.96, 0.44)], 0.006, 6, "Mat_Rubber")

    # Right side (+X): Battery with distinct red (+) and black (-) terminals + cables
    mb.add_box((0.44, 1.86, 0.215), (0.24, 0.28, 0.020), "Mat_BayDark")  # battery tray
    mb.add_box((0.44, 1.86, 0.305), (0.215, 0.245, 0.165), "Mat_BatteryCase", bevel_width=0.008)
    mb.add_box((0.44, 1.86, 0.392), (0.222, 0.252, 0.020), "Mat_BayDark", bevel_width=0.004)
    # Battery hold-down strap
    mb.add_box((0.44, 1.86, 0.405), (0.23, 0.026, 0.010), "Mat_BayChrome")
    # Positive red (+) and negative black (-) terminal posts + boots
    mb.add_cylinder((0.37, 1.79, 0.416), 0.018, 0.016, 0.028, 8, "Mat_WireRed")
    mb.add_cylinder((0.50, 1.79, 0.416), 0.018, 0.016, 0.028, 8, "Mat_Rubber")
    mb.add_box((0.37, 1.80, 0.432), (0.036, 0.038, 0.010), "Mat_WireRed")
    # Thick red positive cable routed to engine / starter side
    mb.add_tube(
        [(0.37, 1.79, 0.422), (0.32, 1.74, 0.405), (0.24, 1.66, 0.345), (0.16, 1.56, 0.285)],
        0.011,
        6,
        "Mat_WireRed",
    )
    # Black ground cable routed cleanly to right chassis inner fender wall
    mb.add_tube(
        [(0.50, 1.79, 0.422), (0.55, 1.78, 0.410), (0.585, 1.76, 0.365)],
        0.011,
        6,
        "Mat_Rubber",
    )
    mb.add_cylinder((0.588, 1.76, 0.365), 0.014, 0.014, 0.014, 6, "Mat_BayChrome", rot_euler=(0.0, math.pi * 0.5, 0.0))

    # Front radiator support cross-panel (y = 2.21..2.25)
    mb.add_box((0.0, 2.225, 0.33), (1.24, 0.048, 0.26), "Mat_BaySteel", bevel_width=0.005)
    mb.add_box((0.0, 2.22, 0.460), (1.24, 0.088, 0.024), "Mat_BaySteel", bevel_width=0.004)
    # Central hood latch mechanism
    mb.add_box((0.0, 2.21, 0.456), (0.14, 0.072, 0.044), "Mat_BayDark", bevel_width=0.004)
    mb.add_box((0.0, 2.20, 0.474), (0.068, 0.042, 0.012), "Mat_BayChrome", bevel_width=0.002)
    mb.add_cylinder((0.0, 2.21, 0.470), 0.012, 0.012, 0.018, 8, "Mat_BayRust")
    # Retro yellow/black warning sticker decal on top of front radiator support (+X)
    mb.add_box((0.28, 2.22, 0.474), (0.16, 0.052, 0.004), "Mat_CapYellow")
    mb.add_box((0.28, 2.238, 0.477), (0.145, 0.010, 0.002), "Mat_BayDark")
    mb.add_box((0.24, 2.212, 0.477), (0.055, 0.014, 0.002), "Mat_BayDark")
    mb.add_box((0.32, 2.212, 0.477), (0.062, 0.014, 0.002), "Mat_BayDark")
    # Second small silver chassis spec plate on left front support (-X)
    mb.add_box((-0.29, 2.22, 0.474), (0.14, 0.046, 0.004), "Mat_BayChrome")
    # Prop rod stowage clip on right fender lip (y = 1.94)
    mb.add_box((0.56, 1.94, 0.476), (0.032, 0.028, 0.020), "Mat_CapYellow", bevel_width=0.002)

    return mb.build_object()


def build_hood_prop_rod(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Pivoted hood prop rod lying stowed forward along right fender rail (x=0.56, y=1.34..1.995)."""
    mb = MeshBuilder("Hood_PropRod", [mats["dark"], mats["yellow"]], origin=PROP_ROD_PIVOT)
    # Pivot hinge bracket tab at origin
    mb.add_cylinder((PROP_ROD_PIVOT.x, PROP_ROD_PIVOT.y, PROP_ROD_PIVOT.z), 0.014, 0.014, 0.020, 8, "Mat_BayDark", rot_euler=(0.0, math.pi * 0.5, 0.0))
    # Main rod extending along +Y (Godot -Z)
    tip_y = PROP_ROD_PIVOT.y + PROP_ROD_LENGTH
    mb.add_tube(
        [(PROP_ROD_PIVOT.x, PROP_ROD_PIVOT.y, PROP_ROD_PIVOT.z), (PROP_ROD_PIVOT.x, tip_y, PROP_ROD_PIVOT.z)],
        0.008,
        6,
        "Mat_BayDark",
        smooth=False,
    )
    # Rubber yellow grip sleeve near tip
    mb.add_tube(
        [(PROP_ROD_PIVOT.x, tip_y - 0.12, PROP_ROD_PIVOT.z), (PROP_ROD_PIVOT.x, tip_y - 0.01, PROP_ROD_PIVOT.z)],
        0.012,
        6,
        "Mat_CapYellow",
        smooth=False,
    )
    return mb.build_object()


def build_engine_core(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Volvo 'Redblock' B230-inspired inline-4 engine core (valve cover top <= 0.453 for Pack 12A Turbo)."""
    used = [
        mats["redblock"],
        mats["valve_alloy"],
        mats["chrome"],
        mats["dark"],
        mats["rust"],
        mats["rubber"],
        mats["yellow"],
        mats["red_accent"],
        mats["bakelite"],
    ]
    mb = MeshBuilder("Engine_Core", used, origin=ENGINE_CORE_ORIGIN)

    # Lower oil sump pan
    mb.add_box((0.0, 1.56, 0.202), (0.28, 0.58, 0.048), "Mat_BayDark", bevel_width=0.008)
    # Muted red cast-iron inline-4 block (slightly canted silhouette via stepped cylinder head)
    mb.add_box((0.0, 1.58, 0.295), (0.29, 0.62, 0.155), "Mat_Redblock", bevel_width=0.012)
    # Side casting freeze plugs & vertical block ribs
    for ry in (1.36, 1.50, 1.64, 1.78):
        for sx in (-1.0, 1.0):
            mb.add_cylinder((sx * 0.148, ry, 0.295), 0.024, 0.024, 0.014, 8, "Mat_BayChrome", rot_euler=(0.0, math.pi * 0.5, 0.0))
            mb.add_box((sx * 0.146, ry + 0.06, 0.285), (0.016, 0.016, 0.11), "Mat_Redblock")

    # Cylinder head (cast alloy)
    mb.add_box((0.0, 1.58, 0.392), (0.26, 0.60, 0.056), "Mat_ValveAlloy", bevel_width=0.008)
    # Matte silver ribbed valve cover (top = 0.451 so InstalledTurboManifold at 0.455 sits flush!)
    mb.add_box((0.0, 1.58, 0.435), (0.215, 0.55, 0.032), "Mat_ValveAlloy", bevel_width=0.007)
    for rx in (-0.065, 0.0, 0.065):
        mb.add_box((rx, 1.58, 0.451), (0.018, 0.49, 0.006), "Mat_BayChrome")
    # Small red oil filler cap toward front of valve cover
    mb.add_cylinder((0.0, 1.78, 0.456), 0.030, 0.028, 0.022, 10, "Mat_BayDark")
    mb.add_cylinder((0.0, 1.78, 0.468), 0.024, 0.024, 0.006, 10, "Mat_CapYellow")

    # Front timing cover & water pump snout
    mb.add_box((0.0, 1.895, 0.32), (0.20, 0.036, 0.21), "Mat_BayDark", bevel_width=0.006)
    mb.add_cylinder((0.0, 1.91, 0.355), 0.042, 0.036, 0.034, 10, "Mat_ValveAlloy", rot_euler=(math.pi * 0.5, 0.0, 0.0))

    # Yellow oil dipstick tube & loop ring (left side -X, easy high-contrast maintenance read!)
    mb.add_tube([(-0.145, 1.68, 0.25), (-0.185, 1.70, 0.34), (-0.195, 1.71, 0.41)], 0.007, 6, "Mat_BayDark")
    mb.add_cylinder((-0.195, 1.71, 0.425), 0.018, 0.018, 0.008, 8, "Mat_CapYellow", rot_euler=(0.0, math.pi * 0.5, 0.0))

    # Alternator housing (right front +X, driven by V-belt)
    mb.add_cylinder((0.18, 1.855, 0.325), 0.056, 0.056, 0.088, 10, "Mat_ValveAlloy", rot_euler=(math.pi * 0.5, 0.0, 0.0))
    mb.add_box((0.13, 1.84, 0.295), (0.08, 0.032, 0.024), "Mat_BayDark")

    # Rusty-brown 4-runner exhaust manifold on right side (+X) merging into downpipe
    for ry in (1.37, 1.50, 1.63, 1.76):
        mb.add_tube(
            [(0.13, ry, 0.382), (0.23, ry, 0.372), (0.265, 1.56, 0.31)],
            0.022,
            6,
            "Mat_BayRust",
            smooth=False,
        )
    mb.add_tube([(0.265, 1.56, 0.31), (0.255, 1.48, 0.21), (0.22, 1.24, 0.18)], 0.030, 8, "Mat_BayRust", smooth=False)

    # Cast alloy 4-runner intake manifold on left side (-X)
    for ry in (1.37, 1.50, 1.63, 1.76):
        mb.add_tube(
            [(-0.13, ry, 0.388), (-0.235, ry, 0.398), (-0.275, 1.56, 0.392)],
            0.022,
            6,
            "Mat_ValveAlloy",
            smooth=False,
        )
    mb.add_cylinder((-0.275, 1.56, 0.392), 0.044, 0.044, 0.44, 10, "Mat_ValveAlloy", rot_euler=(math.pi * 0.5, 0.0, 0.0))

    # Distributor cap (warm Bakelite orange-brown) at front-left of block + 4 red spark plug wires
    dist_top = (-0.165, 1.79, 0.415)
    mb.add_cylinder((-0.165, 1.79, 0.365), 0.026, 0.026, 0.068, 8, "Mat_ValveAlloy")
    mb.add_cylinder(dist_top, 0.034, 0.030, 0.042, 8, "Mat_Bakelite")
    plug_ys = [1.38, 1.51, 1.64, 1.77]
    for i, py in enumerate(plug_ys):
        # Spark plug ceramic boot on left side of head
        mb.add_cylinder((-0.138, py, 0.418), 0.011, 0.011, 0.028, 6, "Mat_BayDark", rot_euler=(0.0, 1.05, 0.0))
        arc_h = 0.452 + (0.008 if i < 2 else 0.002)
        wire_pts = [
            (dist_top[0] + 0.015, dist_top[1] - 0.012 * (i - 1.5), dist_top[2] + 0.018),
            (-0.195 - 0.006 * i, 0.5 * (dist_top[1] + py), arc_h),
            (-0.155, py, 0.432),
        ]
        mb.add_tube(wire_pts, 0.0055, 6, "Mat_WireRed", smooth=True)

    # Simple V-belt triangle routed across Crank, Water Pump, and Alternator pulleys (y = 1.912)
    by = 1.912
    mb.add_strut((PULLEY_CRANK_WORLD.x - 0.042, by, PULLEY_CRANK_WORLD.z), (PULLEY_WPUMP_WORLD.x - 0.038, by, PULLEY_WPUMP_WORLD.z), 0.012, 0.016, "Mat_Rubber")
    mb.add_strut((PULLEY_WPUMP_WORLD.x, by, PULLEY_WPUMP_WORLD.z + 0.036), (PULLEY_ALT_WORLD.x, by, PULLEY_ALT_WORLD.z + 0.028), 0.012, 0.016, "Mat_Rubber")
    mb.add_strut((PULLEY_ALT_WORLD.x, by, PULLEY_ALT_WORLD.z - 0.028), (PULLEY_CRANK_WORLD.x + 0.040, by, PULLEY_CRANK_WORLD.z - 0.022), 0.012, 0.016, "Mat_Rubber")

    return mb.build_object()


def build_anim_fan(parent: bpy.types.Object, mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """4-blade radiator cooling fan centered precisely on its rotation axis."""
    mb = MeshBuilder("Anim_Fan", [mats["dark"], mats["chrome"], mats["yellow"]], origin=FAN_WORLD_POS)
    # Hub & center nut
    mb.add_cylinder(tuple(FAN_WORLD_POS), 0.036, 0.032, 0.038, 10, "Mat_BayChrome", rot_euler=(math.pi * 0.5, 0.0, 0.0))
    mb.add_cylinder(tuple(FAN_WORLD_POS + Vector((0.0, 0.022, 0.0))), 0.014, 0.014, 0.016, 6, "Mat_CapYellow", rot_euler=(math.pi * 0.5, 0.0, 0.0))
    # 4 pitched retro fan blades
    for i in range(4):
        ang = i * (math.pi * 0.5)
        bx = FAN_WORLD_POS.x + math.cos(ang) * 0.072
        bz = FAN_WORLD_POS.z + math.sin(ang) * 0.072
        mb.add_box((bx, FAN_WORLD_POS.y, bz), (0.095, 0.012, 0.042), "Mat_BayDark", rot_euler=(0.32, -ang, 0.0), bevel_width=0.002)
    return mb.build_object(parent=parent)


def build_pulley(name: str, world_pos: Vector, radius: float, parent: bpy.types.Object, mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Grooved pulley wheel with visible spoke bars/bolts so rotation reads clearly in-game."""
    mb = MeshBuilder(name, [mats["dark"], mats["chrome"]], origin=world_pos)
    mb.add_cylinder(tuple(world_pos), radius, radius, 0.024, 12, "Mat_BayDark", rot_euler=(math.pi * 0.5, 0.0, 0.0))
    mb.add_cylinder(tuple(world_pos + Vector((0.0, 0.008, 0.0))), radius * 0.42, radius * 0.42, 0.020, 8, "Mat_BayChrome", rot_euler=(math.pi * 0.5, 0.0, 0.0))
    # Two cross bolts so spinning is clearly visible
    for ang in (0.0, math.pi * 0.5):
        bx = world_pos.x + math.cos(ang) * (radius * 0.68)
        bz = world_pos.z + math.sin(ang) * (radius * 0.68)
        mb.add_cylinder((bx, world_pos.y + 0.014, bz), 0.008, 0.008, 0.010, 6, "Mat_BayChrome", rot_euler=(math.pi * 0.5, 0.0, 0.0))
    return mb.build_object(parent=parent)


def build_stock_radiator(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Stock matte dark radiator at y=2.09 + curved thick black upper/lower hoses with clamps."""
    used = [mats["rad_dark"], mats["dark"], mats["chrome"], mats["rubber"]]
    mb = MeshBuilder("Stock_Radiator", used, origin=Vector((0.0, 0.0, 0.0)))

    # Matte dark radiator core & side tanks matching Pack 12A socket y=2.09
    mb.add_box((0.0, 2.09, 0.34), (0.82, 0.062, 0.225), "Mat_RadDark", bevel_width=0.005)
    for sx in (-1.0, 1.0):
        mb.add_box((sx * 0.435, 2.09, 0.34), (0.056, 0.082, 0.250), "Mat_BayDark", bevel_width=0.006)
    # Subtle fin slats across rear & front
    for fx in (-0.30, -0.20, -0.10, 0.0, 0.10, 0.20, 0.30):
        mb.add_box((fx, 2.055, 0.34), (0.012, 0.008, 0.205), "Mat_BayDark")
    # Radiator filler cap
    mb.add_cylinder((0.18, 2.09, 0.466), 0.030, 0.030, 0.022, 10, "Mat_BayChrome")
    # Circular fan shroud ring behind core
    mb.add_box((-0.145, 2.025, 0.355), (0.026, 0.058, 0.21), "Mat_BayDark")
    mb.add_box((0.145, 2.025, 0.355), (0.026, 0.058, 0.21), "Mat_BayDark")

    # Curved thick black upper radiator hose (-X side of engine -> left tank)
    mb.add_tube(
        [(-0.08, 1.88, 0.415), (-0.18, 1.94, 0.435), (-0.30, 2.01, 0.425), (-0.34, 2.06, 0.415)],
        0.024,
        8,
        "Mat_Rubber",
        smooth=True,
        add_clamp_at_ends=True,
    )
    # Curved thick black lower radiator hose (+X bottom tank -> engine water pump)
    mb.add_tube(
        [(0.34, 2.06, 0.265), (0.28, 1.98, 0.265), (0.14, 1.92, 0.295), (0.06, 1.89, 0.315)],
        0.023,
        8,
        "Mat_Rubber",
        smooth=True,
        add_clamp_at_ends=True,
    )
    return mb.build_object()


def build_stock_air_filter(parent: bpy.types.Object, mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Round vintage black air cleaner drum & intake snorkel (hidden when Pack 12A Turbo installed)."""
    mb = MeshBuilder("Stock_AirFilter", [mats["dark"], mats["chrome"], mats["rubber"]], origin=ENGINE_CORE_ORIGIN)
    # Round vintage drum on left side over intake
    mb.add_cylinder((-0.34, 1.50, 0.405), 0.132, 0.132, 0.072, 14, "Mat_BayDark")
    mb.add_cylinder((-0.34, 1.50, 0.445), 0.016, 0.016, 0.018, 6, "Mat_BayChrome")
    # Short rubber elbow into intake plenum
    mb.add_tube([(-0.27, 1.50, 0.405), (-0.23, 1.52, 0.398)], 0.028, 8, "Mat_Rubber", smooth=True)
    # Forward snorkel duct toward radiator support
    mb.add_tube([(-0.34, 1.62, 0.405), (-0.36, 1.84, 0.395), (-0.36, 2.04, 0.395)], 0.026, 8, "Mat_BayDark", smooth=False)
    return mb.build_object(parent=parent)


def build_upgraded_silicone_hoses(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Blue silicone hoses bridging Pack 12A InstalledAluRadiator (y=2.09) to Engine_Core."""
    mb = MeshBuilder("Upgraded_SiliconeHoses", [mats["silicone_blue"], mats["chrome"]], origin=Vector((0.0, 0.0, 0.0)))
    mb.add_tube(
        [(-0.08, 1.88, 0.415), (-0.18, 1.94, 0.432), (-0.30, 1.99, 0.428), (-0.34, 2.02, 0.427)],
        0.026,
        8,
        "Mat_BaySiliconeBlue",
        smooth=True,
        add_clamp_at_ends=True,
    )
    mb.add_tube(
        [(0.36, 2.01, 0.277), (0.28, 1.97, 0.275), (0.14, 1.92, 0.298), (0.06, 1.89, 0.315)],
        0.025,
        8,
        "Mat_BaySiliconeBlue",
        smooth=True,
        add_clamp_at_ends=True,
    )
    return mb.build_object()


def build_upgraded_turbo_piping(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Red silicone turbo charge piping routed low across front of engine to clear closed hood & X-bracing."""
    mb = MeshBuilder("Upgraded_TurboPiping", [mats["silicone_red"], mats["chrome"]], origin=Vector((0.0, 0.0, 0.0)))
    mb.add_tube(
        [(0.22, 1.85, 0.448), (0.23, 1.92, 0.438), (0.08, 1.93, 0.435), (-0.10, 1.92, 0.435), (-0.22, 1.85, 0.442), (-0.23, 1.72, 0.452)],
        0.018,
        8,
        "Mat_BaySiliconeRed",
        smooth=True,
        add_clamp_at_ends=True,
    )
    return mb.build_object()


def render_audit_sheet(
    out_png: str,
    stock_rad: bpy.types.Object,
    stock_air: bpy.types.Object,
    up_hoses: bpy.types.Object,
    up_turbo: bpy.types.Object,
    prop_rod: bpy.types.Object,
) -> None:
    os.makedirs(os.path.dirname(out_png), exist_ok=True)
    # Temporarily append wagon body & hood + Pack 12A parts for visual context & clipping audit
    body_objs: list[bpy.types.Object] = []
    hood_obj: bpy.types.Object | None = None
    pack12_objs: list[bpy.types.Object] = []
    if os.path.exists(WAGON_BLEND_PATH):
        with bpy.data.libraries.load(WAGON_BLEND_PATH, link=False) as (data_from, data_to):
            data_to.objects = [n for n in data_from.objects if n in ("WagonBody", "WagonHood")]
        for obj in data_to.objects:
            if obj is None:
                continue
            bpy.context.collection.objects.link(obj)
            if obj.name == "WagonHood":
                obj.location = Vector((0.0, 0.86, 0.56))
                hood_obj = obj
            else:
                body_objs.append(obj)

    pack12_blend = os.path.join(PROJECT_ROOT, "assets", "blender", "coastline94_pack12_engine_parts.blend")
    if os.path.exists(pack12_blend):
        with bpy.data.libraries.load(pack12_blend, link=False) as (data_from, data_to):
            data_to.objects = [n for n in data_from.objects if n in ("PartTurboManifold", "PartAluRadiator")]
        for obj in data_to.objects:
            if obj is None:
                continue
            bpy.context.collection.objects.link(obj)
            if obj.name == "PartTurboManifold":
                obj.location = Vector((0.0, 1.62, 0.415))
            elif obj.name == "PartAluRadiator":
                obj.location = Vector((0.0, 2.09, 0.345))
            obj.hide_render = True
            pack12_objs.append(obj)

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
    bg.inputs["Color"].default_value = (0.38, 0.44, 0.52, 1.0)
    bg.inputs["Strength"].default_value = 1.0

    sun_data = bpy.data.lights.new("AuditSun", type="SUN")
    sun_data.energy = 3.2
    sun_data.color = (1.0, 0.94, 0.86)
    sun_obj = bpy.data.objects.new("AuditSun", sun_data)
    sun_obj.rotation_euler = (math.radians(38.0), math.radians(15.0), math.radians(35.0))
    bpy.context.collection.objects.link(sun_obj)

    fill_data = bpy.data.lights.new("AuditFill", type="AREA")
    fill_data.energy = 120.0
    fill_data.size = 2.4
    fill_obj = bpy.data.objects.new("AuditFill", fill_data)
    fill_obj.location = (-1.6, 2.4, 2.2)
    fill_obj.rotation_euler = (Vector((0.0, 1.6, 0.35)) - fill_obj.location).to_track_quat("-Z", "Y").to_euler()
    bpy.context.collection.objects.link(fill_obj)

    cam_data = bpy.data.cameras.new("AuditCam")
    cam_data.lens = 38.0
    cam_obj = bpy.data.objects.new("AuditCam", cam_data)
    bpy.context.collection.objects.link(cam_obj)
    scene.camera = cam_obj

    views = [
        ("stock_34", Vector((-1.35, 2.75, 1.38)), Vector((0.0, 1.56, 0.34)), True, False),
        ("top_down", Vector((0.0, 2.45, 1.85)), Vector((0.0, 1.58, 0.32)), True, False),
        ("upgraded_34", Vector((1.28, 2.72, 1.35)), Vector((0.0, 1.62, 0.38)), True, True),
        ("closed_check", Vector((-2.1, 3.2, 1.05)), Vector((0.0, 1.60, 0.42)), False, False),
    ]

    tmp_paths: list[str] = []
    for label, pos, target, open_hood, upgraded in views:
        if hood_obj is not None:
            hood_obj.rotation_euler = (math.radians(-62.0), 0.0, 0.0) if open_hood else (0.0, 0.0, 0.0)
        # In Blender hood opens via -X rotation for +Y nose? Check: (0, +1.4, 0) rotated -62° around X gives -z; +62° gives +z!
        if hood_obj is not None:
            hood_obj.rotation_euler = (math.radians(62.0), 0.0, 0.0) if open_hood else (0.0, 0.0, 0.0)
        prop_rod.rotation_euler = (math.radians(101.6), 0.0, 0.0) if open_hood else (0.0, 0.0, 0.0)

        stock_rad.hide_render = upgraded
        stock_air.hide_render = upgraded
        up_hoses.hide_render = not upgraded
        up_turbo.hide_render = not upgraded
        for p in pack12_objs:
            p.hide_render = not upgraded

        cam_obj.location = pos
        cam_obj.rotation_euler = (target - pos).to_track_quat("-Z", "Y").to_euler()
        tmp = os.path.join(AUDIT_DIR, f"_tmp_bay_{label}.png")
        scene.render.filepath = tmp
        bpy.ops.render.render(write_still=True)
        tmp_paths.append(tmp)

    w, h = 640, 360
    sheet = bpy.data.images.new("EngineBayAuditSheet", width=w * 2, height=h * 2, alpha=False)
    out_pixels = [0.0] * (w * 2 * h * 2 * 4)
    for tmp, (ox, oy) in zip(tmp_paths, [(0, h), (w, h), (0, 0), (w, 0)]):
        img = bpy.data.images.load(tmp)
        px = list(img.pixels)
        for row in range(h):
            s = row * w * 4
            d = ((oy + row) * (w * 2) + ox) * 4
            out_pixels[d : d + w * 4] = px[s : s + w * 4]
        bpy.data.images.remove(img)
    sheet.pixels[:] = out_pixels
    sheet.filepath_raw = out_png
    sheet.file_format = "PNG"
    sheet.save()
    bpy.data.images.remove(sheet)

    for p in tmp_paths:
        if os.path.exists(p):
            os.remove(p)
    # Remove temporary audit helpers before saving blend
    for obj in list(body_objs) + ([hood_obj] if hood_obj else []) + pack12_objs + [sun_obj, fill_obj, cam_obj]:
        if obj is not None and obj.name in bpy.data.objects:
            bpy.data.objects.remove(obj, do_unlink=True)
    bpy.data.worlds.remove(world, do_unlink=True)
    prop_rod.rotation_euler = (0.0, 0.0, 0.0)
    stock_rad.hide_render = False
    stock_air.hide_render = False
    up_hoses.hide_render = False
    up_turbo.hide_render = False
    print(f"[AUDIT_SHEET] {out_png}")


def tri_count(obj: bpy.types.Object) -> int:
    if obj.type != "MESH":
        return 0
    obj.data.calc_loop_triangles()
    return len(obj.data.loop_triangles)


def main() -> None:
    os.makedirs(MODELS_DIR, exist_ok=True)
    os.makedirs(os.path.dirname(BLEND_PATH), exist_ok=True)
    clear_scene()
    mats = create_materials()

    bay_static = build_bay_static(mats)
    prop_rod = build_hood_prop_rod(mats)
    engine_core = build_engine_core(mats)

    anim_fan = build_anim_fan(engine_core, mats)
    anim_pulleys = bpy.data.objects.new("Anim_Pulleys", None)
    anim_pulleys.parent = engine_core
    anim_pulleys.location = (0.0, 0.0, 0.0)
    bpy.context.collection.objects.link(anim_pulleys)

    p_crank = build_pulley("Anim_Pulley_Crank", PULLEY_CRANK_WORLD, 0.052, anim_pulleys, mats)
    p_wpump = build_pulley("Anim_Pulley_WaterPump", PULLEY_WPUMP_WORLD, 0.044, anim_pulleys, mats)
    p_alt = build_pulley("Anim_Pulley_Alt", PULLEY_ALT_WORLD, 0.036, anim_pulleys, mats)

    stock_air = build_stock_air_filter(engine_core, mats)
    stock_rad = build_stock_radiator(mats)
    up_hoses = build_upgraded_silicone_hoses(mats)
    up_turbo = build_upgraded_turbo_piping(mats)

    all_export = [
        bay_static,
        prop_rod,
        engine_core,
        anim_fan,
        anim_pulleys,
        p_crank,
        p_wpump,
        p_alt,
        stock_air,
        stock_rad,
        up_hoses,
        up_turbo,
    ]
    total_tris = sum(tri_count(o) for o in all_export)
    print(f"[ENGINE_BAY_TOTAL_TRIS] {total_tris}")

    # Export clean GLB (+Y Up, Apply Rotation & Scale, preserve local origins for animated parts)
    bpy.ops.object.select_all(action="DESELECT")
    for obj in all_export:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = bay_static
    bpy.ops.export_scene.gltf(
        filepath=OUT_GLB,
        use_selection=True,
        export_format="GLB",
        export_yup=True,
        export_apply=True,
        export_texcoords=True,
        export_normals=True,
        export_materials="EXPORT",
    )
    print(f"[GLB_EXPORTED] {OUT_GLB}")

    render_audit_sheet(AUDIT_PNG, stock_rad, stock_air, up_hoses, up_turbo, prop_rod)

    bpy.ops.wm.save_as_mainfile(filepath=BLEND_PATH)
    print(f"[BLEND_SAVED] {BLEND_PATH}")


if __name__ == "__main__":
    main()
