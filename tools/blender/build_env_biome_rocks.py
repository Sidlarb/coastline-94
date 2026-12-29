"""
Coastline '94 — Blender 5.3.1 Biome Rocks, Cliffs & Roadside Barriers (Pack 17A)

Coordinate Axis Convention (verified against build_world_pack4.py & grand_tour_world.gd):
  - Blender +X  -> Godot +X  (wright / perpendicular to road centerline)
  - Blender +Y  -> Godot -Z  (wfwd / along road tangent — wall/fence LENGTH!)
  - Blender +Z  -> Godot +Y  (Up; z=0.0 is ground level; roots/posts extend into -Z skirt)

CRITICAL DRAW-CALL RULE:
  Every exported .glb has STRICTLY 1 material (1 mesh primitive / 1 surface) using
  per-corner Color Attribute "Col" wired through ShaderNodeVertexColor -> Principled BSDF
  Base Color, exported with export_vertex_color="MATERIAL" & export_attributes=True.

Exports 9 crisp flat-shaded low-poly glTF 2.0 (.glb) assets into assets/models/:
  Rocks & Cliffs (~110-190 tris each):
    1. rock_aegean_limestone_slab.glb   (~3.4 x 2.4 x 2.0m, -0.40m skirt)
    2. rock_aegean_sea_stack.glb        (~4.8 x 4.2 x 6.5m, -0.80m skirt)
    3. rock_canyon_butte_block.glb      (~4.6 x 3.6 x 3.8m, -0.55m skirt)
    4. rock_canyon_spire.glb            (~2.8 x 2.6 x 5.8m, -0.65m skirt)
    5. rock_alpine_granite_crag.glb     (~4.0 x 3.2 x 4.4m, -0.55m skirt)
    6. rock_forest_mossy_boulder.glb    (~2.6 x 2.2 x 1.7m, -0.40m skirt)

  Roadside Walls & Fences (length along Blender Y -> Godot Z, skirt >= -0.18m):
    7. env_fence_rural_postrail.glb     (6.2m span, ~110 tris)
    8. env_wall_canyon_adobe.glb        (6.6m span, ~110 tris)
    9. env_barrier_alpine_stone.glb     (6.2m span, ~140 tris)

Saves assets/blender/coastline94_env_biome_rocks.blend and renders 2 Cycles audit sheets.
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
BLEND_PATH = os.path.join(PROJECT_ROOT, "assets", "blender", "coastline94_env_biome_rocks.blend")
MODELS_DIR = os.path.join(PROJECT_ROOT, "assets", "models")
AUDIT_DIR = r"C:\Users\mehme\.gemini\antigravity\brain\f50c5d20-b105-4f1c-90eb-6cc6ee229cba"
AUDIT_ROCKS_PNG = os.path.join(AUDIT_DIR, "audit_biome_rocks.png")
AUDIT_BARRIERS_PNG = os.path.join(AUDIT_DIR, "audit_biome_barriers.png")

COLOR_ATTR_NAME = "Col"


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


def make_vertex_color_material(name: str, roughness: float = 0.90, metallic: float = 0.0) -> bpy.types.Material:
    """Single Principled BSDF material driven solely by Corner Color Attribute 'Col'."""
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()

    out = nt.nodes.new("ShaderNodeOutputMaterial")
    out.location = (400, 0)

    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.location = (80, 0)
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    if "Specular IOR Level" in bsdf.inputs:
        bsdf.inputs["Specular IOR Level"].default_value = 0.25

    vcol = nt.nodes.new("ShaderNodeVertexColor")
    vcol.layer_name = COLOR_ATTR_NAME
    vcol.location = (-240, 0)

    nt.links.new(vcol.outputs["Color"], bsdf.inputs["Base Color"])
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    mat.diffuse_color = (0.75, 0.72, 0.68, 1.0)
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


class VertexColorMeshBuilder:
    """Single-material bmesh builder storing crisp per-face linear RGBA colors into corner attribute 'Col'."""

    def __init__(self, name: str, material: bpy.types.Material) -> None:
        self.name = name
        self.material = material
        self.bm = bmesh.new()
        self.color_layer = self.bm.loops.layers.color.new(COLOR_ATTR_NAME)

    def paint_faces(self, faces: list[bmesh.types.BMFace], rgba: tuple[float, float, float, float]) -> None:
        for f in faces:
            if not f.is_valid:
                continue
            f.material_index = 0
            f.smooth = False
            for loop in f.loops:
                loop[self.color_layer] = rgba

    def paint_faces_by_fn(self, faces: list[bmesh.types.BMFace], color_fn) -> None:
        for f in faces:
            if not f.is_valid:
                continue
            f.material_index = 0
            f.smooth = False
            f.normal_update()
            center = f.calc_center_median()
            rgba = color_fn(f, center, f.normal)
            for loop in f.loops:
                loop[self.color_layer] = rgba

    def add_box(
        self,
        center: tuple[float, float, float],
        size: tuple[float, float, float],
        rgba: tuple[float, float, float, float],
        rot_euler: tuple[float, float, float] = (0.0, 0.0, 0.0),
        top_rgba: tuple[float, float, float, float] | None = None,
        bottom_rgba: tuple[float, float, float, float] | None = None,
        shade_jitter: float = 0.0,
        seed: int = 0,
    ) -> list[bmesh.types.BMFace]:
        rot = Euler(rot_euler, "XYZ").to_matrix().to_4x4()
        mat = Matrix.Translation(Vector(center)) @ rot @ Matrix.Diagonal((size[0], size[1], size[2], 1.0))
        res = bmesh.ops.create_cube(self.bm, size=1.0, matrix=mat)
        faces = list({f for v in res["verts"] for f in v.link_faces})
        rng = random.Random(seed)
        for f in faces:
            f.material_index = 0
            f.smooth = False
            f.normal_update()
            c = rgba
            if top_rgba is not None and f.normal.z > 0.65:
                c = top_rgba
            elif bottom_rgba is not None and f.normal.z < -0.65:
                c = bottom_rgba
            if shade_jitter > 0.0:
                c = scale_rgb(c, 1.0 + rng.uniform(-shade_jitter, shade_jitter))
            for loop in f.loops:
                loop[self.color_layer] = c
        return faces

    def add_tapered_box(
        self,
        center_xy: tuple[float, float],
        z_bot: float,
        z_top: float,
        size_bot: tuple[float, float],
        size_top: tuple[float, float],
        rgba: tuple[float, float, float, float],
        top_rgba: tuple[float, float, float, float] | None = None,
        yaw: float = 0.0,
        tilt_xy: tuple[float, float] = (0.0, 0.0),
        top_shift_xy: tuple[float, float] = (0.0, 0.0),
        cap_bottom: bool = False,
        shade_jitter: float = 0.0,
        seed: int = 0,
    ) -> list[bmesh.types.BMFace]:
        cx, cy = center_xy
        bx, by = size_bot[0] * 0.5, size_bot[1] * 0.5
        tx, ty = size_top[0] * 0.5, size_top[1] * 0.5
        sx, sy = top_shift_xy
        rot = Euler((0.0, 0.0, yaw), "XYZ").to_matrix()

        bot_local = [Vector((-bx, -by, 0.0)), Vector((bx, -by, 0.0)), Vector((bx, by, 0.0)), Vector((-bx, by, 0.0))]
        top_local = [Vector((-tx, -ty, 0.0)), Vector((tx, -ty, 0.0)), Vector((tx, ty, 0.0)), Vector((-tx, ty, 0.0))]

        bot_v = [self.bm.verts.new(Vector((cx, cy, z_bot)) + rot @ p) for p in bot_local]
        top_v = []
        for p in top_local:
            dz = p.x * tilt_xy[0] + p.y * tilt_xy[1]
            top_v.append(self.bm.verts.new(Vector((cx + sx, cy + sy, z_top + dz)) + rot @ p))

        faces = []
        for i in range(4):
            j = (i + 1) % 4
            faces.append(self.bm.faces.new((bot_v[i], bot_v[j], top_v[j], top_v[i])))
        faces.append(self.bm.faces.new(top_v))
        if cap_bottom:
            faces.append(self.bm.faces.new(list(reversed(bot_v))))

        rng = random.Random(seed)
        for f in faces:
            f.material_index = 0
            f.smooth = False
            f.normal_update()
            c = top_rgba if (top_rgba is not None and f.normal.z > 0.55) else rgba
            if shade_jitter > 0.0:
                c = scale_rgb(c, 1.0 + rng.uniform(-shade_jitter, shade_jitter))
            for loop in f.loops:
                loop[self.color_layer] = c
        return faces

    def add_strata_hull(
        self,
        rings: list[tuple[float, float, float, float, float, float]],
        ring_colors: list[tuple[float, float, float, float]],
        top_color: tuple[float, float, float, float],
        sides: int = 7,
        jitter_xy: float = 0.14,
        jitter_z: float = 0.06,
        twist_per_ring: float = 0.12,
        base_yaw: float = 0.0,
        seed: int = 1,
        cap_bottom: bool = False,
        cap_top_peak: float = 0.0,
        facet_jitter: float = 0.04,
        normal_color_fn=None,
    ) -> list[bmesh.types.BMFace]:
        """
        Build a crisp low-poly stacked rock/cliff hull from rings:
          each ring = (center_x, center_y, z, rx, ry, angle_offset_extra)
        ring_colors[i] colors the band between ring i and ring i+1.
        """
        rng = random.Random(seed)
        # Share radial variation lightly across rings so vertical ridges read cohesively
        radial_base = [1.0 + rng.uniform(-jitter_xy, jitter_xy) for _ in range(sides)]
        vert_rings: list[list[bmesh.types.BMVert]] = []

        for r_idx, (cx, cy, cz, rx, ry, extra_yaw) in enumerate(rings):
            ang0 = base_yaw + r_idx * twist_per_ring + extra_yaw
            vring = []
            for s in range(sides):
                ang = ang0 + (2.0 * math.pi * s) / sides
                r_mod = radial_base[s] * (1.0 + rng.uniform(-jitter_xy * 0.55, jitter_xy * 0.55))
                x = cx + math.cos(ang) * rx * r_mod
                y = cy + math.sin(ang) * ry * r_mod
                dz = rng.uniform(-jitter_z, jitter_z) if r_idx > 0 else 0.0
                vring.append(self.bm.verts.new((x, y, cz + dz)))
            vert_rings.append(vring)

        created_faces: list[bmesh.types.BMFace] = []
        for r_idx in range(len(vert_rings) - 1):
            r0 = vert_rings[r_idx]
            r1 = vert_rings[r_idx + 1]
            band_col = ring_colors[min(r_idx, len(ring_colors) - 1)]
            for s in range(sides):
                sn = (s + 1) % sides
                f = self.bm.faces.new((r0[s], r0[sn], r1[sn], r1[s]))
                f.material_index = 0
                f.smooth = False
                f.normal_update()
                if normal_color_fn is not None:
                    c = normal_color_fn(f, f.calc_center_median(), f.normal, band_col)
                else:
                    c = band_col
                if facet_jitter > 0.0:
                    c = scale_rgb(c, 1.0 + rng.uniform(-facet_jitter, facet_jitter))
                for loop in f.loops:
                    loop[self.color_layer] = c
                created_faces.append(f)

        top_ring = vert_rings[-1]
        if cap_top_peak > 0.001:
            tcx = sum(v.co.x for v in top_ring) / sides
            tcy = sum(v.co.y for v in top_ring) / sides
            tcz = sum(v.co.z for v in top_ring) / sides + cap_top_peak
            peak_v = self.bm.verts.new((tcx + rng.uniform(-0.12, 0.12), tcy + rng.uniform(-0.12, 0.12), tcz))
            for s in range(sides):
                sn = (s + 1) % sides
                f = self.bm.faces.new((top_ring[s], top_ring[sn], peak_v))
                f.material_index = 0
                f.smooth = False
                f.normal_update()
                c = top_color
                if normal_color_fn is not None:
                    c = normal_color_fn(f, f.calc_center_median(), f.normal, top_color)
                if facet_jitter > 0.0:
                    c = scale_rgb(c, 1.0 + rng.uniform(-facet_jitter, facet_jitter))
                for loop in f.loops:
                    loop[self.color_layer] = c
                created_faces.append(f)
        else:
            f = self.bm.faces.new(top_ring)
            f.material_index = 0
            f.smooth = False
            f.normal_update()
            c = top_color
            if normal_color_fn is not None:
                c = normal_color_fn(f, f.calc_center_median(), f.normal, top_color)
            for loop in f.loops:
                loop[self.color_layer] = c
            created_faces.append(f)

        if cap_bottom:
            fb = self.bm.faces.new(list(reversed(vert_rings[0])))
            fb.material_index = 0
            fb.smooth = False
            for loop in fb.loops:
                loop[self.color_layer] = ring_colors[0]
            created_faces.append(fb)

        return created_faces

    def add_prism_beam(
        self,
        p0: tuple[float, float, float],
        p1: tuple[float, float, float],
        half_w: float,
        half_h: float,
        rgba: tuple[float, float, float, float],
        top_rgba: tuple[float, float, float, float] | None = None,
        bottom_rgba: tuple[float, float, float, float] | None = None,
        cap_ends: bool = True,
        shade_jitter: float = 0.0,
        seed: int = 0,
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
            f.material_index = 0
            f.smooth = False
            f.normal_update()
            c = rgba
            if top_rgba is not None and f.normal.z > 0.55:
                c = top_rgba
            elif bottom_rgba is not None and f.normal.z < -0.55:
                c = bottom_rgba
            if shade_jitter > 0.0:
                c = scale_rgb(c, 1.0 + rng.uniform(-shade_jitter, shade_jitter))
            for loop in f.loops:
                loop[self.color_layer] = c
        return faces

    def finalize(self) -> bpy.types.Object:
        bmesh.ops.recalc_face_normals(self.bm, faces=self.bm.faces)
        mesh = bpy.data.meshes.new(self.name)
        self.bm.to_mesh(mesh)
        self.bm.free()

        # Ensure flat shading across every polygon & active color attribute
        mesh.polygons.foreach_set("use_smooth", [False] * len(mesh.polygons))
        col_attr = mesh.color_attributes.get(COLOR_ATTR_NAME)
        if col_attr is not None:
            mesh.color_attributes.active_color = col_attr
            mesh.color_attributes.render_color_index = list(mesh.color_attributes).index(col_attr)

        if not mesh.uv_layers:
            mesh.uv_layers.new(name="UVMap")

        obj = bpy.data.objects.new(self.name, mesh)
        bpy.context.collection.objects.link(obj)
        obj.data.materials.clear()
        obj.data.materials.append(self.material)
        return obj


# ---------------------------------------------------------------------------
# 6 BIOME ROCKS & CLIFF FORMATIONS (1 material each, ~110-190 tris)
# ---------------------------------------------------------------------------

def build_rock_aegean_limestone_slab() -> bpy.types.Object:
    """Sun-bleached cream/warm-grey stepped Mediterranean limestone outcrop (~3.4x2.4x2.0m, -0.40m skirt)."""
    mat = make_vertex_color_material("Mat_RockAegeanLimestone", roughness=0.92)
    mb = VertexColorMeshBuilder("RockAegeanLimestoneSlab", mat)

    c_skirt = hex_rgba("#8D8677")
    c_mid_a = hex_rgba("#B9B09E")
    c_mid_b = hex_rgba("#D1C8B4")
    c_top = hex_rgba("#E4DAC6")
    c_moss = hex_rgba("#76824F")

    def karst_shade(f, center, normal, base):
        if center.z < -0.05:
            return mix_rgba(c_skirt, base, 0.35)
        if normal.z > 0.70 and center.z > 0.72:
            return mix_rgba(c_top, c_moss, 0.30 if (center.x > 0.25 and center.z < 1.55) else 0.0)
        if normal.z > 0.45:
            return mix_rgba(base, c_top, 0.50)
        if normal.z < -0.25:
            return scale_rgb(base, 0.76)
        return base

    # Main stepped karst slab
    mb.add_strata_hull(
        rings=[
            (-0.18, 0.05, -0.40, 1.58, 1.14, 0.0),
            (-0.20, 0.06, 0.45, 1.50, 1.06, 0.08),
            (-0.12, 0.02, 1.16, 1.30, 0.90, -0.06),
            (-0.22, -0.02, 1.88, 0.92, 0.64, 0.12),
        ],
        ring_colors=[c_skirt, c_mid_a, c_mid_b],
        top_color=c_top,
        sides=7,
        jitter_xy=0.14,
        jitter_z=0.07,
        twist_per_ring=0.09,
        base_yaw=0.25,
        seed=101,
        cap_top_peak=0.14,
        facet_jitter=0.05,
        normal_color_fn=karst_shade,
    )

    # Lower right-side stepped terrace shelf
    mb.add_strata_hull(
        rings=[
            (0.94, -0.18, -0.40, 0.86, 0.74, 0.0),
            (0.98, -0.14, 0.35, 0.80, 0.68, -0.10),
            (0.90, -0.16, 1.02, 0.68, 0.58, 0.06),
        ],
        ring_colors=[c_skirt, c_mid_b],
        top_color=mix_rgba(c_top, c_moss, 0.24),
        sides=6,
        jitter_xy=0.14,
        jitter_z=0.05,
        twist_per_ring=0.12,
        base_yaw=0.70,
        seed=102,
        cap_top_peak=0.05,
        facet_jitter=0.05,
        normal_color_fn=karst_shade,
    )

    # Flanking front-left fractured wedge slab for stepped silhouette
    mb.add_strata_hull(
        rings=[
            (-0.98, -0.52, -0.40, 0.70, 0.56, 0.0),
            (-0.95, -0.48, 0.28, 0.62, 0.48, 0.14),
            (-0.88, -0.42, 0.78, 0.48, 0.38, -0.06),
        ],
        ring_colors=[c_skirt, c_mid_a],
        top_color=c_top,
        sides=5,
        jitter_xy=0.15,
        jitter_z=0.04,
        twist_per_ring=0.10,
        base_yaw=1.40,
        seed=103,
        cap_top_peak=0.08,
        facet_jitter=0.05,
        normal_color_fn=karst_shade,
    )

    # Small dry scree boulder at base edge
    mb.add_strata_hull(
        rings=[
            (0.32, 0.80, -0.35, 0.50, 0.38, 0.0),
            (0.30, 0.78, 0.36, 0.36, 0.28, 0.18),
        ],
        ring_colors=[c_mid_a],
        top_color=c_mid_b,
        sides=5,
        jitter_xy=0.15,
        jitter_z=0.04,
        base_yaw=0.45,
        seed=104,
        cap_top_peak=0.10,
        facet_jitter=0.05,
        normal_color_fn=karst_shade,
    )

    return mb.finalize()


def build_rock_aegean_sea_stack() -> bpy.types.Object:
    """Tall coastal eroded limestone headland buttress / sea stack (~4.8x4.2x6.5m, -0.80m skirt)."""
    mat = make_vertex_color_material("Mat_RockAegeanSeaStack", roughness=0.92)
    mb = VertexColorMeshBuilder("RockAegeanSeaStack", mat)

    c_wet = hex_rgba("#5A6E69")
    c_lower = hex_rgba("#999384")
    c_ochre = hex_rgba("#CCB489")
    c_cream = hex_rgba("#E4DAC6")
    c_scrub = hex_rgba("#647A40")

    def stack_shade(f, center, normal, base):
        if center.z < 0.72:
            t = max(0.0, min(1.0, (center.z + 0.3) / 1.05))
            return mix_rgba(c_wet, c_lower, t)
        if normal.z > 0.58 and center.z > 4.6:
            return c_scrub
        if normal.z > 0.42 and center.z > 2.2:
            return mix_rgba(c_cream, c_scrub, 0.24)
        if normal.z < -0.22:
            return scale_rgb(base, 0.72)
        return base

    # Main tall wave-undercut sea stack pillar with crisp stepped karst headland silhouette
    mb.add_strata_hull(
        rings=[
            (0.0, 0.0, -0.80, 1.98, 1.66, 0.0),
            (0.08, -0.06, 0.72, 1.32, 1.18, 0.12),   # stronger wave-eroded undercut waist
            (0.24, 0.04, 2.08, 1.88, 1.54, -0.06),   # bold flaring coastal limestone shelf
            (0.38, 0.10, 3.45, 1.58, 1.36, 0.14),    # carved wind-eroded mid ledge
            (0.20, -0.04, 4.92, 1.96, 1.58, 0.04),   # dramatic overhanging karst headland cap
            (0.14, -0.08, 6.22, 1.48, 1.18, -0.10),  # flat rugged plateau crown
        ],
        ring_colors=[c_wet, c_lower, c_ochre, c_cream, c_cream],
        top_color=c_scrub,
        sides=7,
        jitter_xy=0.18,
        jitter_z=0.15,
        twist_per_ring=0.07,
        base_yaw=0.22,
        seed=201,
        cap_top_peak=0.28,
        facet_jitter=0.06,
        normal_color_fn=stack_shade,
    )

    # Prominent secondary leaning cliff buttress welded on left flank
    mb.add_strata_hull(
        rings=[
            (-1.38, -0.45, -0.80, 1.24, 1.08, 0.0),
            (-1.28, -0.40, 0.85, 0.96, 0.86, 0.12),
            (-1.05, -0.28, 2.65, 1.06, 0.88, -0.08),
            (-0.88, -0.18, 4.18, 0.72, 0.60, 0.08),
        ],
        ring_colors=[c_wet, c_lower, c_ochre],
        top_color=mix_rgba(c_cream, c_scrub, 0.30),
        sides=6,
        jitter_xy=0.18,
        jitter_z=0.12,
        twist_per_ring=0.06,
        base_yaw=1.10,
        seed=202,
        cap_top_peak=0.26,
        facet_jitter=0.06,
        normal_color_fn=stack_shade,
    )

    # Low reef spur on opposite waterline edge
    mb.add_strata_hull(
        rings=[
            (1.48, 0.82, -0.80, 0.98, 0.86, 0.0),
            (1.42, 0.78, 0.76, 0.80, 0.70, 0.12),
            (1.30, 0.70, 1.92, 0.62, 0.52, -0.08),
        ],
        ring_colors=[c_wet, c_lower],
        top_color=c_ochre,
        sides=5,
        jitter_xy=0.18,
        jitter_z=0.06,
        base_yaw=0.60,
        seed=203,
        cap_top_peak=0.16,
        facet_jitter=0.05,
        normal_color_fn=stack_shade,
    )

    return mb.finalize()


def build_rock_canyon_butte_block() -> bpy.types.Object:
    """Stratified terracotta red/ochre sandstone cliff block (~4.6x3.6x3.8m, -0.55m skirt)."""
    mat = make_vertex_color_material("Mat_RockCanyonButte", roughness=0.93)
    mb = VertexColorMeshBuilder("RockCanyonButteBlock", mat)

    c_iron = hex_rgba("#8F3C26")
    c_terra = hex_rgba("#BA5436")
    c_rust = hex_rgba("#D4682E")
    c_ochre = hex_rgba("#E0964A")
    c_sand = hex_rgba("#E6BC78")
    c_clay = hex_rgba("#A3462E")

    def butte_shade(f, center, normal, base):
        if normal.z > 0.70:
            return mix_rgba(c_sand, c_ochre, 0.20)
        if normal.z < -0.25:
            return scale_rgb(base, 0.72)
        return base

    # Main stepped mesa block with crisp sedimentary sandstone strata ledges
    mb.add_strata_hull(
        rings=[
            (-0.10, 0.0, -0.55, 2.30, 1.74, 0.0),   # wide talus skirt
            (-0.12, 0.02, 0.56, 1.98, 1.54, 0.04),
            (-0.08, -0.02, 1.28, 1.82, 1.40, -0.03),
            (-0.06, 0.04, 1.98, 2.02, 1.54, 0.05),   # projecting ochre sandstone ledge
            (-0.02, 0.02, 2.75, 1.70, 1.30, -0.04),
            (0.0, 0.0, 3.36, 1.88, 1.42, 0.02),      # bold caprock lip
            (0.02, 0.0, 3.82, 1.62, 1.20, 0.0),      # flat sun-baked mesa top
        ],
        ring_colors=[c_iron, c_terra, c_ochre, c_clay, c_rust, c_sand],
        top_color=c_sand,
        sides=7,
        jitter_xy=0.12,
        jitter_z=0.05,
        twist_per_ring=0.02,
        base_yaw=0.18,
        seed=301,
        cap_top_peak=0.04,
        facet_jitter=0.04,
        normal_color_fn=butte_shade,
    )

    # Side terraced shoulder block
    mb.add_strata_hull(
        rings=[
            (1.44, -0.35, -0.55, 1.04, 0.94, 0.0),
            (1.42, -0.32, 0.65, 0.90, 0.80, 0.06),
            (1.38, -0.28, 1.62, 0.86, 0.74, -0.05),
            (1.36, -0.26, 2.22, 0.68, 0.60, 0.03),
        ],
        ring_colors=[c_iron, c_rust, c_ochre],
        top_color=c_sand,
        sides=6,
        jitter_xy=0.12,
        jitter_z=0.04,
        twist_per_ring=0.04,
        base_yaw=0.52,
        seed=302,
        cap_top_peak=0.02,
        facet_jitter=0.04,
        normal_color_fn=butte_shade,
    )

    # Small angular fallen sandstone block on left apron
    mb.add_strata_hull(
        rings=[
            (-1.55, 0.62, -0.50, 0.64, 0.52, 0.0),
            (-1.52, 0.60, 0.76, 0.44, 0.36, 0.14),
        ],
        ring_colors=[c_terra],
        top_color=c_ochre,
        sides=5,
        jitter_xy=0.15,
        jitter_z=0.04,
        base_yaw=0.85,
        seed=303,
        cap_top_peak=0.08,
        facet_jitter=0.04,
        normal_color_fn=butte_shade,
    )

    return mb.finalize()


def build_rock_canyon_spire() -> bpy.types.Object:
    """Weathered sandstone pillar/hoodoo formation (~2.8x2.6x5.8m, -0.65m skirt)."""
    mat = make_vertex_color_material("Mat_RockCanyonSpire", roughness=0.93)
    mb = VertexColorMeshBuilder("RockCanyonSpire", mat)

    c_iron = hex_rgba("#8F3C26")
    c_terra = hex_rgba("#BA5436")
    c_rust = hex_rgba("#D4682E")
    c_ochre = hex_rgba("#E0964A")
    c_sand = hex_rgba("#E6BC78")
    c_dark_band = hex_rgba("#823724")

    def hoodoo_shade(f, center, normal, base):
        if normal.z > 0.66:
            return mix_rgba(c_sand, c_ochre, 0.18)
        if normal.z < -0.25:
            return scale_rgb(base, 0.68)
        return base

    # Main hoodoo spire with classic eroded waist & wide overhanging flat caprock
    mb.add_strata_hull(
        rings=[
            (0.0, 0.0, -0.65, 1.34, 1.24, 0.0),
            (0.02, 0.0, 0.55, 1.06, 0.98, 0.08),
            (0.04, -0.02, 1.48, 0.68, 0.62, -0.06),   # lower eroded pinch
            (0.02, 0.02, 2.38, 0.92, 0.82, 0.09),     # projecting sandstone ring
            (0.0, 0.04, 3.18, 0.72, 0.66, -0.04),
            (0.04, 0.02, 4.02, 0.56, 0.50, 0.06),     # slender hoodoo neck
            (0.06, 0.0, 4.65, 1.12, 1.00, 0.02),      # wide caprock overhang!
            (0.06, -0.02, 5.46, 0.96, 0.86, -0.05),
        ],
        ring_colors=[c_iron, c_terra, c_ochre, c_dark_band, c_rust, c_ochre, c_sand],
        top_color=c_sand,
        sides=7,
        jitter_xy=0.13,
        jitter_z=0.05,
        twist_per_ring=0.05,
        base_yaw=0.35,
        seed=401,
        cap_top_peak=0.22,
        facet_jitter=0.04,
        normal_color_fn=hoodoo_shade,
    )

    # Companion mini-spire hugging the base for asymmetrical silhouette
    mb.add_strata_hull(
        rings=[
            (-0.88, -0.35, -0.65, 0.66, 0.58, 0.0),
            (-0.84, -0.32, 0.75, 0.48, 0.42, 0.12),
            (-0.78, -0.28, 1.98, 0.36, 0.32, -0.06),
            (-0.76, -0.26, 2.55, 0.52, 0.46, 0.04),
        ],
        ring_colors=[c_iron, c_rust, c_ochre],
        top_color=c_sand,
        sides=5,
        jitter_xy=0.13,
        jitter_z=0.04,
        twist_per_ring=0.06,
        base_yaw=1.20,
        seed=402,
        cap_top_peak=0.34,
        facet_jitter=0.04,
        normal_color_fn=hoodoo_shade,
    )

    return mb.finalize()


def build_rock_alpine_granite_crag() -> bpy.types.Object:
    """Sharp angular slate-grey alpine granite crag with snow-dusted top facets (~4.0x3.2x4.4m, -0.55m skirt)."""
    mat = make_vertex_color_material("Mat_RockAlpineGranite", roughness=0.88)
    mb = VertexColorMeshBuilder("RockAlpineGraniteCrag", mat)

    c_deep = hex_rgba("#4A525E")
    c_mid = hex_rgba("#6E7784")
    c_light = hex_rgba("#909AA8")
    c_snow = hex_rgba("#EBF0F5")
    c_frost = hex_rgba("#C4CFD9")

    def alpine_shade(f, center, normal, base):
        if normal.z >= 0.38 and center.z >= 1.50:
            return c_snow
        if normal.z >= 0.50 and center.z >= 0.70:
            return mix_rgba(c_frost, c_snow, 0.55)
        if normal.z >= 0.56 and center.z >= 0.15:
            return mix_rgba(base, c_frost, 0.58)
        if center.z < -0.05:
            return scale_rgb(c_deep, 0.88)
        if normal.z < -0.20:
            return scale_rgb(base, 0.76)
        return base

    # Main tall angular peak shard leaning asymmetrically +X/-Y
    mb.add_strata_hull(
        rings=[
            (-0.28, 0.08, -0.55, 1.72, 1.38, 0.0),
            (-0.14, -0.04, 0.92, 1.52, 1.18, 0.16),
            (0.18, 0.08, 2.28, 1.12, 0.84, -0.10),
            (0.46, 0.12, 3.42, 0.62, 0.48, 0.18),
        ],
        ring_colors=[c_deep, c_mid, c_light],
        top_color=c_snow,
        sides=6,
        jitter_xy=0.22,
        jitter_z=0.18,
        twist_per_ring=0.16,
        base_yaw=0.28,
        seed=501,
        cap_top_peak=0.92,
        facet_jitter=0.06,
        normal_color_fn=alpine_shade,
    )

    # Secondary sharp buttress ridge leaning strongly left for craggy mountain silhouette
    mb.add_strata_hull(
        rings=[
            (-1.08, -0.34, -0.55, 1.10, 0.90, 0.0),
            (-1.20, -0.26, 0.78, 0.92, 0.78, -0.14),
            (-1.34, -0.14, 2.12, 0.58, 0.46, 0.16),
        ],
        ring_colors=[c_deep, c_mid],
        top_color=c_snow,
        sides=5,
        jitter_xy=0.20,
        jitter_z=0.14,
        twist_per_ring=0.12,
        base_yaw=0.95,
        seed=502,
        cap_top_peak=0.80,
        facet_jitter=0.06,
        normal_color_fn=alpine_shade,
    )

    # Jagged lower right granite shoulder shard
    mb.add_strata_hull(
        rings=[
            (1.16, 0.25, -0.55, 1.02, 0.86, 0.0),
            (1.26, 0.18, 0.68, 0.84, 0.70, 0.14),
            (1.22, 0.10, 1.62, 0.54, 0.42, -0.12),
        ],
        ring_colors=[c_deep, c_light],
        top_color=c_frost,
        sides=5,
        jitter_xy=0.18,
        jitter_z=0.10,
        twist_per_ring=0.10,
        base_yaw=1.65,
        seed=503,
        cap_top_peak=0.58,
        facet_jitter=0.06,
        normal_color_fn=alpine_shade,
    )

    # Fractured foreground granite block
    mb.add_strata_hull(
        rings=[
            (0.18, -1.04, -0.50, 0.76, 0.58, 0.0),
            (0.16, -0.96, 0.48, 0.56, 0.44, 0.22),
        ],
        ring_colors=[c_mid],
        top_color=c_frost,
        sides=5,
        jitter_xy=0.16,
        jitter_z=0.07,
        base_yaw=0.45,
        seed=504,
        cap_top_peak=0.36,
        facet_jitter=0.05,
        normal_color_fn=alpine_shade,
    )

    # Rear low fractured talus fin (pushes silhouette fullness & tri count into ~120-135 sweet spot)
    mb.add_strata_hull(
        rings=[
            (-0.42, 0.96, -0.50, 0.86, 0.62, 0.0),
            (-0.46, 0.92, 0.82, 0.56, 0.42, 0.14),
        ],
        ring_colors=[c_deep],
        top_color=c_frost,
        sides=5,
        jitter_xy=0.18,
        jitter_z=0.08,
        base_yaw=2.10,
        seed=505,
        cap_top_peak=0.48,
        facet_jitter=0.05,
        normal_color_fn=alpine_shade,
    )

    return mb.finalize()


def build_rock_forest_mossy_boulder() -> bpy.types.Object:
    """Rounded dark woodland boulder cluster with lush mossy green cap facets (~2.6x2.2x1.7m, -0.40m skirt)."""
    mat = make_vertex_color_material("Mat_RockForestMossy", roughness=0.92)
    mb = VertexColorMeshBuilder("RockForestMossyBoulder", mat)

    c_dark = hex_rgba("#4A4D43")
    c_rock = hex_rgba("#64685B")
    c_damp = hex_rgba("#4F703A")
    c_moss = hex_rgba("#668F44")
    c_moss_hi = hex_rgba("#82AB54")

    def moss_shade(f, center, normal, base):
        if center.z < -0.05:
            return c_dark
        if normal.z >= 0.52:
            return c_moss_hi if center.z > 0.88 else c_moss
        if normal.z >= 0.28:
            return mix_rgba(c_damp, c_moss, 0.52)
        if normal.z < -0.22:
            return scale_rgb(c_dark, 0.82)
        return base

    # Main rounded mossy woodland boulder (slightly broader, natural forest weight)
    mb.add_strata_hull(
        rings=[
            (-0.18, 0.04, -0.40, 1.08, 0.92, 0.0),
            (-0.20, 0.06, 0.26, 1.18, 1.02, 0.08),
            (-0.14, 0.02, 0.90, 1.00, 0.86, -0.06),
            (-0.12, 0.0, 1.40, 0.62, 0.52, 0.14),
        ],
        ring_colors=[c_dark, c_rock, c_rock],
        top_color=c_moss_hi,
        sides=7,
        jitter_xy=0.14,
        jitter_z=0.06,
        twist_per_ring=0.14,
        base_yaw=0.30,
        seed=601,
        cap_top_peak=0.22,
        facet_jitter=0.05,
        normal_color_fn=moss_shade,
    )

    # Nestled side boulder on +X
    mb.add_strata_hull(
        rings=[
            (0.78, -0.28, -0.40, 0.58, 0.52, 0.0),
            (0.80, -0.26, 0.22, 0.64, 0.56, -0.10),
            (0.76, -0.22, 0.72, 0.44, 0.38, 0.12),
        ],
        ring_colors=[c_dark, c_rock],
        top_color=c_moss,
        sides=6,
        jitter_xy=0.15,
        jitter_z=0.05,
        twist_per_ring=0.10,
        base_yaw=0.95,
        seed=602,
        cap_top_peak=0.16,
        facet_jitter=0.05,
        normal_color_fn=moss_shade,
    )

    # Smaller mossy stone tucked in front-left
    mb.add_strata_hull(
        rings=[
            (-0.78, -0.58, -0.38, 0.46, 0.40, 0.0),
            (-0.76, -0.55, 0.18, 0.48, 0.42, 0.14),
            (-0.72, -0.52, 0.54, 0.30, 0.26, -0.06),
        ],
        ring_colors=[c_dark, c_rock],
        top_color=c_moss,
        sides=5,
        jitter_xy=0.15,
        jitter_z=0.04,
        base_yaw=1.40,
        seed=603,
        cap_top_peak=0.12,
        facet_jitter=0.05,
        normal_color_fn=moss_shade,
    )

    # Extra damp rear moss-capped pebble node for rich 360 silhouette (~120 tris)
    mb.add_strata_hull(
        rings=[
            (0.18, 0.86, -0.36, 0.48, 0.40, 0.0),
            (0.16, 0.82, 0.28, 0.38, 0.32, 0.18),
        ],
        ring_colors=[c_dark],
        top_color=c_moss_hi,
        sides=5,
        jitter_xy=0.15,
        jitter_z=0.04,
        base_yaw=2.20,
        seed=604,
        cap_top_peak=0.12,
        facet_jitter=0.05,
        normal_color_fn=moss_shade,
    )

    return mb.finalize()


# ---------------------------------------------------------------------------
# 3 BIOME ROADSIDE WALL / FENCE SEGMENTS (Length along Blender Y -> Godot Z)
# ---------------------------------------------------------------------------

def build_env_fence_rural_postrail() -> bpy.types.Object:
    """90s rural weathered 2-rail split-timber pasture fence (6.2m along Y, -0.22m post skirt, ~110 tris)."""
    mat = make_vertex_color_material("Mat_EnvFenceRural", roughness=0.92)
    mb = VertexColorMeshBuilder("EnvFenceRuralPostrail", mat)

    c_post_dark = hex_rgba("#65503D")
    c_post_mid = hex_rgba("#886E52")
    c_post_cap = hex_rgba("#A89070")
    c_rail = hex_rgba("#9E8362")
    c_rail_top = hex_rgba("#BCA482")
    c_rail_bot = hex_rgba("#6D5741")
    c_iron = hex_rgba("#383E46")

    # 3 weathered split-timber vertical posts sunk to z=-0.22m (past -0.18m skirt spec)
    post_specs = [
        (-2.35, 0.0, 1.08, (0.02, -0.02)),
        (0.0, 0.015, 1.12, (-0.015, 0.02)),
        (2.35, -0.01, 1.06, (0.025, 0.015)),
    ]
    for i, (py, px, ph, tilt) in enumerate(post_specs):
        mb.add_tapered_box(
            center_xy=(px, py),
            z_bot=-0.22,
            z_top=ph,
            size_bot=(0.18, 0.16),
            size_top=(0.14, 0.14),
            rgba=c_post_mid if i % 2 == 0 else c_post_dark,
            top_rgba=c_post_cap,
            yaw=0.06 * (i - 1),
            tilt_xy=(0.24, 0.06 if i == 1 else -0.06),
            top_shift_xy=tilt,
            cap_bottom=False,
            shade_jitter=0.06,
            seed=700 + i,
        )

    # 2 continuous rustic split-timber horizontal rails running full 6.20m span (y in [-3.10, +3.10])
    # Slightly offset to +X (matches wood_guardrail.glb rail offset!)
    rail_spans = [
        ((-0.09, -3.10, 0.44), (-0.075, 0.0, 0.46)),
        ((-0.075, 0.0, 0.46), (-0.095, 3.10, 0.43)),
        ((-0.085, -3.10, 0.84), (-0.065, 0.0, 0.87)),
        ((-0.065, 0.0, 0.87), (-0.085, 3.10, 0.83)),
    ]
    for idx, (p0, p1) in enumerate(rail_spans):
        # Flip rail side to +X to match wood_guardrail.glb convention (+0.11)
        q0 = (-p0[0], p0[1], p0[2])
        q1 = (-p1[0], p1[1], p1[2])
        mb.add_prism_beam(
            q0, q1,
            half_w=0.036,
            half_h=0.068,
            rgba=c_rail,
            top_rgba=c_rail_top,
            bottom_rgba=c_rail_bot,
            cap_ends=True,
            shade_jitter=0.05,
            seed=720 + idx,
        )

    # Rustic diagonal pasture brace in left bay for asymmetric silhouette
    mb.add_prism_beam(
        (0.05, -2.26, 0.22),
        (0.05, -0.08, 0.82),
        half_w=0.032,
        half_h=0.048,
        rgba=c_post_mid,
        top_rgba=c_rail_top,
        bottom_rgba=c_post_dark,
        cap_ends=True,
        shade_jitter=0.05,
        seed=740,
    )

    # 2 dark iron tie bands at center & end posts
    for py in (-2.35, 0.0, 2.35):
        mb.add_box((0.125, py, 0.85), (0.025, 0.06, 0.06), c_iron, shade_jitter=0.03, seed=750)

    return mb.finalize()


def build_env_wall_canyon_adobe() -> bpy.types.Object:
    """Low ochre terracotta stone/adobe roadside parapet with stepped buttresses (6.6m along Y, -0.24m skirt, ~110 tris)."""
    mat = make_vertex_color_material("Mat_EnvWallCanyonAdobe", roughness=0.93)
    mb = VertexColorMeshBuilder("EnvWallCanyonAdobe", mat)

    c_base = hex_rgba("#8A3D24")
    c_wall = hex_rgba("#BD6B3C")
    c_wall_alt = hex_rgba("#AD5632")
    c_cap = hex_rgba("#DFB06E")
    c_cap_alt = hex_rgba("#CE9A57")

    # Main continuous battered adobe parapet core sunk to z=-0.24m (spans full 6.60m along Y)
    mb.add_tapered_box(
        center_xy=(0.0, 0.0),
        z_bot=-0.24,
        z_top=0.80,
        size_bot=(0.68, 6.60),
        size_top=(0.50, 6.60),
        rgba=c_wall,
        top_rgba=c_cap,
        cap_bottom=False,
        shade_jitter=0.05,
        seed=801,
    )

    # 2 stepped buttress piers flanking both sides (classic desert highway adobe masonry)
    for idx, py in enumerate((-2.15, 2.15)):
        # Lower battered buttress apron
        mb.add_tapered_box(
            center_xy=(0.0, py),
            z_bot=-0.24,
            z_top=0.52,
            size_bot=(1.04, 0.72),
            size_top=(0.82, 0.60),
            rgba=c_base if idx == 0 else c_wall_alt,
            top_rgba=c_cap_alt,
            cap_bottom=False,
            shade_jitter=0.04,
            seed=810 + idx,
        )
        # Upper stepped pier cap rising slightly above main coping
        mb.add_tapered_box(
            center_xy=(0.0, py),
            z_bot=0.50,
            z_top=1.02,
            size_bot=(0.76, 0.56),
            size_top=(0.64, 0.52),
            rgba=c_wall_alt,
            top_rgba=c_cap,
            cap_bottom=False,
            shade_jitter=0.04,
            seed=820 + idx,
        )

    # 4 segmented overhanging sun-baked sandstone coping slabs across top
    coping_spans = [(-3.30, -2.42), (-1.88, -0.04), (0.04, 1.88), (2.42, 3.30)]
    for i, (y0, y1) in enumerate(coping_spans):
        ymid = 0.5 * (y0 + y1)
        ylen = (y1 - y0) - 0.03
        mb.add_box(
            (0.0, ymid, 0.85),
            (0.58, ylen, 0.12),
            c_cap if i % 2 == 0 else c_cap_alt,
            top_rgba=scale_rgb(c_cap, 1.06),
            shade_jitter=0.04,
            seed=830 + i,
        )

    # Subtle stepped mudbrick plinth band along lower outer face for visual grounding
    mb.add_box((0.0, 0.0, 0.06), (0.74, 6.56, 0.24), c_base, shade_jitter=0.04, seed=840)

    return mb.finalize()


def build_env_barrier_alpine_stone() -> bpy.types.Object:
    """Granite mountain-pass masonry guardrail with heavy timber/steel cap & red-white snow-marker post (6.2m along Y, ~140 tris)."""
    mat = make_vertex_color_material("Mat_EnvBarrierAlpine", roughness=0.80)
    mb = VertexColorMeshBuilder("EnvBarrierAlpineStone", mat)

    c_dark = hex_rgba("#48505A")
    c_granite_a = hex_rgba("#6E7682")
    c_granite_b = hex_rgba("#8B939E")
    c_cap_steel = hex_rgba("#4B5561")
    c_cap_top = hex_rgba("#768290")
    c_snow = hex_rgba("#E8EEF4")
    c_red = hex_rgba("#D03426")
    c_white = hex_rgba("#F0EDE6")

    # Continuous heavy battered granite masonry plinth sunk to z=-0.22m
    mb.add_tapered_box(
        center_xy=(0.0, 0.0),
        z_bot=-0.22,
        z_top=0.58,
        size_bot=(0.68, 6.20),
        size_top=(0.52, 6.20),
        rgba=c_granite_a,
        top_rgba=c_granite_b,
        cap_bottom=False,
        shade_jitter=0.05,
        seed=901,
    )

    # 3 stout dressed-granite masonry piers along span (y = -2.75, 0.0, +2.75)
    for i, py in enumerate((-2.75, 0.0, 2.75)):
        mb.add_tapered_box(
            center_xy=(0.0, py),
            z_bot=-0.22,
            z_top=0.98,
            size_bot=(0.76, 0.68),
            size_top=(0.62, 0.58),
            rgba=c_granite_b if i != 1 else c_granite_a,
            top_rgba=c_snow if i != 1 else c_granite_b,
            cap_bottom=False,
            shade_jitter=0.04,
            seed=910 + i,
        )

    # 2 upper ashlar stone curb ledges per bay between piers (clean silhouette, ~140 tris total)
    for i, (y0, y1) in enumerate([(-2.40, -0.34), (0.34, 2.40)]):
        mb.add_box(
            (0.0, 0.5 * (y0 + y1), 0.64),
            (0.56, y1 - y0, 0.14),
            c_granite_b if i == 0 else c_granite_a,
            top_rgba=c_snow if i == 0 else c_granite_b,
            shade_jitter=0.04,
            seed=920 + i,
        )

    # Heavy steel/dark-timber mountain guardrail top beam spanning cleanly between/across piers (no clip!)
    mb.add_box(
        (0.0, 0.0, 0.90),
        (0.28, 5.04, 0.14),
        c_cap_steel,
        top_rgba=c_cap_top,
        bottom_rgba=c_dark,
        shade_jitter=0.03,
        seed=930,
    )

    # Lower horizontal steel tie rails mounted strictly between piers (zero end-pier clipping!)
    for i, (y0, y1) in enumerate([(-2.42, -0.32), (0.32, 2.42)]):
        mb.add_box((0.20, 0.5 * (y0 + y1), 0.74), (0.09, y1 - y0, 0.09), c_cap_steel, top_rgba=c_cap_top, seed=931 + i)

    # Red-white alpine snow-marker post mounted atop the right end pier (y=+2.75, rising to z=1.74m)
    mb.add_box((0.0, 2.75, 1.15), (0.09, 0.09, 0.42), c_dark, seed=940)       # steel sleeve/stem
    mb.add_box((0.0, 2.75, 1.43), (0.10, 0.10, 0.18), c_white, seed=941)      # white band
    mb.add_box((0.0, 2.75, 1.60), (0.105, 0.105, 0.18), c_red, seed=942)      # bright red band
    mb.add_box((0.0, 2.75, 1.72), (0.11, 0.11, 0.08), c_white, top_rgba=c_snow, seed=943)  # reflective white tip

    return mb.finalize()


# ---------------------------------------------------------------------------
# EXPORT & VERIFICATION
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
    """Parse glTF 2.0 binary chunk directly to verify materials==1, primitives==1, COLOR_0, and bounds."""
    with open(filepath, "rb") as f:
        magic, version, length = struct.unpack("<4sII", f.read(12))
        assert magic == b"glTF" and version == 2, f"Invalid GLB: {filepath}"
        chunk_len, chunk_type = struct.unpack("<II", f.read(8))
        assert chunk_type == 0x4E4F534A, "First chunk is not JSON"
        gltf = json.loads(f.read(chunk_len).decode("utf-8"))

    mats = gltf.get("materials", [])
    meshes = gltf.get("meshes", [])
    prims = meshes[0]["primitives"] if meshes else []
    attrs = prims[0].get("attributes", {}) if prims else {}
    pos_idx = attrs.get("POSITION")
    acc_min = gltf["accessors"][pos_idx]["min"] if pos_idx is not None else [0, 0, 0]
    acc_max = gltf["accessors"][pos_idx]["max"] if pos_idx is not None else [0, 0, 0]
    dims = [round(acc_max[i] - acc_min[i], 3) for i in range(3)]
    return {
        "file": os.path.basename(filepath),
        "bytes": os.path.getsize(filepath),
        "materials": len(mats),
        "primitives": len(prims),
        "has_COLOR_0": "COLOR_0" in attrs,
        "godot_min": [round(v, 3) for v in acc_min],
        "godot_max": [round(v, 3) for v in acc_max],
        "godot_dims_xyz": dims,
    }


def export_glb_single(obj: bpy.types.Object, filepath: str) -> dict:
    os.makedirs(os.path.dirname(filepath), exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    saved_loc = obj.location.copy()
    obj.location = Vector((0.0, 0.0, 0.0))

    # Ensure single material slot before export
    assert len(obj.data.materials) == 1, f"{obj.name} has {len(obj.data.materials)} materials!"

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
    print(f"[EXPORT_GLB] {json.dumps(info)}")
    return info


# ---------------------------------------------------------------------------
# CYCLES AUDIT SHEETS
# ---------------------------------------------------------------------------

def _add_axis_marker(origin: Vector, length: float = 2.4) -> list[bpy.types.Object]:
    """Place ground-hugging +X (Red cross-road) and +Y (Green road-tangent) arrow bars."""
    objs = []
    specs = [
        ("AxisX", origin + Vector((length * 0.5, 0.0, 0.025)), (length, 0.08, 0.04), "#E03830"),
        ("AxisY", origin + Vector((0.0, length * 0.5, 0.025)), (0.08, length, 0.04), "#2EC850"),
    ]
    for name, pos, size, col_hex in specs:
        bm = bmesh.new()
        mat = Matrix.Diagonal((size[0], size[1], size[2], 1.0))
        bmesh.ops.create_cube(bm, size=1.0, matrix=mat)
        mesh = bpy.data.meshes.new(name)
        bm.to_mesh(mesh)
        bm.free()
        o = bpy.data.objects.new(name, mesh)
        o.location = pos
        bpy.context.collection.objects.link(o)
        o.data.materials.append(make_solid_material(f"Mat_{name}_{col_hex}", col_hex, roughness=0.5))
        objs.append(o)
    return objs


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


def _import_ref_glb(filename: str, loc: Vector) -> list[bpy.types.Object]:
    path = os.path.join(MODELS_DIR, filename)
    if not os.path.exists(path):
        return []
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    new_objs = [o for o in bpy.data.objects if o not in before]
    for o in new_objs:
        o.location += loc
    return new_objs


def render_audit_sheets(rocks: list[tuple[bpy.types.Object, str]], barriers: list[tuple[bpy.types.Object, str]]) -> None:
    os.makedirs(AUDIT_DIR, exist_ok=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 20
    scene.cycles.use_denoising = False
    scene.render.image_settings.file_format = "PNG"
    scene.view_settings.view_transform = "Standard"

    world = bpy.data.worlds.new("BiomeRocksAuditWorld")
    scene.world = world
    world.use_nodes = True
    bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = (0.76, 0.80, 0.86, 1.0)
    bg.inputs["Strength"].default_value = 0.85

    floor_bm = bmesh.new()
    bmesh.ops.create_grid(floor_bm, x_segments=1, y_segments=1, size=320.0)
    floor_mesh = bpy.data.meshes.new("AuditFloor")
    floor_bm.to_mesh(floor_mesh)
    floor_bm.free()
    floor_obj = bpy.data.objects.new("AuditFloor", floor_mesh)
    bpy.context.collection.objects.link(floor_obj)
    floor_obj.data.materials.append(make_solid_material("Mat_AuditFloor", "#8E8677", roughness=0.95))

    sun_data = bpy.data.lights.new("AuditSun", type="SUN")
    sun_data.energy = 3.1
    sun_data.color = (1.0, 0.94, 0.84)
    sun_obj = bpy.data.objects.new("AuditSun", sun_data)
    sun_obj.rotation_euler = (math.radians(44.0), math.radians(12.0), math.radians(-38.0))
    bpy.context.collection.objects.link(sun_obj)

    cam_data = bpy.data.cameras.new("AuditCam")
    cam_data.lens = 35.0
    cam_obj = bpy.data.objects.new("AuditCam", cam_data)
    bpy.context.collection.objects.link(cam_obj)
    scene.camera = cam_obj

    # Park barriers well away while rendering Sheet 1 so zero overlap occurs
    for i, (obj, _) in enumerate(barriers):
        obj.location = Vector((i * 10.0, 80.0, 0.0))

    # --- Sheet 1: 6 Biome Rocks (3x2 grid, 640x400 each -> 1920x800) ---
    scene.render.resolution_x = 640
    scene.render.resolution_y = 400

    rock_views = [
        (rocks[0][0], Vector((0.0, 0.0, 0.0)), Vector((4.8, -5.2, 2.5)), Vector((0.0, 0.0, 0.85))),
        (rocks[1][0], Vector((16.0, 0.0, 0.0)), Vector((24.6, -9.8, 4.8)), Vector((16.0, 0.0, 2.8))),
        (rocks[2][0], Vector((34.0, 0.0, 0.0)), Vector((40.8, -7.6, 3.6)), Vector((34.0, 0.0, 1.6))),
        (rocks[3][0], Vector((52.0, 0.0, 0.0)), Vector((58.4, -8.2, 4.0)), Vector((52.0, 0.0, 2.6))),
        (rocks[4][0], Vector((68.0, 0.0, 0.0)), Vector((74.4, -7.4, 3.4)), Vector((68.0, 0.0, 1.9))),
        (rocks[5][0], Vector((84.0, 0.0, 0.0)), Vector((88.0, -4.6, 2.2)), Vector((84.0, 0.0, 0.65))),
    ]
    for obj, loc, _, _ in rock_views:
        obj.location = loc

    tmp_rocks = []
    for idx, (obj, loc, cam_pos, tgt) in enumerate(rock_views):
        cam_obj.location = cam_pos
        cam_obj.rotation_euler = (tgt - cam_pos).to_track_quat("-Z", "Y").to_euler()
        tmp_png = os.path.join(AUDIT_DIR, f"_tmp_rock_{idx}.png")
        scene.render.filepath = tmp_png
        bpy.ops.render.render(write_still=True)
        tmp_rocks.append(tmp_png)
    _stitch_grid(tmp_rocks, AUDIT_ROCKS_PNG, cols=3, rows=2, pw=640, ph=400, name="AuditBiomeRocks")

    # Move rocks out of sight before rendering Sheet 2
    for i, (obj, _) in enumerate(rocks):
        obj.location = Vector((i * 12.0, -90.0, 0.0))

    # --- Sheet 2: 3 Barriers + Reference Alignment Lineup (2x2 grid, 720x420 each -> 1440x840) ---
    scene.render.resolution_x = 720
    scene.render.resolution_y = 420

    # Evenly spaced at X = -8, -4, 0, +4, +8 along Y=24 for crisp side-by-side comparison
    barrier_spots = [
        (barriers[0][0], Vector((0.0, 24.0, 0.0))),
        (barriers[1][0], Vector((6.0, 24.0, 0.0))),
        (barriers[2][0], Vector((12.0, 24.0, 0.0))),
    ]
    temp_objs: list[bpy.types.Object] = []
    for obj, loc in barrier_spots:
        obj.location = loc
        temp_objs.extend(_add_axis_marker(loc, length=2.8))

    # Import existing stone_wall_low.glb and wood_guardrail.glb (read-only!) for lineup comparison
    ref_stone = _import_ref_glb("stone_wall_low.glb", Vector((-12.0, 24.0, 0.0)))
    ref_rail = _import_ref_glb("wood_guardrail.glb", Vector((-6.0, 24.0, 0.0)))
    temp_objs.extend(ref_stone)
    temp_objs.extend(ref_rail)
    temp_objs.extend(_add_axis_marker(Vector((-12.0, 24.0, 0.0)), length=2.8))
    temp_objs.extend(_add_axis_marker(Vector((-6.0, 24.0, 0.0)), length=2.8))

    barrier_views = [
        ("fence_rural", Vector((4.8, 17.6, 2.3)), Vector((0.0, 24.2, 0.55))),
        ("wall_adobe", Vector((10.8, 17.4, 2.4)), Vector((6.0, 24.2, 0.45))),
        ("barrier_alpine", Vector((16.8, 17.2, 2.7)), Vector((12.0, 24.2, 0.80))),
        # Panel 4: wide elevated view showing ALL 5 barriers (2 ref + 3 new) parallel along +Y (green)!
        ("alignment_lineup", Vector((0.0, 1.5, 13.0)), Vector((0.0, 24.5, 0.5))),
    ]
    tmp_barriers = []
    for label, cam_pos, tgt in barrier_views:
        cam_obj.location = cam_pos
        cam_obj.rotation_euler = (tgt - cam_pos).to_track_quat("-Z", "Y").to_euler()
        tmp_png = os.path.join(AUDIT_DIR, f"_tmp_barrier_{label}.png")
        scene.render.filepath = tmp_png
        bpy.ops.render.render(write_still=True)
        tmp_barriers.append(tmp_png)
    _stitch_grid(tmp_barriers, AUDIT_BARRIERS_PNG, cols=2, rows=2, pw=720, ph=420, name="AuditBiomeBarriers")

    # Clean up temporary audit props so saved .blend contains strictly our 9 authored assets
    for o in temp_objs + [floor_obj, sun_obj, cam_obj]:
        if o.name in bpy.data.objects:
            bpy.data.objects.remove(o, do_unlink=True)


def main() -> None:
    clear_scene()

    rocks = [
        (build_rock_aegean_limestone_slab(), "rock_aegean_limestone_slab.glb"),
        (build_rock_aegean_sea_stack(), "rock_aegean_sea_stack.glb"),
        (build_rock_canyon_butte_block(), "rock_canyon_butte_block.glb"),
        (build_rock_canyon_spire(), "rock_canyon_spire.glb"),
        (build_rock_alpine_granite_crag(), "rock_alpine_granite_crag.glb"),
        (build_rock_forest_mossy_boulder(), "rock_forest_mossy_boulder.glb"),
    ]
    barriers = [
        (build_env_fence_rural_postrail(), "env_fence_rural_postrail.glb"),
        (build_env_wall_canyon_adobe(), "env_wall_canyon_adobe.glb"),
        (build_env_barrier_alpine_stone(), "env_barrier_alpine_stone.glb"),
    ]

    summary = []
    for obj, filename in rocks + barriers:
        info = export_glb_single(obj, os.path.join(MODELS_DIR, filename))
        summary.append(info)

    render_audit_sheets(rocks, barriers)

    # Arrange cleanly in saved .blend showcase grid
    for i, (obj, _) in enumerate(rocks):
        obj.location = Vector((i * 8.0, 0.0, 0.0))
    for i, (obj, _) in enumerate(barriers):
        obj.location = Vector((i * 8.0, 12.0, 0.0))

    os.makedirs(os.path.dirname(BLEND_PATH), exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=BLEND_PATH)
    print(f"[BLEND_SAVED] {BLEND_PATH}")
    print("[SUMMARY_JSON] " + json.dumps(summary, indent=2))


if __name__ == "__main__":
    main()
