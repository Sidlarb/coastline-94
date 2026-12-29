"""
Coastline '94 — Blender 5.3 Living Nature Asset Pack
Exports 8 crisp flat-shaded low-poly glTF 2.0 (.glb) assets into assets/models/:

5 Wildflower Clusters (grounded at z=0 with -0.08m base skirt, ~0.65-1.15m wide,
0.38-0.85m tall, ~90-200 tris each, clean multi-material separation using
Mat_Stem* / Mat_Leaf* / Mat_Petal*):
  1. flora_poppy_cluster.glb       (scarlet poppies, dark pods, slender stems & buds)
  2. flora_lavender_cluster.glb    (Mediterranean violet spikes, silvery-green foliage)
  3. flora_daisy_cluster.glb       (crisp white petals, golden centers, meadow leaves)
  4. flora_forest_fern_bloom.glb   (arching fern fronds + golden/violet woodland blooms)
  5. flora_autumn_meadow.glb       (golden-amber wheat plumes + rust/ochre flowers)

3 Sky Bird Silhouettes (centered at origin, wings strictly symmetric along +/-X,
beak pointing strictly +Y -> glTF Y-up forward = Godot -Z, ~40-90 tris each):
  6. bird_seagull.glb              (~1.15m wingspan, white/grey/slate-tip, orange beak)
  7. bird_hawk.glb                 (~1.55m soaring wingspan, brown/ochre/rust tail)
  8. bird_songbird.glb             (~0.42m swift/swallow, slate-blue back, cream belly)

Saves assets/blender/coastline94_env_living_nature.blend and renders 2 Cycles audit sheets
into the agent brain directory.
"""

import math
import os

import bmesh
import bpy
from mathutils import Matrix, Vector

PROJECT_ROOT = r"c:\Users\mehme\OneDrive\Documents\GodotYeniDeneme\coastline-94"
BLEND_PATH = os.path.join(PROJECT_ROOT, "assets", "blender", "coastline94_env_living_nature.blend")
MODELS_DIR = os.path.join(PROJECT_ROOT, "assets", "models")
AUDIT_DIR = r"C:\Users\mehme\.gemini\antigravity\brain\bc477f1f-3133-4c3d-ae50-f0a81757dac3"
AUDIT_WILDFLOWERS_PNG = os.path.join(AUDIT_DIR, "audit_wildflowers.png")
AUDIT_BIRDS_PNG = os.path.join(AUDIT_DIR, "audit_birds.png")


def hex_rgba(hex_str: str, alpha: float = 1.0) -> tuple[float, float, float, float]:
    h = hex_str.lstrip("#")

    def s2l(c: float) -> float:
        return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4

    r = s2l(int(h[0:2], 16) / 255.0)
    g = s2l(int(h[2:4], 16) / 255.0)
    b = s2l(int(h[4:6], 16) / 255.0)
    return (r, g, b, alpha)


def clear_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_material(
    name: str,
    color_hex: str,
    roughness: float = 0.88,
    metallic: float = 0.0,
) -> bpy.types.Material:
    rgba = hex_rgba(color_hex)
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Base Color"].default_value = rgba
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    mat.diffuse_color = rgba
    return mat


def create_materials() -> dict[str, bpy.types.Material]:
    return {
        # Poppy Cluster
        "stem_poppy": make_material("Mat_StemPoppy", "#3F6D34", roughness=0.90),
        "leaf_poppy": make_material("Mat_LeafPoppy", "#4E833B", roughness=0.88),
        "petal_poppy": make_material("Mat_PetalPoppy", "#E83224", roughness=0.78),
        "petal_poppy_bright": make_material("Mat_PetalPoppyBright", "#F65A2E", roughness=0.76),
        "petal_poppy_center": make_material("Mat_PetalPoppyCenter", "#1E1616", roughness=0.92),
        # Lavender Cluster
        "stem_lavender": make_material("Mat_StemLavender", "#5D7759", roughness=0.90),
        "leaf_lavender": make_material("Mat_LeafLavender", "#739070", roughness=0.90),
        "petal_lav_deep": make_material("Mat_PetalLavenderDeep", "#5A369C", roughness=0.82),
        "petal_lav_mid": make_material("Mat_PetalLavender", "#865CC9", roughness=0.80),
        "petal_lav_light": make_material("Mat_PetalLavenderLight", "#B08BE6", roughness=0.80),
        # Daisy Cluster
        "stem_daisy": make_material("Mat_StemDaisy", "#3D7034", roughness=0.89),
        "leaf_daisy": make_material("Mat_LeafDaisy", "#528B40", roughness=0.87),
        "petal_daisy": make_material("Mat_PetalDaisy", "#F8F4EA", roughness=0.80),
        "petal_daisy_center": make_material("Mat_PetalDaisyCenter", "#F2B622", roughness=0.82),
        # Forest Fern & Bloom
        "stem_fern": make_material("Mat_StemFern", "#2B4F2E", roughness=0.90),
        "leaf_fern_deep": make_material("Mat_LeafFernDeep", "#274D2D", roughness=0.90),
        "leaf_fern_mid": make_material("Mat_LeafFernMid", "#3E733B", roughness=0.88),
        "leaf_fern_sun": make_material("Mat_LeafFernSun", "#619446", roughness=0.86),
        "petal_wood_violet": make_material("Mat_PetalWoodViolet", "#925AC4", roughness=0.80),
        "petal_wood_gold": make_material("Mat_PetalWoodGold", "#EEB92E", roughness=0.80),
        "petal_wood_center": make_material("Mat_PetalWoodCenter", "#382220", roughness=0.90),
        # Autumn Meadow
        "stem_autumn": make_material("Mat_StemAutumn", "#A87F38", roughness=0.90),
        "leaf_autumn": make_material("Mat_LeafAutumn", "#926B2D", roughness=0.90),
        "petal_wheat_gold": make_material("Mat_PetalWheatGold", "#EBBF4A", roughness=0.82),
        "petal_autumn_rust": make_material("Mat_PetalAutumnRust", "#D14F26", roughness=0.82),
        "petal_autumn_ochre": make_material("Mat_PetalAutumnOchre", "#E68E28", roughness=0.82),
        "petal_autumn_center": make_material("Mat_PetalAutumnCenter", "#47291A", roughness=0.92),
        # Seagull
        "gull_white": make_material("Mat_BirdGullWhite", "#F2EFE8", roughness=0.82),
        "gull_mantle": make_material("Mat_BirdGullMantle", "#9BA6B2", roughness=0.84),
        "gull_tip": make_material("Mat_BirdGullTip", "#35404B", roughness=0.86),
        "gull_beak": make_material("Mat_BirdGullBeak", "#EE821E", roughness=0.72),
        # Hawk
        "hawk_dark": make_material("Mat_BirdHawkDark", "#4E3320", roughness=0.88),
        "hawk_ochre": make_material("Mat_BirdHawkOchre", "#A87338", roughness=0.85),
        "hawk_tail": make_material("Mat_BirdHawkTail", "#BD5828", roughness=0.86),
        "hawk_beak": make_material("Mat_BirdHawkBeak", "#E2AE24", roughness=0.72),
        # Songbird / Swallow
        "swift_blue": make_material("Mat_BirdSwiftBlue", "#2E527D", roughness=0.84),
        "swift_cream": make_material("Mat_BirdSwiftCream", "#F0E4CC", roughness=0.84),
        "swift_beak": make_material("Mat_BirdSwiftBeak", "#38322E", roughness=0.76),
    }


class MeshBuilder:
    def __init__(self, name: str, mat_list: list[bpy.types.Material]) -> None:
        self.name = name
        self.mat_list = mat_list
        self.mat_index = {m.name: i for i, m in enumerate(mat_list)}
        self.bm = bmesh.new()

    def _assign_mat(self, faces: list[bmesh.types.BMFace], mat_name: str) -> None:
        idx = self.mat_index[mat_name]
        for f in faces:
            if f.is_valid:
                f.material_index = idx
                f.smooth = False

    def add_face(self, pts: list[Vector], mat_name: str) -> bmesh.types.BMFace | None:
        verts = [self.bm.verts.new(p) for p in pts]
        try:
            f = self.bm.faces.new(verts)
        except ValueError:
            return None
        f.material_index = self.mat_index[mat_name]
        f.smooth = False
        return f

    def add_tri(self, p0: Vector, p1: Vector, p2: Vector, mat_name: str) -> None:
        self.add_face([p0, p1, p2], mat_name)

    def add_quad(self, p0: Vector, p1: Vector, p2: Vector, p3: Vector, mat_name: str) -> None:
        self.add_face([p0, p1, p2, p3], mat_name)

    def add_poly_stem(
        self,
        pts: list[Vector],
        radii: list[float],
        sides: int,
        mat_name: str,
    ) -> Vector:
        """Creates an open multi-segment tapered prism stem along pts. Returns tip tangent."""
        rings: list[list[bmesh.types.BMVert]] = []
        last_tan = Vector((0.0, 0.0, 1.0))
        for i, p in enumerate(pts):
            if i == 0:
                tan = (pts[1] - pts[0]).normalized()
            elif i == len(pts) - 1:
                tan = (pts[-1] - pts[-2]).normalized()
            else:
                tan = (pts[i + 1] - pts[i - 1]).normalized()
            if tan.length < 1e-5:
                tan = Vector((0.0, 0.0, 1.0))
            last_tan = tan
            ref = Vector((1.0, 0.0, 0.0)) if abs(tan.x) < 0.85 else Vector((0.0, 1.0, 0.0))
            u = tan.cross(ref).normalized()
            v = tan.cross(u).normalized()
            r = radii[i]
            ring: list[bmesh.types.BMVert] = []
            for s in range(sides):
                ang = (2.0 * math.pi * s) / sides
                co = p + (u * math.cos(ang) + v * math.sin(ang)) * r
                ring.append(self.bm.verts.new(co))
            rings.append(ring)

        for i in range(len(rings) - 1):
            r0 = rings[i]
            r1 = rings[i + 1]
            for s in range(sides):
                sn = (s + 1) % sides
                f = self.bm.faces.new([r0[s], r0[sn], r1[sn], r1[s]])
                f.material_index = self.mat_index[mat_name]
                f.smooth = False
        return last_tan

    def add_graceful_leaf(
        self,
        base: Vector,
        yaw: float,
        length: float,
        width: float,
        tip_z: float,
        lift_mid: float,
        mat_name: str,
        segs: int = 2,
        v_fold: float = 0.020,
    ) -> None:
        """
        Smoothly arching outward botanical blade that rises from base (near z=-0.06),
        arcs outward gracefully without a sharp bent knee, and finishes at tip_z (> 0).
        """
        fwd = Vector((math.cos(yaw), math.sin(yaw), 0.0))
        side = Vector((-math.sin(yaw), math.cos(yaw), 0.0))
        up = Vector((0.0, 0.0, 1.0))

        prev_l = prev_c = prev_r = None
        for i in range(segs):
            t = i / segs
            # Smooth quadratic ease-out rise -> gentle outward arch, tip always above ground
            rad = t * length
            z_curve = base.z * (1.0 - t) + tip_z * t + math.sin(t * math.pi) * lift_mid
            p = Vector((base.x, base.y, 0.0)) + fwd * rad + up * z_curve
            if i == 0:
                w = width * 0.42
            else:
                w = width * math.sin(t * math.pi * 0.78 + 0.18)
            vl = self.bm.verts.new(p - side * w + up * v_fold * (1.0 - t * 0.35))
            vc = self.bm.verts.new(p)
            vr = self.bm.verts.new(p + side * w + up * v_fold * (1.0 - t * 0.35))
            if prev_c is not None:
                for quad in ([prev_l, prev_c, vc, vl], [prev_c, prev_r, vr, vc]):
                    f = self.bm.faces.new(quad)
                    f.material_index = self.mat_index[mat_name]
                    f.smooth = False
            prev_l, prev_c, prev_r = vl, vc, vr

        tip_p = Vector((base.x, base.y, 0.0)) + fwd * length + up * tip_z
        v_tip = self.bm.verts.new(tip_p)
        if prev_c is not None:
            for tri in ([prev_l, prev_c, v_tip], [prev_c, prev_r, v_tip]):
                f = self.bm.faces.new(tri)
                f.material_index = self.mat_index[mat_name]
                f.smooth = False

    def add_faceted_bipyramid(
        self,
        center: Vector,
        axis: Vector,
        radius: float,
        len_down: float,
        len_up: float,
        sides: int,
        mat_lower: str,
        mat_upper: str,
        roll: float = 0.0,
    ) -> None:
        ax = axis.normalized()
        quat = Vector((0.0, 0.0, 1.0)).rotation_difference(ax)
        rot = quat.to_matrix() @ Matrix.Rotation(roll, 3, "Z")
        v_bot = self.bm.verts.new(center - ax * len_down)
        v_top = self.bm.verts.new(center + ax * len_up)
        ring: list[bmesh.types.BMVert] = []
        for s in range(sides):
            ang = (2.0 * math.pi * s) / sides
            local = Vector((math.cos(ang) * radius, math.sin(ang) * radius, 0.0))
            ring.append(self.bm.verts.new(center + rot @ local))
        for s in range(sides):
            sn = (s + 1) % sides
            fl = self.bm.faces.new([v_bot, ring[sn], ring[s]])
            fl.material_index = self.mat_index[mat_lower]
            fl.smooth = False
            fu = self.bm.faces.new([ring[s], ring[sn], v_top])
            fu.material_index = self.mat_index[mat_upper]
            fu.smooth = False

    def add_mirror_quad(
        self,
        p0: Vector,
        p1: Vector,
        p2: Vector,
        p3: Vector,
        mat_name: str,
    ) -> None:
        self.add_quad(p0, p1, p2, p3, mat_name)
        m = lambda v: Vector((-v.x, v.y, v.z))
        self.add_quad(m(p0), m(p3), m(p2), m(p1), mat_name)

    def add_mirror_tri(self, p0: Vector, p1: Vector, p2: Vector, mat_name: str) -> None:
        self.add_tri(p0, p1, p2, mat_name)
        m = lambda v: Vector((-v.x, v.y, v.z))
        self.add_tri(m(p0), m(p2), m(p1), mat_name)

    def add_wedge_wing_pair(
        self,
        chord_sections: list[tuple[float, float, float, float, float]],
        mat_upper_list: list[str],
        mat_lower_list: list[str],
    ) -> None:
        """
        Sleek low-poly closed triangular-wedge airfoil wings strictly symmetric along +/-X.
        Each chord_section: (x, y_lead, y_trail, z_mid, thickness)
        Uses 3 verts per station (LE ridge, TE edge, underside belly/spine) for ultra-clean
        ~74-86 tri bird silhouettes with crisp flat shading!
        """
        for sign in (1.0, -1.0):
            rings: list[tuple[bmesh.types.BMVert, bmesh.types.BMVert, bmesh.types.BMVert]] = []
            for x, y_le, y_te, z_mid, th in chord_sections:
                v_le = self.bm.verts.new(Vector((x * sign, y_le, z_mid + th * 0.45)))
                v_te = self.bm.verts.new(Vector((x * sign, y_te, z_mid)))
                v_bot = self.bm.verts.new(Vector((x * sign, y_le * 0.58 + y_te * 0.42, z_mid - th * 0.55)))
                rings.append((v_le, v_te, v_bot))

            for i in range(len(rings) - 1):
                le0, te0, b0 = rings[i]
                le1, te1, b1 = rings[i + 1]
                m_up = mat_upper_list[i]
                m_lo = mat_lower_list[i]
                if sign > 0:
                    self._assign_mat([self.bm.faces.new([le0, le1, te1, te0])], m_up)
                    self._assign_mat([self.bm.faces.new([te0, te1, b1, b0])], m_lo)
                    self._assign_mat([self.bm.faces.new([b0, b1, le1, le0])], m_lo)
                else:
                    self._assign_mat([self.bm.faces.new([le0, te0, te1, le1])], m_up)
                    self._assign_mat([self.bm.faces.new([te0, b0, b1, te1])], m_lo)
                    self._assign_mat([self.bm.faces.new([b0, le0, le1, b1])], m_lo)

            # Cap wingtip cleanly
            le_e, te_e, b_e = rings[-1]
            tip_mat = mat_upper_list[-1]
            if sign > 0:
                self._assign_mat([self.bm.faces.new([le_e, te_e, b_e])], tip_mat)
            else:
                self._assign_mat([self.bm.faces.new([le_e, b_e, te_e])], tip_mat)

    def add_fuselage_diamond(
        self,
        sections: list[tuple[float, float, float, float]],
        mat_top: str,
        mat_bot: str,
        nose_tip: tuple[float, float, str],
        tail_tip: tuple[float, float, str],
    ) -> None:
        """
        Crisp 4-sided diamond fuselage loft along Y (nose = +Y, tail = -Y).
        Each section: (y, half_width_x, z_center, half_height_z)
        """
        rings: list[list[bmesh.types.BMVert]] = []
        for y, wx, zc, hz in sections:
            ring = [
                self.bm.verts.new(Vector((0.0, y, zc + hz))),   # top
                self.bm.verts.new(Vector((wx, y, zc))),          # right
                self.bm.verts.new(Vector((0.0, y, zc - hz))),   # bottom
                self.bm.verts.new(Vector((-wx, y, zc))),         # left
            ]
            rings.append(ring)

        for i in range(len(rings) - 1):
            r0 = rings[i]
            r1 = rings[i + 1]
            for s in range(4):
                sn = (s + 1) % 4
                # s in (0, 3) are upper faces; s in (1, 2) are belly faces
                f = self.bm.faces.new([r0[s], r0[sn], r1[sn], r1[s]])
                f.material_index = self.mat_index[mat_top if s in (0, 3) else mat_bot]
                f.smooth = False

        ny, nz, nmat = nose_tip
        v_nose = self.bm.verts.new(Vector((0.0, ny, nz)))
        rn = rings[-1]
        for s in range(4):
            sn = (s + 1) % 4
            f = self.bm.faces.new([rn[s], rn[sn], v_nose])
            f.material_index = self.mat_index[nmat]
            f.smooth = False

        ty, tz, tmat = tail_tip
        v_tail = self.bm.verts.new(Vector((0.0, ty, tz)))
        rt = rings[0]
        for s in range(4):
            sn = (s + 1) % 4
            f = self.bm.faces.new([rt[sn], rt[s], v_tail])
            f.material_index = self.mat_index[tmat]
            f.smooth = False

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


def _add_flower_cup(
    mb: MeshBuilder,
    center: Vector,
    normal: Vector,
    petal_len: float,
    petal_w: float,
    cup_lift: float,
    petal_count: int,
    petal_mats: list[str],
    center_mat: str,
    center_r: float,
    center_h: float,
    roll: float = 0.0,
) -> None:
    """Adds a low-poly multi-petal cupped flower head with raised center pod/dome."""
    ax = normal.normalized()
    quat = Vector((0.0, 0.0, 1.0)).rotation_difference(ax)
    rot = quat.to_matrix() @ Matrix.Rotation(roll, 3, "Z")

    for i in range(petal_count):
        ang = (2.0 * math.pi * i) / petal_count
        ca, sa = math.cos(ang), math.sin(ang)
        rad_dir = Vector((ca, sa, 0.0))
        tan_dir = Vector((-sa, ca, 0.0))
        p_mat = petal_mats[i % len(petal_mats)]

        v0 = center + rot @ (rad_dir * (center_r * 0.44))
        v_l = center + rot @ (rad_dir * (petal_len * 0.56) - tan_dir * petal_w + Vector((0.0, 0.0, cup_lift * 0.62)))
        v_tip = center + rot @ (rad_dir * petal_len + Vector((0.0, 0.0, cup_lift)))
        v_r = center + rot @ (rad_dir * (petal_len * 0.56) + tan_dir * petal_w + Vector((0.0, 0.0, cup_lift * 0.62)))
        mb.add_quad(v0, v_r, v_tip, v_l, p_mat)

    c_sides = max(4, min(5, petal_count))
    v_top = mb.bm.verts.new(center + rot @ Vector((0.0, 0.0, center_h)))
    ring: list[bmesh.types.BMVert] = []
    for s in range(c_sides):
        ang = (2.0 * math.pi * s) / c_sides + 0.25
        ring.append(
            mb.bm.verts.new(
                center + rot @ Vector((math.cos(ang) * center_r, math.sin(ang) * center_r, center_h * 0.16))
            )
        )
    for s in range(c_sides):
        sn = (s + 1) % c_sides
        f = mb.bm.faces.new([ring[s], ring[sn], v_top])
        f.material_index = mb.mat_index[center_mat]
        f.smooth = False


# ==============================================================================
# 5 WILDFLOWER CLUSTERS
# ==============================================================================

def build_flora_poppy_cluster(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Vibrant scarlet-red Aegean poppies with dark centers, slender stems & bud."""
    mb = MeshBuilder(
        "FloraPoppyCluster",
        [
            mats["stem_poppy"],
            mats["leaf_poppy"],
            mats["petal_poppy"],
            mats["petal_poppy_bright"],
            mats["petal_poppy_center"],
        ],
    )
    blooms = [
        (0.02, 0.02, 0.69, 0.35, 0.140, 0.08, -0.05, False),
        (0.28, 0.12, 0.59, 0.45, 0.132, 0.10, 0.28, True),
        (-0.27, 0.16, 0.55, 0.42, 0.126, 0.06, -0.26, False),
        (-0.18, -0.24, 0.46, 0.38, 0.120, 0.34, -0.22, True),
        (0.23, -0.21, 0.50, 0.40, 0.124, 0.30, 0.24, False),
    ]
    for i, (tx, ty, tz, lsc, fr, tlx, tly, bright_first) in enumerate(blooms):
        base = Vector((tx * 0.10, ty * 0.10, -0.08))
        mid = Vector((tx * lsc, ty * lsc, tz * 0.50))
        tip = Vector((tx, ty, tz))
        mb.add_poly_stem([base, mid, tip], [0.016, 0.011, 0.008], 3, "Mat_StemPoppy")
        nrm = Vector((math.sin(tly), -math.sin(tlx), 1.0)).normalized()
        p_mats = (
            ["Mat_PetalPoppyBright", "Mat_PetalPoppy"]
            if bright_first
            else ["Mat_PetalPoppy", "Mat_PetalPoppyBright"]
        )
        _add_flower_cup(
            mb,
            center=tip,
            normal=nrm,
            petal_len=fr,
            petal_w=fr * 0.52,
            cup_lift=fr * 0.48,
            petal_count=5,
            petal_mats=p_mats,
            center_mat="Mat_PetalPoppyCenter",
            center_r=fr * 0.31,
            center_h=fr * 0.24,
            roll=i * 0.63,
        )

    # 1 slender upright poppy bud
    bud_base = Vector((-0.02, 0.07, -0.08))
    bud_tip = Vector((-0.07, 0.24, 0.43))
    bud_tan = mb.add_poly_stem([bud_base, bud_tip], [0.014, 0.008], 3, "Mat_StemPoppy")
    mb.add_faceted_bipyramid(
        bud_tip + bud_tan * 0.030,
        bud_tan,
        radius=0.028,
        len_down=0.034,
        len_up=0.046,
        sides=4,
        mat_lower="Mat_LeafPoppy",
        mat_upper="Mat_PetalPoppy",
    )

    # 5 graceful outward-sweeping basal leaves (tips elevated cleanly above z=0)
    for i in range(5):
        yaw = (2.0 * math.pi * i) / 5.0 + 0.20
        mb.add_graceful_leaf(
            Vector((math.cos(yaw) * 0.035, math.sin(yaw) * 0.035, -0.05)),
            yaw,
            length=0.34 + (i % 2) * 0.04,
            width=0.078,
            tip_z=0.14 + (i % 2) * 0.04,
            lift_mid=0.06,
            mat_name="Mat_LeafPoppy",
            segs=2,
            v_fold=0.020,
        )

    return mb.finalize()


def build_flora_lavender_cluster(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Mediterranean violet-purple lavender spikes from a silvery-green foliage fountain."""
    mb = MeshBuilder(
        "FloraLavenderCluster",
        [
            mats["stem_lavender"],
            mats["leaf_lavender"],
            mats["petal_lav_deep"],
            mats["petal_lav_mid"],
            mats["petal_lav_light"],
        ],
    )
    # Compact silvery-green foliage fountain (7 gracefully upward-flaring blades)
    for i in range(7):
        yaw = (2.0 * math.pi * i) / 7.0 + (i % 2) * 0.12
        r0 = 0.035 + (i % 2) * 0.015
        mb.add_graceful_leaf(
            Vector((math.cos(yaw) * r0, math.sin(yaw) * r0, -0.06)),
            yaw,
            length=0.28 + (i % 3) * 0.04,
            width=0.052,
            tip_z=0.22 + (i % 2) * 0.05,
            lift_mid=0.05,
            mat_name="Mat_LeafLavender",
            segs=2,
            v_fold=0.016,
        )

    # 7 arching lavender spikes with vibrant tiered violet/lilac bipyramid heads (~190 tris total)
    spikes = [
        (0.15, 0.04, 0.62, 0.18),
        (0.62, 0.25, 0.54, 0.16),
        (1.52, 0.27, 0.51, 0.16),
        (2.42, 0.24, 0.57, 0.17),
        (3.32, 0.28, 0.49, 0.15),
        (4.24, 0.26, 0.53, 0.16),
        (5.28, 0.25, 0.55, 0.16),
    ]
    for idx, (yaw, reach, h, slen) in enumerate(spikes):
        ca, sa = math.cos(yaw), math.sin(yaw)
        base = Vector((ca * 0.04, sa * 0.04, -0.08))
        tip = Vector((ca * reach, sa * reach, h))
        tan = mb.add_poly_stem([base, tip], [0.014, 0.008], 3, "Mat_StemLavender")
        mb.add_faceted_bipyramid(
            tip + tan * (slen * 0.26),
            tan,
            radius=0.044,
            len_down=slen * 0.34,
            len_up=slen * 0.42,
            sides=4,
            mat_lower="Mat_PetalLavenderDeep",
            mat_upper="Mat_PetalLavender",
            roll=idx * 0.45,
        )
        mb.add_faceted_bipyramid(
            tip + tan * (slen * 0.72),
            tan,
            radius=0.034,
            len_down=slen * 0.24,
            len_up=slen * 0.42,
            sides=4,
            mat_lower="Mat_PetalLavender",
            mat_upper="Mat_PetalLavenderLight",
            roll=idx * 0.45 + 0.78,
        )

    return mb.finalize()


def build_flora_daisy_cluster(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Crisp white daisies with warm golden dome centers & cheerful meadow leaves."""
    mb = MeshBuilder(
        "FloraDaisyCluster",
        [
            mats["stem_daisy"],
            mats["leaf_daisy"],
            mats["petal_daisy"],
            mats["petal_daisy_center"],
        ],
    )
    # 5 generous white daisy heads on curved slender stems (~175 tris total)
    daisies = [
        (0.02, 0.02, 0.56, 0.142, 0.12, -0.04),
        (0.29, 0.12, 0.48, 0.132, 0.10, 0.28),
        (-0.27, 0.16, 0.46, 0.128, 0.08, -0.26),
        (-0.21, -0.24, 0.40, 0.124, 0.34, -0.18),
        (0.24, -0.21, 0.43, 0.128, 0.30, 0.24),
    ]
    for i, (tx, ty, tz, fr, tlx, tly) in enumerate(daisies):
        base = Vector((tx * 0.12, ty * 0.12, -0.08))
        mid = Vector((tx * 0.44, ty * 0.44, tz * 0.52))
        tip = Vector((tx, ty, tz))
        mb.add_poly_stem([base, mid, tip], [0.016, 0.011, 0.008], 3, "Mat_StemDaisy")
        nrm = Vector((math.sin(tly), -math.sin(tlx), 1.0)).normalized()
        _add_flower_cup(
            mb,
            center=tip,
            normal=nrm,
            petal_len=fr,
            petal_w=fr * 0.35,
            cup_lift=fr * 0.16,
            petal_count=6,
            petal_mats=["Mat_PetalDaisy"],
            center_mat="Mat_PetalDaisyCenter",
            center_r=fr * 0.40,
            center_h=fr * 0.34,
            roll=i * 0.52,
        )

    # 5 graceful outward meadow basal leaves
    for i in range(5):
        yaw = (2.0 * math.pi * i) / 5.0 + 0.30
        mb.add_graceful_leaf(
            Vector((math.cos(yaw) * 0.035, math.sin(yaw) * 0.035, -0.05)),
            yaw,
            length=0.34 + (i % 2) * 0.05,
            width=0.072,
            tip_z=0.14 + (i % 2) * 0.04,
            lift_mid=0.06,
            mat_name="Mat_LeafDaisy",
            segs=2,
            v_fold=0.019,
        )

    return mb.finalize()


def build_flora_forest_fern_bloom(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Arching low-poly woodland fern fronds accented with golden & violet forest wildflowers."""
    mb = MeshBuilder(
        "FloraForestFernBloom",
        [
            mats["stem_fern"],
            mats["leaf_fern_deep"],
            mats["leaf_fern_mid"],
            mats["leaf_fern_sun"],
            mats["petal_wood_violet"],
            mats["petal_wood_gold"],
            mats["petal_wood_center"],
        ],
    )
    # 6 sweeping arched V-folded fern fronds (tips hover naturally above ground!)
    fronds = [
        (0.18, 0.54, 0.128, 0.16, 0.18, "Mat_LeafFernMid"),
        (1.22, 0.48, 0.118, 0.19, 0.16, "Mat_LeafFernDeep"),
        (2.26, 0.56, 0.132, 0.14, 0.19, "Mat_LeafFernSun"),
        (3.30, 0.50, 0.120, 0.18, 0.16, "Mat_LeafFernMid"),
        (4.36, 0.54, 0.126, 0.15, 0.18, "Mat_LeafFernDeep"),
        (5.40, 0.46, 0.116, 0.20, 0.15, "Mat_LeafFernSun"),
    ]
    for yaw, length, width, tip_z, lift_mid, mat_name in fronds:
        base = Vector((math.cos(yaw) * 0.035, math.sin(yaw) * 0.035, -0.07))
        mb.add_graceful_leaf(base, yaw, length, width, tip_z, lift_mid, mat_name, segs=3, v_fold=0.032)

    # 4 woodland wildflowers rising cleanly above the fern crown
    blooms = [
        (0.08, 0.05, 0.61, "Mat_PetalWoodViolet", 0.118, 0.14, -0.10),
        (-0.20, 0.14, 0.53, "Mat_PetalWoodGold", 0.110, 0.10, -0.22),
        (0.24, -0.15, 0.49, "Mat_PetalWoodGold", 0.108, 0.26, 0.22),
        (-0.08, -0.21, 0.55, "Mat_PetalWoodViolet", 0.114, 0.30, -0.10),
    ]
    for i, (tx, ty, tz, pmat, fr, tlx, tly) in enumerate(blooms):
        base = Vector((tx * 0.10, ty * 0.10, -0.08))
        tip = Vector((tx, ty, tz))
        mb.add_poly_stem([base, tip], [0.015, 0.008], 3, "Mat_StemFern")
        nrm = Vector((math.sin(tly), -math.sin(tlx), 1.0)).normalized()
        _add_flower_cup(
            mb,
            center=tip,
            normal=nrm,
            petal_len=fr,
            petal_w=fr * 0.46,
            cup_lift=fr * 0.36,
            petal_count=5,
            petal_mats=[pmat],
            center_mat="Mat_PetalWoodCenter",
            center_r=fr * 0.32,
            center_h=fr * 0.22,
            roll=i * 0.72,
        )

    return mb.finalize()


def build_flora_autumn_meadow(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Windswept golden-amber wheat/grass plumes with warm rust & ochre autumn flowers (~0.82m tall)."""
    mb = MeshBuilder(
        "FloraAutumnMeadow",
        [
            mats["stem_autumn"],
            mats["leaf_autumn"],
            mats["petal_wheat_gold"],
            mats["petal_autumn_rust"],
            mats["petal_autumn_ochre"],
            mats["petal_autumn_center"],
        ],
    )
    # 5 graceful windswept golden wheat stalks with sleek tapered plumes (max z <= 0.83m)
    plumes = [
        (-0.08, -0.05, 0.16, 0.08, 0.71, 0.14),
        (0.06, 0.03, 0.30, 0.12, 0.66, 0.14),
        (-0.15, 0.09, 0.04, 0.24, 0.62, 0.13),
        (0.14, -0.12, 0.32, -0.04, 0.59, 0.13),
        (-0.03, -0.14, 0.18, -0.16, 0.64, 0.14),
    ]
    for i, (bx, by, tx, ty, tz, plen) in enumerate(plumes):
        base = Vector((bx, by, -0.08))
        mid = Vector((bx * 0.62 + tx * 0.38, by * 0.62 + ty * 0.38, tz * 0.50))
        tip = Vector((tx, ty, tz))
        tan = mb.add_poly_stem([base, mid, tip], [0.014, 0.010, 0.007], 3, "Mat_StemAutumn")
        # Sleek elongated wheat ear (narrower radius, longer tapered tip)
        mb.add_faceted_bipyramid(
            tip + tan * (plen * 0.32),
            tan,
            radius=0.028,
            len_down=plen * 0.34,
            len_up=plen * 0.78,
            sides=4,
            mat_lower="Mat_StemAutumn",
            mat_upper="Mat_PetalWheatGold",
            roll=i * 0.55,
        )

    # 3 warm rust & ochre autumn flower heads nestled mid-height facing nicely outward
    flowers = [
        (-0.22, -0.12, 0.44, "Mat_PetalAutumnRust", 0.118, 0.28, -0.22),
        (0.24, 0.10, 0.41, "Mat_PetalAutumnOchre", 0.110, 0.18, 0.26),
        (-0.04, 0.22, 0.48, "Mat_PetalAutumnRust", 0.108, 0.12, -0.06),
    ]
    for i, (tx, ty, tz, pmat, fr, tlx, tly) in enumerate(flowers):
        base = Vector((tx * 0.20, ty * 0.20, -0.08))
        tip = Vector((tx, ty, tz))
        mb.add_poly_stem([base, tip], [0.014, 0.008], 3, "Mat_StemAutumn")
        nrm = Vector((math.sin(tly), -math.sin(tlx), 1.0)).normalized()
        _add_flower_cup(
            mb,
            center=tip,
            normal=nrm,
            petal_len=fr,
            petal_w=fr * 0.42,
            cup_lift=fr * 0.20,
            petal_count=5,
            petal_mats=[pmat],
            center_mat="Mat_PetalAutumnCenter",
            center_r=fr * 0.34,
            center_h=fr * 0.24,
            roll=i * 0.85,
        )

    # 5 graceful upright rising dry grass blades (no broken knee!)
    for i in range(5):
        yaw = (2.0 * math.pi * i) / 5.0 + 0.14
        mb.add_graceful_leaf(
            Vector((math.cos(yaw) * 0.045, math.sin(yaw) * 0.045, -0.06)),
            yaw,
            length=0.38 + (i % 2) * 0.06,
            width=0.044,
            tip_z=0.30 + (i % 2) * 0.07,
            lift_mid=0.05,
            mat_name="Mat_LeafAutumn",
            segs=2,
            v_fold=0.014,
        )

    return mb.finalize()


# ==============================================================================
# 3 SKY BIRD SILHOUETTES (wings strictly +/-X, beak +Y, ~40-90 tris each)
# ==============================================================================

def build_bird_seagull(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Coastal gull (~1.15m wingspan along +/-X, beak +Y, ~78 tris): M-wings, slate tips, orange beak."""
    mb = MeshBuilder(
        "BirdSeagull",
        [mats["gull_white"], mats["gull_mantle"], mats["gull_tip"], mats["gull_beak"]],
    )
    sections = [
        (-0.18, 0.022, 0.004, 0.020),
        (-0.04, 0.048, 0.000, 0.044),
        (0.10, 0.048, 0.006, 0.042),
        (0.21, 0.024, 0.016, 0.024),
    ]
    mb.add_fuselage_diamond(
        sections,
        mat_top="Mat_BirdGullWhite",
        mat_bot="Mat_BirdGullWhite",
        nose_tip=(0.305, 0.012, "Mat_BirdGullBeak"),
        tail_tip=(-0.22, 0.006, "Mat_BirdGullWhite"),
    )
    # Crisp white fan tail extending -Y (double-sided)
    mb.add_mirror_quad(
        Vector((0.0, -0.15, 0.008)),
        Vector((0.028, -0.15, 0.008)),
        Vector((0.072, -0.285, 0.012)),
        Vector((0.0, -0.275, 0.010)),
        "Mat_BirdGullWhite",
    )
    mb.add_mirror_quad(
        Vector((0.0, -0.15, -0.002)),
        Vector((0.0, -0.275, 0.004)),
        Vector((0.072, -0.285, 0.004)),
        Vector((0.028, -0.15, -0.002)),
        "Mat_BirdGullWhite",
    )
    # Classic gull M-profile wings strictly along +/-X (span = 1.15m -> x = +-0.575)
    wing_sections = [
        (0.030, 0.115, -0.075, 0.014, 0.028),
        (0.265, 0.135, -0.058, 0.068, 0.020),
        (0.440, 0.045, -0.115, 0.038, 0.013),
        (0.575, -0.068, -0.145, -0.008, 0.007),
    ]
    mb.add_wedge_wing_pair(
        wing_sections,
        mat_upper_list=["Mat_BirdGullMantle", "Mat_BirdGullMantle", "Mat_BirdGullTip"],
        mat_lower_list=["Mat_BirdGullWhite", "Mat_BirdGullWhite", "Mat_BirdGullTip"],
    )
    return mb.finalize()


def build_bird_hawk(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Soaring raptor (~1.55m wingspan along +/-X, beak +Y, ~78 tris): broad wings & rust fanned tail."""
    mb = MeshBuilder(
        "BirdHawk",
        [mats["hawk_dark"], mats["hawk_ochre"], mats["hawk_tail"], mats["hawk_beak"]],
    )
    sections = [
        (-0.24, 0.030, 0.000, 0.028),
        (-0.04, 0.062, -0.002, 0.054),
        (0.13, 0.054, 0.006, 0.048),
        (0.26, 0.028, 0.014, 0.028),
    ]
    mb.add_fuselage_diamond(
        sections,
        mat_top="Mat_BirdHawkDark",
        mat_bot="Mat_BirdHawkOchre",
        nose_tip=(0.355, 0.004, "Mat_BirdHawkBeak"),
        tail_tip=(-0.29, 0.002, "Mat_BirdHawkTail"),
    )
    # Broad signature rust-red fanned tail extending -Y
    mb.add_mirror_quad(
        Vector((0.0, -0.20, 0.012)),
        Vector((0.040, -0.20, 0.012)),
        Vector((0.155, -0.395, 0.020)),
        Vector((0.0, -0.415, 0.018)),
        "Mat_BirdHawkTail",
    )
    mb.add_mirror_quad(
        Vector((0.0, -0.20, -0.004)),
        Vector((0.0, -0.415, 0.008)),
        Vector((0.155, -0.395, 0.008)),
        Vector((0.040, -0.20, -0.004)),
        "Mat_BirdHawkTail",
    )
    # Broad thermal soaring wings strictly along +/-X (span = 1.55m -> x = +-0.775)
    wing_sections = [
        (0.036, 0.165, -0.145, 0.012, 0.034),
        (0.320, 0.188, -0.155, 0.038, 0.026),
        (0.610, 0.148, -0.125, 0.072, 0.016),
        (0.775, 0.052, -0.095, 0.105, 0.009),
    ]
    mb.add_wedge_wing_pair(
        wing_sections,
        mat_upper_list=["Mat_BirdHawkDark", "Mat_BirdHawkDark", "Mat_BirdHawkOchre"],
        mat_lower_list=["Mat_BirdHawkOchre", "Mat_BirdHawkOchre", "Mat_BirdHawkDark"],
    )
    return mb.finalize()


def build_bird_songbird(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    """Compact swift/swallow (~0.42m wingspan along +/-X, beak +Y, ~74 tris): crescent wings & forked tail."""
    mb = MeshBuilder(
        "BirdSongbird",
        [mats["swift_blue"], mats["swift_cream"], mats["swift_beak"]],
    )
    sections = [
        (-0.075, 0.014, 0.000, 0.014),
        (-0.005, 0.029, 0.000, 0.026),
        (0.058, 0.027, 0.004, 0.024),
        (0.110, 0.013, 0.009, 0.013),
    ]
    mb.add_fuselage_diamond(
        sections,
        mat_top="Mat_BirdSwiftBlue",
        mat_bot="Mat_BirdSwiftCream",
        nose_tip=(0.142, 0.008, "Mat_BirdSwiftBeak"),
        tail_tip=(-0.095, 0.002, "Mat_BirdSwiftBlue"),
    )
    # Classic forked swallow tail extending -Y
    mb.add_mirror_tri(
        Vector((0.0, -0.068, 0.005)),
        Vector((0.022, -0.068, 0.005)),
        Vector((0.048, -0.155, 0.010)),
        "Mat_BirdSwiftBlue",
    )
    mb.add_mirror_tri(
        Vector((0.0, -0.068, -0.002)),
        Vector((0.048, -0.155, 0.002)),
        Vector((0.022, -0.068, -0.002)),
        "Mat_BirdSwiftBlue",
    )
    # Razor-swept crescent wings strictly along +/-X (span = 0.42m -> x = +-0.21)
    wing_sections = [
        (0.017, 0.058, -0.028, 0.008, 0.015),
        (0.095, 0.050, -0.022, 0.022, 0.010),
        (0.165, 0.008, -0.042, 0.020, 0.006),
        (0.210, -0.045, -0.064, 0.010, 0.004),
    ]
    mb.add_wedge_wing_pair(
        wing_sections,
        mat_upper_list=["Mat_BirdSwiftBlue", "Mat_BirdSwiftBlue", "Mat_BirdSwiftBlue"],
        mat_lower_list=["Mat_BirdSwiftCream", "Mat_BirdSwiftCream", "Mat_BirdSwiftBlue"],
    )
    return mb.finalize()


def tri_count(obj: bpy.types.Object) -> int:
    deps = bpy.context.evaluated_depsgraph_get()
    eval_obj = obj.evaluated_get(deps)
    mesh = eval_obj.to_mesh()
    mesh.calc_loop_triangles()
    cnt = len(mesh.loop_triangles)
    eval_obj.to_mesh_clear()
    return cnt


def get_world_bbox(obj: bpy.types.Object) -> tuple[Vector, Vector]:
    pts = [obj.matrix_world @ Vector(corner) for corner in obj.bound_box]
    mn = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    mx = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    return mn, mx


def export_glb_single(obj: bpy.types.Object, filepath: str) -> None:
    os.makedirs(os.path.dirname(filepath), exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    saved_loc = obj.location.copy()
    obj.location = Vector((0.0, 0.0, 0.0))
    bpy.context.view_layer.update()
    mn, mx = get_world_bbox(obj)
    tris = tri_count(obj)
    mat_names = [m.name for m in obj.data.materials]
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
    print(
        f"[EXPORT_GLB] {os.path.basename(filepath)} tris={tris} "
        f"size=({mx.x - mn.x:.3f}, {mx.y - mn.y:.3f}, {mx.z - mn.z:.3f}) "
        f"z=[{mn.z:.3f}, {mx.z:.3f}] x=[{mn.x:.3f}, {mx.x:.3f}] y=[{mn.y:.3f}, {mx.y:.3f}] "
        f"mats={mat_names}"
    )


def _stitch_grid(
    tmp_paths: list[str],
    out_path: str,
    name: str,
    cols: int,
    rows: int,
    w: int,
    h: int,
) -> None:
    sheet = bpy.data.images.new(name, width=w * cols, height=h * rows, alpha=False)
    out_pixels = [0.0] * (w * cols * h * rows * 4)
    for idx, tmp_png in enumerate(tmp_paths):
        r = idx // cols
        c = idx % cols
        ox = c * w
        oy = (rows - 1 - r) * h
        img = bpy.data.images.load(tmp_png)
        px = list(img.pixels)
        for row in range(h):
            s = row * w * 4
            d = ((oy + row) * (w * cols) + ox) * 4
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


def _make_axis_bar(name: str, p0: Vector, p1: Vector, radius: float, mat: bpy.types.Material) -> bpy.types.Object:
    bm = bmesh.new()
    delta = p1 - p0
    mid = (p0 + p1) * 0.5
    quat = Vector((0.0, 0.0, 1.0)).rotation_difference(delta.normalized())
    mat_x = Matrix.Translation(mid) @ quat.to_matrix().to_4x4()
    bmesh.ops.create_cone(
        bm,
        cap_ends=True,
        cap_tris=False,
        segments=6,
        radius1=radius,
        radius2=radius,
        depth=delta.length,
        matrix=mat_x,
    )
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    obj.data.materials.append(mat)
    bpy.context.collection.objects.link(obj)
    return obj


def _setup_cycles(scene: bpy.types.Scene, w: int, h: int, samples: int = 24) -> None:
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = samples
    scene.cycles.use_denoising = False
    scene.render.resolution_x = w
    scene.render.resolution_y = h
    scene.render.image_settings.file_format = "PNG"
    scene.view_settings.view_transform = "AgX"


def render_wildflower_audit(flora_objs: list[bpy.types.Object], out_png: str) -> None:
    os.makedirs(AUDIT_DIR, exist_ok=True)
    scene = bpy.context.scene
    w, h = 600, 420
    _setup_cycles(scene, w, h, samples=22)

    world = bpy.data.worlds.new("FloraAuditWorld")
    scene.world = world
    world.use_nodes = True
    bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = (0.78, 0.85, 0.94, 1.0)
    bg.inputs["Strength"].default_value = 0.95

    floor_bm = bmesh.new()
    bmesh.ops.create_grid(floor_bm, x_segments=1, y_segments=1, size=60.0)
    floor_mesh = bpy.data.meshes.new("AuditFloorFlora")
    floor_bm.to_mesh(floor_mesh)
    floor_bm.free()
    floor_obj = bpy.data.objects.new("AuditFloorFlora", floor_mesh)
    floor_obj.data.materials.append(make_material("Mat_AuditFloorFlora", "#737054", roughness=0.95))
    bpy.context.collection.objects.link(floor_obj)

    sun_data = bpy.data.lights.new("AuditSunFlora", type="SUN")
    sun_data.energy = 3.4
    sun_data.color = (1.0, 0.94, 0.82)
    sun_obj = bpy.data.objects.new("AuditSunFlora", sun_data)
    sun_obj.rotation_euler = (math.radians(46.0), math.radians(10.0), math.radians(-38.0))
    bpy.context.collection.objects.link(sun_obj)

    cam_data = bpy.data.cameras.new("AuditCamFlora")
    cam_data.lens = 42.0
    cam_obj = bpy.data.objects.new("AuditCamFlora", cam_data)
    bpy.context.collection.objects.link(cam_obj)
    scene.camera = cam_obj

    temp_hidden = [o for o in bpy.context.collection.objects if o.name.startswith("Bird")]
    for o in temp_hidden:
        o.hide_render = True

    saved_locs = [o.location.copy() for o in flora_objs]
    xs = [0.0, 1.35, 2.70, 4.05, 5.40]
    for o, x in zip(flora_objs, xs):
        o.location = Vector((x, 0.0, 0.0))

    views = [
        ("poppy", Vector((0.0, -1.48, 0.88)), Vector((0.0, 0.0, 0.34)), 0),
        ("lavender", Vector((1.35, -1.48, 0.88)), Vector((1.35, 0.0, 0.34)), 1),
        ("daisy", Vector((2.70, -1.42, 0.86)), Vector((2.70, 0.0, 0.28)), 2),
        ("fern_bloom", Vector((4.05, -1.58, 0.94)), Vector((4.05, 0.0, 0.29)), 3),
        ("autumn_meadow", Vector((5.40, -1.60, 0.96)), Vector((5.40, 0.0, 0.36)), 4),
        ("lineup", Vector((2.70, -5.85, 1.85)), Vector((2.70, 0.0, 0.28)), -1),
    ]
    tmp_paths: list[str] = []
    for label, pos, target, solo_idx in views:
        for idx, o in enumerate(flora_objs):
            o.hide_render = (solo_idx != -1 and idx != solo_idx)
        cam_obj.location = pos
        cam_obj.rotation_euler = (target - pos).to_track_quat("-Z", "Y").to_euler()
        cam_data.lens = 36.0 if label == "lineup" else 42.0
        tmp_png = os.path.join(AUDIT_DIR, f"_tmp_flora_{label}.png")
        scene.render.filepath = tmp_png
        bpy.ops.render.render(write_still=True)
        tmp_paths.append(tmp_png)

    for o in flora_objs:
        o.hide_render = False
    _stitch_grid(tmp_paths, out_png, "WildflowersAuditSheet", cols=3, rows=2, w=w, h=h)

    for o, loc in zip(flora_objs, saved_locs):
        o.location = loc
    for o in temp_hidden:
        o.hide_render = False
    for o in (floor_obj, sun_obj, cam_obj):
        bpy.data.objects.remove(o, do_unlink=True)


def render_bird_audit(bird_objs: list[bpy.types.Object], out_png: str) -> None:
    os.makedirs(AUDIT_DIR, exist_ok=True)
    scene = bpy.context.scene
    w, h = 600, 420
    _setup_cycles(scene, w, h, samples=22)

    world = bpy.data.worlds.new("BirdAuditWorld")
    scene.world = world
    world.use_nodes = True
    bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = (0.58, 0.72, 0.88, 1.0)
    bg.inputs["Strength"].default_value = 1.15

    floor_bm = bmesh.new()
    bmesh.ops.create_grid(floor_bm, x_segments=1, y_segments=1, size=40.0)
    floor_mesh = bpy.data.meshes.new("AuditFloorBird")
    floor_bm.to_mesh(floor_mesh)
    floor_bm.free()
    floor_obj = bpy.data.objects.new("AuditFloorBird", floor_mesh)
    floor_obj.location = Vector((0.0, 0.0, -1.6))
    floor_obj.data.materials.append(make_material("Mat_AuditSkyPlane", "#6C8FB3", roughness=0.98))
    bpy.context.collection.objects.link(floor_obj)

    sun_data = bpy.data.lights.new("AuditSunBird", type="SUN")
    sun_data.energy = 3.1
    sun_data.color = (1.0, 0.95, 0.85)
    sun_obj = bpy.data.objects.new("AuditSunBird", sun_data)
    sun_obj.rotation_euler = (math.radians(40.0), math.radians(-16.0), math.radians(-30.0))
    bpy.context.collection.objects.link(sun_obj)

    cam_data = bpy.data.cameras.new("AuditCamBird")
    cam_data.lens = 45.0
    cam_obj = bpy.data.objects.new("AuditCamBird", cam_data)
    bpy.context.collection.objects.link(cam_obj)
    scene.camera = cam_obj

    temp_hidden = [o for o in bpy.context.collection.objects if o.name.startswith("Flora")]
    for o in temp_hidden:
        o.hide_render = True

    mat_ax_x = make_material("Mat_AuditAxisX", "#D9382E", roughness=0.7)
    mat_ax_y = make_material("Mat_AuditAxisY", "#2CA84A", roughness=0.7)

    saved_locs = [o.location.copy() for o in bird_objs]
    specs = [
        ("seagull", 0.0, 1.85, 1.65, 0.65),
        ("hawk", 4.0, 2.40, 2.15, 0.85),
        ("songbird", 8.0, 0.72, 0.68, 0.25),
    ]
    tmp_paths: list[str] = []
    guide_groups: list[list[bpy.types.Object]] = []
    for idx, (obj, (label, x, top_h, q_dist, axis_len)) in enumerate(zip(bird_objs, specs)):
        obj.location = Vector((x, 0.0, 0.0))
        gx = _make_axis_bar(f"AxX_{label}", Vector((x - axis_len, 0.0, -0.18)), Vector((x + axis_len, 0.0, -0.18)), axis_len * 0.012, mat_ax_x)
        gy = _make_axis_bar(f"AxY_{label}", Vector((x, 0.0, -0.18)), Vector((x, axis_len * 0.95, -0.18)), axis_len * 0.014, mat_ax_y)
        guide_groups.append([gx, gy])

    def _solo(active_idx: int) -> None:
        for i, o in enumerate(bird_objs):
            o.hide_render = (i != active_idx)
        for i, grp in enumerate(guide_groups):
            for g in grp:
                g.hide_render = (i != active_idx)

    # Row 1: Top-down views (+Y beak points UP, +/-X wings spread LEFT/RIGHT)
    for idx, (obj, (label, x, top_h, q_dist, _)) in enumerate(zip(bird_objs, specs)):
        _solo(idx)
        cam_obj.location = Vector((x, -0.01, top_h))
        cam_obj.rotation_euler = (Vector((x, 0.0, 0.0)) - cam_obj.location).to_track_quat("-Z", "Y").to_euler()
        tmp_png = os.path.join(AUDIT_DIR, f"_tmp_bird_top_{label}.png")
        scene.render.filepath = tmp_png
        bpy.ops.render.render(write_still=True)
        tmp_paths.append(tmp_png)

    # Row 2: Clean 3/4 views showing dihedral, silhouette, and underside contrast
    for idx, (obj, (label, x, top_h, q_dist, _)) in enumerate(zip(bird_objs, specs)):
        _solo(idx)
        pos = Vector((x + q_dist * 0.80, q_dist * 0.72, q_dist * 0.36))
        target = Vector((x, 0.0, 0.02))
        cam_obj.location = pos
        cam_obj.rotation_euler = (target - pos).to_track_quat("-Z", "Y").to_euler()
        tmp_png = os.path.join(AUDIT_DIR, f"_tmp_bird_3q_{label}.png")
        scene.render.filepath = tmp_png
        bpy.ops.render.render(write_still=True)
        tmp_paths.append(tmp_png)

    _stitch_grid(tmp_paths, out_png, "BirdsAuditSheet", cols=3, rows=2, w=w, h=h)

    for grp in guide_groups:
        for g in grp:
            bpy.data.objects.remove(g, do_unlink=True)
    for o, loc in zip(bird_objs, saved_locs):
        o.location = loc
        o.hide_render = False
    for o in temp_hidden:
        o.hide_render = False
    for o in (floor_obj, sun_obj, cam_obj):
        bpy.data.objects.remove(o, do_unlink=True)


def main() -> None:
    clear_scene()
    mats = create_materials()

    flora_assets = [
        (build_flora_poppy_cluster(mats), "flora_poppy_cluster.glb", Vector((0.0, 0.0, 0.0))),
        (build_flora_lavender_cluster(mats), "flora_lavender_cluster.glb", Vector((2.2, 0.0, 0.0))),
        (build_flora_daisy_cluster(mats), "flora_daisy_cluster.glb", Vector((4.4, 0.0, 0.0))),
        (build_flora_forest_fern_bloom(mats), "flora_forest_fern_bloom.glb", Vector((6.6, 0.0, 0.0))),
        (build_flora_autumn_meadow(mats), "flora_autumn_meadow.glb", Vector((8.8, 0.0, 0.0))),
    ]
    bird_assets = [
        (build_bird_seagull(mats), "bird_seagull.glb", Vector((0.0, -3.5, 1.5))),
        (build_bird_hawk(mats), "bird_hawk.glb", Vector((4.0, -3.5, 1.5))),
        (build_bird_songbird(mats), "bird_songbird.glb", Vector((8.0, -3.5, 1.5))),
    ]

    for obj, filename, showcase_loc in flora_assets + bird_assets:
        export_glb_single(obj, os.path.join(MODELS_DIR, filename))
        obj.location = showcase_loc

    render_wildflower_audit([a[0] for a in flora_assets], AUDIT_WILDFLOWERS_PNG)
    render_bird_audit([a[0] for a in bird_assets], AUDIT_BIRDS_PNG)

    os.makedirs(os.path.dirname(BLEND_PATH), exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=BLEND_PATH)
    print(f"[BLEND_SAVED] {BLEND_PATH}")


if __name__ == "__main__":
    main()
