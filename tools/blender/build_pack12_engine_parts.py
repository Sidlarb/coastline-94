"""
Coastline '94 — Pack 12A: Engine & Performance Physical Upgrade Parts (Blender 5.3)
Exports 4 crisp flat-shaded retro glTF 2.0 (.glb) assets into assets/models/:
  - part_turbo_manifold.glb  (under-hood twin-carb / turbo kit)
  - part_alu_radiator.glb    (under-hood finned aluminum radiator w/ twin fans & blue silicone hoses)
  - part_gearbox_5spd.glb    (under-hood ribbed alloy 5-speed gearbox housing w/ linkage)
  - part_sport_exhaust.glb   (rear bumper stainless sport muffler w/ twin chrome slash-cut tips)

Coordinate mapping (Blender -> Godot glTF export_yup=True):
  +X = Right | +Y = Front (Godot -Z) | +Z = Up (Godot +Y)
"""

import math
import os

import bmesh
import bpy
from mathutils import Matrix, Vector

PROJECT_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
BLEND_PATH = os.path.join(PROJECT_ROOT, "assets", "blender", "coastline94_pack12_engine_parts.blend")
MODELS_DIR = os.path.join(PROJECT_ROOT, "assets", "models")
AUDIT_DIR = os.environ.get(
    "AUDIT_DIR",
    r"C:\Users\SUHABAYAR\.gemini\antigravity\brain\b0b62916-2293-4f6c-85fb-2b601e175161\scratch",
)
AUDIT_PNG = os.path.join(AUDIT_DIR, "blender_pack12_engine_parts_audit.png")


def clear_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_material(
    name: str,
    color: tuple[float, float, float, float],
    roughness: float = 0.48,
    metallic: float = 0.0,
) -> bpy.types.Material:
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Base Color"].default_value = color
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    return mat


class MeshBuilder:
    def __init__(self, name: str, mats: list[bpy.types.Material]) -> None:
        self.name = name
        self.bm = bmesh.new()
        self.mats = mats
        self.mat_idx = {m.name: i for i, m in enumerate(mats)}

    def _finish_faces(self, geom: list, mat_name: str, smooth: bool = False) -> None:
        idx = self.mat_idx[mat_name]
        for g in geom:
            if isinstance(g, bmesh.types.BMFace):
                g.material_index = idx
                g.smooth = smooth

    def add_box(
        self,
        center: tuple[float, float, float],
        size: tuple[float, float, float],
        mat_name: str,
        rot_euler: tuple[float, float, float] = (0.0, 0.0, 0.0),
        bevel_width: float = 0.0,
        smooth: bool = False,
    ) -> None:
        mat = (
            Matrix.Translation(Vector(center))
            @ Matrix.Rotation(rot_euler[2], 4, "Z")
            @ Matrix.Rotation(rot_euler[1], 4, "Y")
            @ Matrix.Rotation(rot_euler[0], 4, "X")
            @ Matrix.Diagonal((size[0], size[1], size[2], 1.0))
        )
        res = bmesh.ops.create_cube(self.bm, size=1.0, matrix=mat)
        verts = res["verts"]
        edges = list({e for v in verts for e in v.link_edges})
        faces = list({f for v in verts for f in v.link_faces})
        if bevel_width > 0.0:
            bev = bmesh.ops.bevel(
                self.bm,
                geom=edges,
                offset=bevel_width,
                segments=1,
                affect="EDGES",
                clamp_overlap=True,
            )
            faces = list({f for f in faces if f.is_valid} | set(bev.get("faces", [])))
        self._finish_faces(faces, mat_name, smooth=smooth)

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
        mat = (
            Matrix.Translation(Vector(center))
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
        self._finish_faces(faces, mat_name, smooth=smooth)

    def add_strut(
        self,
        p0: tuple[float, float, float],
        p1: tuple[float, float, float],
        width: float,
        height: float,
        mat_name: str,
    ) -> None:
        v0 = Vector(p0)
        v1 = Vector(p1)
        delta = v1 - v0
        length = delta.length
        if length < 1e-4:
            return
        mid = (v0 + v1) * 0.5
        quat = delta.normalized().to_track_quat("Y", "Z")
        mat = Matrix.Translation(mid) @ quat.to_matrix().to_4x4() @ Matrix.Diagonal((width, length, height, 1.0))
        res = bmesh.ops.create_cube(self.bm, size=1.0, matrix=mat)
        faces = list({f for v in res["verts"] for f in v.link_faces})
        self._finish_faces(faces, mat_name, smooth=False)

    def build_object(self) -> bpy.types.Object:
        bmesh.ops.recalc_face_normals(self.bm, faces=list(self.bm.faces))
        mesh = bpy.data.meshes.new(self.name)
        self.bm.to_mesh(mesh)
        self.bm.free()
        for m in self.mats:
            mesh.materials.append(m)
        obj = bpy.data.objects.new(self.name, mesh)
        bpy.context.collection.objects.link(obj)
        return obj


def build_materials() -> dict[str, bpy.types.Material]:
    return {
        "red_cast": make_material("Mat_TurboRed", (0.76, 0.14, 0.11, 1.0), roughness=0.42, metallic=0.22),
        "alloy": make_material("Mat_CastAlloy", (0.62, 0.65, 0.68, 1.0), roughness=0.44, metallic=0.72),
        "chrome": make_material("Mat_Chrome", (0.86, 0.88, 0.90, 1.0), roughness=0.18, metallic=0.92),
        "dark": make_material("Mat_DarkSteel", (0.14, 0.15, 0.17, 1.0), roughness=0.62, metallic=0.35),
        "brass": make_material("Mat_Brass", (0.82, 0.62, 0.22, 1.0), roughness=0.34, metallic=0.82),
        "silicone_blue": make_material("Mat_SiliconeBlue", (0.12, 0.42, 0.82, 1.0), roughness=0.48, metallic=0.05),
        "plate_blue": make_material("Mat_PlateBlue", (0.18, 0.36, 0.62, 1.0), roughness=0.46, metallic=0.28),
        "bore": make_material("Mat_ExhaustBore", (0.04, 0.04, 0.05, 1.0), roughness=0.92, metallic=0.0),
    }


def build_turbo_manifold(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Low-profile twin-carb / turbo kit sitting flush atop Redblock (max local z <= 0.078 to clear closed hood)."""
    used = [mats["red_cast"], mats["alloy"], mats["chrome"], mats["dark"], mats["brass"]]
    mb = MeshBuilder("PartTurboManifold", used)

    # Low-profile red valve-cover / manifold adapter plenum
    mb.add_box((0.0, 0.0, 0.024), (0.26, 0.52, 0.044), "Mat_TurboRed", bevel_width=0.006)
    # Top twin ribs + low brass oil filler cap
    mb.add_box((-0.05, 0.0, 0.049), (0.028, 0.44, 0.010), "Mat_Chrome")
    mb.add_box((0.05, 0.0, 0.049), (0.028, 0.44, 0.010), "Mat_Chrome")
    mb.add_cylinder((0.0, -0.19, 0.056), 0.030, 0.030, 0.018, 10, "Mat_Brass")

    # 4 cast-alloy intake runners exiting horizontally to +X into a tucked chrome plenum rail
    for ry in (-0.18, -0.06, 0.06, 0.18):
        mb.add_strut((0.10, ry, 0.028), (0.22, ry, 0.036), 0.040, 0.036, "Mat_CastAlloy")
    mb.add_cylinder((0.22, 0.0, 0.036), 0.032, 0.032, 0.46, 10, "Mat_Chrome", rot_euler=(math.pi * 0.5, 0.0, 0.0))

    # Tucked twin-carb air horns / red-capped mushroom pods on left side (horizontal, max z = 0.078)
    for cy in (-0.11, 0.11):
        mb.add_strut((-0.10, cy, 0.028), (-0.20, cy, 0.036), 0.042, 0.036, "Mat_CastAlloy")
        mb.add_cylinder((-0.225, cy, 0.036), 0.042, 0.036, 0.052, 12, "Mat_Chrome", rot_euler=(0.0, math.pi * 0.5, 0.0))
        mb.add_cylinder((-0.252, cy, 0.036), 0.042, 0.042, 0.014, 12, "Mat_TurboRed", rot_euler=(0.0, math.pi * 0.5, 0.0))

    # Lowered front-right turbocharger compressor snail (max z = 0.074) + turbine + wastegate
    mb.add_cylinder((0.20, 0.23, 0.024), 0.050, 0.048, 0.048, 12, "Mat_Chrome", rot_euler=(0.0, math.pi * 0.5, 0.0))
    mb.add_cylinder((0.14, 0.23, 0.024), 0.046, 0.044, 0.048, 10, "Mat_DarkSteel", rot_euler=(0.0, math.pi * 0.5, 0.0))
    mb.add_cylinder((0.232, 0.23, 0.024), 0.028, 0.028, 0.026, 10, "Mat_Brass", rot_euler=(0.0, math.pi * 0.5, 0.0))
    # Compact wastegate rod & actuator tucked below hood X-brace
    mb.add_cylinder((0.19, 0.145, 0.054), 0.018, 0.018, 0.036, 8, "Mat_Brass", rot_euler=(math.pi * 0.5, 0.0, 0.0))
    mb.add_strut((0.19, 0.165, 0.054), (0.14, 0.23, 0.052), 0.010, 0.010, "Mat_Chrome")

    # Small brass badge bar on front edge
    mb.add_box((0.0, 0.255, 0.028), (0.14, 0.014, 0.028), "Mat_Brass")
    return mb.build_object()


def build_alu_radiator(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Wide finned aluminum radiator w/ twin electric fans & blue silicone hose stubs."""
    used = [mats["alloy"], mats["chrome"], mats["dark"], mats["red_cast"], mats["silicone_blue"], mats["brass"]]
    mb = MeshBuilder("PartAluRadiator", used)

    # Core + vertical cooling fins
    mb.add_box((0.0, 0.0, 0.0), (0.86, 0.068, 0.23), "Mat_CastAlloy", bevel_width=0.005)
    for fi in range(-6, 7):
        fx = fi * 0.062
        mb.add_box((fx, 0.038, 0.0), (0.014, 0.012, 0.215), "Mat_Chrome")
        mb.add_box((fx, -0.038, 0.0), (0.014, 0.012, 0.215), "Mat_Chrome")

    # Heavy welded side end-tanks + mounting ears
    for sx in (-1.0, 1.0):
        mb.add_box((sx * 0.455, 0.0, 0.0), (0.065, 0.095, 0.265), "Mat_Chrome", bevel_width=0.008)
        mb.add_box((sx * 0.465, 0.0, 0.145), (0.048, 0.055, 0.022), "Mat_DarkSteel")

    # Top filler neck + brass pressure cap
    mb.add_cylinder((0.18, 0.0, 0.145), 0.030, 0.030, 0.032, 10, "Mat_Chrome")
    mb.add_cylinder((0.18, 0.0, 0.168), 0.038, 0.038, 0.018, 10, "Mat_Brass")

    # Twin electric cooling fan shrouds (rear face -Y) with red blades
    for fx in (-0.21, 0.21):
        mb.add_cylinder((fx, -0.052, 0.0), 0.098, 0.098, 0.030, 14, "Mat_DarkSteel", rot_euler=(math.pi * 0.5, 0.0, 0.0))
        mb.add_cylinder((fx, -0.062, 0.0), 0.030, 0.030, 0.022, 10, "Mat_Chrome", rot_euler=(math.pi * 0.5, 0.0, 0.0))
        for bi in range(5):
            ang = bi * (math.tau / 5.0)
            bx = fx + math.cos(ang) * 0.056
            bz = math.sin(ang) * 0.056
            mb.add_box((bx, -0.060, bz), (0.062, 0.010, 0.022), "Mat_TurboRed", rot_euler=(0.0, -ang + 0.35, 0.0))

    # Bright blue silicone coolant hose stubs (iconic tuning touch!)
    mb.add_cylinder((-0.34, -0.075, 0.082), 0.032, 0.032, 0.11, 10, "Mat_SiliconeBlue", rot_euler=(math.pi * 0.5, 0.0, 0.0))
    mb.add_cylinder((-0.34, -0.035, 0.082), 0.036, 0.036, 0.018, 10, "Mat_Chrome", rot_euler=(math.pi * 0.5, 0.0, 0.0))
    mb.add_cylinder((0.36, -0.075, -0.068), 0.030, 0.030, 0.10, 10, "Mat_SiliconeBlue", rot_euler=(math.pi * 0.5, 0.0, 0.0))
    mb.add_cylinder((0.36, -0.035, -0.068), 0.034, 0.034, 0.018, 10, "Mat_Chrome", rot_euler=(math.pi * 0.5, 0.0, 0.0))
    return mb.build_object()


def build_gearbox_5spd(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Ribbed cast-alloy 5-speed gearbox housing with blue inspection plate & chrome shift rod."""
    used = [mats["alloy"], mats["chrome"], mats["dark"], mats["brass"], mats["plate_blue"]]
    mb = MeshBuilder("PartGearbox5Spd", used)

    # Bellhousing facing +Y (mates against rear of engine block)
    mb.add_cylinder((0.0, 0.14, 0.0), 0.145, 0.115, 0.14, 10, "Mat_CastAlloy", rot_euler=(math.pi * 0.5, 0.0, 0.0))
    # Main ribbed 5-speed gear case
    mb.add_box((0.0, -0.02, 0.006), (0.21, 0.24, 0.185), "Mat_CastAlloy", bevel_width=0.016)
    for ry in (-0.09, -0.03, 0.03, 0.09):
        mb.add_box((0.0, ry, 0.006), (0.232, 0.018, 0.165), "Mat_Chrome")

    # Blue-painted top selector plate + 4 brass bolts
    mb.add_box((0.0, -0.015, 0.104), (0.145, 0.165, 0.024), "Mat_PlateBlue", bevel_width=0.005)
    for sx in (-0.055, 0.055):
        for sy in (-0.068, 0.038):
            mb.add_cylinder((sx, sy, 0.118), 0.010, 0.010, 0.014, 6, "Mat_Brass")

    # Rear tailshaft housing + dark output flange
    mb.add_cylinder((0.0, -0.19, -0.012), 0.068, 0.052, 0.15, 10, "Mat_CastAlloy", rot_euler=(math.pi * 0.5, 0.0, 0.0))
    mb.add_cylinder((0.0, -0.27, -0.012), 0.062, 0.062, 0.022, 10, "Mat_DarkSteel", rot_euler=(math.pi * 0.5, 0.0, 0.0))

    # Chrome shift linkage lever emerging from top-rear
    mb.add_strut((0.0, -0.06, 0.112), (0.0, -0.21, 0.152), 0.022, 0.022, "Mat_Chrome")
    mb.add_cylinder((0.0, -0.21, 0.158), 0.024, 0.020, 0.034, 8, "Mat_Brass")

    # Front input shaft stub
    mb.add_cylinder((0.0, 0.235, 0.0), 0.026, 0.026, 0.065, 8, "Mat_DarkSteel", rot_euler=(math.pi * 0.5, 0.0, 0.0))
    return mb.build_object()


def build_sport_exhaust(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Stainless sport muffler with twin angled chrome slash-cut tailpipes (rear = -Y)."""
    used = [mats["alloy"], mats["chrome"], mats["dark"], mats["brass"], mats["bore"]]
    mb = MeshBuilder("PartSportExhaust", used)

    # Inlet mid-pipe entering from +Y (under chassis)
    mb.add_cylinder((0.0, 0.22, 0.016), 0.034, 0.034, 0.24, 10, "Mat_CastAlloy", rot_euler=(math.pi * 0.5, 0.0, 0.0))
    mb.add_cylinder((0.0, 0.30, 0.016), 0.048, 0.048, 0.020, 6, "Mat_DarkSteel", rot_euler=(math.pi * 0.5, 0.0, 0.0))

    # Wide oval sport muffler canister (flattened cylinder)
    mb.add_box((0.0, -0.02, 0.010), (0.215, 0.30, 0.125), "Mat_CastAlloy", bevel_width=0.028)
    for sy in (-0.11, 0.07):
        mb.add_box((0.0, sy, 0.010), (0.230, 0.020, 0.136), "Mat_Chrome", bevel_width=0.008)
    # Rubber hanger bracket atop muffler
    mb.add_box((0.0, -0.02, 0.088), (0.045, 0.045, 0.042), "Mat_DarkSteel")

    # Welded dark-steel Y-collector bridge hiding stock single exhaust tip
    mb.add_box((0.0, -0.215, 0.006), (0.148, 0.13, 0.082), "Mat_DarkSteel", bevel_width=0.008)

    # Twin chrome slash-cut sport tips extending toward -Y (past rear bumper!)
    for tx in (-0.056, 0.056):
        # Brass weld collar ring
        mb.add_cylinder((tx, -0.185, 0.006), 0.039, 0.039, 0.028, 12, "Mat_Brass", rot_euler=(math.pi * 0.5, 0.0, 0.0))
        # Polished chrome tip pipe
        mb.add_cylinder((tx, -0.275, 0.006), 0.037, 0.035, 0.185, 14, "Mat_Chrome", rot_euler=(math.pi * 0.5, 0.0, 0.0))
        # Dark recessed inner exhaust bore
        mb.add_cylinder((tx, -0.365, 0.006), 0.029, 0.029, 0.014, 12, "Mat_ExhaustBore", rot_euler=(math.pi * 0.5, 0.0, 0.0))

    return mb.build_object()


def export_glb_single(obj: bpy.types.Object, filepath: str) -> None:
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.export_scene.gltf(
        filepath=filepath,
        use_selection=True,
        export_format="GLB",
        export_yup=True,
        export_apply=True,
        export_texcoords=True,
        export_normals=True,
        export_materials="EXPORT",
    )


def tri_count(obj: bpy.types.Object) -> int:
    obj.data.calc_loop_triangles()
    return len(obj.data.loop_triangles)


def render_audit_sheet(objs: list[tuple[bpy.types.Object, str]], out_png: str) -> None:
    os.makedirs(os.path.dirname(out_png), exist_ok=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 24
    scene.cycles.use_denoising = False
    scene.render.resolution_x = 1280
    scene.render.resolution_y = 720
    scene.render.image_settings.file_format = "PNG"

    world = bpy.data.worlds.new("AuditWorld")
    scene.world = world
    world.use_nodes = True
    bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = (0.14, 0.16, 0.20, 1.0)
    bg.inputs["Strength"].default_value = 1.0

    # Key + fill + rim lights
    for name, loc, energy, color in [
        ("Key", (2.6, -2.8, 3.2), 340.0, (1.0, 0.94, 0.85)),
        ("Fill", (-3.2, -1.6, 2.0), 140.0, (0.72, 0.84, 1.0)),
        ("Rim", (0.2, 3.4, 2.4), 220.0, (1.0, 0.88, 0.72)),
    ]:
        ldata = bpy.data.lights.new(name, type="AREA")
        ldata.energy = energy
        ldata.size = 2.6
        ldata.color = color
        lobj = bpy.data.objects.new(name, ldata)
        lobj.location = loc
        direction = Vector((0.0, 0.0, 0.08)) - Vector(loc)
        lobj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
        bpy.context.collection.objects.link(lobj)

    # Dark workbench plinth
    bpy.ops.mesh.primitive_plane_add(size=10.0, location=(0.0, 0.0, -0.22))
    floor = bpy.context.active_object
    fmat = make_material("Floor", (0.20, 0.22, 0.25, 1.0), roughness=0.85)
    floor.data.materials.append(fmat)

    # Place parts neatly in a 2x2 showcase arc
    layout = [(-0.78, 0.35, 0.04), (0.78, 0.35, 0.08), (-0.78, -0.45, 0.06), (0.78, -0.45, 0.06)]
    rotations = [
        (0.0, 0.0, math.radians(-22.0)),
        (0.0, 0.0, math.radians(168.0)),
        (0.0, 0.0, math.radians(28.0)),
        (0.0, 0.0, math.radians(-30.0)),
    ]
    for (obj, _label), loc, rot in zip(objs, layout, rotations):
        obj.location = loc
        obj.rotation_euler = rot

    cdata = bpy.data.cameras.new("AuditCam")
    cdata.lens = 46.0
    cobj = bpy.data.objects.new("AuditCam", cdata)
    cobj.location = (0.0, -2.55, 1.72)
    direction = Vector((0.0, -0.05, 0.02)) - cobj.location
    cobj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    bpy.context.collection.objects.link(cobj)
    scene.camera = cobj
    scene.render.filepath = out_png
    bpy.ops.render.render(write_still=True)


def main() -> None:
    os.makedirs(MODELS_DIR, exist_ok=True)
    os.makedirs(os.path.dirname(BLEND_PATH), exist_ok=True)
    clear_scene()
    mats = build_materials()

    turbo = build_turbo_manifold(mats)
    radiator = build_alu_radiator(mats)
    gearbox = build_gearbox_5spd(mats)
    exhaust = build_sport_exhaust(mats)

    parts = [
        (turbo, "part_turbo_manifold.glb"),
        (radiator, "part_alu_radiator.glb"),
        (gearbox, "part_gearbox_5spd.glb"),
        (exhaust, "part_sport_exhaust.glb"),
    ]
    for obj, fname in parts:
        out_path = os.path.join(MODELS_DIR, fname)
        export_glb_single(obj, out_path)
        print(f"[PACK12A] Exported {fname} ({tri_count(obj)} tris)")

    render_audit_sheet(parts, AUDIT_PNG)
    bpy.ops.wm.save_as_mainfile(filepath=BLEND_PATH)
    print(f"[PACK12A] Saved {BLEND_PATH} and rendered {AUDIT_PNG}")


if __name__ == "__main__":
    main()
