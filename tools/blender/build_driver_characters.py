"""
Coastline '94 — Blender 5.3.1 Stylized 1990s Driver Characters

Coordinate Axis Convention (matching build_env_timber_ridge.py & Godot 4.8 glTF Y-up):
  - Blender +X  -> Godot +X  (right shoulder/leg at +X, left at -X)
  - Blender +Y  -> Godot -Z  (FORWARD: chest, sunglasses, cap visor, boot toes face +Y!)
  - Blender +Z  -> Godot +Y  (UP: grounded cleanly at z=0.0, standing height ~1.72 m)

Joint-Pivoted 10-Part Hierarchy (no armature needed; clean procedural Godot animation):
  - Torso    : origin at hips        ( 0.000, 0.0, 0.82)
  - Head     : origin at neck base   ( 0.000, 0.0, 1.34)
  - ArmL     : origin at L shoulder  (-0.235, 0.0, 1.28)  (upper arm, L1 = 0.26 along -Z)
    - ForearmL : child at L elbow    ( 0.000, 0.0, -0.26) (forearm + cuff + hand, palm at -0.255)
  - ArmR     : origin at R shoulder  (+0.235, 0.0, 1.28)  (upper arm, L1 = 0.26 along -Z)
    - ForearmR : child at R elbow    ( 0.000, 0.0, -0.26) (forearm + cuff + hand, palm at -0.255)
  - LegL     : origin at L hip       (-0.105, 0.0, 0.80)  (thigh + knee cap, L1 = 0.36 along -Z)
    - ShinL    : child at L knee     ( 0.000, 0.0, -0.36) (shin + ankle + boot, sole at -0.44)
  - LegR     : origin at R hip       (+0.105, 0.0, 0.80)  (thigh + knee cap, L1 = 0.36 along -Z)
    - ShinR    : child at R knee     ( 0.000, 0.0, -0.36) (shin + ankle + boot, sole at -0.44)

Material Contract:
  - Strictly 1 flat-shaded vertex-colored material ("Mat_DriverBody", COLOR_0).

Exports 4 .glb files into assets/models/:
  - driver_leather.glb
  - driver_denim.glb
  - driver_flannel.glb
  - driver_windbreaker.glb

Saves assets/blender/coastline94_driver_characters.blend and renders a Cycles audit sheet.
"""

from __future__ import annotations

import math
import os

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

PROJECT_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
BLEND_PATH = os.path.join(PROJECT_ROOT, "assets", "blender", "coastline94_driver_characters.blend")
MODELS_DIR = os.path.join(PROJECT_ROOT, "assets", "models")
AUDIT_SHEET = os.environ.get(
    "DRIVER_AUDIT_SHEET",
    r"C:\Users\SUHABAYAR\.gemini\antigravity\brain\b0b62916-2293-4f6c-85fb-2b601e175161\scratch\driver_chars_audit.png",
)

COLOR_ATTR_NAME = "Col"
MAT_NAME = "Mat_DriverBody"


def srgb_to_linear(c: float) -> float:
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def hex_rgba(hex_str: str, alpha: float = 1.0) -> tuple[float, float, float, float]:
    h = hex_str.lstrip("#")
    return (
        srgb_to_linear(int(h[0:2], 16) / 255.0),
        srgb_to_linear(int(h[2:4], 16) / 255.0),
        srgb_to_linear(int(h[4:6], 16) / 255.0),
        alpha,
    )


def scale_rgb(rgba: tuple[float, float, float, float], factor: float) -> tuple[float, float, float, float]:
    return (
        max(0.0, min(1.0, rgba[0] * factor)),
        max(0.0, min(1.0, rgba[1] * factor)),
        max(0.0, min(1.0, rgba[2] * factor)),
        rgba[3],
    )


def clear_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_driver_material() -> bpy.types.Material:
    mat = bpy.data.materials.new(name=MAT_NAME)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()

    out = nt.nodes.new("ShaderNodeOutputMaterial")
    out.location = (400, 0)

    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.location = (80, 0)
    bsdf.inputs["Roughness"].default_value = 0.86
    bsdf.inputs["Metallic"].default_value = 0.0
    if "Specular IOR Level" in bsdf.inputs:
        bsdf.inputs["Specular IOR Level"].default_value = 0.22

    vcol = nt.nodes.new("ShaderNodeVertexColor")
    vcol.layer_name = COLOR_ATTR_NAME
    vcol.location = (-240, 0)

    nt.links.new(vcol.outputs["Color"], bsdf.inputs["Base Color"])
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    mat.diffuse_color = (0.76, 0.72, 0.66, 1.0)
    return mat


class PartBuilder:
    """Builds a single flat-shaded, vertex-colored mesh part around local origin (0,0,0)."""

    def __init__(self) -> None:
        self.bm = bmesh.new()
        self.col_layer = self.bm.loops.layers.color.new(COLOR_ATTR_NAME)

    def _paint_faces(self, faces: list[bmesh.types.BMFace], rgba: tuple[float, float, float, float]) -> None:
        # Subtle top-down facet shading for crisp low-poly readability
        for f in faces:
            f.smooth = False
            n = f.normal
            shade = 1.0 + n.z * 0.08 + n.y * 0.03
            c = scale_rgb(rgba, shade)
            for loop in f.loops:
                loop[self.col_layer] = c

    def add_box(
        self,
        size: tuple[float, float, float],
        center: tuple[float, float, float],
        rgba: tuple[float, float, float, float],
        rot_deg: tuple[float, float, float] = (0.0, 0.0, 0.0),
        top_scale: tuple[float, float] = (1.0, 1.0),
    ) -> None:
        ret = bmesh.ops.create_cube(self.bm, size=1.0)
        verts = ret["verts"]
        for v in verts:
            sx, sy = size[0], size[1]
            if v.co.z > 0.0:
                sx *= top_scale[0]
                sy *= top_scale[1]
            v.co = Vector((v.co.x * sx, v.co.y * sy, v.co.z * size[2]))
        mat = Euler(tuple(math.radians(a) for a in rot_deg), "XYZ").to_matrix().to_4x4()
        mat.translation = Vector(center)
        bmesh.ops.transform(self.bm, matrix=mat, verts=verts)
        faces = list({f for v in verts for f in v.link_faces})
        self.bm.normal_update()
        self._paint_faces(faces, rgba)

    def add_cyl(
        self,
        r_bot: float,
        r_top: float,
        depth: float,
        center: tuple[float, float, float],
        rgba: tuple[float, float, float, float],
        segs: int = 8,
        rot_deg: tuple[float, float, float] = (0.0, 0.0, 0.0),
        squash_y: float = 1.0,
    ) -> None:
        ret = bmesh.ops.create_cone(
            self.bm,
            cap_ends=True,
            cap_tris=False,
            segments=segs,
            radius1=r_bot,
            radius2=r_top,
            depth=depth,
        )
        verts = ret["verts"]
        if abs(squash_y - 1.0) > 1e-4:
            for v in verts:
                v.co.y *= squash_y
        mat = Euler(tuple(math.radians(a) for a in rot_deg), "XYZ").to_matrix().to_4x4()
        mat.translation = Vector(center)
        bmesh.ops.transform(self.bm, matrix=mat, verts=verts)
        faces = list({f for v in verts for f in v.link_faces})
        self.bm.normal_update()
        self._paint_faces(faces, rgba)

    def add_ico(
        self,
        radius: tuple[float, float, float],
        center: tuple[float, float, float],
        rgba: tuple[float, float, float, float],
        subdivisions: int = 1,
    ) -> None:
        ret = bmesh.ops.create_icosphere(self.bm, subdivisions=subdivisions, radius=1.0)
        verts = ret["verts"]
        for v in verts:
            v.co = Vector((v.co.x * radius[0], v.co.y * radius[1], v.co.z * radius[2])) + Vector(center)
        faces = list({f for v in verts for f in v.link_faces})
        self.bm.normal_update()
        self._paint_faces(faces, rgba)

    def finish(self, name: str, location: tuple[float, float, float], mat: bpy.types.Material, parent: bpy.types.Object) -> bpy.types.Object:
        bmesh.ops.recalc_face_normals(self.bm, faces=self.bm.faces)
        mesh = bpy.data.meshes.new(name + "_Mesh")
        self.bm.to_mesh(mesh)
        self.bm.free()
        mesh.materials.append(mat)
        obj = bpy.data.objects.new(name, mesh)
        obj.location = Vector(location)
        obj.parent = parent
        bpy.context.collection.objects.link(obj)
        return obj


def build_driver_variant(spec: dict, mat: bpy.types.Material, offset_x: float = 0.0) -> bpy.types.Object:
    root_name = spec["id"]
    root = bpy.data.objects.new(root_name, None)
    root.empty_display_size = 0.25
    root.location = Vector((offset_x, 0.0, 0.0))
    bpy.context.collection.objects.link(root)

    skin = hex_rgba(spec["skin"])
    jacket = hex_rgba(spec["jacket"])
    jacket_trim = hex_rgba(spec["jacket_trim"])
    shirt = hex_rgba(spec["shirt"])
    pants = hex_rgba(spec["pants"])
    boots = hex_rgba(spec["boots"])
    sole = hex_rgba(spec["sole"])
    belt = hex_rgba(spec["belt"])
    hair = hex_rgba(spec["hair"])
    hat = hex_rgba(spec["hat"])
    hat_accent = hex_rgba(spec["hat_accent"])
    shades = hex_rgba(spec["shades"])

    # --- 1. TORSO (origin at hips: 0, 0, 0.82) ---
    t = PartBuilder()
    # Pelvis / waist block
    t.add_box((0.31, 0.20, 0.14), (0.0, 0.0, 0.00), pants, top_scale=(0.98, 0.96))
    # Belt + brass buckle facing +Y
    t.add_box((0.322, 0.212, 0.042), (0.0, 0.0, 0.075), belt)
    t.add_box((0.062, 0.025, 0.048), (0.0, 0.106, 0.075), hex_rgba("#D6A84E"))
    # Jacket body (tapered up to broad 90s shoulders)
    t.add_box((0.33, 0.21, 0.43), (0.0, 0.0, 0.30), jacket, top_scale=(1.22, 1.06))
    # Chest colorblock stripe for windbreaker variant
    if spec.get("colorblock"):
        t.add_box((0.388, 0.228, 0.13), (0.0, 0.002, 0.35), jacket_trim, top_scale=(1.04, 1.02))
        t.add_box((0.355, 0.222, 0.05), (0.0, 0.004, 0.27), hex_rgba(spec["stripe2"]))
    # Front jacket opening showing shirt V-neck (+Y front!)
    t.add_box((0.105, 0.036, 0.36), (0.0, 0.106, 0.33), shirt, top_scale=(1.18, 1.0))
    # Jacket lapels / trim / zipper
    for sx in (-1.0, 1.0):
        t.add_box((0.048, 0.036, 0.38), (sx * 0.068, 0.108, 0.31), jacket_trim)
        # Chest pocket flap
        if spec.get("style") in ("denim", "flannel"):
            t.add_box((0.095, 0.022, 0.068), (sx * 0.115, 0.114, 0.36), scale_rgb(jacket, 0.88))
    # Flannel plaid horizontal chest bands
    if spec.get("style") == "flannel":
        t.add_box((0.382, 0.224, 0.055), (0.0, 0.0, 0.38), jacket_trim)
        t.add_box((0.355, 0.218, 0.055), (0.0, 0.0, 0.21), jacket_trim)
    # Collar / sherpa collar
    t.add_box((0.26, 0.20, 0.065), (0.0, -0.012, 0.515), jacket_trim, top_scale=(1.08, 1.02))
    # Waist hem ribbing
    t.add_box((0.34, 0.22, 0.048), (0.0, 0.0, 0.105), scale_rgb(jacket, 0.78))
    # Upper back yoke subtle depth
    t.add_box((0.37, 0.04, 0.12), (0.0, -0.105, 0.43), scale_rgb(jacket, 0.90))
    t.finish("Torso", (0.0, 0.0, 0.82), mat, root)

    # --- 2. HEAD (origin at neck base: 0, 0, 1.34) ---
    h = PartBuilder()
    # Neck
    h.add_cyl(0.062, 0.058, 0.09, (0.0, 0.0, 0.035), scale_rgb(skin, 0.92), segs=7)
    # Stylized sculpted faceless head
    h.add_ico((0.112, 0.118, 0.132), (0.0, 0.008, 0.175), skin, subdivisions=1)
    # Slight nose ridge pointing +Y
    h.add_box((0.036, 0.042, 0.052), (0.0, 0.115, 0.158), scale_rgb(skin, 0.96), rot_deg=(-12.0, 0.0, 0.0))
    # Ears
    for sx in (-1.0, 1.0):
        h.add_box((0.026, 0.044, 0.058), (sx * 0.112, -0.005, 0.165), scale_rgb(skin, 0.90))
    # Classic 90s dark sunglasses / visor brow facing +Y
    h.add_box((0.184, 0.036, 0.048), (0.0, 0.102, 0.194), shades)
    h.add_box((0.205, 0.022, 0.016), (0.0, 0.098, 0.212), hex_rgba("#242220"))
    # Side arms of sunglasses
    for sx in (-1.0, 1.0):
        h.add_box((0.014, 0.105, 0.016), (sx * 0.100, 0.048, 0.200), hex_rgba("#242220"))

    head_style = spec["hat_style"]
    if head_style == "swept_hair":
        # Full swept warm-brown hair cap (no hat)
        h.add_ico((0.122, 0.130, 0.092), (0.0, -0.012, 0.252), hair, subdivisions=1)
        h.add_box((0.215, 0.120, 0.115), (0.0, -0.068, 0.195), hair)
        h.add_box((0.180, 0.100, 0.058), (0.0, 0.055, 0.278), scale_rgb(hair, 1.08), rot_deg=(14.0, 0.0, 0.0))
        # Sideburns
        for sx in (-1.0, 1.0):
            h.add_box((0.030, 0.055, 0.075), (sx * 0.106, 0.018, 0.195), hair)
    elif head_style == "trucker_cap":
        # Hair underneath sides/back
        h.add_box((0.220, 0.110, 0.085), (0.0, -0.068, 0.185), hair)
        # Crown (front cream panel + crimson back)
        h.add_cyl(0.118, 0.098, 0.105, (0.0, -0.008, 0.268), hat, segs=8, squash_y=1.08)
        h.add_box((0.155, 0.075, 0.095), (0.0, 0.058, 0.268), hat_accent, top_scale=(0.88, 0.90))
        # Curved cap visor pointing FORWARD (+Y!)
        h.add_box((0.185, 0.145, 0.020), (0.0, 0.128, 0.224), hat, rot_deg=(8.0, 0.0, 0.0), top_scale=(0.92, 1.0))
        h.add_box((0.026, 0.026, 0.018), (0.0, -0.008, 0.324), hat_accent)
    elif head_style == "beanie":
        # Hair peeking at neck
        h.add_box((0.210, 0.090, 0.065), (0.0, -0.072, 0.175), hair)
        # Folded cuff knit beanie
        h.add_cyl(0.124, 0.122, 0.068, (0.0, -0.006, 0.242), hat_accent, segs=8, squash_y=1.06)
        h.add_ico((0.120, 0.126, 0.105), (0.0, -0.014, 0.285), hat, subdivisions=1)
        h.add_ico((0.036, 0.036, 0.036), (0.0, -0.032, 0.382), hat_accent, subdivisions=1)
    elif head_style == "bucket_hat":
        # Hair peeking below brim
        h.add_box((0.212, 0.095, 0.065), (0.0, -0.068, 0.178), hair)
        # Sloped wide bucket brim (all-around) + flat crown + band
        h.add_cyl(0.188, 0.128, 0.048, (0.0, 0.002, 0.236), hat, segs=10, squash_y=1.04)
        h.add_cyl(0.126, 0.118, 0.028, (0.0, -0.004, 0.262), hat_accent, segs=10, squash_y=1.04)
        h.add_cyl(0.118, 0.096, 0.088, (0.0, -0.004, 0.308), hat, segs=10, squash_y=1.04)

    h.finish("Head", (0.0, 0.0, 1.34), mat, root)

    # --- 3. ARMS (origins at shoulders: +-0.235, 0.0, 1.28; split at elbow z=-0.26) ---
    for side_label, forearm_label, sx in (("ArmL", "ForearmL", -1.0), ("ArmR", "ForearmR", 1.0)):
        sleeve_col = jacket
        cuff_col = scale_rgb(jacket, 0.80) if spec.get("style") != "windbreaker" else jacket_trim
        forearm_col = sleeve_col if spec.get("style") != "flannel" else scale_rgb(jacket, 0.92)

        # Upper arm (L1 = 0.26 along -Z)
        a = PartBuilder()
        a.add_ico((0.074, 0.074, 0.074), (0.0, 0.0, -0.01), sleeve_col, subdivisions=1)
        a.add_cyl(0.056, 0.068, 0.26, (0.0, 0.0, -0.13), sleeve_col, segs=7)
        a.add_ico((0.056, 0.056, 0.056), (0.0, 0.0, -0.26), sleeve_col, subdivisions=1)
        arm_obj = a.finish(side_label, (sx * 0.235, 0.0, 1.28), mat, root)

        # Child forearm + cuff + hand (origin at elbow (0, 0, -0.26), palm center at -0.255)
        fa = PartBuilder()
        fa.add_ico((0.054, 0.054, 0.054), (0.0, 0.0, 0.0), forearm_col, subdivisions=1)
        fa.add_cyl(0.048, 0.056, 0.20, (0.0, 0.0, -0.10), forearm_col, segs=7)
        fa.add_cyl(0.050, 0.052, 0.042, (0.0, 0.0, -0.20), cuff_col, segs=7)
        fa.add_box((0.068, 0.056, 0.090), (0.0, 0.004, -0.255), skin, top_scale=(0.94, 0.90))
        fa.finish(forearm_label, (0.0, 0.0, -0.26), mat, arm_obj)

    # --- 4. LEGS (origins at hips: +-0.105, 0.0, 0.80; split at knee z=-0.36) ---
    for side_label, shin_label, sx in (("LegL", "ShinL", -1.0), ("LegR", "ShinR", 1.0)):
        # Upper thigh (L1 = 0.36 along -Z)
        lg = PartBuilder()
        lg.add_ico((0.082, 0.086, 0.080), (0.0, 0.0, -0.01), pants, subdivisions=1)
        lg.add_cyl(0.074, 0.088, 0.36, (0.0, 0.0, -0.175), pants, segs=7, squash_y=1.08)
        lg.add_ico((0.073, 0.078, 0.073), (0.0, 0.006, -0.355), scale_rgb(pants, 0.96), subdivisions=1)
        leg_obj = lg.finish(side_label, (sx * 0.105, 0.0, 0.80), mat, root)

        # Child shin + ankle + boot + flat sole (origin at knee (0, 0, -0.36), sole bottom at -0.44 -> world z=0.0)
        sh = PartBuilder()
        sh.add_ico((0.070, 0.074, 0.070), (0.0, 0.004, 0.0), scale_rgb(pants, 0.95), subdivisions=1)
        sh.add_cyl(0.062, 0.073, 0.33, (0.0, -0.004, -0.16), pants, segs=7, squash_y=1.06)
        sh.add_box((0.118, 0.140, 0.085), (0.0, 0.010, -0.350), boots)
        sh.add_box((0.122, 0.245, 0.072), (0.0, 0.058, -0.388), boots, top_scale=(0.94, 0.92))
        sh.add_box((0.126, 0.254, 0.024), (0.0, 0.058, -0.428), sole)
        sh.finish(shin_label, (0.0, 0.0, -0.36), mat, leg_obj)

    return root


VARIANTS = [
    {
        "id": "driver_leather",
        "style": "leather",
        "hat_style": "swept_hair",
        "skin": "#DFB08A",
        "jacket": "#4A3123",
        "jacket_trim": "#2D1E16",
        "shirt": "#EFE6D2",
        "pants": "#2B3C52",
        "boots": "#7E4E2E",
        "sole": "#25201D",
        "belt": "#2B1E17",
        "hair": "#4B301E",
        "hat": "#4B301E",
        "hat_accent": "#2D1E16",
        "shades": "#181A1D",
    },
    {
        "id": "driver_denim",
        "style": "denim",
        "hat_style": "trucker_cap",
        "skin": "#E6BD99",
        "jacket": "#3D6287",
        "jacket_trim": "#EDE5D2",
        "shirt": "#D9A336",
        "pants": "#B49B74",
        "boots": "#EFECE5",
        "sole": "#2C4261",
        "belt": "#593924",
        "hair": "#694127",
        "hat": "#B2352C",
        "hat_accent": "#F2EBDD",
        "shades": "#1E1F22",
    },
    {
        "id": "driver_flannel",
        "style": "flannel",
        "hat_style": "beanie",
        "skin": "#D6A17B",
        "jacket": "#9E3B2B",
        "jacket_trim": "#264336",
        "shirt": "#DDD3BF",
        "pants": "#4A5259",
        "boots": "#5E3B25",
        "sole": "#221E1B",
        "belt": "#36251B",
        "hair": "#3A281E",
        "hat": "#2A5440",
        "hat_accent": "#1E3B2D",
        "shades": "#191B1E",
    },
    {
        "id": "driver_windbreaker",
        "style": "windbreaker",
        "hat_style": "bucket_hat",
        "colorblock": True,
        "stripe2": "#ECE5D4",
        "skin": "#CFA07E",
        "jacket": "#247A7D",
        "jacket_trim": "#6E3A64",
        "shirt": "#ECE5D4",
        "pants": "#2E3238",
        "boots": "#EAE8E2",
        "sole": "#247A7D",
        "belt": "#23262B",
        "hair": "#2E221B",
        "hat": "#C2AE86",
        "hat_accent": "#247A7D",
        "shades": "#15171A",
    },
]


def _select_hierarchy(obj: bpy.types.Object) -> None:
    obj.select_set(True)
    for child in obj.children:
        _select_hierarchy(child)


def export_variant(root: bpy.types.Object, filepath: str) -> None:
    bpy.ops.object.select_all(action="DESELECT")
    orig_loc = root.location.copy()
    root.location = Vector((0.0, 0.0, 0.0))
    _select_hierarchy(root)
    bpy.context.view_layer.objects.active = root
    bpy.ops.export_scene.gltf(
        filepath=filepath,
        export_format="GLB",
        use_selection=True,
        export_apply=False,
        export_yup=True,
        export_materials="EXPORT",
        export_vertex_color="MATERIAL",
    )
    root.location = orig_loc


def render_audit_sheet(roots: list[bpy.types.Object]) -> None:
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 24
    scene.cycles.use_denoising = False
    scene.render.resolution_x = 1280
    scene.render.resolution_y = 720
    scene.render.image_settings.file_format = "PNG"
    scene.render.filepath = AUDIT_SHEET

    # Neutral bright studio floor
    bpy.ops.mesh.primitive_plane_add(size=14.0, location=(0.0, 0.0, 0.0))
    floor = bpy.context.active_object
    fmat = bpy.data.materials.new("StudioFloor")
    fmat.use_nodes = True
    fmat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.30, 0.32, 0.35, 1.0)
    fmat.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.92
    floor.data.materials.append(fmat)

    # World sky
    world = bpy.data.worlds.new("StudioWorld")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = (0.72, 0.78, 0.86, 1.0)
    bg.inputs["Strength"].default_value = 0.85

    # Key sun + fill light (characters face +Y, so camera & key sit at +Y!)
    sun_data = bpy.data.lights.new("KeySun", type="SUN")
    sun_data.energy = 3.2
    sun_obj = bpy.data.objects.new("KeySun", sun_data)
    sun_obj.rotation_euler = Euler((math.radians(52), math.radians(15), math.radians(145)), "XYZ")
    bpy.context.collection.objects.link(sun_obj)

    fill_data = bpy.data.lights.new("FillArea", type="AREA")
    fill_data.energy = 120.0
    fill_data.size = 4.0
    fill_obj = bpy.data.objects.new("FillArea", fill_data)
    fill_obj.location = Vector((-3.2, 3.8, 2.2))
    fill_obj.rotation_euler = Euler((math.radians(-115), 0.0, math.radians(-140)), "XYZ")
    bpy.context.collection.objects.link(fill_obj)

    # Camera placed at +Y looking back toward 0, 0, 0.90 (front 3/4 view of all 4 characters!)
    cam_data = bpy.data.cameras.new("AuditCam")
    cam_data.lens = 42.0
    cam_obj = bpy.data.objects.new("AuditCam", cam_data)
    cam_obj.location = Vector((0.8, 5.1, 1.25))
    direction = Vector((0.0, 0.0, 0.92)) - cam_obj.location
    cam_obj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    bpy.context.collection.objects.link(cam_obj)
    scene.camera = cam_obj

    bpy.ops.render.render(write_still=True)


def main() -> None:
    clear_scene()
    os.makedirs(MODELS_DIR, exist_ok=True)
    os.makedirs(os.path.dirname(BLEND_PATH), exist_ok=True)
    os.makedirs(os.path.dirname(AUDIT_SHEET), exist_ok=True)

    mat = make_driver_material()
    roots: list[bpy.types.Object] = []
    spacing = 1.05
    start_x = -spacing * (len(VARIANTS) - 1) * 0.5
    for idx, spec in enumerate(VARIANTS):
        root = build_driver_variant(spec, mat, offset_x=start_x + idx * spacing)
        roots.append(root)
        out_path = os.path.join(MODELS_DIR, f"{spec['id']}.glb")
        export_variant(root, out_path)
        print(f"EXPORTED: {out_path}")

    bpy.ops.wm.save_as_mainfile(filepath=BLEND_PATH)
    print(f"SAVED_BLEND: {BLEND_PATH}")
    render_audit_sheet(roots)
    print(f"RENDERED_AUDIT: {AUDIT_SHEET}")


if __name__ == "__main__":
    main()
