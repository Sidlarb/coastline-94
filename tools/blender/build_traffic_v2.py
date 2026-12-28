"""
Coastline '94 — Traffic V2 Sculpted 1990s Low-Poly Vehicles (Blender 5.3)
Replaces boxy Pack 2 placeholders with sculpted 1990s European/Aegean silhouettes
matching the Volvo 240 Estate era and visual craft:
  - assets/models/traffic_sedan.glb   (4.28 m x 1.66 m x 1.34 m, axles y=±1.31, track x=±0.78)
  - assets/models/traffic_pickup.glb  (4.52 m x 1.70 m x 1.44 m, axles y=±1.41, track x=±0.80)
  - assets/models/traffic_van.glb     (4.48 m x 1.76 m x 1.88 m, axles y=±1.38, track x=±0.82)

Coordinate mapping (Blender -> Godot glTF export_yup=True):
  +X = Right | +Y = Front (Godot -Z) | +Z = Up (Godot +Y)
  Road plane at z = 0.0, wheel centers at z = 0.30, wheel arch opening half-span = 0.39 m.
"""

import math
import os

import bmesh
import bpy
from mathutils import Matrix, Vector

PROJECT_ROOT = r"c:\Users\mehme\OneDrive\Documents\GodotYeniDeneme\coastline-94"
BLEND_PATH = os.path.join(PROJECT_ROOT, "assets", "blender", "coastline94_traffic_v2.blend")
MODELS_DIR = os.path.join(PROJECT_ROOT, "assets", "models")
AUDIT_DIR = r"C:\Users\mehme\.gemini\antigravity\brain\57001c5e-58aa-4289-bbbf-5ad0682b4b35\scratch"
AUDIT_PNG = os.path.join(AUDIT_DIR, "blender_traffic_v2_audit.png")

WHEEL_RADIUS = 0.30
WHEEL_CENTER_Z = 0.30
ARCH_HALF_SPAN = 0.39
ARCH_TOP_Z = 0.69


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
    names_and_specs = [
        ("Mat_Body", ((0.76, 0.34, 0.24, 1.0), 0.52, 0.12, 1.0, None, 0.0)),
        ("Mat_Dark", ((0.13, 0.13, 0.15, 1.0), 0.84, 0.05, 1.0, None, 0.0)),
        ("Mat_Trim", ((0.74, 0.76, 0.78, 1.0), 0.34, 0.65, 1.0, None, 0.0)),
        ("Mat_Interior", ((0.22, 0.18, 0.16, 1.0), 0.90, 0.0, 1.0, None, 0.0)),
        ("Mat_Glass", ((0.46, 0.66, 0.76, 0.58), 0.14, 0.05, 0.58, None, 0.0)),
        ("Mat_Headlight", ((1.0, 0.93, 0.74, 1.0), 0.18, 0.0, 1.0, (1.0, 0.78, 0.42, 1.0), 1.4)),
        ("Mat_Taillight", ((0.78, 0.12, 0.10, 1.0), 0.25, 0.0, 1.0, (1.0, 0.14, 0.10, 1.0), 0.9)),
        ("Mat_Amber", ((0.96, 0.56, 0.12, 1.0), 0.24, 0.0, 1.0, (1.0, 0.52, 0.10, 1.0), 0.5)),
    ]
    mat_dict: dict[str, bpy.types.Material] = {}
    mat_list: list[bpy.types.Material] = []
    for name, (col, rough, metal, alpha, em_col, em_str) in names_and_specs:
        m = make_material(name, col, rough, metal, alpha, em_col, em_str)
        mat_dict[name] = m
        mat_list.append(m)
    return mat_dict, mat_list


def add_box(
    bm: bmesh.types.BMesh,
    center: tuple[float, float, float],
    size: tuple[float, float, float],
    mat_idx: int,
    rot_x: float = 0.0,
    rot_y: float = 0.0,
    rot_z: float = 0.0,
) -> list[bmesh.types.BMVert]:
    mat = (
        Matrix.Translation(center)
        @ Matrix.Rotation(rot_z, 4, "Z")
        @ Matrix.Rotation(rot_y, 4, "Y")
        @ Matrix.Rotation(rot_x, 4, "X")
        @ Matrix.Diagonal((size[0], size[1], size[2], 1.0))
    )
    res = bmesh.ops.create_cube(bm, size=1.0, matrix=mat)
    verts = res["verts"]
    vset = set(verts)
    for f in bm.faces:
        if all(v in vset for v in f.verts):
            f.material_index = mat_idx
    return verts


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
    track_x: float,
    sill_z: float = 0.24,
) -> None:
    """
    Build a beveled sculpted lower body shell from (y, z_bot, z_belt, w_scale) stations,
    plus dark recessed wheel-well arch liners carved cleanly around front/rear axles.
    """
    # Build main lofted rings (each station has 8 vertices around cross section)
    rings: list[list[bmesh.types.BMVert]] = []
    for y, zb, zt, ws in stations:
        zm = zb + (zt - zb) * 0.56
        wb = half_w_bot * ws
        wm = half_w_belt * ws
        wt = half_w_top * ws
        ring = [
            bm.verts.new((-wb, y, zb)),
            bm.verts.new((wb, y, zb)),
            bm.verts.new((wm, y, zm)),
            bm.verts.new((wt, y, zt)),
            bm.verts.new((-wt, y, zt)),
            bm.verts.new((-wm, y, zm)),
        ]
        rings.append(ring)

    for i in range(len(rings) - 1):
        r0 = rings[i]
        r1 = rings[i + 1]
        n = len(r0)
        for k in range(n):
            kn = (k + 1) % n
            f = bm.faces.new([r0[k], r0[kn], r1[kn], r1[k]])
            f.material_index = mat_dark if k == 0 else mat_body

    # Cap front & rear
    f_rear = bm.faces.new(list(reversed(rings[0])))
    f_rear.material_index = mat_body
    f_front = bm.faces.new(rings[-1])
    f_front.material_index = mat_body

    # Dark rocker sill strips between axles & recessed wheel arch liners on both sides
    for side in (-1.0, 1.0):
        # Sill skirt between arches
        sill_y0 = rear_axle_y + ARCH_HALF_SPAN
        sill_y1 = front_axle_y - ARCH_HALF_SPAN
        add_box(
            bm,
            (side * (half_w_bot + 0.008), (sill_y0 + sill_y1) * 0.5, sill_z + 0.03),
            (0.035, sill_y1 - sill_y0, 0.09),
            mat_dark,
        )
        # Sculpted wheel arch surrounds + dark inner wells
        for ay in (rear_axle_y, front_axle_y):
            # Dark recessed wheel-well liner tucked cleanly inside hollow arch (never protrudes past tire)
            add_cyl(
                bm,
                (side * (half_w_belt - 0.30), ay, WHEEL_CENTER_Z + 0.02),
                ARCH_HALF_SPAN - 0.04,
                0.18,
                mat_dark,
                segments=12,
                rot_y=math.pi * 0.5,
            )
            # Smooth continuous connected body-colored fender arch lip (zero gaps/spikes)
            segs = 8
            r_in = ARCH_HALF_SPAN - 0.01
            r_out = ARCH_HALF_SPAN + 0.055
            x_in = side * (half_w_belt - 0.01)
            x_out = side * (half_w_belt + 0.022)
            ring_in: list[bmesh.types.BMVert] = []
            ring_out: list[bmesh.types.BMVert] = []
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


def add_greenhouse(
    bm: bmesh.types.BMesh,
    y_rear_bot: float,
    y_rear_top: float,
    y_front_bot: float,
    y_front_top: float,
    z_bot: float,
    z_top: float,
    w_bot: float,
    w_top: float,
    pillar_ys: list[tuple[float, float]],
    mat_body: int,
    mat_glass: int,
    mat_dark: int,
    mat_interior: int,
    open_rear: bool = False,
) -> None:
    """
    Create a crisp low-poly 1990s car greenhouse with raked windshield/rear glass,
    recessed tinted side glass, body-colored pillars & roof, and dark interior seats/dash.
    """
    # Beveled solid roof cap
    add_box(
        bm,
        (0.0, (y_rear_top + y_front_top) * 0.5, z_top - 0.025),
        (w_top * 2.0, abs(y_front_top - y_rear_top) + 0.04, 0.075),
        mat_body,
    )
    add_box(
        bm,
        (0.0, (y_rear_top + y_front_top) * 0.5, z_top + 0.018),
        (w_top * 1.88, abs(y_front_top - y_rear_top) - 0.08, 0.032),
        mat_body,
    )

    # Front raked windshield (slightly inset dark frame + glass)
    add_quad_mirror(
        bm,
        [
            (0.0, y_front_bot, z_bot),
            (w_bot - 0.05, y_front_bot, z_bot),
            (w_top - 0.05, y_front_top, z_top - 0.04),
            (0.0, y_front_top, z_top - 0.04),
        ],
        mat_glass,
        mirror_x=True,
    )
    # Rear window glass
    add_quad_mirror(
        bm,
        [
            (0.0, y_rear_top, z_top - 0.04),
            (w_top - 0.05, y_rear_top, z_top - 0.04),
            (w_bot - 0.05, y_rear_bot, z_bot),
            (0.0, y_rear_bot, z_bot),
        ],
        mat_glass,
        mirror_x=True,
    )

    # Side glass panels inset cleanly behind pillars
    inset = 0.045
    for side in (-1.0, 1.0):
        vs = [
            bm.verts.new((side * (w_bot - inset), y_rear_bot + 0.04, z_bot + 0.02)),
            bm.verts.new((side * (w_bot - inset), y_front_bot - 0.04, z_bot + 0.02)),
            bm.verts.new((side * (w_top - inset), y_front_top - 0.04, z_top - 0.05)),
            bm.verts.new((side * (w_top - inset), y_rear_top + 0.04, z_top - 0.05)),
        ]
        if side < 0.0:
            vs.reverse()
        f = bm.faces.new(vs)
        f.material_index = mat_glass

        # Exterior A / B / C / D pillars
        for yb, yt in pillar_ys:
            p0 = Vector((side * (w_bot - 0.01), yb, z_bot))
            p1 = Vector((side * (w_top - 0.01), yt, z_top - 0.02))
            mid = (p0 + p1) * 0.5
            vec = p1 - p0
            pitch = math.atan2(-vec.y, vec.z)
            add_box(bm, (mid.x, mid.y, mid.z), (0.068, 0.088, vec.length * 1.02), mat_body, rot_x=pitch)

        # Window beltline weatherstrip seal
        add_box(
            bm,
            (side * (w_bot + 0.004), (y_rear_bot + y_front_bot) * 0.5, z_bot + 0.008),
            (0.032, abs(y_front_bot - y_rear_bot), 0.032),
            mat_dark,
        )

    # Dark interior dash & low-poly front seat backs visible through glass
    add_box(
        bm,
        (0.0, y_front_bot - 0.16, z_bot - 0.02),
        (w_bot * 1.66, 0.28, 0.26),
        mat_interior,
    )
    for sx in (-0.36, 0.36):
        add_box(bm, (sx, y_front_bot - 0.62, z_bot + 0.04), (0.38, 0.14, 0.44), mat_interior, rot_x=-0.16)
        add_box(bm, (sx, y_front_bot - 0.66, z_bot + 0.32), (0.18, 0.09, 0.14), mat_interior)
    if not open_rear:
        add_box(bm, (0.0, y_rear_bot + 0.32, z_bot + 0.04), (w_bot * 1.48, 0.18, 0.42), mat_interior)


def add_common_details(
    bm: bmesh.types.BMesh,
    front_y: float,
    rear_y: float,
    half_w: float,
    bumper_z: float,
    grille_z: float,
    mirror_y: float,
    mirror_z: float,
    handle_ys: list[float],
    handle_z: float,
    mat_dark: int,
    mat_trim: int,
    mat_head: int,
    mat_tail: int,
    mat_amber: int,
    tall_taillights: bool = False,
) -> None:
    # Wrap-around black bumpers
    add_box(bm, (0.0, front_y + 0.045, bumper_z), (half_w * 2.02, 0.15, 0.16), mat_dark)
    add_box(bm, (0.0, rear_y - 0.045, bumper_z), (half_w * 2.02, 0.15, 0.16), mat_dark)
    add_box(bm, (0.0, front_y + 0.048, bumper_z + 0.068), (half_w * 1.98, 0.14, 0.025), mat_trim)
    add_box(bm, (0.0, rear_y - 0.048, bumper_z + 0.068), (half_w * 1.98, 0.14, 0.025), mat_trim)

    # Slatted front radiator grille + silver border
    add_box(bm, (0.0, front_y + 0.015, grille_z), (half_w * 1.04, 0.055, 0.20), mat_dark)
    for gz_off in (-0.055, 0.0, 0.055):
        add_box(bm, (0.0, front_y + 0.040, grille_z + gz_off), (half_w * 0.96, 0.020, 0.016), mat_trim)
    # Recessed dual headlights + wrap-around amber corner lamps
    for side in (-1.0, 1.0):
        add_box(bm, (side * (half_w - 0.26), front_y + 0.020, grille_z), (0.30, 0.05, 0.18), mat_head)
        add_box(bm, (side * (half_w - 0.05), front_y - 0.025, grille_z), (0.14, 0.14, 0.18), mat_amber)

        # Rear taillights
        if tall_taillights:
            add_box(bm, (side * (half_w - 0.12), rear_y - 0.012, bumper_z + 0.44), (0.16, 0.055, 0.48), mat_tail)
            add_box(bm, (side * (half_w - 0.12), rear_y - 0.014, bumper_z + 0.72), (0.16, 0.055, 0.12), mat_amber)
        else:
            add_box(bm, (side * (half_w - 0.22), rear_y - 0.015, grille_z + 0.02), (0.34, 0.055, 0.16), mat_tail)
            add_box(bm, (side * (half_w - 0.05), rear_y + 0.022, grille_z + 0.02), (0.11, 0.11, 0.16), mat_amber)

        # Wing mirrors & stalks
        add_box(bm, (side * (half_w + 0.04), mirror_y, mirror_z), (0.11, 0.04, 0.04), mat_dark)
        add_box(bm, (side * (half_w + 0.13), mirror_y - 0.02, mirror_z + 0.02), (0.13, 0.08, 0.11 if not tall_taillights else 0.18), mat_dark)

        # Door handles & side rub-strip molding
        for hy in handle_ys:
            add_box(bm, (side * (half_w + 0.015), hy, handle_z), (0.032, 0.14, 0.036), mat_dark)
        add_box(bm, (side * (half_w + 0.010), (front_y + rear_y) * 0.5, bumper_z + 0.22), (0.028, abs(front_y - rear_y) - 0.20, 0.042), mat_dark)

    # Rear license plate panel & exhaust pipe
    add_box(bm, (0.0, rear_y - 0.018, grille_z - 0.04), (0.44, 0.03, 0.12), mat_trim)
    add_cyl(bm, (-half_w * 0.58, rear_y - 0.07, bumper_z - 0.10), 0.032, 0.18, mat_trim, segments=8, rot_x=math.pi * 0.5)


def finalize_object(name: str, bm: bmesh.types.BMesh, mat_list: list[bpy.types.Material]) -> bpy.types.Object:
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    for poly in mesh.polygons:
        poly.use_smooth = False
    for m in mat_list:
        mesh.materials.append(m)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    return obj


def build_sedan(mat_list: list[bpy.types.Material], m_idx: dict[str, int]) -> bpy.types.Object:
    bm = bmesh.new()
    # Classic 1990s European 3-box sedan (4.28 m long, axles y=±1.31, track x=±0.78)
    stations = [
        (-2.14, 0.36, 0.78, 0.90),  # rear bumper tip
        (-1.82, 0.27, 0.84, 0.98),  # rear overhang
        (-1.31, 0.27, 0.85, 1.00),  # rear axle
        (0.00, 0.26, 0.86, 1.00),   # mid doors
        (0.88, 0.26, 0.85, 1.00),   # cowl / base of windshield
        (1.31, 0.27, 0.82, 0.99),   # front axle
        (1.92, 0.28, 0.75, 0.96),   # nose slope
        (2.14, 0.35, 0.69, 0.91),   # front bumper nose
    ]
    add_sculpted_lower_hull(
        bm, 0.79, 0.83, 0.76, stations,
        m_idx["Mat_Body"], m_idx["Mat_Dark"],
        front_axle_y=1.31, rear_axle_y=-1.31, track_x=0.78,
    )
    add_greenhouse(
        bm,
        y_rear_bot=-1.36, y_rear_top=-0.92,
        y_front_bot=0.84, y_front_top=0.38,
        z_bot=0.84, z_top=1.34,
        w_bot=0.74, w_top=0.61,
        pillar_ys=[(-1.36, -0.92), (-0.22, -0.22), (0.84, 0.38)],
        mat_body=m_idx["Mat_Body"], mat_glass=m_idx["Mat_Glass"],
        mat_dark=m_idx["Mat_Dark"], mat_interior=m_idx["Mat_Interior"],
    )
    # Flush subtle hood center ridge line
    add_box(bm, (0.0, 1.44, 0.805), (0.88, 1.00, 0.024), m_idx["Mat_Body"], rot_x=-0.112)
    add_common_details(
        bm, front_y=2.13, rear_y=-2.13, half_w=0.80,
        bumper_z=0.37, grille_z=0.61,
        mirror_y=0.66, mirror_z=0.89,
        handle_ys=[-0.10, -0.94], handle_z=0.76,
        mat_dark=m_idx["Mat_Dark"], mat_trim=m_idx["Mat_Trim"],
        mat_head=m_idx["Mat_Headlight"], mat_tail=m_idx["Mat_Taillight"],
        mat_amber=m_idx["Mat_Amber"],
    )
    return finalize_object("TrafficSedanV2", bm, mat_list)


def build_pickup(mat_list: list[bpy.types.Material], m_idx: dict[str, int]) -> bpy.types.Object:
    bm = bmesh.new()
    # Classic 1990s coastal utility pickup (4.52 m long, axles y=±1.41, track x=±0.80)
    stations = [
        (-2.26, 0.39, 0.88, 0.94),
        (-1.86, 0.30, 0.91, 1.00),
        (-1.41, 0.30, 0.91, 1.00),
        (-0.32, 0.29, 0.91, 1.00),
        (0.92, 0.29, 0.90, 1.00),
        (1.41, 0.30, 0.87, 0.99),
        (2.02, 0.31, 0.80, 0.96),
        (2.26, 0.38, 0.74, 0.91),
    ]
    add_sculpted_lower_hull(
        bm, 0.80, 0.85, 0.79, stations,
        m_idx["Mat_Body"], m_idx["Mat_Dark"],
        front_axle_y=1.41, rear_axle_y=-1.41, track_x=0.80,
        sill_z=0.27,
    )
    # Single cab greenhouse (hollow bed starts behind y = -0.32)
    add_greenhouse(
        bm,
        y_rear_bot=-0.34, y_rear_top=-0.26,
        y_front_bot=0.90, y_front_top=0.46,
        z_bot=0.89, z_top=1.46,
        w_bot=0.77, w_top=0.65,
        pillar_ys=[(-0.34, -0.26), (0.90, 0.46)],
        mat_body=m_idx["Mat_Body"], mat_glass=m_idx["Mat_Glass"],
        mat_dark=m_idx["Mat_Dark"], mat_interior=m_idx["Mat_Interior"],
        open_rear=True,
    )
    # True open truck bed recess (dark ribbed bed liner sitting clearly over rear floor)
    add_box(bm, (0.0, -1.28, 0.905), (1.36, 1.80, 0.04), m_idx["Mat_Dark"])
    for rx in (-0.48, -0.24, 0.0, 0.24, 0.48):
        add_box(bm, (rx, -1.28, 0.935), (0.06, 1.72, 0.03), m_idx["Mat_Dark"])
    # Bed side rails & tailgate top cap
    for side in (-1.0, 1.0):
        add_box(bm, (side * 0.74, -1.28, 0.96), (0.14, 1.84, 0.14), m_idx["Mat_Body"])
        add_box(bm, (side * 0.74, -1.28, 1.04), (0.15, 1.84, 0.028), m_idx["Mat_Dark"])
    add_box(bm, (0.0, -2.18, 0.96), (1.58, 0.14, 0.14), m_idx["Mat_Body"])
    # Tubular cab roll-bar behind cab window
    for side in (-1.0, 1.0):
        add_cyl(bm, (side * 0.62, -0.44, 1.24), 0.030, 0.56, m_idx["Mat_Dark"], segments=8)
        add_cyl(bm, (side * 0.62, -0.82, 1.18), 0.026, 0.76, m_idx["Mat_Dark"], segments=8, rot_x=1.08)
    add_cyl(bm, (0.0, -0.44, 1.50), 0.030, 1.24, m_idx["Mat_Dark"], segments=8, rot_y=math.pi * 0.5)

    add_common_details(
        bm, front_y=2.25, rear_y=-2.25, half_w=0.82,
        bumper_z=0.40, grille_z=0.65,
        mirror_y=0.72, mirror_z=0.95,
        handle_ys=[0.06], handle_z=0.82,
        mat_dark=m_idx["Mat_Dark"], mat_trim=m_idx["Mat_Trim"],
        mat_head=m_idx["Mat_Headlight"], mat_tail=m_idx["Mat_Taillight"],
        mat_amber=m_idx["Mat_Amber"],
    )
    return finalize_object("TrafficPickupV2", bm, mat_list)


def build_van(mat_list: list[bpy.types.Material], m_idx: dict[str, int]) -> bpy.types.Object:
    bm = bmesh.new()
    # Classic 1990s European camper/delivery van (4.48 m long, axles y=±1.38, track x=±0.82)
    stations = [
        (-2.24, 0.36, 0.96, 0.95),
        (-1.82, 0.27, 0.98, 1.00),
        (-1.38, 0.27, 0.98, 1.00),
        (0.82, 0.27, 0.98, 1.00),
        (1.38, 0.28, 0.96, 0.99),
        (1.94, 0.29, 0.88, 0.96),
        (2.24, 0.36, 0.78, 0.91),
    ]
    add_sculpted_lower_hull(
        bm, 0.84, 0.88, 0.84, stations,
        m_idx["Mat_Body"], m_idx["Mat_Dark"],
        front_axle_y=1.38, rear_axle_y=-1.38, track_x=0.82,
        sill_z=0.25,
    )
    add_greenhouse(
        bm,
        y_rear_bot=-2.18, y_rear_top=-2.08,
        y_front_bot=1.52, y_front_top=1.06,
        z_bot=0.96, z_top=1.88,
        w_bot=0.83, w_top=0.73,
        pillar_ys=[(-2.14, -2.06), (-1.10, -1.10), (-0.08, -0.08), (1.50, 1.06)],
        mat_body=m_idx["Mat_Body"], mat_glass=m_idx["Mat_Glass"],
        mat_dark=m_idx["Mat_Dark"], mat_interior=m_idx["Mat_Interior"],
    )
    # Roof reinforcement ribs + side sliding door track + rear barn-door seam
    for ry in (-1.65, -1.05, -0.45, 0.15, 0.75):
        add_box(bm, (0.0, ry, 1.91), (1.30, 0.09, 0.025), m_idx["Mat_Body"])
    add_box(bm, (0.87, -0.58, 0.95), (0.032, 1.18, 0.038), m_idx["Mat_Dark"])
    add_box(bm, (0.0, -2.23, 1.00), (0.028, 0.03, 1.24), m_idx["Mat_Dark"])
    add_common_details(
        bm, front_y=2.23, rear_y=-2.23, half_w=0.85,
        bumper_z=0.38, grille_z=0.63,
        mirror_y=1.22, mirror_z=1.04,
        handle_ys=[0.42, -0.18], handle_z=0.85,
        mat_dark=m_idx["Mat_Dark"], mat_trim=m_idx["Mat_Trim"],
        mat_head=m_idx["Mat_Headlight"], mat_tail=m_idx["Mat_Taillight"],
        mat_amber=m_idx["Mat_Amber"],
        tall_taillights=True,
    )
    return finalize_object("TrafficVanV2", bm, mat_list)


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


def render_audit_sheet(out_path: str, mats: dict[str, bpy.types.Material]) -> None:
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 20
    scene.cycles.use_denoising = False
    scene.render.resolution_x = 640
    scene.render.resolution_y = 360
    scene.render.image_settings.file_format = "PNG"

    world = bpy.data.worlds.new("TrafficV2AuditWorld")
    scene.world = world
    world.use_nodes = True
    bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = (0.76, 0.80, 0.84, 1.0)
    bg.inputs["Strength"].default_value = 0.92

    floor_bm = bmesh.new()
    bmesh.ops.create_grid(floor_bm, x_segments=1, y_segments=1, size=18.0, matrix=Matrix.Translation((2.8, 0.0, 0.0)))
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
    cam_data.lens = 40.0
    cam = bpy.data.objects.new("AuditCam", cam_data)
    bpy.context.collection.objects.link(cam)
    scene.camera = cam

    views = [
        ("front34", Vector((-3.6, 7.6, 2.35)), Vector((2.6, 0.1, 0.72))),
        ("rear34", Vector((9.2, -7.2, 2.35)), Vector((2.6, -0.1, 0.72))),
        ("side", Vector((-6.2, 0.0, 1.05)), Vector((2.6, 0.0, 0.78))),
        ("top34", Vector((2.6, 8.2, 6.2)), Vector((2.6, 0.0, 0.60))),
    ]

    temp_paths: list[str] = []
    for label, pos, target in views:
        cam.location = pos
        cam.rotation_euler = (target - pos).to_track_quat("-Z", "Y").to_euler()
        tmp_png = os.path.join(AUDIT_DIR, f"_tmp_traffic_v2_{label}.png")
        scene.render.filepath = tmp_png
        bpy.ops.render.render(write_still=True)
        temp_paths.append(tmp_png)

    w, h = 640, 360
    sheet = bpy.data.images.new("TrafficV2AuditSheet", width=w * 2, height=h * 2, alpha=False)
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


def main() -> None:
    clear_scene()
    mats, mat_list = make_materials()
    m_idx = {m.name: i for i, m in enumerate(mat_list)}

    sedan = build_sedan(mat_list, m_idx)
    pickup = build_pickup(mat_list, m_idx)
    van = build_van(mat_list, m_idx)

    # Space cars out for studio audit sheet (export zeroes location cleanly!)
    sedan.location = Vector((0.0, 0.0, 0.0))
    pickup.location = Vector((2.65, 0.0, 0.0))
    van.location = Vector((5.35, 0.0, 0.0))

    # Export clean glTF bodies (wheels are attached dynamically in Godot TrafficCar)
    export_glb_single(sedan, os.path.join(MODELS_DIR, "traffic_sedan.glb"))
    export_glb_single(pickup, os.path.join(MODELS_DIR, "traffic_pickup.glb"))
    export_glb_single(van, os.path.join(MODELS_DIR, "traffic_van.glb"))

    os.makedirs(os.path.dirname(BLEND_PATH), exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=BLEND_PATH)

    # Attach temporary studio wheels strictly for the visual audit render
    wheel_specs = [
        (0.0, 1.31, 0.78),
        (2.65, 1.41, 0.80),
        (5.35, 1.38, 0.82),
    ]
    for ox, ay, tx in wheel_specs:
        for wy in (-ay, ay):
            make_temp_wheel(f"TmpWL_{ox}_{wy}", Vector((ox - tx, wy, WHEEL_CENTER_Z)), False, mats["Mat_Dark"], mats["Mat_Trim"])
            make_temp_wheel(f"TmpWR_{ox}_{wy}", Vector((ox + tx, wy, WHEEL_CENTER_Z)), True, mats["Mat_Dark"], mats["Mat_Trim"])

    render_audit_sheet(AUDIT_PNG, mats)
    print(f"[AUDIT_PNG] {AUDIT_PNG}")


if __name__ == "__main__":
    main()
