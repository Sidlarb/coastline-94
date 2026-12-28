"""
Coastline '94 — Blender 5.3 Pack 5C (Road-Trip Life & My Summer Car Tactile Props)
Exports 6 crisp flat-shaded low-poly glTF 2.0 (.glb) assets into assets/models/:
  - jerrycan.glb        (base z=0, ~0.18 x 0.34 x 0.44m, vintage crimson metal jerrycan)
  - toolbox.glb         (base z=0, ~0.44 x 0.22 x 0.24m, steel-blue hip-roof toolbox + brass latches)
  - thermos_cup.glb     (base z=0, ~0.24 x 0.14 x 0.29m, forest-green thermos + tin coffee mug)
  - flashlight_90s.glb  (centered, lens -> +Y Blender / -Z Godot, chunky yellow 90s lantern)
  - cigarette_pack.glb  (base z=0, ~0.08 x 0.032 x 0.12m, cream/crimson retro pack + 2 smokes)
  - drink_bottle.glb    (base z=0, ~0.085 x 0.085 x 0.25m, amber glass bottle + cream label)

Saves assets/blender/coastline94_pack5c.blend and renders two 2x2 Cycles audit sheets.
"""

import math
import os

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

PROJECT_ROOT = r"c:\Users\mehme\OneDrive\Documents\GodotYeniDeneme\coastline-94"
BLEND_PATH = os.path.join(PROJECT_ROOT, "assets", "blender", "coastline94_pack5c.blend")
MODELS_DIR = os.path.join(PROJECT_ROOT, "assets", "models")
AUDIT_DIR = r"C:\Users\mehme\.gemini\antigravity\brain\57001c5e-58aa-4289-bbbf-5ad0682b4b35\scratch"
AUDIT_PNG_A = os.path.join(AUDIT_DIR, "blender_pack5c_audit_a.png")
AUDIT_PNG_B = os.path.join(AUDIT_DIR, "blender_pack5c_audit_b.png")


def hex_rgba(hex_str: str, alpha: float = 1.0) -> tuple[float, float, float, float]:
    h = hex_str.lstrip("#")

    def s2l(c: float) -> float:
        return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4

    return (
        s2l(int(h[0:2], 16) / 255.0),
        s2l(int(h[2:4], 16) / 255.0),
        s2l(int(h[4:6], 16) / 255.0),
        alpha,
    )


def clear_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_material(
    name: str,
    color_hex: str,
    roughness: float = 0.72,
    metallic: float = 0.0,
    emission_hex: str | None = None,
    emission_strength: float = 0.0,
) -> bpy.types.Material:
    rgba = hex_rgba(color_hex)
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Base Color"].default_value = rgba
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    if emission_hex is not None and emission_strength > 0.0:
        e_rgba = hex_rgba(emission_hex)
        if "Emission Color" in bsdf.inputs:
            bsdf.inputs["Emission Color"].default_value = e_rgba
        if "Emission Strength" in bsdf.inputs:
            bsdf.inputs["Emission Strength"].default_value = emission_strength
    mat.diffuse_color = rgba
    return mat


def create_materials() -> dict[str, bpy.types.Material]:
    return {
        "crimson": make_material("Mat_Crimson", "#B52B24", roughness=0.46, metallic=0.22),
        "crimson_dark": make_material("Mat_CrimsonDark", "#7D1E19", roughness=0.58, metallic=0.18),
        "steel_blue": make_material("Mat_SteelBlue", "#3C6178", roughness=0.52, metallic=0.38),
        "rust": make_material("Mat_RustEdge", "#8F321E", roughness=0.92, metallic=0.06),
        "brass": make_material("Mat_Brass", "#C88D2B", roughness=0.32, metallic=0.80),
        "dark_steel": make_material("Mat_DarkSteel", "#262A2E", roughness=0.54, metallic=0.62),
        "thermos_green": make_material("Mat_ThermosGreen", "#2B5B44", roughness=0.48, metallic=0.16),
        "chrome": make_material("Mat_Chrome", "#CFD3D6", roughness=0.26, metallic=0.86),
        "tin": make_material("Mat_TinMug", "#C6C4BC", roughness=0.42, metallic=0.58),
        "coffee": make_material("Mat_CoffeeLiquid", "#3B2214", roughness=0.20, metallic=0.0),
        "flash_yellow": make_material("Mat_FlashYellow", "#D9A726", roughness=0.48, metallic=0.05),
        "rubber_dark": make_material("Mat_RubberDark", "#1F2124", roughness=0.88, metallic=0.0),
        "flash_lens": make_material(
            "Mat_FlashLens",
            "#FFF4C8",
            roughness=0.16,
            metallic=0.0,
            emission_hex="#FFE29A",
            emission_strength=2.4,
        ),
        "pack_cream": make_material("Mat_PackCream", "#DDD3BE", roughness=0.82),
        "pack_red": make_material("Mat_PackRed", "#B43426", roughness=0.78),
        "cig_filter": make_material("Mat_CigFilter", "#C98B42", roughness=0.88),
        "cig_paper": make_material("Mat_CigPaper", "#ECE8DC", roughness=0.90),
        "amber_glass": make_material("Mat_AmberGlass", "#6E3514", roughness=0.24, metallic=0.08),
        "label_cream": make_material("Mat_LabelCream", "#DDD3BE", roughness=0.84),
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
        cap_mat_name: str | None = None,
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
        if cap_mat_name is None:
            self._assign_mat(faces, mat_name, smooth=False)
        else:
            side_faces = [f for f in faces if len(f.verts) == 4]
            cap_faces = [f for f in faces if len(f.verts) != 4]
            self._assign_mat(side_faces, mat_name, smooth=False)
            self._assign_mat(cap_faces, cap_mat_name, smooth=False)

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


def build_jerrycan(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    mb = MeshBuilder(
        "Jerrycan",
        [mats["crimson"], mats["crimson_dark"], mats["dark_steel"], mats["brass"]],
    )
    # Main pressed-steel tank body grounded at z=0
    mb.add_box((0.0, 0.0, 0.195), (0.165, 0.325, 0.39), "Mat_Crimson", bevel_width=0.018)
    # Stamped X-rib recess accents on both sides (slight offset prevents coplanar z-fighting)
    for sx in (-1.0, 1.0):
        mb.add_box((sx * 0.086, 0.0, 0.185), (0.012, 0.24, 0.030), "Mat_CrimsonDark", rot_euler=(0.76, 0.0, 0.0))
        mb.add_box((sx * 0.089, 0.0, 0.185), (0.012, 0.24, 0.030), "Mat_CrimsonDark", rot_euler=(-0.76, 0.0, 0.0))
    # Triple-bar top carry handle frame
    for bx in (-0.055, 0.0, 0.055):
        mb.add_box((bx, -0.04, 0.422), (0.022, 0.19, 0.024), "Mat_Crimson")
    for by in (-0.125, 0.045):
        mb.add_box((0.0, by, 0.398), (0.132, 0.024, 0.048), "Mat_Crimson")
    # Angled dark steel filler spout + brass screw cap on front top corner
    mb.add_cylinder((0.0, 0.118, 0.405), 0.030, 0.026, 0.075, 8, "Mat_DarkSteel", rot_euler=(-0.48, 0.0, 0.0))
    mb.add_cylinder((0.0, 0.138, 0.436), 0.032, 0.032, 0.024, 8, "Mat_Brass", rot_euler=(-0.48, 0.0, 0.0))
    return mb.finalize()


def build_toolbox(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    mb = MeshBuilder(
        "Toolbox",
        [mats["steel_blue"], mats["rust"], mats["brass"], mats["dark_steel"]],
    )
    # Lower steel chest grounded at z=0
    mb.add_box((0.0, 0.0, 0.075), (0.43, 0.21, 0.15), "Mat_SteelBlue", bevel_width=0.008)
    # Hip-roof upper lid slightly overlapping lower lip
    mb.add_box((0.0, 0.0, 0.175), (0.438, 0.218, 0.062), "Mat_SteelBlue", bevel_width=0.014)
    # Subtle flush rust edge wear strips on lower corners
    mb.add_box((0.205, -0.098, 0.022), (0.024, 0.020, 0.040), "Mat_RustEdge")
    mb.add_box((-0.205, 0.098, 0.158), (0.024, 0.020, 0.028), "Mat_RustEdge")
    # Two brass front latches
    for lx in (-0.125, 0.125):
        mb.add_box((lx, -0.112, 0.145), (0.034, 0.018, 0.052), "Mat_Brass")
    # Dark steel top handle brackets + grip bar
    for hx in (-0.085, 0.085):
        mb.add_box((hx, 0.0, 0.218), (0.020, 0.024, 0.038), "Mat_DarkSteel")
    mb.add_box((0.0, 0.0, 0.236), (0.19, 0.028, 0.022), "Mat_DarkSteel")
    return mb.finalize()


def build_thermos_cup(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    mb = MeshBuilder(
        "ThermosCup",
        [mats["thermos_green"], mats["chrome"], mats["tin"], mats["coffee"]],
    )
    # Retro forest-green flask grounded at z=0 on left side
    mb.add_cylinder((-0.045, 0.0, 0.015), 0.050, 0.050, 0.030, 10, "Mat_Chrome")
    mb.add_cylinder((-0.045, 0.0, 0.125), 0.049, 0.049, 0.195, 10, "Mat_ThermosGreen")
    mb.add_cylinder((-0.045, 0.0, 0.235), 0.049, 0.036, 0.032, 10, "Mat_Chrome")
    mb.add_cylinder((-0.045, 0.0, 0.270), 0.038, 0.035, 0.048, 10, "Mat_Chrome")
    # Side carry handle
    mb.add_box((-0.106, 0.0, 0.135), (0.018, 0.018, 0.125), "Mat_Chrome")
    mb.add_box((-0.092, 0.0, 0.188), (0.034, 0.018, 0.018), "Mat_Chrome")
    mb.add_box((-0.092, 0.0, 0.082), (0.034, 0.018, 0.018), "Mat_Chrome")
    # Tin mug beside thermos filled with dark coffee
    mb.add_cylinder((0.068, -0.01, 0.044), 0.040, 0.043, 0.088, 10, "Mat_TinMug")
    mb.add_cylinder((0.068, -0.01, 0.080), 0.036, 0.036, 0.016, 10, "Mat_CoffeeLiquid")
    mb.add_box((0.116, -0.01, 0.046), (0.022, 0.012, 0.056), "Mat_TinMug")
    return mb.finalize()


def build_flashlight_90s(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    # Centered around origin with bright lens pointing along +Y (Godot -Z)
    mb = MeshBuilder(
        "Flashlight90s",
        [mats["flash_yellow"], mats["rubber_dark"], mats["flash_lens"]],
    )
    # Chunky rectangular yellow lantern housing
    mb.add_box((0.0, -0.02, -0.008), (0.092, 0.165, 0.088), "Mat_FlashYellow", bevel_width=0.008)
    # Top grip handle arch
    mb.add_box((0.0, -0.02, 0.058), (0.040, 0.132, 0.024), "Mat_FlashYellow", bevel_width=0.005)
    mb.add_box((0.0, -0.072, 0.042), (0.040, 0.026, 0.032), "Mat_FlashYellow")
    mb.add_box((0.0, 0.032, 0.042), (0.040, 0.026, 0.032), "Mat_FlashYellow")
    # Dark slide switch on top front
    mb.add_box((0.0, 0.016, 0.074), (0.024, 0.034, 0.014), "Mat_RubberDark")
    # Front dark rubber bezel + warm glowing lens facing +Y
    mb.add_box((0.0, 0.076, -0.006), (0.106, 0.034, 0.102), "Mat_RubberDark", bevel_width=0.006)
    mb.add_box((0.0, 0.095, -0.006), (0.082, 0.008, 0.078), "Mat_FlashLens")
    return mb.finalize()


def build_cigarette_pack(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    mb = MeshBuilder(
        "CigarettePack",
        [mats["pack_cream"], mats["pack_red"], mats["brass"], mats["cig_filter"], mats["cig_paper"]],
    )
    # Lower cream box body grounded at z=0
    mb.add_box((0.0, 0.0, 0.044), (0.074, 0.030, 0.088), "Mat_PackCream", bevel_width=0.003)
    # Classic crimson flip-top accent & gold band
    mb.add_box((0.0, 0.0, 0.096), (0.076, 0.032, 0.024), "Mat_PackRed", bevel_width=0.002)
    mb.add_box((0.0, 0.0, 0.068), (0.077, 0.033, 0.009), "Mat_Brass")
    # Two tiny cigarettes peeking from the open pack
    for cx, cz in ((-0.016, 0.118), (0.014, 0.123)):
        mb.add_cylinder((cx, 0.0, cz), 0.0055, 0.0055, 0.026, 7, "Mat_CigFilter")
        mb.add_cylinder((cx, 0.0, cz - 0.015), 0.0053, 0.0053, 0.010, 7, "Mat_CigPaper")
    return mb.finalize()


def build_drink_bottle(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    mb = MeshBuilder(
        "DrinkBottle",
        [mats["amber_glass"], mats["label_cream"], mats["pack_red"], mats["brass"]],
    )
    # Faceted amber glass bottle grounded at z=0
    mb.add_cylinder((0.0, 0.0, 0.072), 0.038, 0.038, 0.144, 10, "Mat_AmberGlass")
    mb.add_cylinder((0.0, 0.0, 0.165), 0.038, 0.016, 0.044, 10, "Mat_AmberGlass")
    mb.add_cylinder((0.0, 0.0, 0.214), 0.016, 0.014, 0.056, 10, "Mat_AmberGlass")
    # Cream label wrap + rust stripe + gold crown cap
    mb.add_cylinder((0.0, 0.0, 0.076), 0.0395, 0.0395, 0.062, 10, "Mat_LabelCream")
    mb.add_cylinder((0.0, 0.0, 0.098), 0.0402, 0.0402, 0.012, 10, "Mat_PackRed")
    mb.add_cylinder((0.0, 0.0, 0.246), 0.0165, 0.0165, 0.012, 10, "Mat_Brass")
    return mb.finalize()


def tri_count(obj: bpy.types.Object) -> int:
    deps = bpy.context.evaluated_depsgraph_get()
    ev = obj.evaluated_get(deps)
    mesh = ev.to_mesh()
    mesh.calc_loop_triangles()
    n = len(mesh.loop_triangles)
    ev.to_mesh_clear()
    return n


def export_glb_single(obj: bpy.types.Object, filepath: str) -> None:
    os.makedirs(os.path.dirname(filepath), exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    saved_loc = obj.location.copy()
    obj.location = Vector((0.0, 0.0, 0.0))
    bpy.ops.export_scene.gltf(
        filepath=filepath,
        use_selection=True,
        export_format="GLB",
        export_apply=True,
        export_yup=True,
        export_texcoords=True,
        export_normals=True,
        export_materials="EXPORT",
    )
    obj.location = saved_loc
    print(f"[EXPORT_GLB] {filepath} tris={tri_count(obj)}")


def _stitch_2x2(tmp_paths: list[str], out_path: str, name: str) -> None:
    w, h = 640, 360
    sheet = bpy.data.images.new(name, width=w * 2, height=h * 2, alpha=False)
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
    print(f"[AUDIT_SHEET] {out_path}")


def render_audit_sheets(out_a: str, out_b: str) -> None:
    os.makedirs(AUDIT_DIR, exist_ok=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 18
    scene.cycles.use_denoising = False
    scene.render.resolution_x = 640
    scene.render.resolution_y = 360
    scene.render.image_settings.file_format = "PNG"

    world = bpy.data.worlds.new("Pack5CAuditWorld")
    scene.world = world
    world.use_nodes = True
    bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = (0.76, 0.78, 0.82, 1.0)
    bg.inputs["Strength"].default_value = 0.85

    floor_bm = bmesh.new()
    bmesh.ops.create_grid(floor_bm, x_segments=1, y_segments=1, size=40.0)
    floor_mesh = bpy.data.meshes.new("Pack5CFloor")
    floor_bm.to_mesh(floor_mesh)
    floor_bm.free()
    floor_obj = bpy.data.objects.new("Pack5CFloor", floor_mesh)
    bpy.context.collection.objects.link(floor_obj)
    floor_obj.data.materials.append(make_material("Mat_Pack5CFloor", "#7F776A", roughness=0.94))

    sun_data = bpy.data.lights.new("Pack5CSun", type="SUN")
    sun_data.energy = 3.2
    sun_data.color = (1.0, 0.94, 0.82)
    sun_obj = bpy.data.objects.new("Pack5CSun", sun_data)
    sun_obj.rotation_euler = (math.radians(48.0), math.radians(10.0), math.radians(-38.0))
    bpy.context.collection.objects.link(sun_obj)

    cam_data = bpy.data.cameras.new("Pack5CCam")
    cam_data.lens = 42.0
    cam_obj = bpy.data.objects.new("Pack5CCam", cam_data)
    bpy.context.collection.objects.link(cam_obj)
    scene.camera = cam_obj

    views_a = [
        ("jerrycan", Vector((0.55, -0.78, 0.44)), Vector((0.0, 0.0, 0.22))),
        ("toolbox", Vector((1.55, -0.75, 0.36)), Vector((1.0, 0.0, 0.12))),
        ("thermos", Vector((2.40, -0.68, 0.34)), Vector((2.0, 0.0, 0.13))),
        ("flashlight", Vector((3.34, 0.38, 0.26)), Vector((3.0, 0.0, 0.08))),
    ]
    tmp_a: list[str] = []
    for label, pos, target in views_a:
        cam_obj.location = pos
        cam_obj.rotation_euler = (target - pos).to_track_quat("-Z", "Y").to_euler()
        tmp_png = os.path.join(AUDIT_DIR, f"_tmp_pack5c_{label}.png")
        scene.render.filepath = tmp_png
        bpy.ops.render.render(write_still=True)
        tmp_a.append(tmp_png)
    _stitch_2x2(tmp_a, out_a, "Pack5CAuditSheetA")

    views_b = [
        ("cigarettes", Vector((4.22, -0.28, 0.16)), Vector((4.0, 0.0, 0.06))),
        ("bottle", Vector((5.36, -0.52, 0.24)), Vector((5.0, 0.0, 0.12))),
        ("lineup_front", Vector((2.5, -2.55, 0.85)), Vector((2.5, 0.0, 0.18))),
        ("lineup_top", Vector((2.5, -1.65, 1.55)), Vector((2.5, 0.0, 0.12))),
    ]
    tmp_b: list[str] = []
    for label, pos, target in views_b:
        cam_obj.location = pos
        cam_obj.rotation_euler = (target - pos).to_track_quat("-Z", "Y").to_euler()
        tmp_png = os.path.join(AUDIT_DIR, f"_tmp_pack5c_{label}.png")
        scene.render.filepath = tmp_png
        bpy.ops.render.render(write_still=True)
        tmp_b.append(tmp_png)
    _stitch_2x2(tmp_b, out_b, "Pack5CAuditSheetB")

    for o in (floor_obj, sun_obj, cam_obj):
        bpy.data.objects.remove(o, do_unlink=True)


def main() -> None:
    clear_scene()
    mats = create_materials()

    assets = [
        (build_jerrycan(mats), "jerrycan.glb", Vector((0.0, 0.0, 0.0))),
        (build_toolbox(mats), "toolbox.glb", Vector((1.0, 0.0, 0.0))),
        (build_thermos_cup(mats), "thermos_cup.glb", Vector((2.0, 0.0, 0.0))),
        (build_flashlight_90s(mats), "flashlight_90s.glb", Vector((3.0, 0.0, 0.06))),
        (build_cigarette_pack(mats), "cigarette_pack.glb", Vector((4.0, 0.0, 0.0))),
        (build_drink_bottle(mats), "drink_bottle.glb", Vector((5.0, 0.0, 0.0))),
    ]

    for obj, filename, showcase_loc in assets:
        export_glb_single(obj, os.path.join(MODELS_DIR, filename))
        obj.location = showcase_loc

    render_audit_sheets(AUDIT_PNG_A, AUDIT_PNG_B)

    os.makedirs(os.path.dirname(BLEND_PATH), exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=BLEND_PATH)
    print(f"[BLEND_SAVED] {BLEND_PATH}")


if __name__ == "__main__":
    main()
