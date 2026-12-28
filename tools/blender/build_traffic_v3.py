"""
Coastline '94 — Traffic V3: 3 New Sculpted 1990s Low-Poly Traffic Archetypes (Blender 5.3)
Exports 3 crisp flat-shaded retro glTF 2.0 (.glb) assets into assets/models/:
  - traffic_hatchback.glb (3.64m x 1.62m x 1.38m, axles y=±1.14, track x=±0.76)
  - traffic_camper.glb    (4.64m x 1.78m x 2.12m, axles y=±1.40, track x=±0.82)
  - traffic_flatbed.glb   (5.08m x 1.82m x 2.02m, axles y=±1.52, track x=±0.84)

Coordinate mapping (Blender -> Godot glTF export_yup=True):
  +X = Right | +Y = Front (Godot -Z) | +Z = Up (Godot +Y)
  Road plane at z = 0.0, wheel centers at z = 0.30, wheel arch opening half-span = 0.39 m.
Material naming contract for Godot TrafficCar overrides:
  Mat_Body, Mat_Dark, Mat_Trim, Mat_Interior, Mat_Glass, Mat_Headlight, Mat_Taillight, Mat_Amber
"""

import math
import os

import bmesh
import bpy
from mathutils import Matrix, Vector

PROJECT_ROOT = r"c:\Users\mehme\OneDrive\Documents\GodotYeniDeneme\coastline-94"
BLEND_PATH = os.path.join(PROJECT_ROOT, "assets", "blender", "coastline94_traffic_v3.blend")
MODELS_DIR = os.path.join(PROJECT_ROOT, "assets", "models")
AUDIT_DIR = r"C:\Users\mehme\.gemini\antigravity\brain\57001c5e-58aa-4289-bbbf-5ad0682b4b35\scratch"
AUDIT_PNG = os.path.join(AUDIT_DIR, "blender_traffic_v3_audit.png")

WHEEL_RADIUS = 0.30
WHEEL_CENTER_Z = 0.30
ARCH_HALF_SPAN = 0.39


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
    if alpha < 1.0 and hasattr(mat, "use_backface_culling"):
        mat.use_backface_culling = False
    mat.diffuse_color = color
    return mat


def make_materials() -> tuple[dict[str, bpy.types.Material], list[bpy.types.Material]]:
    specs = [
        ("Mat_Body", ((0.24, 0.56, 0.52, 1.0), 0.52, 0.12, 1.0, None, 0.0)),
        ("Mat_Dark", ((0.13, 0.13, 0.15, 1.0), 0.84, 0.05, 1.0, None, 0.0)),
        ("Mat_Trim", ((0.74, 0.76, 0.78, 1.0), 0.34, 0.65, 1.0, None, 0.0)),
        ("Mat_Interior", ((0.22, 0.18, 0.16, 1.0), 0.90, 0.0, 1.0, None, 0.0)),
        ("Mat_Glass", ((0.46, 0.66, 0.76, 0.58), 0.14, 0.05, 0.58, None, 0.0)),
        ("Mat_Headlight", ((1.0, 0.93, 0.74, 1.0), 0.18, 0.0, 1.0, (1.0, 0.78, 0.42, 1.0), 1.4)),
        ("Mat_Taillight", ((0.78, 0.12, 0.10, 1.0), 0.25, 0.0, 1.0, (1.0, 0.14, 0.10, 1.0), 0.9)),
        ("Mat_Amber", ((0.96, 0.56, 0.12, 1.0), 0.24, 0.0, 1.0, (1.0, 0.52, 0.10, 1.0), 0.5)),
        ("Mat_RoofCream", ((0.92, 0.88, 0.78, 1.0), 0.66, 0.0, 1.0, None, 0.0)),
        ("Mat_WoodCargo", ((0.54, 0.36, 0.20, 1.0), 0.90, 0.0, 1.0, None, 0.0)),
        ("Mat_Luggage", ((0.52, 0.26, 0.16, 1.0), 0.76, 0.0, 1.0, None, 0.0)),
        ("Mat_Canvas", ((0.64, 0.66, 0.50, 1.0), 0.92, 0.0, 1.0, None, 0.0)),
    ]
    md: dict[str, bpy.types.Material] = {}
    ml: list[bpy.types.Material] = []
    for name, (col, rough, metal, alpha, em_col, em_str) in specs:
        m = make_material(name, col, rough, metal, alpha, em_col, em_str)
        md[name] = m
        ml.append(m)
    return md, ml


def add_box(
    bm: bmesh.types.BMesh,
    center: tuple[float, float, float],
    size: tuple[float, float, float],
    mat_idx: int,
    rot_x: float = 0.0,
    rot_y: float = 0.0,
    rot_z: float = 0.0,
) -> None:
    mat = (
        Matrix.Translation(center)
        @ Matrix.Rotation(rot_z, 4, "Z")
        @ Matrix.Rotation(rot_y, 4, "Y")
        @ Matrix.Rotation(rot_x, 4, "X")
        @ Matrix.Diagonal((size[0], size[1], size[2], 1.0))
    )
    res = bmesh.ops.create_cube(bm, size=1.0, matrix=mat)
    vset = set(res["verts"])
    for f in bm.faces:
        if all(v in vset for v in f.verts):
            f.material_index = mat_idx


def add_cyl(
    bm: bmesh.types.BMesh,
    center: tuple[float, float, float],
    radius: float,
    depth: float,
    mat_idx: int,
    segments: int = 10,
    rot_x: float = 0.0,
    rot_y: float = 0.0,
    rot_z: float = 0.0,
) -> None:
    mat = (
        Matrix.Translation(center)
        @ Matrix.Rotation(rot_z, 4, "Z")
        @ Matrix.Rotation(rot_y, 4, "Y")
        @ Matrix.Rotation(rot_x, 4, "X")
    )
    res = bmesh.ops.create_cone(
        bm,
        cap_ends=True,
        cap_tris=False,
        segments=segments,
        radius1=radius,
        radius2=radius,
        depth=depth,
        matrix=mat,
    )
    vset = set(res["verts"])
    for f in bm.faces:
        if all(v in vset for v in f.verts):
            f.material_index = mat_idx


def add_quad_mirror(
    bm: bmesh.types.BMesh,
    pts: list[tuple[float, float, float]],
    mat_idx: int,
    mirror_x: bool = True,
) -> None:
    vs = [bm.verts.new(p) for p in pts]
    try:
        f = bm.faces.new(vs)
        f.material_index = mat_idx
    except ValueError:
        pass
    if mirror_x:
        mpts = [(-p[0], p[1], p[2]) for p in reversed(pts)]
        mvs = [bm.verts.new(p) for p in mpts]
        try:
            mf = bm.faces.new(mvs)
            mf.material_index = mat_idx
        except ValueError:
            pass


def add_wheel_arches(
    bm: bmesh.types.BMesh,
    half_w_belt: float,
    rear_axle_y: float,
    front_axle_y: float,
    mat_body: int,
    mat_dark: int,
) -> None:
    for side in (-1.0, 1.0):
        for ay in (rear_axle_y, front_axle_y):
            add_cyl(
                bm,
                (side * (half_w_belt - 0.30), ay, WHEEL_CENTER_Z + 0.02),
                ARCH_HALF_SPAN - 0.04,
                0.18,
                mat_dark,
                segments=12,
                rot_y=math.pi * 0.5,
            )
            segs = 8
            r_in = ARCH_HALF_SPAN - 0.01
            r_out = ARCH_HALF_SPAN + 0.055
            x_in = side * (half_w_belt - 0.01)
            x_out = side * (half_w_belt + 0.022)
            ring_in = []
            ring_out = []
            for s in range(segs + 1):
                a = math.pi * (s / segs)
                ca = math.cos(a)
                sa = math.sin(a)
                ring_in.append(bm.verts.new((x_in, ay + ca * r_in, WHEEL_CENTER_Z + 0.02 + sa * (r_in * 0.94))))
                ring_out.append(bm.verts.new((x_out, ay + ca * r_out, WHEEL_CENTER_Z + 0.02 + sa * (r_out * 0.94))))
            for s in range(segs):
                vs = [ring_in[s], ring_in[s + 1], ring_out[s + 1], ring_out[s]]
                if side < 0.0:
                    vs.reverse()
                f = bm.faces.new(vs)
                f.material_index = mat_body


def add_sculpted_lower_hull(
    bm: bmesh.types.BMesh,
    half_w_bot: float,
    half_w_belt: float,
    half_w_top: float,
    stations: list[tuple[float, float, float, float]],
    mat_body: int,
    mat_dark: int,
    front_axle_y: float,
    rear_axle_y: float,
) -> None:
    rings: list[list[bmesh.types.BMVert]] = []
    for y, zb, zt, ws in stations:
        zm = zb + (zt - zb) * 0.56
        wb = half_w_bot * ws
        wm = half_w_belt * ws
        wt = half_w_top * ws
        rings.append([
            bm.verts.new((-wb, y, zb)),
            bm.verts.new((wb, y, zb)),
            bm.verts.new((wm, y, zm)),
            bm.verts.new((wt, y, zt)),
            bm.verts.new((-wt, y, zt)),
            bm.verts.new((-wm, y, zm)),
        ])
    for i in range(len(rings) - 1):
        r0, r1 = rings[i], rings[i + 1]
        for k in range(len(r0)):
            kn = (k + 1) % len(r0)
            f = bm.faces.new([r0[k], r0[kn], r1[kn], r1[k]])
            f.material_index = mat_dark if k == 0 else mat_body
    f_rear = bm.faces.new(list(reversed(rings[0])))
    f_rear.material_index = mat_body
    f_front = bm.faces.new(rings[-1])
    f_front.material_index = mat_body

    sill_y0 = rear_axle_y + ARCH_HALF_SPAN
    sill_y1 = front_axle_y - ARCH_HALF_SPAN
    if sill_y1 > sill_y0 + 0.05:
        for side in (-1.0, 1.0):
            add_box(bm, (side * (half_w_bot + 0.008), (sill_y0 + sill_y1) * 0.5, 0.28), (0.035, sill_y1 - sill_y0, 0.09), mat_dark)
    add_wheel_arches(bm, half_w_belt, rear_axle_y, front_axle_y, mat_body, mat_dark)


def add_fascia_and_bumpers(
    bm: bmesh.types.BMesh,
    half_len: float,
    half_w: float,
    belt_z: float,
    m_idx: dict[str, int],
) -> None:
    add_box(bm, (0.0, half_len + 0.06, 0.36), (half_w * 2.04, 0.14, 0.13), m_idx["Mat_Dark"])
    add_box(bm, (0.0, -half_len - 0.06, 0.38), (half_w * 2.04, 0.14, 0.13), m_idx["Mat_Dark"])
    add_box(bm, (0.0, half_len + 0.01, belt_z - 0.18), (half_w * 0.92, 0.04, 0.14), m_idx["Mat_Dark"])
    add_box(bm, (0.0, half_len + 0.028, belt_z - 0.18), (half_w * 0.86, 0.02, 0.018), m_idx["Mat_Trim"])
    for sx in (-1.0, 1.0):
        add_box(bm, (sx * (half_w - 0.28), half_len + 0.03, belt_z - 0.18), (0.26, 0.04, 0.13), m_idx["Mat_Headlight"])
        add_box(bm, (sx * (half_w - 0.10), half_len + 0.025, belt_z - 0.18), (0.10, 0.04, 0.13), m_idx["Mat_Amber"])
        add_box(bm, (sx * (half_w - 0.18), -half_len - 0.02, belt_z - 0.16), (0.20, 0.04, 0.18), m_idx["Mat_Taillight"])
        add_box(bm, (sx * (half_w + 0.08), half_len - 0.95, belt_z + 0.08), (0.13, 0.06, 0.10), m_idx["Mat_Dark"])


def finalize_obj(bm: bmesh.types.BMesh, name: str, mat_list: list[bpy.types.Material]) -> bpy.types.Object:
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    for m in mat_list:
        obj.data.materials.append(m)
    if not obj.data.uv_layers:
        obj.data.uv_layers.new(name="UVMap")
    return obj


def build_hatchback(mat_list: list[bpy.types.Material], m_idx: dict[str, int]) -> bpy.types.Object:
    """Compact boxy 1990s Aegean 3-door hatchback (3.64m x 1.62m x 1.38m, axles y=±1.14)."""
    bm = bmesh.new()
    stations = [
        (-1.82, 0.30, 0.84, 0.94),
        (-1.46, 0.25, 0.86, 1.00),
        (0.84, 0.25, 0.85, 1.00),
        (1.48, 0.26, 0.80, 0.97),
        (1.82, 0.30, 0.72, 0.92),
    ]
    add_sculpted_lower_hull(bm, 0.76, 0.81, 0.74, stations, m_idx["Mat_Body"], m_idx["Mat_Dark"], 1.14, -1.14)
    # Interior block + seats
    add_box(bm, (0.0, -0.32, 0.92), (1.18, 1.56, 0.24), m_idx["Mat_Interior"])
    # Greenhouse with stubby sloped rear hatch
    y_rb, y_rt, y_fb, y_ft = -1.70, -1.32, 0.72, 0.30
    z_b, z_t = 0.84, 1.36
    w_b, w_t = 0.72, 0.62
    add_box(bm, (0.0, (y_rt + y_ft) * 0.5, z_t - 0.02), (w_t * 2.0, abs(y_ft - y_rt) + 0.06, 0.07), m_idx["Mat_Body"])
    # Raked front windshield & sloped rear hatch glass
    add_quad_mirror(bm, [(0.0, y_fb, z_b), (w_b - 0.05, y_fb, z_b), (w_t - 0.05, y_ft, z_t - 0.04), (0.0, y_ft, z_t - 0.04)], m_idx["Mat_Glass"])
    add_quad_mirror(bm, [(0.0, y_rt, z_t - 0.04), (w_t - 0.05, y_rt, z_t - 0.04), (w_b - 0.05, y_rb, z_b), (0.0, y_rb, z_b)], m_idx["Mat_Glass"])
    for side in (-1.0, 1.0):
        add_box(bm, (side * 0.64, -0.50, (z_b + z_t) * 0.5), (0.04, 1.88, z_t - z_b - 0.08), m_idx["Mat_Glass"])
        # Side beltline trim
        add_box(bm, (side * 0.82, 0.0, 0.54), (0.02, 1.56, 0.055), m_idx["Mat_Dark"])
        # A, B, C pillars (negate atan2 so +Z vertical box tilts cleanly toward yp_t!)
        for yp_b, yp_t in [(y_fb, y_ft), (-0.42, -0.42), (y_rb + 0.06, y_rt + 0.06)]:
            add_box(bm, (side * 0.65, (yp_b + yp_t) * 0.5, (z_b + z_t) * 0.5), (0.075, 0.10, z_t - z_b + 0.02), m_idx["Mat_Body"], rot_x=-math.atan2(yp_t - yp_b, z_t - z_b))
    # Rear plate & wiper + roof whip antenna
    add_box(bm, (0.0, -1.83, 0.56), (0.42, 0.02, 0.11), m_idx["Mat_RoofCream"])
    add_cyl(bm, (0.0, -1.05, 1.58), 0.012, 0.54, m_idx["Mat_Dark"], segments=6, rot_x=0.35)
    add_fascia_and_bumpers(bm, 1.82, 0.81, 0.82, m_idx)
    return finalize_obj(bm, "TrafficHatchback", mat_list)


def build_camper(mat_list: list[bpy.types.Material], m_idx: dict[str, int]) -> bpy.types.Object:
    """Retro 1990s coastal camper minibus with cream pop-top roof, awning & luggage rack (axles y=±1.40)."""
    bm = bmesh.new()
    stations = [
        (-2.32, 0.30, 1.02, 0.96),
        (-1.82, 0.25, 1.04, 1.00),
        (1.65, 0.25, 1.04, 1.00),
        (2.12, 0.26, 0.98, 0.97),
        (2.32, 0.30, 0.88, 0.92),
    ]
    add_sculpted_lower_hull(bm, 0.82, 0.89, 0.85, stations, m_idx["Mat_Body"], m_idx["Mat_Dark"], 1.40, -1.40)
    # Upper cabin box (two-tone cream upper greenhouse!)
    add_box(bm, (0.0, -0.06, 1.40), (1.70, 4.18, 0.72), m_idx["Mat_RoofCream"])
    # Recessed front windshield & side/rear windows
    add_box(bm, (0.0, 2.06, 1.40), (1.48, 0.06, 0.52), m_idx["Mat_Glass"], rot_x=-0.10)
    add_box(bm, (0.0, -2.17, 1.40), (1.36, 0.06, 0.48), m_idx["Mat_Glass"])
    for side in (-1.0, 1.0):
        for wy in (-1.18, -0.04, 1.12):
            add_box(bm, (side * 0.86, wy, 1.40), (0.04, 0.90, 0.46), m_idx["Mat_Glass"])
        # Side beltline chrome molding
        add_box(bm, (side * 0.90, 0.0, 1.02), (0.025, 4.28, 0.06), m_idx["Mat_Trim"])
    # Pop-top cream camper roof shell
    add_box(bm, (0.0, -0.18, 1.88), (1.52, 3.35, 0.24), m_idx["Mat_RoofCream"])
    add_box(bm, (0.0, -0.18, 2.04), (1.42, 3.12, 0.12), m_idx["Mat_RoofCream"])
    # Side roll-out awning housing box (+X curb side)
    add_box(bm, (0.89, -0.22, 1.76), (0.14, 2.68, 0.16), m_idx["Mat_Trim"])
    # Rear roof luggage rack holding vintage suitcase + canvas camping roll
    add_box(bm, (0.0, -1.68, 1.98), (1.28, 0.88, 0.06), m_idx["Mat_Dark"])
    add_box(bm, (-0.28, -1.66, 2.13), (0.62, 0.46, 0.24), m_idx["Mat_Luggage"])
    add_cyl(bm, (0.34, -1.68, 2.14), 0.15, 0.64, m_idx["Mat_Canvas"], segments=8, rot_x=math.pi * 0.5)
    add_fascia_and_bumpers(bm, 2.32, 0.89, 0.96, m_idx)
    return finalize_obj(bm, "TrafficCamper", mat_list)


def build_flatbed(mat_list: list[bpy.types.Material], m_idx: dict[str, int]) -> bpy.types.Object:
    """Rural 1990s cab-over flatbed farm/timber truck (5.08m x 1.82m x 2.02m, axles y=±1.52)."""
    bm = bmesh.new()
    # Heavy chassis frame rails + dark underside
    add_box(bm, (0.0, 0.0, 0.52), (1.28, 4.92, 0.24), m_idx["Mat_Dark"])
    # Forward-control cab (front section y=0.72..2.54)
    cab_stations = [
        (0.72, 0.34, 1.06, 0.98),
        (2.18, 0.30, 1.06, 1.00),
        (2.54, 0.34, 0.96, 0.95),
    ]
    add_sculpted_lower_hull(bm, 0.84, 0.90, 0.86, cab_stations, m_idx["Mat_Body"], m_idx["Mat_Dark"], 1.52, -1.52)
    add_box(bm, (0.0, 1.54, 1.48), (1.66, 1.62, 0.84), m_idx["Mat_Body"])
    add_box(bm, (0.0, 1.50, 1.94), (1.58, 1.52, 0.10), m_idx["Mat_Body"])
    # Cab windshield & side windows
    add_box(bm, (0.0, 2.37, 1.48), (1.44, 0.06, 0.56), m_idx["Mat_Glass"], rot_x=-0.12)
    for side in (-1.0, 1.0):
        add_box(bm, (side * 0.84, 1.56, 1.48), (0.04, 1.02, 0.50), m_idx["Mat_Glass"])
        # Amber cab roof marker lamps
        add_box(bm, (side * 0.52, 2.18, 1.99), (0.12, 0.14, 0.07), m_idx["Mat_Amber"])
    add_box(bm, (0.0, 2.18, 1.99), (0.12, 0.14, 0.07), m_idx["Mat_Amber"])

    # Flatbed wooden cargo deck (rear y=-2.54..0.60)
    add_box(bm, (0.0, -0.96, 0.78), (1.82, 3.16, 0.12), m_idx["Mat_WoodCargo"])
    # Wooden slat side rails & front headache rack
    for side in (-1.0, 1.0):
        for rz in (0.98, 1.18):
            add_box(bm, (side * 0.89, -0.96, rz), (0.06, 3.14, 0.11), m_idx["Mat_WoodCargo"])
        for py in (-2.46, -1.48, -0.46, 0.52):
            add_box(bm, (side * 0.88, py, 1.04), (0.08, 0.08, 0.52), m_idx["Mat_Dark"])
    add_box(bm, (0.0, -2.51, 1.08), (1.80, 0.08, 0.42), m_idx["Mat_WoodCargo"])
    add_box(bm, (0.0, 0.58, 1.32), (1.76, 0.08, 1.02), m_idx["Mat_Dark"])

    # Stacked timber planks & tarped canvas crate in flatbed
    add_box(bm, (-0.36, -0.82, 1.04), (0.76, 2.68, 0.36), m_idx["Mat_WoodCargo"])
    add_box(bm, (-0.36, -0.78, 1.28), (0.68, 2.45, 0.16), m_idx["Mat_WoodCargo"])
    add_box(bm, (0.42, -0.42, 1.16), (0.74, 1.36, 0.64), m_idx["Mat_Canvas"])
    add_box(bm, (0.42, -1.68, 1.06), (0.72, 0.96, 0.44), m_idx["Mat_Luggage"])

    add_fascia_and_bumpers(bm, 2.54, 0.90, 0.98, m_idx)
    return finalize_obj(bm, "TrafficFlatbed", mat_list)


def make_temp_wheel(name: str, loc: Vector, flip: bool, mat_dark: bpy.types.Material, mat_trim: bpy.types.Material) -> bpy.types.Object:
    bm = bmesh.new()
    add_cyl(bm, (0.0, 0.0, 0.0), WHEEL_RADIUS, 0.22, 0, segments=14, rot_y=math.pi * 0.5)
    add_cyl(bm, (-0.06 if not flip else 0.06, 0.0, 0.0), 0.19, 0.14, 1, segments=10, rot_y=math.pi * 0.5)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    mesh.materials.append(mat_dark)
    mesh.materials.append(mat_trim)
    obj = bpy.data.objects.new(name, mesh)
    obj.location = loc
    bpy.context.collection.objects.link(obj)
    return obj


def tri_count(obj: bpy.types.Object) -> int:
    deps = bpy.context.evaluated_depsgraph_get()
    eval_obj = obj.evaluated_get(deps)
    mesh = eval_obj.to_mesh()
    mesh.calc_loop_triangles()
    c = len(mesh.loop_triangles)
    eval_obj.to_mesh_clear()
    return c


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
    scene.cycles.samples = 18
    scene.cycles.use_denoising = False
    scene.render.resolution_x = 640
    scene.render.resolution_y = 360
    scene.render.image_settings.file_format = "PNG"

    world = bpy.data.worlds.new("TrafficV3AuditWorld")
    scene.world = world
    world.use_nodes = True
    bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = (0.76, 0.80, 0.84, 1.0)
    bg.inputs["Strength"].default_value = 0.90

    floor_bm = bmesh.new()
    bmesh.ops.create_grid(floor_bm, x_segments=1, y_segments=1, size=24.0, matrix=Matrix.Translation((2.8, 0.0, 0.0)))
    floor_mesh = bpy.data.meshes.new("AuditFloor")
    floor_bm.to_mesh(floor_mesh)
    floor_bm.free()
    floor_obj = bpy.data.objects.new("AuditFloor", floor_mesh)
    bpy.context.collection.objects.link(floor_obj)
    floor_obj.data.materials.append(make_material("Mat_AuditFloor", (0.48, 0.49, 0.50, 1.0), roughness=0.92))

    sun = bpy.data.lights.new("AuditSun", type="SUN")
    sun.energy = 3.2
    sun.color = (1.0, 0.94, 0.84)
    so = bpy.data.objects.new("AuditSun", sun)
    so.rotation_euler = (math.radians(48.0), math.radians(16.0), math.radians(38.0))
    bpy.context.collection.objects.link(so)

    fill = bpy.data.lights.new("AuditFill", type="SUN")
    fill.energy = 1.1
    fill.color = (0.72, 0.84, 1.0)
    fo = bpy.data.objects.new("AuditFill", fill)
    fo.rotation_euler = (math.radians(64.0), 0.0, math.radians(-145.0))
    bpy.context.collection.objects.link(fo)

    cam_data = bpy.data.cameras.new("AuditCam")
    cam_data.lens = 38.0
    cam = bpy.data.objects.new("AuditCam", cam_data)
    bpy.context.collection.objects.link(cam)
    scene.camera = cam

    views = [
        ("hatchback", Vector((-3.4, 4.4, 1.8)), Vector((0.0, 0.0, 0.68))),
        ("camper", Vector((-1.4, 5.8, 2.2)), Vector((2.9, 0.0, 1.05))),
        ("flatbed", Vector((9.8, -5.8, 2.4)), Vector((6.0, -0.2, 0.96))),
        ("lineup", Vector((-3.8, 8.6, 2.8)), Vector((3.0, 0.0, 0.86))),
    ]
    tmp_paths: list[str] = []
    for label, pos, target in views:
        cam.location = pos
        cam.rotation_euler = (target - pos).to_track_quat("-Z", "Y").to_euler()
        tmp_png = os.path.join(AUDIT_DIR, f"_tmp_traffic_v3_{label}.png")
        scene.render.filepath = tmp_png
        bpy.ops.render.render(write_still=True)
        tmp_paths.append(tmp_png)

    w, h = 640, 360
    sheet = bpy.data.images.new("TrafficV3AuditSheet", width=w * 2, height=h * 2, alpha=False)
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


def main() -> None:
    clear_scene()
    mats, mat_list = make_materials()
    m_idx = {m.name: i for i, m in enumerate(mat_list)}

    hatch = build_hatchback(mat_list, m_idx)
    camper = build_camper(mat_list, m_idx)
    flatbed = build_flatbed(mat_list, m_idx)

    hatch.location = Vector((0.0, 0.0, 0.0))
    camper.location = Vector((2.9, 0.0, 0.0))
    flatbed.location = Vector((6.0, 0.0, 0.0))

    export_glb_single(hatch, os.path.join(MODELS_DIR, "traffic_hatchback.glb"))
    export_glb_single(camper, os.path.join(MODELS_DIR, "traffic_camper.glb"))
    export_glb_single(flatbed, os.path.join(MODELS_DIR, "traffic_flatbed.glb"))

    os.makedirs(os.path.dirname(BLEND_PATH), exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=BLEND_PATH)

    wheel_specs = [
        (0.0, 1.14, 0.76),
        (2.9, 1.40, 0.82),
        (6.0, 1.52, 0.84),
    ]
    for ox, ay, tx in wheel_specs:
        for wy in (-ay, ay):
            make_temp_wheel(f"TmpWL_{ox}_{wy}", Vector((ox - tx, wy, WHEEL_CENTER_Z)), False, mats["Mat_Dark"], mats["Mat_Trim"])
            make_temp_wheel(f"TmpWR_{ox}_{wy}", Vector((ox + tx, wy, WHEEL_CENTER_Z)), True, mats["Mat_Dark"], mats["Mat_Trim"])

    render_audit_sheet(AUDIT_PNG)
    print(f"[AUDIT_PNG] {AUDIT_PNG}")


if __name__ == "__main__":
    main()
