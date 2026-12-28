"""
Coastline '94 — Procedural Retro 1990s 3-Bay Starter Garage
11.4 m wide x 6.6 m deep x 3.35 m tall, 3 bays (3.6 m pitch, centered at X = -3.6, 0.0, +3.6).
Openings face Blender +Y (= Godot -Z).
Exports:
  - assets/models/starter_garage_shell.glb (static concrete/plaster shell, fascia, roof, bays 1-3 dividers)
  - assets/models/starter_garage_shutter.glb (origin at TOP roll-up drum so scaling Y in Godot rolls up cleanly)
"""

import math
import os
import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

PROJECT_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
BLEND_PATH = os.path.join(PROJECT_ROOT, "assets", "blender", "coastline94_starter_garage.blend")
MODELS_DIR = os.path.join(PROJECT_ROOT, "assets", "models")
AUDIT_DIR = os.environ.get(
    "AUDIT_DIR",
    r"C:\Users\SUHABAYAR\.gemini\antigravity\brain\b0b62916-2293-4f6c-85fb-2b601e175161\scratch",
)
AUDIT_PNG = os.path.join(AUDIT_DIR, "blender_garage_audit.png")

BAY_XS = [-3.6, 0.0, 3.6]
BAY_OPEN_W = 3.04
BAY_OPEN_H = 2.48
DEPTH = 6.60


def clear_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_material(
    name: str,
    color: tuple[float, float, float, float],
    roughness: float = 0.72,
    metallic: float = 0.0,
) -> bpy.types.Material:
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Base Color"].default_value = color
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    mat.diffuse_color = color
    return mat


def create_materials() -> dict[str, bpy.types.Material]:
    return {
        "plaster": make_material("Mat_GaragePlaster", (0.76, 0.72, 0.64, 1.0), roughness=0.88),
        "concrete": make_material("Mat_GarageConcrete", (0.36, 0.36, 0.35, 1.0), roughness=0.92),
        "fascia": make_material("Mat_GarageFascia", (0.18, 0.34, 0.36, 1.0), roughness=0.62, metallic=0.12),
        "stripe": make_material("Mat_GarageStripe", (0.86, 0.62, 0.22, 1.0), roughness=0.58),
        "roof": make_material("Mat_GarageRoof", (0.30, 0.32, 0.34, 1.0), roughness=0.72, metallic=0.45),
        "dark": make_material("Mat_GarageDark", (0.15, 0.16, 0.18, 1.0), roughness=0.80, metallic=0.25),
        "shutter": make_material("Mat_GarageShutter", (0.58, 0.60, 0.62, 1.0), roughness=0.52, metallic=0.60),
        "handle": make_material("Mat_GarageHandle", (0.84, 0.26, 0.18, 1.0), roughness=0.48, metallic=0.20),
    }


class MB:
    def __init__(self, name: str, mats: dict[str, bpy.types.Material]) -> None:
        self.name = name
        self.mat_list = list(mats.values())
        self.mat_idx = {m.name: i for i, m in enumerate(self.mat_list)}
        self.mats = mats
        self.bm = bmesh.new()

    def _assign(self, faces: list[bmesh.types.BMFace], key: str) -> None:
        idx = self.mat_idx[self.mats[key].name]
        for f in faces:
            if f.is_valid:
                f.material_index = idx
                f.smooth = False

    def box(
        self,
        center: tuple[float, float, float],
        size: tuple[float, float, float],
        key: str,
        rot: tuple[float, float, float] = (0.0, 0.0, 0.0),
        bevel: float = 0.0,
    ) -> None:
        m = Matrix.Translation(Vector(center)) @ Euler(rot, "XYZ").to_matrix().to_4x4() @ Matrix.Diagonal((*size, 1.0))
        res = bmesh.ops.create_cube(self.bm, size=1.0, matrix=m)
        verts = res["verts"]
        faces = list({f for v in verts for f in v.link_faces})
        self._assign(faces, key)
        if bevel > 0.0:
            edges = list({e for v in verts for e in v.link_edges})
            bres = bmesh.ops.bevel(self.bm, geom=edges, offset=bevel, segments=1, profile=0.5, affect="EDGES", clamp_overlap=True)
            bfaces = [g for g in bres.get("faces", []) if isinstance(g, bmesh.types.BMFace)]
            self._assign(bfaces, key)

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


def build_shell(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    mb = MB("StarterGarageShell", mats)
    # Concrete slab floor (top at z=0.02 so flush with lot)
    mb.box((0.0, 0.0, -0.08), (11.60, 6.80, 0.20), "concrete")
    # Outer side walls (x outer ±5.70, inner ±5.46; y: -3.30..+3.14 recessed 2 cm behind front piers/header!)
    mb.box((-5.58, -0.08, 1.65), (0.24, 6.44, 3.30), "plaster")
    mb.box((5.58, -0.08, 1.65), (0.24, 6.44, 3.30), "plaster")
    # Back wall (full height 3.30 m, narrowed X to embed inside outer side walls with zero corner coplanarity)
    mb.box((0.0, -3.18, 1.65), (11.16, 0.24, 3.30), "plaster")

    # Interior bay divider walls: FULL DEPTH (back wall -3.16 to inside front pillar +2.96)
    # and FULL HEIGHT (floor 0.00 to inside roof slab 3.30) — zero visibility leaks between bays!
    # Width 0.22 m is narrower than 0.56 m front pillar so zero coplanar faces.
    for dx in (-1.8, 1.8):
        mb.box((dx, -0.10, 1.65), (0.22, 6.12, 3.30), "plaster")
        # Front divider pillar (y: 2.74..3.16, z: 0.00..2.48, jamb faces at dx ± 0.28)
        mb.box((dx, 2.95, 1.24), (0.56, 0.42, 2.48), "plaster", bevel=0.015)
        # Protective yellow corner bumper posts (cleanly proud of pillar front 3.16 and clear of tracks)
        mb.box((dx - 0.20, 3.18, 0.44), (0.09, 0.10, 0.84), "stripe")
        mb.box((dx + 0.20, 3.18, 0.44), (0.09, 0.10, 0.84), "stripe")

    # Outer front piers (full height 0..3.30, y: 2.74..3.16 proud 2 cm of side walls, outer ±5.68 recessed 2 cm)
    for sx in (-5.40, 5.40):
        mb.box((sx, 2.95, 1.65), (0.56, 0.42, 3.30), "plaster", bevel=0.015)

    # Front header wall between outer piers (x: -5.12..+5.12, z: 2.48..3.30, y: 2.74..3.16)
    mb.box((0.0, 2.95, 2.89), (10.24, 0.42, 0.82), "plaster")
    # Teal retro fascia band (y: 3.14..3.32, embedded 2 cm into header, proud of piers/walls) & mustard stripe
    mb.box((0.0, 3.23, 3.04), (11.56, 0.18, 0.56), "fascia", bevel=0.015)
    mb.box((0.0, 3.325, 2.81), (11.58, 0.05, 0.10), "stripe")

    # Shutter header housing boxes & non-coplanar vertical side guide tracks
    for bx in BAY_XS:
        # Header box (y: 2.94..3.26, 10 cm proud of pillar front 3.16, z: 2.45..2.71)
        mb.box((bx, 3.10, 2.58), (3.20, 0.32, 0.26), "dark", bevel=0.012)
        # Vertical side guide tracks (x spans ±[1.48..1.54], y: 3.015..3.185 — 2.5 cm proud of pillar front 3.16!)
        mb.box((bx - 1.51, 3.10, 1.24), (0.06, 0.17, 2.44), "dark")
        mb.box((bx + 1.51, 3.10, 1.24), (0.06, 0.17, 2.44), "dark")
        # Overhead ceiling lamp housing mounted flush against roof underside (z=3.27)
        mb.box((bx, 0.4, 3.24), (1.10, 0.24, 0.06), "dark")

    # Flat corrugated metal roof slab (z: 3.27..3.41) & ribs
    mb.box((0.0, 0.10, 3.34), (11.96, 7.20, 0.14), "roof", bevel=0.02)
    for rx in range(-5, 6):
        mb.box((float(rx) * 1.04, 0.10, 3.42), (0.14, 7.16, 0.05), "dark")

    return mb.finalize()


def build_shutter(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    mb = MB("StarterGarageShutter", mats)
    # Local origin at TOP drum center (0, 0, 0) -> hangs down -Z to -2.46 (resting cleanly on floor slab z=0.02)
    # Width 2.98 (±1.49) tucked cleanly inside vertical guide tracks without coplanar pillar overlap
    shutter_len = BAY_OPEN_H - 0.02
    slats = 16
    slat_h = shutter_len / slats
    for i in range(slats):
        cz = -(i + 0.5) * slat_h
        dy = 0.014 if (i % 2 == 0) else -0.008
        mb.box((0.0, dy, cz), (2.98, 0.042, slat_h - 0.006), "shutter")
    # Bottom heavy steel bar + bright red pull handle
    mb.box((0.0, 0.0, -shutter_len + 0.045), (2.97, 0.065, 0.09), "dark", bevel=0.008)
    mb.box((0.0, 0.055, -shutter_len + 0.18), (0.34, 0.04, 0.05), "handle", bevel=0.006)
    return mb.finalize()


def export_glb(obj: bpy.types.Object, filepath: str) -> None:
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
    print(f"[EXPORT_GLB] {filepath}")


def render_audit(out_path: str, shell: bpy.types.Object, shutter: bpy.types.Object) -> None:
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = 16
    sc.cycles.use_denoising = False
    sc.render.resolution_x, sc.render.resolution_y = 960, 540
    sc.render.image_settings.file_format = "PNG"

    world = bpy.data.worlds.new("AuditWorld")
    sc.world = world
    world.use_nodes = True
    bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = (0.76, 0.80, 0.85, 1.0)
    bg.inputs["Strength"].default_value = 0.90

    fbm = bmesh.new()
    bmesh.ops.create_grid(fbm, x_segments=1, y_segments=1, size=24.0, matrix=Matrix.Translation((0.0, 0.0, 0.0)))
    fm = bpy.data.meshes.new("Floor")
    fbm.to_mesh(fm)
    fbm.free()
    fobj = bpy.data.objects.new("Floor", fm)
    bpy.context.collection.objects.link(fobj)
    fobj.data.materials.append(make_material("Mat_Floor", (0.34, 0.34, 0.33, 1.0), roughness=0.92))

    sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", type="SUN"))
    sun.data.energy = 3.2
    sun.rotation_euler = (math.radians(52.0), math.radians(10.0), math.radians(32.0))
    bpy.context.collection.objects.link(sun)

    # Preview 2 closed shutters + 1 half-open shutter
    sh_copies = []
    for idx, bx in enumerate(BAY_XS):
        cp = shutter if idx == 0 else shutter.copy()
        cp.location = Vector((bx, 3.10, BAY_OPEN_H))
        cp.scale = (1.0, 1.0, 0.35 if idx == 1 else 1.0)
        if idx > 0:
            bpy.context.collection.objects.link(cp)
            sh_copies.append(cp)

    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    cam.data.lens = 34.0
    cam.location = Vector((-9.5, 13.5, 4.2))
    cam.rotation_euler = (Vector((0.0, 1.0, 1.4)) - cam.location).to_track_quat("-Z", "Y").to_euler()
    bpy.context.collection.objects.link(cam)
    sc.camera = cam
    sc.render.filepath = out_path
    bpy.ops.render.render(write_still=True)

    for cp in sh_copies:
        bpy.data.objects.remove(cp, do_unlink=True)
    for o in (fobj, sun, cam):
        bpy.data.objects.remove(o, do_unlink=True)
    print(f"[AUDIT_SHEET] {out_path}")


def main() -> None:
    clear_scene()
    mats = create_materials()
    shell = build_shell(mats)
    shutter = build_shutter(mats)
    export_glb(shell, os.path.join(MODELS_DIR, "starter_garage_shell.glb"))
    export_glb(shutter, os.path.join(MODELS_DIR, "starter_garage_shutter.glb"))
    render_audit(AUDIT_PNG, shell, shutter)
    os.makedirs(os.path.dirname(BLEND_PATH), exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=BLEND_PATH)
    print(f"[BLEND_SAVED] {BLEND_PATH}")


if __name__ == "__main__":
    main()
