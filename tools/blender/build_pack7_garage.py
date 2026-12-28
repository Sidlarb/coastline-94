"""
Coastline '94 — Pack 7B Garage Customization Assets (Blender 5.3)
Exports 3 modular glTF 2.0 (.glb) assets aligned strictly with Volvo 240 Estate (Wagon v2.1):
  - assets/models/wagon_rally_bar.glb         (origin 0,0,0 -> mounts on front bumper!)
  - assets/models/wagon_wheel_alloy5.glb      (origin 0,0,0 -> radius 0.30m, outer face -X)
  - assets/models/wagon_wheel_rally_black.glb (origin 0,0,0 -> radius 0.30m, outer face -X)
Also renders a 2x2 Cycles studio audit sheet to scratch/blender_pack7_garage_audit.png.

Coordinate mapping (Blender -> Godot glTF export_yup=True):
  Blender (bx, by, bz) -> Godot (gx, gy, gz) = (bx, bz, -by)
  +X = Right | +Y = Front (Godot -Z) | +Z = Up (Godot +Y)
"""

import math
import os
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
if SCRIPT_DIR not in sys.path:
    sys.path.insert(0, SCRIPT_DIR)

from build_wagon import (
    AUDIT_DIR,
    MODELS_DIR,
    WHEEL_RADIUS,
    MeshBuilder,
    clear_scene,
    export_glb_single,
    make_material,
)

AUDIT_PNG = os.path.join(AUDIT_DIR, "blender_pack7_garage_audit.png")


def create_garage_materials() -> dict[str, bpy.types.Material]:
    return {
        "dark": make_material("Mat_Dark", (0.12, 0.125, 0.135, 1.0), roughness=0.78),
        "chrome": make_material("Mat_Chrome", (0.84, 0.85, 0.87, 1.0), roughness=0.22, metallic=0.88),
        "rim": make_material("Mat_Rim", (0.78, 0.77, 0.74, 1.0), roughness=0.34, metallic=0.45),
        "tire": make_material("Mat_Tire", (0.10, 0.10, 0.11, 1.0), roughness=0.92),
        "headlight": make_material(
            "Mat_Headlight",
            (1.0, 0.80, 0.46, 1.0),
            roughness=0.18,
            emission_color=(1.0, 0.66, 0.28, 1.0),
            emission_strength=1.2,
        ),
        "rally_steel": make_material("Mat_RallySteel", (0.18, 0.19, 0.21, 1.0), roughness=0.58, metallic=0.32),
        "red_accent": make_material("Mat_RedAccent", (0.78, 0.18, 0.16, 1.0), roughness=0.48),
    }


def build_rally_light_bar(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Black tubular bull-bar with twin faceted amber fog lamps mounted to Volvo 240 front bumper."""
    mb = MeshBuilder(
        "WagonRallyBar",
        [mats["dark"], mats["chrome"], mats["headlight"], mats["red_accent"]],
    )
    # Lower bumper mounting brackets (attach cleanly into front bumper y=2.37..2.44)
    for sx in (-1.0, 1.0):
        mb.add_box((sx * 0.40, 2.41, 0.22), (0.055, 0.10, 0.048), "Mat_Dark", bevel_width=0.005)
        # Main angled tubular uprights
        mb.add_strut((sx * 0.40, 2.45, 0.21), (sx * 0.37, 2.47, 0.44), 0.042, 0.042, "Mat_Dark", bevel_width=0.006)
        # Inner lamp support gusset
        mb.add_box((sx * 0.24, 2.44, 0.255), (0.042, 0.075, 0.036), "Mat_Dark", bevel_width=0.004)

    # Lower & upper horizontal tubular crossbars
    mb.add_strut((-0.40, 2.45, 0.235), (0.40, 2.45, 0.235), 0.040, 0.040, "Mat_Dark", bevel_width=0.006)
    mb.add_strut((-0.37, 2.47, 0.445), (0.37, 2.47, 0.445), 0.040, 0.040, "Mat_Dark", bevel_width=0.006)

    # Twin classic round rally fog lamp buckets + chrome bezels + glowing lenses
    for sx in (-1.0, 1.0):
        lx = sx * 0.24
        ly = 2.47
        lz = 0.345
        # Mount stalk
        mb.add_box((lx, ly - 0.02, 0.265), (0.032, 0.034, 0.055), "Mat_Dark")
        # Lamp housing bucket (oriented forward along +Y)
        mb.add_cylinder(
            (lx, ly - 0.02, lz),
            0.095,
            0.072,
            0.085,
            12,
            "Mat_Dark",
            rot_euler=(math.pi * 0.5, 0.0, 0.0),
            smooth=True,
        )
        # Chrome bezel ring
        mb.add_cylinder(
            (lx, ly + 0.024, lz),
            0.098,
            0.098,
            0.018,
            12,
            "Mat_Chrome",
            rot_euler=(math.pi * 0.5, 0.0, 0.0),
            smooth=True,
        )
        # Warm amber fog lens (Mat_Headlight binds directly to car's _headlight_mat!)
        mb.add_cylinder(
            (lx, ly + 0.032, lz),
            0.084,
            0.084,
            0.014,
            12,
            "Mat_Headlight",
            rot_euler=(math.pi * 0.5, 0.0, 0.0),
            smooth=False,
        )
        # Subtle vintage red rally strap cap accent on top
        mb.add_box((lx, ly - 0.015, lz + 0.095), (0.046, 0.038, 0.012), "Mat_RedAccent")

    return mb.finalize()


def _add_tire_carcass(mb: MeshBuilder) -> None:
    mb.add_cylinder(
        (0.0, 0.0, 0.0),
        WHEEL_RADIUS,
        WHEEL_RADIUS,
        0.20,
        16,
        "Mat_Tire",
        rot_euler=(0.0, math.pi * 0.5, 0.0),
        smooth=True,
    )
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
    # Inner brake backing plate
    mb.add_cylinder(
        (0.090, 0.0, 0.0),
        0.178,
        0.178,
        0.036,
        12,
        "Mat_Dark",
        rot_euler=(0.0, math.pi * 0.5, 0.0),
        smooth=True,
    )


def build_wheel_alloy5(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Vintage 1990s silver 5-spoke deep-lip alloy rim (radius 0.30m, outer face -X)."""
    mb = MeshBuilder("WagonWheelAlloy5", [mats["tire"], mats["rim"], mats["chrome"], mats["dark"]])
    _add_tire_carcass(mb)

    # Dark recessed inner barrel backing
    mb.add_cylinder((-0.102, 0.0, 0.0), 0.196, 0.196, 0.022, 16, "Mat_Dark", rot_euler=(0.0, math.pi * 0.5, 0.0), smooth=True)
    # Machined outer rim lip ring built from crisp bevel segments
    for i in range(10):
        ang = (i / 10.0) * math.tau
        ry = math.cos(ang) * 0.184
        rz = math.sin(ang) * 0.184
        mb.add_box((-0.128, ry, rz), (0.024, 0.036, 0.122), "Mat_Chrome", rot_euler=(ang, 0.0, 0.0), bevel_width=0.003)

    # 5 chunky vintage star alloy spokes
    for i in range(5):
        ang = (i / 5.0) * math.tau
        sy = math.cos(ang) * 0.112
        sz = math.sin(ang) * 0.112
        mb.add_box((-0.124, sy, sz), (0.028, 0.145, 0.056), "Mat_Rim", rot_euler=(ang, 0.0, 0.0), bevel_width=0.005)
        # Outer lug recess pocket
        ly = math.cos(ang + math.pi / 5.0) * 0.068
        lz = math.sin(ang + math.pi / 5.0) * 0.068
        mb.add_cylinder((-0.136, ly, lz), 0.011, 0.011, 0.018, 6, "Mat_Dark", rot_euler=(0.0, math.pi * 0.5, 0.0))

    # Center alloy hub + chrome cap
    mb.add_cylinder((-0.126, 0.0, 0.0), 0.088, 0.088, 0.026, 12, "Mat_Rim", rot_euler=(0.0, math.pi * 0.5, 0.0), smooth=True)
    mb.add_cylinder((-0.142, 0.0, 0.0), 0.044, 0.048, 0.020, 12, "Mat_Chrome", rot_euler=(0.0, math.pi * 0.5, 0.0), smooth=True)
    return mb.finalize()


def build_wheel_rally_black(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Rugged matte-charcoal steel rally wheel with silver outer rim lip & chrome cap."""
    mb = MeshBuilder("WagonWheelRallyBlack", [mats["tire"], mats["rally_steel"], mats["rim"], mats["chrome"], mats["dark"]])
    _add_tire_carcass(mb)

    # Recessed matte-charcoal steel face
    mb.add_cylinder((-0.110, 0.0, 0.0), 0.194, 0.194, 0.030, 16, "Mat_RallySteel", rot_euler=(0.0, math.pi * 0.5, 0.0), smooth=True)
    # Bright silver outer steelie lip ring
    for i in range(10):
        ang = (i / 10.0) * math.tau
        ry = math.cos(ang) * 0.186
        rz = math.sin(ang) * 0.186
        mb.add_box((-0.126, ry, rz), (0.020, 0.028, 0.122), "Mat_Rim", rot_euler=(ang, 0.0, 0.0), bevel_width=0.002)

    # 8 classic dark circular vent holes around perimeter
    for i in range(8):
        ang = (i / 8.0) * math.tau
        vy = math.cos(ang) * 0.140
        vz = math.sin(ang) * 0.140
        mb.add_cylinder((-0.126, vy, vz), 0.024, 0.024, 0.012, 8, "Mat_Dark", rot_euler=(0.0, math.pi * 0.5, 0.0))

    # Central raised steel dish + shiny chrome rally dog-dish hubcap
    mb.add_cylinder((-0.130, 0.0, 0.0), 0.095, 0.095, 0.022, 12, "Mat_RallySteel", rot_euler=(0.0, math.pi * 0.5, 0.0), smooth=True)
    mb.add_cylinder((-0.142, 0.0, 0.0), 0.068, 0.076, 0.024, 12, "Mat_Chrome", rot_euler=(0.0, math.pi * 0.5, 0.0), smooth=True)
    for i in range(5):
        ang = (i / 5.0) * math.tau
        ly = math.cos(ang) * 0.088
        lz = math.sin(ang) * 0.088
        mb.add_cylinder((-0.138, ly, lz), 0.010, 0.010, 0.016, 6, "Mat_Chrome", rot_euler=(0.0, math.pi * 0.5, 0.0))
    return mb.finalize()


def render_audit(out_path: str, rally_bar: bpy.types.Object, alloy5: bpy.types.Object, rally_black: bpy.types.Object) -> None:
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 24
    scene.cycles.use_denoising = False
    scene.render.resolution_x = 560
    scene.render.resolution_y = 320
    scene.render.image_settings.file_format = "PNG"

    world = bpy.data.worlds.new("GarageAuditWorld")
    scene.world = world
    world.use_nodes = True
    bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = (0.74, 0.77, 0.80, 1.0)
    bg.inputs["Strength"].default_value = 0.95

    floor_bm = bmesh.new()
    bmesh.ops.create_grid(floor_bm, x_segments=1, y_segments=1, size=8.0, matrix=Matrix.Translation((0.0, 0.0, -0.31)))
    fm = bpy.data.meshes.new("AuditFloor")
    floor_bm.to_mesh(fm)
    floor_bm.free()
    floor_obj = bpy.data.objects.new("AuditFloor", fm)
    bpy.context.collection.objects.link(floor_obj)
    floor_obj.data.materials.append(make_material("Mat_Floor", (0.52, 0.50, 0.46, 1.0), roughness=0.92))

    sun = bpy.data.lights.new("Sun", type="SUN")
    sun.energy = 3.2
    sun.color = (1.0, 0.94, 0.84)
    sun_obj = bpy.data.objects.new("Sun", sun)
    sun_obj.rotation_euler = (math.radians(46.0), math.radians(18.0), math.radians(38.0))
    bpy.context.collection.objects.link(sun_obj)

    cam_d = bpy.data.cameras.new("Cam")
    cam_d.lens = 48.0
    cam_obj = bpy.data.objects.new("Cam", cam_d)
    bpy.context.collection.objects.link(cam_obj)
    scene.camera = cam_obj

    views = [
        ("rally_bar", rally_bar, Vector((-0.85, 3.55, 0.62)), Vector((0.0, 2.46, 0.34))),
        ("alloy5", alloy5, Vector((-1.15, 0.52, 0.16)), Vector((0.0, 0.0, 0.0))),
        ("rally_black", rally_black, Vector((-1.15, 0.52, 0.16)), Vector((0.0, 0.0, 0.0))),
        ("all_parts", None, Vector((-1.85, 1.40, 0.65)), Vector((0.0, 0.0, 0.05))),
    ]

    temp_paths: list[str] = []
    for label, only_obj, pos, tgt in views:
        for o in (rally_bar, alloy5, rally_black):
            o.hide_render = (only_obj is not None and o != only_obj)
        if only_obj is None:
            rally_bar.location = Vector((0.0, -2.42, -0.32))
            alloy5.location = Vector((-0.45, 0.42, 0.0))
            rally_black.location = Vector((0.45, -0.35, 0.0))
        else:
            rally_bar.location = Vector((0.0, 0.0, 0.0))
            alloy5.location = Vector((0.0, 0.0, 0.0))
            rally_black.location = Vector((0.0, 0.0, 0.0))

        cam_obj.location = pos
        cam_obj.rotation_euler = (tgt - pos).to_track_quat("-Z", "Y").to_euler()
        tmp = os.path.join(AUDIT_DIR, f"_tmp_p7_{label}.png")
        scene.render.filepath = tmp
        bpy.ops.render.render(write_still=True)
        temp_paths.append(tmp)

    w, h = 560, 320
    sheet = bpy.data.images.new("Pack7AuditSheet", width=w * 2, height=h * 2, alpha=False)
    px_out = [0.0] * (w * 2 * h * 2 * 4)
    offsets = [(0, h), (w, h), (0, 0), (w, 0)]
    for tmp, (ox, oy) in zip(temp_paths, offsets):
        img = bpy.data.images.load(tmp)
        px = list(img.pixels)
        for row in range(h):
            s = row * w * 4
            d = ((oy + row) * (w * 2) + ox) * 4
            px_out[d : d + w * 4] = px[s : s + w * 4]
        bpy.data.images.remove(img)
    sheet.pixels[:] = px_out
    sheet.filepath_raw = out_path
    sheet.file_format = "PNG"
    sheet.save()
    bpy.data.images.remove(sheet)
    for p in temp_paths:
        if os.path.exists(p):
            os.remove(p)
    print(f"[AUDIT_SHEET] {out_path}")


def main() -> None:
    clear_scene()
    mats = create_garage_materials()

    rally_bar = build_rally_light_bar(mats)
    alloy5 = build_wheel_alloy5(mats)
    rally_black = build_wheel_rally_black(mats)

    export_glb_single(rally_bar, os.path.join(MODELS_DIR, "wagon_rally_bar.glb"))
    export_glb_single(alloy5, os.path.join(MODELS_DIR, "wagon_wheel_alloy5.glb"))
    export_glb_single(rally_black, os.path.join(MODELS_DIR, "wagon_wheel_rally_black.glb"))

    render_audit(AUDIT_PNG, rally_bar, alloy5, rally_black)


if __name__ == "__main__":
    main()
