"""
Coastline '94 — Blender 5.3.1 Timber Ridge Highway Assets (Pack 18A)

Coordinate Axis Convention (matching build_env_biome_rocks.py & grand_tour_world.gd):
  - Blender +X  -> Godot +X  (cross-road / width)
  - Blender +Y  -> Godot -Z  (road tangent; wall & bridge span along Blender Y)
  - Blender -Y  -> Godot +Z  (building/prop FRONT faces Blender -Y)
  - Blender +Z  -> Godot +Y  (height; grounded at z=0 with buried root skirts in -Z)

Material & Draw-Call Contract:
  - Body surfaces: strictly 1 vertex-colored material ("Mat_TimberRidgeBody", COLOR_0).
  - Emissive windows/lantern glass (ONLY on house and teahouse): separate material named
    "Mat_WarmWindow" (warm soft cream-amber albedo so Godot drives emission at dusk/night).

Exports 6 flat-shaded low-poly glTF 2.0 (.glb) assets into assets/models/:
  1. env_house_highland_timber.glb  (~260-380 tris, 2 mats: body + Mat_WarmWindow)
  2. env_roadside_teahouse.glb      (~280-380 tris, 2 mats: body + Mat_WarmWindow)
  3. env_stone_spring.glb           (~140-210 tris, 1 mat)
  4. env_pass_summit_arch.glb       (~200-300 tris, 1 mat)
  5. env_stone_arch_bridge.glb      (~300-420 tris, 1 mat)
  6. env_mossy_retaining_wall.glb   (~90-140 tris, 1 mat)

Saves assets/blender/coastline94_env_timber_ridge.blend and renders 2 Cycles audit contact sheets.
"""

from __future__ import annotations

import json
import math
import os
import random
import struct

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

PROJECT_ROOT = r"c:\Users\mehme\OneDrive\Documents\GodotYeniDeneme\coastline-94"
BLEND_PATH = os.path.join(PROJECT_ROOT, "assets", "blender", "coastline94_env_timber_ridge.blend")
MODELS_DIR = os.path.join(PROJECT_ROOT, "assets", "models")
AUDIT_DIR = r"C:\Users\mehme\.gemini\antigravity\brain\ebdd91de-493c-4aef-bc58-1a089418dcfd"
AUDIT_SHEET_1 = os.path.join(AUDIT_DIR, "audit_timber_ridge_buildings.png")
AUDIT_SHEET_2 = os.path.join(AUDIT_DIR, "audit_timber_ridge_landmarks.png")

COLOR_ATTR_NAME = "Col"
BODY_MAT_NAME = "Mat_TimberRidgeBody"
WINDOW_MAT_NAME = "Mat_WarmWindow"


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


def mix_rgba(
    a: tuple[float, float, float, float],
    b: tuple[float, float, float, float],
    t: float,
) -> tuple[float, float, float, float]:
    t = max(0.0, min(1.0, t))
    return (
        a[0] + (b[0] - a[0]) * t,
        a[1] + (b[1] - a[1]) * t,
        a[2] + (b[2] - a[2]) * t,
        a[3] + (b[3] - a[3]) * t,
    )


def clear_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_vertex_color_material(name: str = BODY_MAT_NAME, roughness: float = 0.88) -> bpy.types.Material:
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()

    out = nt.nodes.new("ShaderNodeOutputMaterial")
    out.location = (400, 0)

    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.location = (80, 0)
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = 0.0
    if "Specular IOR Level" in bsdf.inputs:
        bsdf.inputs["Specular IOR Level"].default_value = 0.25

    vcol = nt.nodes.new("ShaderNodeVertexColor")
    vcol.layer_name = COLOR_ATTR_NAME
    vcol.location = (-240, 0)

    nt.links.new(vcol.outputs["Color"], bsdf.inputs["Base Color"])
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    mat.diffuse_color = (0.76, 0.72, 0.66, 1.0)
    return mat


def make_warm_window_material(name: str = WINDOW_MAT_NAME) -> bpy.types.Material:
    """Warm soft cream-amber window/lantern material driven by Godot set_night_window_factor()."""
    rgba = hex_rgba("#FFD996")
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()

    out = nt.nodes.new("ShaderNodeOutputMaterial")
    out.location = (360, 0)

    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.location = (60, 0)
    bsdf.inputs["Base Color"].default_value = rgba
    bsdf.inputs["Roughness"].default_value = 0.30
    bsdf.inputs["Metallic"].default_value = 0.0
    if "Emission Color" in bsdf.inputs:
        bsdf.inputs["Emission Color"].default_value = hex_rgba("#FFB85C")
    if "Emission Strength" in bsdf.inputs:
        bsdf.inputs["Emission Strength"].default_value = 0.35

    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    mat.diffuse_color = rgba
    return mat


def make_solid_material(name: str, color_hex: str, roughness: float = 0.90) -> bpy.types.Material:
    rgba = hex_rgba(color_hex)
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Base Color"].default_value = rgba
    bsdf.inputs["Roughness"].default_value = roughness
    mat.diffuse_color = rgba
    return mat


class TimberRidgeBuilder:
    """Flat-shaded low-poly bmesh builder supporting 1 vertex-color body mat + optional Mat_WarmWindow."""

    def __init__(
        self,
        name: str,
        body_mat: bpy.types.Material,
        window_mat: bpy.types.Material | None = None,
    ) -> None:
        self.name = name
        self.materials: list[bpy.types.Material] = [body_mat]
        if window_mat is not None:
            self.materials.append(window_mat)
        self.window_slot = 1 if window_mat is not None else 0
        self.bm = bmesh.new()
        self.color_layer = self.bm.loops.layers.color.new(COLOR_ATTR_NAME)

    def _paint(self, faces: list[bmesh.types.BMFace], rgba, mat_idx: int = 0) -> None:
        for f in faces:
            if not f.is_valid:
                continue
            f.material_index = mat_idx
            f.smooth = False
            for loop in f.loops:
                loop[self.color_layer] = rgba

    def add_quad(
        self,
        v0: tuple[float, float, float],
        v1: tuple[float, float, float],
        v2: tuple[float, float, float],
        v3: tuple[float, float, float],
        rgba: tuple[float, float, float, float],
        mat_idx: int = 0,
    ) -> bmesh.types.BMFace:
        vs = [self.bm.verts.new(v) for v in (v0, v1, v2, v3)]
        f = self.bm.faces.new(vs)
        self._paint([f], rgba, mat_idx=mat_idx)
        return f

    def add_tri(
        self,
        v0: tuple[float, float, float],
        v1: tuple[float, float, float],
        v2: tuple[float, float, float],
        rgba: tuple[float, float, float, float],
        mat_idx: int = 0,
    ) -> bmesh.types.BMFace:
        vs = [self.bm.verts.new(v) for v in (v0, v1, v2)]
        f = self.bm.faces.new(vs)
        self._paint([f], rgba, mat_idx=mat_idx)
        return f

    def add_box(
        self,
        center: tuple[float, float, float],
        size: tuple[float, float, float],
        rgba: tuple[float, float, float, float],
        rot_euler: tuple[float, float, float] = (0.0, 0.0, 0.0),
        top_rgba: tuple[float, float, float, float] | None = None,
        bottom_rgba: tuple[float, float, float, float] | None = None,
        skip_bottom: bool = False,
        skip_top: bool = False,
        shade_jitter: float = 0.0,
        seed: int = 0,
        mat_idx: int = 0,
    ) -> list[bmesh.types.BMFace]:
        rot = Euler(rot_euler, "XYZ").to_matrix().to_4x4()
        mat = Matrix.Translation(Vector(center)) @ rot @ Matrix.Diagonal((size[0], size[1], size[2], 1.0))
        res = bmesh.ops.create_cube(self.bm, size=1.0, matrix=mat)
        faces = list({f for v in res["verts"] for f in v.link_faces})
        rng = random.Random(seed)
        kept = []
        to_del = []
        for f in faces:
            f.normal_update()
            if skip_bottom and f.normal.z < -0.75:
                to_del.append(f)
                continue
            if skip_top and f.normal.z > 0.75:
                to_del.append(f)
                continue
            c = rgba
            if top_rgba is not None and f.normal.z > 0.65:
                c = top_rgba
            elif bottom_rgba is not None and f.normal.z < -0.65:
                c = bottom_rgba
            if shade_jitter > 0.0 and mat_idx == 0:
                c = scale_rgb(c, 1.0 + rng.uniform(-shade_jitter, shade_jitter))
            self._paint([f], c, mat_idx=mat_idx)
            kept.append(f)
        if to_del:
            bmesh.ops.delete(self.bm, geom=to_del, context="FACES")
        return kept

    def add_tapered_box(
        self,
        center_xy: tuple[float, float],
        z_bot: float,
        z_top: float,
        size_bot: tuple[float, float],
        size_top: tuple[float, float],
        rgba: tuple[float, float, float, float],
        top_rgba: tuple[float, float, float, float] | None = None,
        bottom_rgba: tuple[float, float, float, float] | None = None,
        cap_bottom: bool = False,
        cap_top: bool = True,
        shade_jitter: float = 0.0,
        seed: int = 0,
        mat_idx: int = 0,
        normal_color_fn=None,
    ) -> list[bmesh.types.BMFace]:
        cx, cy = center_xy
        bx, by = size_bot[0] * 0.5, size_bot[1] * 0.5
        tx, ty = size_top[0] * 0.5, size_top[1] * 0.5
        bot_v = [
            self.bm.verts.new((cx - bx, cy - by, z_bot)),
            self.bm.verts.new((cx + bx, cy - by, z_bot)),
            self.bm.verts.new((cx + bx, cy + by, z_bot)),
            self.bm.verts.new((cx - bx, cy + by, z_bot)),
        ]
        top_v = [
            self.bm.verts.new((cx - tx, cy - ty, z_top)),
            self.bm.verts.new((cx + tx, cy - ty, z_top)),
            self.bm.verts.new((cx + tx, cy + ty, z_top)),
            self.bm.verts.new((cx - tx, cy + ty, z_top)),
        ]
        faces = []
        for i in range(4):
            j = (i + 1) % 4
            faces.append(self.bm.faces.new((bot_v[i], bot_v[j], top_v[j], top_v[i])))
        if cap_top:
            faces.append(self.bm.faces.new(top_v))
        if cap_bottom:
            faces.append(self.bm.faces.new(list(reversed(bot_v))))

        rng = random.Random(seed)
        for f in faces:
            f.normal_update()
            c = rgba
            if top_rgba is not None and f.normal.z > 0.55:
                c = top_rgba
            elif bottom_rgba is not None and f.normal.z < -0.55:
                c = bottom_rgba
            if normal_color_fn is not None:
                c = normal_color_fn(f, f.calc_center_median(), f.normal, c)
            if shade_jitter > 0.0 and mat_idx == 0:
                c = scale_rgb(c, 1.0 + rng.uniform(-shade_jitter, shade_jitter))
            self._paint([f], c, mat_idx=mat_idx)
        return faces

    def add_prism_beam(
        self,
        p0: tuple[float, float, float],
        p1: tuple[float, float, float],
        half_w: float,
        half_h: float,
        rgba: tuple[float, float, float, float],
        top_rgba: tuple[float, float, float, float] | None = None,
        bottom_rgba: tuple[float, float, float, float] | None = None,
        cap_ends: bool = False,
        shade_jitter: float = 0.0,
        seed: int = 0,
        mat_idx: int = 0,
    ) -> list[bmesh.types.BMFace]:
        v0 = Vector(p0)
        v1 = Vector(p1)
        fwd = (v1 - v0).normalized()
        up_ref = Vector((0.0, 0.0, 1.0)) if abs(fwd.z) < 0.92 else Vector((1.0, 0.0, 0.0))
        right = fwd.cross(up_ref).normalized()
        up = right.cross(fwd).normalized()

        offsets = [
            -right * half_w - up * half_h,
            right * half_w - up * half_h,
            right * half_w + up * half_h,
            -right * half_w + up * half_h,
        ]
        rv0 = [self.bm.verts.new(v0 + o) for o in offsets]
        rv1 = [self.bm.verts.new(v1 + o) for o in offsets]
        faces = []
        for i in range(4):
            j = (i + 1) % 4
            faces.append(self.bm.faces.new((rv0[i], rv0[j], rv1[j], rv1[i])))
        if cap_ends:
            faces.append(self.bm.faces.new(list(reversed(rv0))))
            faces.append(self.bm.faces.new(rv1))

        rng = random.Random(seed)
        for f in faces:
            f.normal_update()
            c = rgba
            if top_rgba is not None and f.normal.z > 0.55:
                c = top_rgba
            elif bottom_rgba is not None and f.normal.z < -0.55:
                c = bottom_rgba
            if shade_jitter > 0.0 and mat_idx == 0:
                c = scale_rgb(c, 1.0 + rng.uniform(-shade_jitter, shade_jitter))
            self._paint([f], c, mat_idx=mat_idx)
        return faces

    def add_oct_lantern(
        self,
        center: tuple[float, float, float],
        radius: float,
        height: float,
        cap_rgba: tuple[float, float, float, float],
        mat_idx: int,
        glass_rgba: tuple[float, float, float, float],
        sides: int = 4,
    ) -> None:
        """Compact faceted diamond/lantern globe with iron hood (default 4-sided low-poly)."""
        cx, cy, cz = center
        hz = height * 0.5
        r_mid = radius
        r_end = radius * 0.60
        v_bot = [
            self.bm.verts.new((cx + math.cos(2 * math.pi * i / sides + math.pi * 0.25) * r_end,
                               cy + math.sin(2 * math.pi * i / sides + math.pi * 0.25) * r_end,
                               cz - hz))
            for i in range(sides)
        ]
        v_top = [
            self.bm.verts.new((cx + math.cos(2 * math.pi * i / sides + math.pi * 0.25) * r_mid,
                               cy + math.sin(2 * math.pi * i / sides + math.pi * 0.25) * r_mid,
                               cz + hz * 0.60))
            for i in range(sides)
        ]
        glass_faces = []
        for i in range(sides):
            j = (i + 1) % sides
            glass_faces.append(self.bm.faces.new((v_bot[i], v_bot[j], v_top[j], v_top[i])))
        self._paint(glass_faces, glass_rgba, mat_idx=mat_idx)

        peak = self.bm.verts.new((cx, cy, cz + hz * 1.40))
        cap_faces = []
        for i in range(sides):
            j = (i + 1) % sides
            cap_faces.append(self.bm.faces.new((v_top[i], v_top[j], peak)))
        self._paint(cap_faces, cap_rgba, mat_idx=0)

    def add_window_panel(
        self,
        center: tuple[float, float, float],
        width: float,
        height: float,
        normal_axis: str,
        frame_rgba: tuple[float, float, float, float],
        glass_rgba: tuple[float, float, float, float],
        depth: float = 0.07,
        with_shutters: bool = False,
        shutter_rgba: tuple[float, float, float, float] | None = None,
    ) -> None:
        """Crisp recessed-frame window with Mat_WarmWindow glass plane + optional wooden shutters."""
        cx, cy, cz = center
        hw, hh = width * 0.5, height * 0.5
        if normal_axis == "-Y":
            # Front window facing Blender -Y
            self.add_box((cx, cy - depth * 0.3, cz), (width + 0.16, depth, height + 0.16), frame_rgba, skip_bottom=True)
            self.add_quad(
                (cx - hw, cy - depth * 0.90, cz - hh),
                (cx + hw, cy - depth * 0.90, cz - hh),
                (cx + hw, cy - depth * 0.90, cz + hh),
                (cx - hw, cy - depth * 0.90, cz + hh),
                glass_rgba,
                mat_idx=self.window_slot,
            )
            if with_shutters and shutter_rgba is not None:
                sw = width * 0.44
                for side in (-1.0, 1.0):
                    sx = cx + side * (hw + 0.09 + sw * 0.5)
                    self.add_quad(
                        (sx - sw * 0.5, cy - depth * 0.82, cz - hh - 0.02),
                        (sx + sw * 0.5, cy - depth * 0.82, cz - hh - 0.02),
                        (sx + sw * 0.5, cy - depth * 0.82, cz + hh + 0.02),
                        (sx - sw * 0.5, cy - depth * 0.82, cz + hh + 0.02),
                        shutter_rgba,
                    )
        elif normal_axis == "+Y":
            self.add_box((cx, cy + depth * 0.3, cz), (width + 0.16, depth, height + 0.16), frame_rgba, skip_bottom=True)
            self.add_quad(
                (cx + hw, cy + depth * 0.90, cz - hh),
                (cx - hw, cy + depth * 0.90, cz - hh),
                (cx - hw, cy + depth * 0.90, cz + hh),
                (cx + hw, cy + depth * 0.90, cz + hh),
                glass_rgba,
                mat_idx=self.window_slot,
            )
        elif normal_axis == "-X":
            self.add_box((cx - depth * 0.3, cy, cz), (depth, width + 0.16, height + 0.16), frame_rgba, skip_bottom=True)
            self.add_quad(
                (cx - depth * 0.90, cy + hw, cz - hh),
                (cx - depth * 0.90, cy - hw, cz - hh),
                (cx - depth * 0.90, cy - hw, cz + hh),
                (cx - depth * 0.90, cy + hw, cz + hh),
                glass_rgba,
                mat_idx=self.window_slot,
            )
        elif normal_axis == "+X":
            self.add_box((cx + depth * 0.3, cy, cz), (depth, width + 0.16, height + 0.16), frame_rgba, skip_bottom=True)
            self.add_quad(
                (cx + depth * 0.90, cy - hw, cz - hh),
                (cx + depth * 0.90, cy + hw, cz - hh),
                (cx + depth * 0.90, cy + hw, cz + hh),
                (cx + depth * 0.90, cy - hw, cz + hh),
                glass_rgba,
                mat_idx=self.window_slot,
            )

    def finalize(self) -> bpy.types.Object:
        bmesh.ops.recalc_face_normals(self.bm, faces=self.bm.faces)
        mesh = bpy.data.meshes.new(self.name)
        self.bm.to_mesh(mesh)
        self.bm.free()

        mesh.polygons.foreach_set("use_smooth", [False] * len(mesh.polygons))
        col_attr = mesh.color_attributes.get(COLOR_ATTR_NAME)
        if col_attr is not None:
            mesh.color_attributes.active_color = col_attr
            mesh.color_attributes.render_color_index = list(mesh.color_attributes).index(col_attr)

        if not mesh.uv_layers:
            mesh.uv_layers.new(name="UVMap")

        obj = bpy.data.objects.new(self.name, mesh)
        bpy.context.collection.objects.link(obj)
        # Do NOT call obj.data.materials.clear() — clearing materials resets polygon material_index to 0!
        for mat in self.materials:
            obj.data.materials.append(mat)
        return obj


# ---------------------------------------------------------------------------
# SHARED REGIONAL PALETTE (Warm 90s Timber Ridge Highlands)
# ---------------------------------------------------------------------------

C_STONE_SKIRT = hex_rgba("#6E695E")
C_STONE_DARK = hex_rgba("#827B6D")
C_STONE_MID = hex_rgba("#A39A89")
C_STONE_LIGHT = hex_rgba("#BEB4A0")
C_STONE_BUFF = hex_rgba("#D4C9B3")

C_PLASTER_CREAM = hex_rgba("#F2ECDD")
C_PLASTER_WARM = hex_rgba("#E5DAC4")

C_TIMBER_DARK = hex_rgba("#4A3423")
C_TIMBER_MID = hex_rgba("#6B4B33")
C_TIMBER_PINE = hex_rgba("#926742")
C_TIMBER_LIGHT = hex_rgba("#B5875A")

C_TILE_A = hex_rgba("#AF5A37")
C_TILE_B = hex_rgba("#C26E45")
C_TILE_DARK = hex_rgba("#8F4529")
C_TILE_RIDGE = hex_rgba("#763822")

C_SHUTTER_TEAL = hex_rgba("#42696B")
C_SHUTTER_SAGE = hex_rgba("#5B7356")
C_DOOR_WOOD = hex_rgba("#5E3A24")
C_IRON = hex_rgba("#2F3338")
C_MOSS_DARK = hex_rgba("#4B6936")
C_MOSS_MID = hex_rgba("#628640")
C_MOSS_HI = hex_rgba("#7BA24E")
C_WATER = hex_rgba("#2F93A1")
C_WATER_HI = hex_rgba("#54B8C4")
C_GLASS_WARM = hex_rgba("#FFD996")


# ---------------------------------------------------------------------------
# 1. env_house_highland_timber.glb (~260-380 tris, 2 mats: body + Mat_WarmWindow)
# ---------------------------------------------------------------------------

def build_env_house_highland_timber(
    body_mat: bpy.types.Material,
    window_mat: bpy.types.Material,
) -> bpy.types.Object:
    """2-story regional stone + cantilevered half-timbered house (~7.8x6.8x7.6m, -0.80m skirt). Front = -Y."""
    mb = TimberRidgeBuilder("EnvHouseHighlandTimber", body_mat, window_mat)

    # Buried stone basement skirt (z = -0.80..0.32m) for steep mountain hillsides
    mb.add_tapered_box(
        center_xy=(0.0, 0.15),
        z_bot=-0.80,
        z_top=0.32,
        size_bot=(7.05, 5.70),
        size_top=(6.78, 5.45),
        rgba=C_STONE_DARK,
        top_rgba=C_STONE_LIGHT,
        cap_bottom=False,
        shade_jitter=0.05,
        seed=10,
    )

    # Cut-stone ground floor story (z = 0.30..2.75m)
    mb.add_box((0.0, 0.15, 1.525), (6.58, 5.28, 2.45), C_STONE_MID, top_rgba=C_STONE_BUFF, skip_bottom=True, skip_top=True, shade_jitter=0.05, seed=11)

    # Ground floor front entry recess & timber door (Blender -Y face at y = -2.49)
    mb.add_box((0.0, -2.52, 1.18), (1.36, 0.16, 2.10), C_STONE_DARK, skip_bottom=True)
    mb.add_quad((-0.56, -2.62, 0.18), (0.56, -2.62, 0.18), (0.56, -2.62, 2.10), (-0.56, -2.62, 2.10), C_DOOR_WOOD)
    # Entry stone landing steps sunk slightly into apron for sloped grounds
    mb.add_box((0.0, -2.86, -0.10), (1.88, 0.72, 0.60), C_STONE_LIGHT, top_rgba=C_STONE_BUFF, skip_bottom=True)

    # Cantilevered upper floor main whitewashed volume (z = 2.75..5.18m), overhangs -Y & +/-X
    mb.add_box((0.0, -0.08, 3.965), (7.18, 5.76, 2.43), C_PLASTER_CREAM, bottom_rgba=C_TIMBER_DARK, skip_top=True, shade_jitter=0.02, seed=12)

    # Signature projecting central bay ("cumba") on front (-Y)
    mb.add_box((0.0, -3.14, 3.965), (2.78, 0.62, 2.43), C_PLASTER_WARM, bottom_rgba=C_TIMBER_DARK, skip_top=True)

    # Dark timber horizontal sill & wall-plate girdle beams tying cantilever cleanly
    for bz in (2.78, 5.12):
        mb.add_box((0.0, -0.08, bz), (7.30, 5.88, 0.16), C_TIMBER_DARK, skip_bottom=(bz > 4.0), skip_top=(bz < 4.0))
    # Corner vertical half-timber posts on upper story
    for px in (-3.58, 3.58):
        for py in (-2.94, 2.78):
            mb.add_box((px, py, 3.96), (0.18, 0.18, 2.42), C_TIMBER_DARK, skip_bottom=True, skip_top=True)
    # Front bay corner posts & horizontal window belt rail
    for px in (-1.38, 1.38):
        mb.add_box((px, -3.44, 3.96), (0.15, 0.15, 2.42), C_TIMBER_DARK, skip_bottom=True, skip_top=True)
    mb.add_box((0.0, -3.46, 3.45), (2.82, 0.10, 0.12), C_TIMBER_MID, skip_bottom=True)

    # Angled dark timber cantilever console struts anchoring upper overhang into stone floor
    for sx in (-2.90, -1.65, 1.65, 2.90):
        mb.add_prism_beam((sx, -2.42, 2.02), (sx, -2.90, 2.76), 0.08, 0.08, C_TIMBER_DARK)
    for sx in (-1.10, 1.10):
        mb.add_prism_beam((sx, -2.42, 1.92), (sx, -3.38, 2.76), 0.085, 0.085, C_TIMBER_DARK)

    # Terracotta pitched hip roof (~7.85 x 6.75m footprint, ridge at z = 7.36m)
    rx0, rx1 = -3.92, 3.92
    ry0, ry1 = -3.62, 3.12
    ez = 5.14
    rz = 7.34
    ridge_x = 1.65
    ridge_y = -0.22
    # Deep dark-timber soffit underside plate
    mb.add_quad((rx0, ry1, ez), (rx1, ry1, ez), (rx1, ry0, ez), (rx0, ry0, ez), C_TIMBER_DARK)
    # 4 crisp hip-roof slopes
    mb.add_quad((rx0, ry0, ez), (rx1, ry0, ez), (ridge_x, ridge_y, rz), (-ridge_x, ridge_y, rz), C_TILE_B)  # Front
    mb.add_quad((rx1, ry1, ez), (rx0, ry1, ez), (-ridge_x, ridge_y, rz), (ridge_x, ridge_y, rz), C_TILE_A)  # Rear
    mb.add_tri((rx1, ry0, ez), (rx1, ry1, ez), (ridge_x, ridge_y, rz), C_TILE_DARK)  # Right hip
    mb.add_tri((rx0, ry1, ez), (rx0, ry0, ez), (-ridge_x, ridge_y, rz), C_TILE_A)    # Left hip
    # Raised terracotta crest cap beam along roof ridge
    mb.add_box((0.0, ridge_y, rz + 0.05), (ridge_x * 2.0 + 0.14, 0.24, 0.18), C_TILE_RIDGE, skip_bottom=True)

    # Tall stone chimney on right-rear roof slope rising cleanly to z=7.62m
    mb.add_box((2.05, 1.38, 6.42), (0.86, 0.86, 2.15), C_STONE_MID, skip_bottom=True)
    mb.add_box((2.05, 1.38, 7.52), (1.02, 1.02, 0.20), C_STONE_LIGHT, top_rgba=C_STONE_BUFF)

    # Ground-floor stone-framed glowing windows flanking front door
    mb.add_window_panel((-2.02, -2.49, 1.56), 0.78, 0.92, "-Y", C_TIMBER_DARK, C_GLASS_WARM, with_shutters=False)
    mb.add_window_panel((2.02, -2.49, 1.56), 0.78, 0.92, "-Y", C_TIMBER_DARK, C_GLASS_WARM, with_shutters=False)

    # Upper-floor front windows (central cumba twin + flanking shuttered windows)
    mb.add_window_panel((-0.56, -3.45, 4.10), 0.70, 1.12, "-Y", C_TIMBER_DARK, C_GLASS_WARM, with_shutters=False)
    mb.add_window_panel((0.56, -3.45, 4.10), 0.70, 1.12, "-Y", C_TIMBER_DARK, C_GLASS_WARM, with_shutters=False)
    mb.add_window_panel((-2.52, -2.96, 4.10), 0.76, 1.08, "-Y", C_TIMBER_DARK, C_GLASS_WARM, with_shutters=True, shutter_rgba=C_SHUTTER_TEAL)
    mb.add_window_panel((2.52, -2.96, 4.10), 0.76, 1.08, "-Y", C_TIMBER_DARK, C_GLASS_WARM, with_shutters=True, shutter_rgba=C_SHUTTER_TEAL)

    # Side & rear upper glowing windows so 360-degree valley views stay alive at night
    mb.add_window_panel((-3.59, -0.95, 4.10), 0.74, 1.02, "-X", C_TIMBER_DARK, C_GLASS_WARM)
    mb.add_window_panel((-3.59, 1.05, 4.10), 0.74, 1.02, "-X", C_TIMBER_DARK, C_GLASS_WARM)
    mb.add_window_panel((3.59, -0.95, 4.10), 0.74, 1.02, "+X", C_TIMBER_DARK, C_GLASS_WARM)
    mb.add_window_panel((3.59, 1.05, 4.10), 0.74, 1.02, "+X", C_TIMBER_DARK, C_GLASS_WARM)
    mb.add_window_panel((-1.45, 2.80, 4.10), 0.76, 1.02, "+Y", C_TIMBER_DARK, C_GLASS_WARM)
    mb.add_window_panel((1.45, 2.80, 4.10), 0.76, 1.02, "+Y", C_TIMBER_DARK, C_GLASS_WARM)

    return mb.finalize()


# ---------------------------------------------------------------------------
# 2. env_roadside_teahouse.glb (~280-380 tris, 2 mats: body + Mat_WarmWindow)
# ---------------------------------------------------------------------------

def build_env_roadside_teahouse(
    body_mat: bpy.types.Material,
    window_mat: bpy.types.Material,
) -> bpy.types.Object:
    """Cozy 90s mountain roadside teahouse (~8.5x5.8x4.2m, -0.50m skirt). Front = -Y."""
    mb = TimberRidgeBuilder("EnvRoadsideTeahouse", body_mat, window_mat)

    # Wide stone patio foundation skirt (z = -0.50..0.16m) grounding shack + pergola + tables
    mb.add_tapered_box(
        center_xy=(0.0, 0.0),
        z_bot=-0.50,
        z_top=0.16,
        size_bot=(8.50, 5.75),
        size_top=(8.32, 5.56),
        rgba=C_STONE_DARK,
        top_rgba=C_STONE_LIGHT,
        cap_bottom=False,
        shade_jitter=0.04,
        seed=20,
    )

    # Rear stone & timber counter shack (x: -3.85..+1.35, y: 0.25..2.58, z: 0.16..3.15)
    mb.add_box((-1.25, 1.42, 0.64), (5.20, 2.34, 0.96), C_STONE_MID, skip_bottom=True, skip_top=True, shade_jitter=0.04, seed=21)
    mb.add_box((-1.25, 1.42, 2.08), (5.12, 2.26, 1.96), C_TIMBER_PINE, skip_bottom=True, skip_top=True, shade_jitter=0.04, seed=22)

    # Pitched terracotta shack roof overhanging front counter (z = 2.95..3.92)
    mb.add_quad((-4.12, -0.18, 2.90), (1.62, -0.18, 2.90), (1.62, 1.42, 3.88), (-4.12, 1.42, 3.88), C_TILE_B)
    mb.add_quad((1.62, 2.86, 2.96), (-4.12, 2.86, 2.96), (-4.12, 1.42, 3.88), (1.62, 1.42, 3.88), C_TILE_A)
    mb.add_tri((-4.12, -0.18, 2.90), (-4.12, 1.42, 3.88), (-4.12, 2.86, 2.96), C_TIMBER_MID)
    mb.add_tri((1.62, 2.86, 2.96), (1.62, 1.42, 3.88), (1.62, -0.18, 2.90), C_TIMBER_MID)
    # Dark underside lip for clean shadow edge
    mb.add_quad((-4.12, 2.86, 2.90), (1.62, 2.86, 2.90), (1.62, -0.18, 2.90), (-4.12, -0.18, 2.90), C_TIMBER_DARK)

    # Stone chimney rising to z = 4.20m
    mb.add_box((-3.22, 1.92, 3.55), (0.68, 0.68, 1.24), C_STONE_MID, skip_bottom=True)
    mb.add_box((-3.22, 1.92, 4.18), (0.82, 0.82, 0.16), C_STONE_BUFF)

    # Wide glowing serving counter window facing front (-Y) + wooden counter shelf
    mb.add_window_panel((-1.40, 0.28, 1.72), 2.55, 1.10, "-Y", C_TIMBER_DARK, C_GLASS_WARM, depth=0.08)
    mb.add_box((-1.40, -0.02, 1.14), (2.92, 0.54, 0.12), C_TIMBER_LIGHT, bottom_rgba=C_TIMBER_DARK)
    # Secondary side warm window (+X)
    mb.add_window_panel((1.31, 1.42, 1.72), 1.05, 0.96, "+X", C_TIMBER_DARK, C_GLASS_WARM, depth=0.07)
    # Dark timber service door on right side of front facade
    mb.add_quad((0.35, 0.24, 0.18), (1.12, 0.24, 0.18), (1.12, 0.24, 2.15), (0.35, 0.24, 2.15), C_DOOR_WOOD)

    # Slatted wooden pergola extending across front & right terrace (x: -3.85..+3.95, y: -2.45..+0.32)
    perg_posts = [(-3.75, -2.35), (-0.15, -2.35), (3.75, -2.35), (3.75, 2.35)]
    for px, py in perg_posts:
        mb.add_tapered_box((px, py), 0.14, 0.54, (0.34, 0.34), (0.30, 0.30), C_STONE_LIGHT, top_rgba=C_STONE_BUFF, cap_bottom=False)
        mb.add_box((px, py, 1.56), (0.18, 0.18, 2.12), C_TIMBER_MID, skip_bottom=True, skip_top=True)
    # Main longitudinal pergola carry beams
    mb.add_prism_beam((-3.92, -2.35, 2.66), (3.92, -2.35, 2.66), 0.10, 0.10, C_TIMBER_MID, top_rgba=C_TIMBER_LIGHT, bottom_rgba=C_TIMBER_DARK, cap_ends=True)
    mb.add_prism_beam((3.75, -2.35, 2.66), (3.75, 2.50, 2.66), 0.10, 0.10, C_TIMBER_MID, top_rgba=C_TIMBER_LIGHT, bottom_rgba=C_TIMBER_DARK, cap_ends=True)
    # 5 crisp slatted pergola rafters running front-to-back across deck (clean open ends)
    for i in range(5):
        rx = -3.45 + i * 1.72
        mb.add_prism_beam((rx, -2.52, 2.82), (rx, 0.42, 2.82), 0.065, 0.065, C_TIMBER_PINE, top_rgba=C_TIMBER_LIGHT, bottom_rgba=C_TIMBER_DARK, cap_ends=False)

    # 2 rustic wooden picnic tables with attached benches seated on the stone patio (z = 0.16m)
    for tx in (-2.05, 1.85):
        ty = -1.20
        # Tabletop
        mb.add_box((tx, ty, 0.86), (1.72, 0.78, 0.08), C_TIMBER_PINE, top_rgba=C_TIMBER_LIGHT)
        # Benches (skip hidden bottom faces)
        for by in (-0.64, 0.64):
            mb.add_box((tx, ty + by, 0.50), (1.70, 0.28, 0.07), C_TIMBER_PINE, top_rgba=C_TIMBER_LIGHT, skip_bottom=True)
        # 2 crisp tapered trestle legs per table (replaces 4 separate crossing boxes!)
        for lx in (-0.58, 0.58):
            mb.add_tapered_box((tx + lx, ty), 0.16, 0.82, (0.14, 1.48), (0.14, 0.68), C_TIMBER_DARK, cap_bottom=False, cap_top=False)

    # 3 warm glowing 4-sided diamond lanterns hanging from pergola beam (Mat_WarmWindow!)
    for lx in (-2.45, 0.15, 2.45):
        mb.add_prism_beam((lx, -2.35, 2.60), (lx, -2.35, 2.30), 0.025, 0.025, C_IRON, cap_ends=False)
        mb.add_oct_lantern((lx, -2.35, 2.16), radius=0.18, height=0.30, cap_rgba=C_IRON, mat_idx=mb.window_slot, glass_rgba=C_GLASS_WARM, sides=4)

    return mb.finalize()


# ---------------------------------------------------------------------------
# 3. env_stone_spring.glb (~140-210 tris, 1 mat vertex-colored)
# ---------------------------------------------------------------------------

def build_env_stone_spring(body_mat: bpy.types.Material) -> bpy.types.Object:
    """Classic carved stone roadside spring fountain + timber rest bench (~3.4x1.8x2.5m, -0.40m skirt). Front = -Y."""
    mb = TimberRidgeBuilder("EnvStoneSpring", body_mat)

    # Buried stone flagstone apron skirt (z = -0.40..0.12m)
    mb.add_tapered_box(
        center_xy=(0.0, 0.0),
        z_bot=-0.40,
        z_top=0.12,
        size_bot=(3.42, 1.84),
        size_top=(3.30, 1.72),
        rgba=C_STONE_DARK,
        top_rgba=C_STONE_LIGHT,
        cap_bottom=False,
        shade_jitter=0.05,
        seed=30,
    )

    # Carved fountain stone body (left side, x = -0.82, y = 0.28)
    fx, fy = -0.82, 0.28
    # Main back monolith wall
    mb.add_box((fx, fy + 0.14, 1.12), (1.56, 0.44, 2.02), C_STONE_MID, top_rgba=C_STONE_BUFF, skip_bottom=True, shade_jitter=0.04, seed=31)
    # Dark shaded inner arched niche backing plate
    mb.add_quad((fx - 0.42, fy - 0.09, 0.62), (fx + 0.42, fy - 0.09, 0.62), (fx + 0.42, fy - 0.09, 1.48), (fx - 0.42, fy - 0.09, 1.48), C_STONE_SKIRT)
    # Side flanking pilasters framing the recessed arch
    for side in (-1.0, 1.0):
        mb.add_box((fx + side * 0.56, fy - 0.10, 1.00), (0.34, 0.26, 1.76), C_STONE_LIGHT, skip_bottom=True, skip_top=True)
    # 3 crisp tightly-interlocked arch voussoir blocks (left, center keystone, right) — zero gaps!
    mb.add_prism_beam((fx - 0.58, fy - 0.10, 1.44), (fx - 0.12, fy - 0.10, 1.84), 0.15, 0.14, C_STONE_LIGHT, top_rgba=C_STONE_BUFF)
    mb.add_prism_beam((fx + 0.58, fy - 0.10, 1.44), (fx + 0.12, fy - 0.10, 1.84), 0.15, 0.14, C_STONE_LIGHT, top_rgba=C_STONE_BUFF)
    mb.add_box((fx, fy - 0.12, 1.84), (0.36, 0.30, 0.30), C_STONE_BUFF, skip_bottom=False)

    # Gabled stone pediment cap rising to z = 2.50m with mossy top edge
    mb.add_tapered_box(
        center_xy=(fx, fy + 0.08),
        z_bot=2.10,
        z_top=2.30,
        size_bot=(1.78, 0.78),
        size_top=(1.74, 0.74),
        rgba=C_STONE_LIGHT,
        top_rgba=C_MOSS_MID,
        cap_top=False,
    )
    mb.add_tapered_box(
        center_xy=(fx, fy + 0.08),
        z_bot=2.30,
        z_top=2.50,
        size_bot=(1.50, 0.66),
        size_top=(0.56, 0.42),
        rgba=C_STONE_BUFF,
        top_rgba=C_MOSS_HI,
    )

    # Carved front stone water basin/trough with blue-teal water surface plane
    mb.add_box((fx, -0.34, 0.34), (1.36, 0.76, 0.46), C_STONE_MID, skip_bottom=True, skip_top=True)
    # Basin rim walls (omit bottom faces)
    mb.add_box((fx, -0.66, 0.60), (1.36, 0.14, 0.16), C_STONE_LIGHT, top_rgba=C_STONE_BUFF, skip_bottom=True)
    mb.add_box((fx - 0.61, -0.34, 0.60), (0.14, 0.62, 0.16), C_STONE_LIGHT, top_rgba=C_STONE_BUFF, skip_bottom=True)
    mb.add_box((fx + 0.61, -0.34, 0.60), (0.14, 0.62, 0.16), C_STONE_LIGHT, top_rgba=C_STONE_BUFF, skip_bottom=True)
    # Inset blue-teal water plane
    mb.add_quad((fx - 0.54, -0.59, 0.57), (fx + 0.54, -0.59, 0.57), (fx + 0.54, -0.06, 0.57), (fx - 0.54, -0.06, 0.57), C_WATER)

    # Dark iron spout pipe + subtle vertical blue-cyan water trickle ribbon
    mb.add_prism_beam((fx, -0.05, 1.00), (fx, -0.38, 1.00), 0.045, 0.045, C_IRON, cap_ends=True)
    mb.add_quad((fx - 0.028, -0.37, 0.57), (fx + 0.028, -0.37, 0.57), (fx + 0.022, -0.37, 0.98), (fx - 0.022, -0.37, 0.98), C_WATER_HI)

    # Weathered timber rest bench right beside the fountain (x = +0.88, y = 0.14)
    bx, by = 0.88, 0.14
    for lx in (-0.54, 0.54):
        mb.add_box((bx + lx, by, 0.24), (0.18, 0.44, 0.36), C_STONE_LIGHT, skip_bottom=True, skip_top=True)
    mb.add_box((bx, by, 0.46), (1.44, 0.44, 0.09), C_TIMBER_PINE, top_rgba=C_TIMBER_LIGHT, skip_bottom=True)
    for lx in (-0.54, 0.54):
        mb.add_prism_beam((bx + lx, by + 0.21, 0.44), (bx + lx, by + 0.28, 0.90), 0.045, 0.045, C_TIMBER_DARK)
    mb.add_box((bx, by + 0.26, 0.82), (1.44, 0.07, 0.18), C_TIMBER_PINE, top_rgba=C_TIMBER_LIGHT, skip_bottom=True)

    return mb.finalize()


# ---------------------------------------------------------------------------
# 4. env_pass_summit_arch.glb (~200-300 tris, 1 mat vertex-colored)
# ---------------------------------------------------------------------------

def build_env_pass_summit_arch(body_mat: bpy.types.Material) -> bpy.types.Object:
    """
    Monumental timber-and-stone mountain pass summit portal spanning highway along Blender X (= Godot X).
    Pillars centered at X = +/-6.6m (13.2m c/c, >11.4m clear road opening!).
    Headroom under lintel beam >= 7.40m (>7.0m clear!), shingle shelter ridge peaks at z = 8.80m.
    Stone base skirts sink to z = -0.70m.
    """
    mb = TimberRidgeBuilder("EnvPassSummitArch", body_mat)

    for side in (-1.0, 1.0):
        px = side * 6.60
        # Buried cut-stone plinth skirt (half-width 0.80m -> inner face at +/-5.80m => 11.60m clear!)
        mb.add_tapered_box(
            center_xy=(px, 0.0),
            z_bot=-0.70,
            z_top=1.15,
            size_bot=(1.60, 1.85),
            size_top=(1.46, 1.72),
            rgba=C_STONE_DARK,
            top_rgba=C_MOSS_MID,
            cap_bottom=False,
            shade_jitter=0.05,
            seed=40 if side < 0 else 41,
        )
        # Main cut-stone masonry pillar shaft (z = 1.15..6.85m, width 1.32m -> inner face +/-5.94m)
        mb.add_tapered_box(
            center_xy=(px, 0.0),
            z_bot=1.15,
            z_top=4.30,
            size_bot=(1.36, 1.56),
            size_top=(1.28, 1.46),
            rgba=C_STONE_MID,
            top_rgba=C_STONE_LIGHT,
            cap_bottom=False,
            shade_jitter=0.05,
            seed=42 if side < 0 else 43,
        )
        mb.add_tapered_box(
            center_xy=(px, 0.0),
            z_bot=4.30,
            z_top=6.92,
            size_bot=(1.28, 1.46),
            size_top=(1.20, 1.36),
            rgba=C_STONE_LIGHT,
            top_rgba=C_STONE_BUFF,
            cap_bottom=False,
            shade_jitter=0.05,
            seed=44 if side < 0 else 45,
        )
        # Projecting dressed-stone pillar capital collar at z = 6.92..7.38m
        mb.add_box((px, 0.0, 7.15), (1.50, 1.66, 0.46), C_STONE_BUFF, top_rgba=C_STONE_LIGHT)

        # Angled heavy dark-timber knee brace (stays outside X=+/-5.0m & above z=6.2m)
        p_bot = (side * 5.96, 0.0, 6.18)
        p_top = (side * 4.88, 0.0, 7.45)
        mb.add_prism_beam(p_bot, p_top, 0.22, 0.22, C_TIMBER_DARK, top_rgba=C_TIMBER_MID)

        # Side stone lantern niche accent on inner/front pillar face (z=3.8m)
        mb.add_box((px, -0.82, 3.85), (0.34, 0.24, 0.50), C_IRON, skip_bottom=True)
        mb.add_quad(
            (px - 0.12, -0.95, 3.68),
            (px + 0.12, -0.95, 3.68),
            (px + 0.12, -0.95, 4.02),
            (px - 0.12, -0.95, 4.02),
            C_GLASS_WARM,
        )

    # Thick chamfered main timber cross-beam spanning X = -7.65..+7.65, bottom at z = 7.40m (>7.0m clear!)
    mb.add_box((0.0, 0.0, 7.72), (15.30, 1.18, 0.64), C_TIMBER_DARK, top_rgba=C_TIMBER_PINE, bottom_rgba=C_TIMBER_MID)
    # Recessed lighter sign/plaque lintel band on front & back faces
    mb.add_box((0.0, 0.0, 7.74), (9.20, 1.32, 0.42), C_TIMBER_PINE, top_rgba=C_TIMBER_LIGHT)
    # Iron strap tie bands bracing the main beam near each end
    for ix in (-5.6, -2.4, 2.4, 5.6):
        mb.add_box((ix, 0.0, 7.72), (0.20, 1.24, 0.68), C_IRON)

    # Pitched wooden shingle shelter cap spanning z = 8.04..8.82m (ridge at z = 8.82m!)
    rx = 8.05
    ry = 1.22
    ez = 8.04
    rz = 8.82
    mb.add_quad((-rx, -ry, ez), (rx, -ry, ez), (rx - 0.55, 0.0, rz), (-rx + 0.55, 0.0, rz), C_TIMBER_MID)
    mb.add_quad((rx, ry, ez), (-rx, ry, ez), (-rx + 0.55, 0.0, rz), (rx - 0.55, 0.0, rz), C_TIMBER_PINE)
    mb.add_tri((-rx, ry, ez), (-rx, -ry, ez), (-rx + 0.55, 0.0, rz), C_TIMBER_DARK)
    mb.add_tri((rx, -ry, ez), (rx, ry, ez), (rx - 0.55, 0.0, rz), C_TIMBER_DARK)
    mb.add_quad((-rx, ry, ez), (rx, ry, ez), (rx, -ry, ez), (-rx, -ry, ez), C_TIMBER_DARK)
    # Crest shingle ridge beam
    mb.add_box((0.0, 0.0, rz + 0.05), ((rx - 0.55) * 2.0 + 0.16, 0.28, 0.14), C_TILE_RIDGE, skip_bottom=True)

    return mb.finalize()


# ---------------------------------------------------------------------------
# 5. env_stone_arch_bridge.glb (~300-420 tris, 1 mat vertex-colored)
# ---------------------------------------------------------------------------

def build_env_stone_arch_bridge(body_mat: bpy.types.Material) -> bpy.types.Object:
    """
    Hero decorative Stone Arch Valley Bridge flank/parapet structure:
      - 26.0m long along Blender Y (= Godot Z), spanning Y = -13.0..+13.0m
      - Parapet walls sit at X = +/-5.90m (inner face = +/-5.62m -> 11.24m clear carriageway!)
      - Roadway interior X = -5.60..+5.60m is 100% OPEN above z = -0.15m (zero clipping!)
      - Vaulted stone arch ribs & buttress piers descend down to z = -6.0m
      - Crenellated stone copings + 4 vintage corner pier lantern bollards
    """
    mb = TimberRidgeBuilder("EnvStoneArchBridge", body_mat)

    pier_ys = [-12.15, -4.05, 4.05, 12.15]
    arch_spans = [(-11.45, -4.75), (-3.35, 3.35), (4.75, 11.45)]

    for side in (-1.0, 1.0):
        wx = side * 5.90  # parapet wall center (~ +/-5.8m spec; inner face = +/-5.62m!)

        # 4 deep stone buttress piers descending to z = -6.00m
        # Upper piers are 0.78m wide vs parapet 0.56m -> ZERO coplanar Z-fighting!
        for idx, py in enumerate(pier_ys):
            is_corner = (idx == 0 or idx == 3)
            z_top = 1.44 if is_corner else 1.24
            # Lower pier footing down to -6.00m (no top/bot caps)
            mb.add_tapered_box(
                center_xy=(side * 6.02, py),
                z_bot=-6.00,
                z_top=-0.22,
                size_bot=(1.08, 1.54),
                size_top=(0.86, 1.38),
                rgba=C_STONE_DARK,
                cap_bottom=False,
                cap_top=False,
                shade_jitter=0.04,
                seed=50 + idx,
                normal_color_fn=lambda f, c, n, b: mix_rgba(C_STONE_SKIRT, C_MOSS_DARK, 0.35) if c.z < -4.2 else b,
            )
            # Upper proud pier pilaster + cap (width 0.78m keeps outer/inner faces clean of 0.56m parapet!)
            mb.add_tapered_box(
                center_xy=(side * 6.00, py),
                z_bot=-0.24,
                z_top=z_top,
                size_bot=(0.80, 1.24 if is_corner else 0.98),
                size_top=(0.76, 1.18 if is_corner else 0.92),
                rgba=C_STONE_LIGHT,
                top_rgba=C_STONE_BUFF,
                cap_bottom=False,
                cap_top=True,
                shade_jitter=0.04,
                seed=60 + idx,
            )

        # 3 bold vaulted stone arch ribs spanning beneath deck level (slight overlap closes miter joints cleanly!)
        for a_idx, (y0, y1) in enumerate(arch_spans):
            ymid = 0.5 * (y0 + y1)
            half_span = 0.5 * (y1 - y0)
            segs = 3
            for s in range(segs):
                t0 = max(0.0, s / segs - 0.04)
                t1 = min(1.0, (s + 1) / segs + 0.04)
                a0 = math.pi * (0.04 + 0.92 * t0)
                a1 = math.pi * (0.04 + 0.92 * t1)
                py0 = ymid - math.cos(a0) * half_span
                pz0 = -3.80 + math.sin(a0) * 3.15
                py1 = ymid - math.cos(a1) * half_span
                pz1 = -3.80 + math.sin(a1) * 3.15
                col = C_STONE_BUFF if s == 1 else C_STONE_LIGHT
                mb.add_prism_beam(
                    (side * 5.95, py0, pz0),
                    (side * 5.95, py1, pz1),
                    half_w=0.43 if s == 1 else 0.39,
                    half_h=0.39 if s == 1 else 0.37,
                    rgba=col,
                    bottom_rgba=C_STONE_DARK,
                    cap_ends=False,
                    shade_jitter=0.04,
                    seed=70 + a_idx * 10 + s,
                )

        # Continuous outer stone string-course cornice beam at deck edge (stays |X| >= 5.62m & z <= -0.16m!)
        mb.add_box((side * 5.96, 0.0, -0.34), (0.68, 25.80, 0.36), C_STONE_MID, top_rgba=C_STONE_BUFF, skip_bottom=True)

        # Continuous low stone parapet base wall (z = -0.16..0.90m, width 0.56m -> inner face at |X| = 5.62m!)
        mb.add_box((wx, 0.0, 0.37), (0.56, 25.20, 1.06), C_STONE_LIGHT, top_rgba=C_STONE_BUFF, skip_bottom=True, shade_jitter=0.03, seed=80)

        # 4 bold crenellated stone merlon coping blocks per side between piers
        for c_y in (-8.10, -1.65, 1.65, 8.10):
            mb.add_box((wx, c_y, 1.04), (0.62, 1.90, 0.28), C_STONE_BUFF, top_rgba=mix_rgba(C_STONE_BUFF, C_MOSS_MID, 0.22), skip_bottom=True)

        # 2 vintage cast-iron 4-sided diamond lantern bollards perched atop corner piers (Y = +/-12.15)
        for cy in (-12.15, 12.15):
            mb.add_prism_beam((side * 6.00, cy, 1.44), (side * 6.00, cy, 1.88), 0.07, 0.07, C_IRON, cap_ends=False)
            mb.add_oct_lantern((side * 6.00, cy, 2.04), radius=0.20, height=0.34, cap_rgba=C_IRON, mat_idx=0, glass_rgba=C_GLASS_WARM, sides=4)

    return mb.finalize()


# ---------------------------------------------------------------------------
# 6. env_mossy_retaining_wall.glb (~90-140 tris, 1 mat vertex-colored)
# ---------------------------------------------------------------------------

def build_env_mossy_retaining_wall(body_mat: bpy.types.Material) -> bpy.types.Object:
    """Stepped weathered cut-stone hillside retaining wall (6.2m along Y, 0.85m thick, z=-0.55..2.60m)."""
    mb = TimberRidgeBuilder("EnvMossyRetainingWall", body_mat)

    def wall_shade(f, center, normal, base):
        if center.z < -0.05:
            return C_STONE_SKIRT
        if normal.z > 0.65:
            return C_MOSS_HI if center.z > 2.40 else C_MOSS_MID
        return base

    # Main battered cut-stone retaining wall core spanning full 6.20m along Blender Y (no hidden top/bot caps)
    mb.add_tapered_box(
        center_xy=(0.0, 0.0),
        z_bot=-0.55,
        z_top=2.36,
        size_bot=(0.85, 6.20),
        size_top=(0.60, 6.20),
        rgba=C_STONE_MID,
        top_rgba=C_MOSS_MID,
        cap_bottom=False,
        cap_top=False,
        shade_jitter=0.05,
        seed=90,
        normal_color_fn=wall_shade,
    )

    # Lower stepped masonry plinth shelf grounding wall into hillside ditch (slightly inset on Y to prevent coplanar end z-fighting!)
    mb.add_box((0.0, 0.0, -0.05), (0.94, 6.16, 0.56), C_STONE_DARK, top_rgba=C_STONE_LIGHT, skip_bottom=True)

    # 2 sturdy SYMMETRICAL vertical battered buttress ribs protruding cleanly on BOTH +X and -X faces!
    for idx, by in enumerate((-1.65, 1.65)):
        mb.add_tapered_box(
            center_xy=(0.0, by),
            z_bot=-0.55,
            z_top=2.36,
            size_bot=(1.12, 0.56),
            size_top=(0.82, 0.44),
            rgba=C_STONE_LIGHT if idx == 0 else C_STONE_BUFF,
            cap_bottom=False,
            cap_top=False,
            shade_jitter=0.04,
            seed=91 + idx,
        )

    # 3 segmented overhanging mossy coping cap slabs reaching z = 2.60m
    for idx, (y0, y1) in enumerate([(-3.10, -1.08), (-1.02, 1.02), (1.08, 3.10)]):
        mb.add_box(
            (0.0, 0.5 * (y0 + y1), 2.48),
            (0.76, (y1 - y0) - 0.03, 0.24),
            C_STONE_BUFF,
            top_rgba=C_MOSS_HI if idx != 1 else C_MOSS_MID,
            skip_bottom=True,
            shade_jitter=0.04,
            seed=93 + idx,
        )

    # 3 recessed drainage weep holes + subtle moss damp stain quads on BOTH exposed faces (+X and -X)
    for wy in (-2.25, 0.0, 2.25):
        # +X face (sits cleanly proud of battered face x~0.38 above plinth z=0.23)
        mb.add_quad((0.405, wy - 0.14, 0.44), (0.405, wy + 0.14, 0.44), (0.405, wy + 0.14, 0.72), (0.405, wy - 0.14, 0.72), C_STONE_SKIRT)
        mb.add_quad((0.415, wy - 0.11, 0.24), (0.415, wy + 0.11, 0.24), (0.415, wy + 0.11, 0.44), (0.415, wy - 0.11, 0.44), C_MOSS_DARK)
        # -X face
        mb.add_quad((-0.405, wy + 0.14, 0.44), (-0.405, wy - 0.14, 0.44), (-0.405, wy - 0.14, 0.72), (-0.405, wy + 0.14, 0.72), C_STONE_SKIRT)
        mb.add_quad((-0.415, wy + 0.11, 0.24), (-0.415, wy - 0.11, 0.24), (-0.415, wy - 0.11, 0.44), (-0.415, wy + 0.11, 0.44), C_MOSS_DARK)

    return mb.finalize()


# ---------------------------------------------------------------------------
# EXPORT & BINARY VERIFICATION
# ---------------------------------------------------------------------------

def tri_count(obj: bpy.types.Object) -> int:
    deps = bpy.context.evaluated_depsgraph_get()
    ev = obj.evaluated_get(deps)
    mesh = ev.to_mesh()
    mesh.calc_loop_triangles()
    n = len(mesh.loop_triangles)
    ev.to_mesh_clear()
    return n


def verify_glb_binary(filepath: str) -> dict:
    with open(filepath, "rb") as f:
        magic, version, _ = struct.unpack("<4sII", f.read(12))
        assert magic == b"glTF" and version == 2, f"Invalid GLB: {filepath}"
        chunk_len, chunk_type = struct.unpack("<II", f.read(8))
        assert chunk_type == 0x4E4F534A, "First chunk is not JSON"
        gltf = json.loads(f.read(chunk_len).decode("utf-8"))

    mats = gltf.get("materials", [])
    meshes = gltf.get("meshes", [])
    prims = meshes[0]["primitives"] if meshes else []

    all_min = [1e9, 1e9, 1e9]
    all_max = [-1e9, -1e9, -1e9]
    prim_info = []
    for p in prims:
        attrs = p.get("attributes", {})
        pos_idx = attrs.get("POSITION")
        if pos_idx is not None:
            pmin = gltf["accessors"][pos_idx]["min"]
            pmax = gltf["accessors"][pos_idx]["max"]
            for i in range(3):
                all_min[i] = min(all_min[i], pmin[i])
                all_max[i] = max(all_max[i], pmax[i])
        mat_idx = p.get("material", -1)
        mat_name = mats[mat_idx].get("name") if 0 <= mat_idx < len(mats) else None
        pbr = mats[mat_idx].get("pbrMetallicRoughness", {}) if 0 <= mat_idx < len(mats) else {}
        prim_info.append({
            "material": mat_name,
            "has_COLOR_0": "COLOR_0" in attrs,
            "baseColorFactor": pbr.get("baseColorFactor"),
        })

    return {
        "file": os.path.basename(filepath),
        "bytes": os.path.getsize(filepath),
        "material_count": len(mats),
        "material_names": [m.get("name") for m in mats],
        "primitives": len(prims),
        "prim_details": prim_info,
        "godot_min": [round(v, 3) for v in all_min],
        "godot_max": [round(v, 3) for v in all_max],
        "godot_dims_xyz": [round(all_max[i] - all_min[i], 3) for i in range(3)],
    }


def export_glb(obj: bpy.types.Object, filepath: str, expected_mats: int) -> dict:
    os.makedirs(os.path.dirname(filepath), exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    saved_loc = obj.location.copy()
    obj.location = Vector((0.0, 0.0, 0.0))

    assert len(obj.data.materials) == expected_mats, f"{obj.name}: expected {expected_mats} mats, got {len(obj.data.materials)}"

    bpy.ops.export_scene.gltf(
        filepath=filepath,
        use_selection=True,
        export_format="GLB",
        export_apply=True,
        export_yup=True,
        export_texcoords=True,
        export_normals=True,
        export_materials="EXPORT",
        export_attributes=True,
        export_vertex_color="MATERIAL",
    )
    obj.location = saved_loc
    info = verify_glb_binary(filepath)
    info["tris"] = tri_count(obj)
    info["blender_dims"] = [round(d, 3) for d in obj.dimensions]
    assert info["material_count"] == expected_mats, f"Binary mat mismatch on {filepath}: {info['material_count']}"
    print(f"[EXPORT_GLB] {json.dumps(info)}")
    return info


# ---------------------------------------------------------------------------
# CYCLES AUDIT CONTACT SHEETS (2 sheets)
# ---------------------------------------------------------------------------

def _add_axis_marker(origin: Vector, length: float = 3.0) -> list[bpy.types.Object]:
    objs = []
    specs = [
        ("AxisX", origin + Vector((length * 0.5, 0.0, 0.03)), (length, 0.12, 0.05), "#E03830"),
        ("AxisY", origin + Vector((0.0, length * 0.5, 0.03)), (0.12, length, 0.05), "#2EC850"),
    ]
    for name, pos, size, col_hex in specs:
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1.0, matrix=Matrix.Diagonal((size[0], size[1], size[2], 1.0)))
        mesh = bpy.data.meshes.new(name)
        bm.to_mesh(mesh)
        bm.free()
        o = bpy.data.objects.new(name, mesh)
        o.location = pos
        bpy.context.collection.objects.link(o)
        o.data.materials.append(make_solid_material(f"Mat_{name}_{col_hex}", col_hex, roughness=0.5))
        objs.append(o)
    return objs


def _add_clearance_box(origin: Vector, size: tuple[float, float, float], col_hex: str) -> bpy.types.Object:
    """Thin outline frame bar marking clear roadway opening width/height on audit renders."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0, matrix=Matrix.Diagonal((size[0], size[1], size[2], 1.0)))
    mesh = bpy.data.meshes.new("ClearanceCue")
    bm.to_mesh(mesh)
    bm.free()
    o = bpy.data.objects.new("ClearanceCue", mesh)
    o.location = origin
    bpy.context.collection.objects.link(o)
    o.data.materials.append(make_solid_material(f"Mat_Cue_{col_hex}", col_hex, roughness=0.45))
    return o


def _stitch_grid(tmp_paths: list[str], out_path: str, cols: int, rows: int, pw: int, ph: int, name: str) -> None:
    total_w = cols * pw
    total_h = rows * ph
    sheet = bpy.data.images.new(name, width=total_w, height=total_h, alpha=False)
    out_pixels = [0.0] * (total_w * total_h * 4)

    for idx, tmp_png in enumerate(tmp_paths):
        r = idx // cols
        c = idx % cols
        ox = c * pw
        oy = (rows - 1 - r) * ph
        img = bpy.data.images.load(tmp_png)
        px = list(img.pixels)
        for y in range(ph):
            s = y * pw * 4
            d = ((oy + y) * total_w + ox) * 4
            out_pixels[d : d + pw * 4] = px[s : s + pw * 4]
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


def render_audit_sheets(assets_1: list[bpy.types.Object], assets_2: list[bpy.types.Object]) -> None:
    os.makedirs(AUDIT_DIR, exist_ok=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 18
    scene.cycles.use_denoising = False
    scene.render.image_settings.file_format = "PNG"
    scene.view_settings.view_transform = "Standard"

    world = bpy.data.worlds.new("TimberRidgeAuditWorld")
    scene.world = world
    world.use_nodes = True
    bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = (0.74, 0.80, 0.88, 1.0)
    bg.inputs["Strength"].default_value = 0.85

    floor_bm = bmesh.new()
    bmesh.ops.create_grid(floor_bm, x_segments=1, y_segments=1, size=240.0)
    floor_mesh = bpy.data.meshes.new("AuditFloor")
    floor_bm.to_mesh(floor_mesh)
    floor_bm.free()
    floor_obj = bpy.data.objects.new("AuditFloor", floor_mesh)
    bpy.context.collection.objects.link(floor_obj)
    floor_obj.data.materials.append(make_solid_material("Mat_AuditFloor", "#7D7A6D", roughness=0.95))

    sun_data = bpy.data.lights.new("AuditSun", type="SUN")
    sun_data.energy = 3.2
    sun_data.color = (1.0, 0.94, 0.83)
    sun_obj = bpy.data.objects.new("AuditSun", sun_data)
    sun_obj.rotation_euler = (math.radians(46.0), math.radians(10.0), math.radians(-35.0))
    bpy.context.collection.objects.link(sun_obj)

    cam_data = bpy.data.cameras.new("AuditCam")
    cam_data.lens = 35.0
    cam_obj = bpy.data.objects.new("AuditCam", cam_data)
    bpy.context.collection.objects.link(cam_obj)
    scene.camera = cam_obj

    # Hide Sheet 2 assets while rendering Sheet 1
    for i, obj in enumerate(assets_2):
        obj.location = Vector((i * 40.0, 140.0, 0.0))

    temp_objs: list[bpy.types.Object] = []

    # --- Sheet 1: House, Teahouse, Spring (2x2 grid: 3 heroes + side/rear view of House) ---
    scene.render.resolution_x = 720
    scene.render.resolution_y = 450
    house, teahouse, spring = assets_1
    house.location = Vector((0.0, 0.0, 0.0))
    teahouse.location = Vector((20.0, 0.0, 0.0))
    spring.location = Vector((38.0, 0.0, 0.0))

    for loc in (house.location, teahouse.location, spring.location):
        temp_objs.extend(_add_axis_marker(loc, length=3.2))

    sheet1_views = [
        ("house_front3q", Vector((9.4, -12.6, 5.4)), Vector((0.0, -0.2, 3.4))),
        ("teahouse_front3q", Vector((28.8, -11.4, 4.4)), Vector((20.0, -0.2, 1.8))),
        ("spring_front3q", Vector((41.4, -5.2, 2.3)), Vector((38.0, 0.0, 1.05))),
        ("house_rear3q", Vector((-9.6, 10.6, 5.2)), Vector((0.0, 0.2, 3.2))),
    ]
    tmp1 = []
    for label, cam_pos, tgt in sheet1_views:
        cam_obj.location = cam_pos
        cam_obj.rotation_euler = (tgt - cam_pos).to_track_quat("-Z", "Y").to_euler()
        p = os.path.join(AUDIT_DIR, f"_tmp_tr1_{label}.png")
        scene.render.filepath = p
        bpy.ops.render.render(write_still=True)
        tmp1.append(p)
    _stitch_grid(tmp1, AUDIT_SHEET_1, cols=2, rows=2, pw=720, ph=450, name="AuditSheet1")

    # Hide Sheet 1 assets & clear cues
    for o in temp_objs:
        bpy.data.objects.remove(o, do_unlink=True)
    temp_objs.clear()
    for i, obj in enumerate(assets_1):
        obj.location = Vector((i * 25.0, -140.0, 0.0))

    # --- Sheet 2: Summit Arch, Stone Arch Bridge (elevated so arches & -6m piers show!), Retaining Wall ---
    summit, bridge, wall = assets_2
    summit.location = Vector((0.0, 0.0, 0.0))
    bridge.location = Vector((36.0, 0.0, 4.8))  # lifted slightly above audit floor so -6m piers & arches are clearly visible!
    wall.location = Vector((70.0, 0.0, 0.0))

    temp_objs.extend(_add_axis_marker(Vector((0.0, 0.0, 0.0)), length=5.0))
    # Road clearance guide strip on summit arch (11.4m wide x 7.0m tall cue frame)
    temp_objs.append(_add_clearance_box(Vector((0.0, 0.0, 0.04)), (11.2, 6.0, 0.06), "#38A8E0"))
    temp_objs.append(_add_clearance_box(Vector((0.0, 0.0, 7.00)), (10.0, 0.16, 0.12), "#E8C62E"))

    # Roadway deck clearance guide strip inside bridge (11.0m wide clear interior along Y!)
    temp_objs.extend(_add_axis_marker(Vector((36.0, 0.0, 4.82)), length=5.5))
    temp_objs.append(_add_clearance_box(Vector((36.0, 0.0, 4.78)), (11.0, 26.0, 0.08), "#38A8E0"))
    temp_objs.extend(_add_axis_marker(Vector((70.0, 0.0, 0.0)), length=3.2))

    sheet2_views = [
        ("summit_front", Vector((12.8, -19.5, 6.2)), Vector((0.0, 0.0, 4.2))),
        ("bridge_side3q", Vector((56.0, -24.5, 11.2)), Vector((36.0, 0.0, 2.8))),
        ("bridge_portal", Vector((36.0, -25.5, 8.6)), Vector((36.0, 0.0, 5.2))),
        ("retaining_wall", Vector((76.8, -7.2, 3.0)), Vector((70.0, 0.0, 1.05))),
    ]
    tmp2 = []
    for label, cam_pos, tgt in sheet2_views:
        cam_obj.location = cam_pos
        cam_obj.rotation_euler = (tgt - cam_pos).to_track_quat("-Z", "Y").to_euler()
        p = os.path.join(AUDIT_DIR, f"_tmp_tr2_{label}.png")
        scene.render.filepath = p
        bpy.ops.render.render(write_still=True)
        tmp2.append(p)
    _stitch_grid(tmp2, AUDIT_SHEET_2, cols=2, rows=2, pw=720, ph=450, name="AuditSheet2")

    # Clean up temporary audit objects before saving .blend
    for o in temp_objs + [floor_obj, sun_obj, cam_obj]:
        if o.name in bpy.data.objects:
            bpy.data.objects.remove(o, do_unlink=True)


def main() -> None:
    clear_scene()
    body_mat = make_vertex_color_material(BODY_MAT_NAME, roughness=0.88)
    window_mat = make_warm_window_material(WINDOW_MAT_NAME)

    house = build_env_house_highland_timber(body_mat, window_mat)
    teahouse = build_env_roadside_teahouse(body_mat, window_mat)
    spring = build_env_stone_spring(body_mat)
    summit = build_env_pass_summit_arch(body_mat)
    bridge = build_env_stone_arch_bridge(body_mat)
    wall = build_env_mossy_retaining_wall(body_mat)

    specs = [
        (house, "env_house_highland_timber.glb", 2),
        (teahouse, "env_roadside_teahouse.glb", 2),
        (spring, "env_stone_spring.glb", 1),
        (summit, "env_pass_summit_arch.glb", 1),
        (bridge, "env_stone_arch_bridge.glb", 1),
        (wall, "env_mossy_retaining_wall.glb", 1),
    ]

    summary = []
    for obj, filename, expected_mats in specs:
        info = export_glb(obj, os.path.join(MODELS_DIR, filename), expected_mats)
        summary.append(info)

    render_audit_sheets([house, teahouse, spring], [summit, bridge, wall])

    # Arrange showcase layout neatly in saved .blend
    house.location = Vector((0.0, 0.0, 0.0))
    teahouse.location = Vector((14.0, 0.0, 0.0))
    spring.location = Vector((26.0, 0.0, 0.0))
    summit.location = Vector((0.0, 22.0, 0.0))
    bridge.location = Vector((26.0, 22.0, 0.0))
    wall.location = Vector((46.0, 22.0, 0.0))

    os.makedirs(os.path.dirname(BLEND_PATH), exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=BLEND_PATH)
    print(f"[BLEND_SAVED] {BLEND_PATH}")
    print("[SUMMARY_JSON] " + json.dumps(summary, indent=2))


if __name__ == "__main__":
    main()
