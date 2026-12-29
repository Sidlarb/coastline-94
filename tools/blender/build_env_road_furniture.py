"""
Coastline '94 — Blender 5.3.1 Environment Road Furniture Pack
Builds and exports 9 crisp stylized 90s low-poly glTF 2.0 (.glb) assets into assets/models/:
  1. env_lamp_cobra_a.glb     (8.4m galvanized tapered mast, curved gooseneck, cobra hood, Mat_LampLens_A @ (2.42, 0.0, 8.16))
  2. env_lamp_utility_b.glb   (7.4m concrete pole, rungs, wooden cross-arm + 3 porcelain insulators, radial shade, Mat_LampLens_B @ (1.82, 0.0, 6.60))
  3. env_lamp_timber_c.glb    (5.4m chamfered dark timber post, iron shoe, enamel barn shade + wire cage, Mat_LampLens_C @ (1.28, 0.0, 4.62))
  4. env_lamp_bollard_c.glb   (1.05m chamfered dark timber bollard, angled cap, iron collar, Mat_BollardSlit @ z=0.76)
  5. env_sign_chevron.glb     (0.86x0.62m folded yellow board @ (0,0,1.72), front -Y @ y=-0.032)
  6. env_sign_diamond.glb     (0.92x0.92m 45° yellow diamond @ (0,0,2.35), front -Y @ y=-0.032)
  7. env_sign_speed.glb       (r=0.48m red rim / r=0.38m white inner circle @ (0,0,2.35), front -Y @ y=-0.032)
  8. env_sign_highway.glb     (twin posts x=±0.92, I-channel rails, 2.86x1.24m green panel + raised white border @ (0,0,2.68), front -Y @ y=-0.042)
  9. env_delineator_post.glb  (beveled 90s white delineator z=-0.12..1.08, tapered cap, recessed Mat_DelinRed @ z=0.84)

Blender -> Godot glTF (export_yup=True):
  (X, Y, Z)_blender -> (X, Z, -Y)_godot

Saves assets/blender/coastline94_env_road_furniture.blend and renders 2 Cycles audit contact sheets.
"""

import math
import os

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

PROJECT_ROOT = r"c:\Users\mehme\OneDrive\Documents\GodotYeniDeneme\coastline-94"
BLEND_PATH = os.path.join(PROJECT_ROOT, "assets", "blender", "coastline94_env_road_furniture.blend")
MODELS_DIR = os.path.join(PROJECT_ROOT, "assets", "models")
AUDIT_DIR = r"C:\Users\mehme\.gemini\antigravity\brain\46bacc9f-7608-4630-98c2-21273f8147ac"
LAMPS_AUDIT_PNG = os.path.join(AUDIT_DIR, "blender_env_lamps_audit.png")
SIGNS_AUDIT_PNG = os.path.join(AUDIT_DIR, "blender_env_signs_audit.png")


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
        bsdf.inputs["Emission Color"].default_value = hex_rgba(emission_hex)
        bsdf.inputs["Emission Strength"].default_value = emission_strength
    mat.diffuse_color = rgba
    return mat


def create_materials() -> dict[str, bpy.types.Material]:
    return {
        # Metals
        "galv_steel": make_material("Mat_GalvSteel", "#9AA3A8", roughness=0.46, metallic=0.68),
        "galv_dark": make_material("Mat_GalvDark", "#636B70", roughness=0.54, metallic=0.72),
        "cobra_shell": make_material("Mat_CobraShell", "#8C969C", roughness=0.40, metallic=0.58),
        "cobra_patina": make_material("Mat_CobraPatina", "#7B523B", roughness=0.78, metallic=0.22),
        "iron_dark": make_material("Mat_IronDark", "#2C2E30", roughness=0.62, metallic=0.78),
        "enamel_green": make_material("Mat_EnamelGreen", "#1F4432", roughness=0.34, metallic=0.25),
        "enamel_white": make_material("Mat_EnamelWhite", "#EAE6DC", roughness=0.38, metallic=0.10),
        "shade_slate": make_material("Mat_ShadeSlate", "#4A5A60", roughness=0.48, metallic=0.45),
        # Concrete / Timber / Ceramic / Cable
        "concrete_pole": make_material("Mat_ConcretePole", "#9E9A90", roughness=0.90, metallic=0.0),
        "concrete_base": make_material("Mat_ConcreteBase", "#7E7A72", roughness=0.92, metallic=0.0),
        "timber_dark": make_material("Mat_TimberDark", "#4E3726", roughness=0.86, metallic=0.0),
        "timber_cap": make_material("Mat_TimberCap", "#3E2B1E", roughness=0.88, metallic=0.0),
        "timber_cross": make_material("Mat_TimberCross", "#694A32", roughness=0.88, metallic=0.0),
        "porcelain": make_material("Mat_PorcelainInsulator", "#D8E4E6", roughness=0.22, metallic=0.0),
        "cable_dark": make_material("Mat_CableDark", "#242628", roughness=0.76, metallic=0.10),
        # Sign faces & trim
        "sign_yellow": make_material("Mat_SignYellow", "#E6B428", roughness=0.42, metallic=0.08),
        "sign_red": make_material("Mat_SignRed", "#C82E26", roughness=0.40, metallic=0.06),
        "sign_white": make_material("Mat_SignWhite", "#ECE9E2", roughness=0.40, metallic=0.04),
        "sign_green": make_material("Mat_SignGreen", "#18623E", roughness=0.42, metallic=0.06),
        "sign_black": make_material("Mat_SignBlack", "#202224", roughness=0.58, metallic=0.15),
        "sign_back": make_material("Mat_SignBackAlum", "#7E8488", roughness=0.54, metallic=0.60),
        "delin_white": make_material("Mat_DelinWhite", "#ECEAE3", roughness=0.52, metallic=0.0),
        "delin_scuff": make_material("Mat_DelinScuff", "#6D6A63", roughness=0.86, metallic=0.0),
        # REQUIRED special material names
        "lamp_lens_a": make_material(
            "Mat_LampLens_A", "#FFF1CC", roughness=0.24, metallic=0.0,
            emission_hex="#FFE29E", emission_strength=3.6,
        ),
        "lamp_lens_b": make_material(
            "Mat_LampLens_B", "#F6E7C1", roughness=0.28, metallic=0.0,
            emission_hex="#FFD68A", emission_strength=3.2,
        ),
        "lamp_lens_c": make_material(
            "Mat_LampLens_C", "#FFD994", roughness=0.22, metallic=0.0,
            emission_hex="#FFB85C", emission_strength=4.2,
        ),
        "bollard_slit": make_material(
            "Mat_BollardSlit", "#FFD48A", roughness=0.26, metallic=0.0,
            emission_hex="#FFAA47", emission_strength=4.0,
        ),
        "delin_red": make_material(
            "Mat_DelinRed", "#D9261E", roughness=0.24, metallic=0.05,
            emission_hex="#E62A1E", emission_strength=0.45,
        ),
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
        size_xyz: tuple[float, float, float],
        mat_name: str,
        rot_euler: tuple[float, float, float] = (0.0, 0.0, 0.0),
        bevel_width: float = 0.0,
        bevel_segments: int = 1,
    ) -> list[bmesh.types.BMFace]:
        rot = Euler(rot_euler, "XYZ").to_matrix().to_4x4()
        mat = Matrix.Translation(Vector(center)) @ rot @ Matrix.Diagonal((size_xyz[0], size_xyz[1], size_xyz[2], 1.0))
        res = bmesh.ops.create_cube(self.bm, size=1.0, matrix=mat)
        verts = res["verts"]
        if bevel_width > 0.0:
            edges = list({e for v in verts for e in v.link_edges})
            bres = bmesh.ops.bevel(
                self.bm,
                geom=edges,
                offset=bevel_width,
                segments=bevel_segments,
                profile=0.5,
                affect="EDGES",
                clamp_overlap=True,
            )
            faces = list({f for v in verts if v.is_valid for f in v.link_faces} | set(bres["faces"]))
        else:
            faces = list({f for v in verts for f in v.link_faces})
        self._assign_mat(faces, mat_name)
        return faces

    def add_tapered_prism(
        self,
        p0: tuple[float, float, float],
        p1: tuple[float, float, float],
        r1: float,
        r2: float,
        segments: int,
        mat_name: str,
        twist_rad: float = 0.0,
        cap_ends: bool = True,
        smooth: bool = False,
    ) -> list[bmesh.types.BMFace]:
        v0 = Vector(p0)
        v1 = Vector(p1)
        delta = v1 - v0
        length = delta.length
        if length < 1e-5:
            return []
        mid = (v0 + v1) * 0.5
        quat = Vector((0.0, 0.0, 1.0)).rotation_difference(delta.normalized())
        twist = Matrix.Rotation(twist_rad, 4, "Z")
        mat = Matrix.Translation(mid) @ quat.to_matrix().to_4x4() @ twist
        res = bmesh.ops.create_cone(
            self.bm,
            cap_ends=cap_ends,
            cap_tris=False,
            segments=segments,
            radius1=r1,
            radius2=r2,
            depth=length,
            matrix=mat,
        )
        faces = list({f for v in res["verts"] for f in v.link_faces})
        self._assign_mat(faces, mat_name, smooth=smooth)
        return faces

    def add_tube_path(
        self,
        points: list[tuple[float, float, float]],
        radii: list[float] | float,
        segments: int,
        mat_name: str,
        cap_start: bool = True,
        cap_end: bool = True,
        smooth: bool = False,
    ) -> list[bmesh.types.BMFace]:
        n = len(points)
        if n < 2:
            return []
        if isinstance(radii, (int, float)):
            r_list = [float(radii)] * n
        else:
            r_list = list(radii)

        pts = [Vector(p) for p in points]
        rings: list[list[bmesh.types.BMVert]] = []
        prev_up = Vector((0.0, 1.0, 0.0))

        for i, p in enumerate(pts):
            if i == 0:
                tangent = (pts[1] - pts[0]).normalized()
            elif i == n - 1:
                tangent = (pts[-1] - pts[-2]).normalized()
            else:
                t1 = (pts[i] - pts[i - 1]).normalized()
                t2 = (pts[i + 1] - pts[i]).normalized()
                tangent = (t1 + t2)
                if tangent.length < 1e-5:
                    tangent = t2
                else:
                    tangent.normalize()

            # Build stable frame avoiding gimbal flip
            side = tangent.cross(prev_up)
            if side.length < 1e-4:
                alt = Vector((0.0, 0.0, 1.0)) if abs(tangent.z) < 0.9 else Vector((1.0, 0.0, 0.0))
                side = tangent.cross(alt)
            side.normalize()
            up = side.cross(tangent).normalized()
            prev_up = up

            rad = r_list[i]
            ring: list[bmesh.types.BMVert] = []
            for s in range(segments):
                ang = (2.0 * math.pi * s) / segments
                co = p + side * (math.cos(ang) * rad) + up * (math.sin(ang) * rad)
                ring.append(self.bm.verts.new(co))
            rings.append(ring)

        created_faces: list[bmesh.types.BMFace] = []
        for i in range(n - 1):
            r0 = rings[i]
            r1 = rings[i + 1]
            for s in range(segments):
                sn = (s + 1) % segments
                try:
                    f = self.bm.faces.new((r0[s], r0[sn], r1[sn], r1[s]))
                    created_faces.append(f)
                except ValueError:
                    pass
        if cap_start:
            try:
                created_faces.append(self.bm.faces.new(list(reversed(rings[0]))))
            except ValueError:
                pass
        if cap_end:
            try:
                created_faces.append(self.bm.faces.new(rings[-1]))
            except ValueError:
                pass
        self._assign_mat(created_faces, mat_name, smooth=smooth)
        return created_faces

    def add_chamfered_post(
        self,
        z0: float,
        z1: float,
        half_w0: float,
        half_w1: float,
        chamfer0: float,
        chamfer1: float,
        mat_name: str,
        cap_bottom: bool = True,
        cap_top: bool = True,
    ) -> list[bmesh.types.BMFace]:
        def oct_ring(hw: float, ch: float, z: float) -> list[bmesh.types.BMVert]:
            pts = [
                (hw - ch, -hw, z),
                (hw, -hw + ch, z),
                (hw, hw - ch, z),
                (hw - ch, hw, z),
                (-hw + ch, hw, z),
                (-hw, hw - ch, z),
                (-hw, -hw + ch, z),
                (-hw + ch, -hw, z),
            ]
            return [self.bm.verts.new(p) for p in pts]

        r0 = oct_ring(half_w0, chamfer0, z0)
        r1 = oct_ring(half_w1, chamfer1, z1)
        faces: list[bmesh.types.BMFace] = []
        for i in range(8):
            j = (i + 1) % 8
            faces.append(self.bm.faces.new((r0[i], r0[j], r1[j], r1[i])))
        if cap_bottom:
            faces.append(self.bm.faces.new(list(reversed(r0))))
        if cap_top:
            faces.append(self.bm.faces.new(r1))
        self._assign_mat(faces, mat_name)
        return faces

    def add_rect_slab_front_y(
        self,
        center_xz: tuple[float, float],
        width: float,
        height: float,
        y_front: float,
        y_back: float,
        mat_front: str,
        mat_edge: str,
        mat_back: str,
        border_w: float = 0.0,
        mat_border: str | None = None,
        border_raise_y: float = 0.0,
        corner_bevel: float = 0.0,
    ) -> None:
        """
        Builds a thin sheet-metal sign board with exact front face facing Blender -Y at y_front.
        If border_w > 0 and mat_border is set:
          - border_raise_y == 0 -> coplanar border frame flush at y_front (safe for Label3D in front)
          - border_raise_y > 0  -> border frame raised toward -Y by border_raise_y
        """
        cx, cz = center_xz
        hw = width * 0.5
        hh = height * 0.5
        c = min(corner_bevel, hw * 0.25, hh * 0.25)

        if c > 0.0:
            outer_2d = [
                (cx - hw + c, cz - hh),
                (cx + hw - c, cz - hh),
                (cx + hw, cz - hh + c),
                (cx + hw, cz + hh - c),
                (cx + hw - c, cz + hh),
                (cx - hw + c, cz + hh),
                (cx - hw, cz + hh - c),
                (cx - hw, cz - hh + c),
            ]
        else:
            outer_2d = [
                (cx - hw, cz - hh),
                (cx + hw, cz - hh),
                (cx + hw, cz + hh),
                (cx - hw, cz + hh),
            ]

        n = len(outer_2d)
        vf = [self.bm.verts.new((x, y_front, z)) for x, z in outer_2d]
        vb = [self.bm.verts.new((x, y_back, z)) for x, z in outer_2d]

        # Back & side flanges (outer normal facing +Y on back, -Y on front)
        f_back = self.bm.faces.new(vb)
        self._assign_mat([f_back], mat_back)
        side_faces = []
        for i in range(n):
            j = (i + 1) % n
            side_faces.append(self.bm.faces.new((vf[i], vf[j], vb[j], vb[i])))
        self._assign_mat(side_faces, mat_edge)

        if border_w > 0.0 and mat_border is not None and border_raise_y == 0.0:
            # Split coplanar front face cleanly into outer border ring + inner field
            ihw = hw - border_w
            ihh = hh - border_w
            ic = max(0.0, c - border_w * 0.6)
            if c > 0.0:
                inner_2d = [
                    (cx - ihw + ic, cz - ihh),
                    (cx + ihw - ic, cz - ihh),
                    (cx + ihw, cz - ihh + ic),
                    (cx + ihw, cz + ihh - ic),
                    (cx + ihw - ic, cz + ihh),
                    (cx - ihw + ic, cz + ihh),
                    (cx - ihw, cz + ihh - ic),
                    (cx - ihw, cz - ihh + ic),
                ]
            else:
                inner_2d = [
                    (cx - ihw, cz - ihh),
                    (cx + ihw, cz - ihh),
                    (cx + ihw, cz + ihh),
                    (cx - ihw, cz + ihh),
                ]
            vi = [self.bm.verts.new((x, y_front, z)) for x, z in inner_2d]
            ring_faces = []
            for i in range(n):
                j = (i + 1) % n
                ring_faces.append(self.bm.faces.new((vf[j], vf[i], vi[i], vi[j])))
            self._assign_mat(ring_faces, mat_border)
            f_in = self.bm.faces.new(list(reversed(vi)))
            self._assign_mat([f_in], mat_front)
        else:
            f_front = self.bm.faces.new(list(reversed(vf)))
            self._assign_mat([f_front], mat_front)
            if border_w > 0.0 and mat_border is not None and border_raise_y > 0.0:
                # Inset raised border frame slightly inside the panel edge
                margin = 0.032
                ohw = hw - margin
                ohh = hh - margin
                ihw = ohw - border_w
                ihh = ohh - border_w
                yr = y_front - border_raise_y
                yb = y_front + 0.0005  # embed cleanly into panel
                bars = [
                    # top bar
                    ((cx, (yr + yb) * 0.5, cz + (ohh + ihh) * 0.5), (ohw * 2.0, yb - yr, border_w)),
                    # bottom bar
                    ((cx, (yr + yb) * 0.5, cz - (ohh + ihh) * 0.5), (ohw * 2.0, yb - yr, border_w)),
                    # left bar
                    ((cx - (ohw + ihw) * 0.5, (yr + yb) * 0.5, cz), (border_w, yb - yr, ihh * 2.0)),
                    # right bar
                    ((cx + (ohw + ihw) * 0.5, (yr + yb) * 0.5, cz), (border_w, yb - yr, ihh * 2.0)),
                ]
                for bc, bs in bars:
                    self.add_box(bc, bs, mat_border)

    def add_u_clamp(self, post_r: float, z: float, y_plate: float, mat_name: str, height: float = 0.048) -> None:
        """Galvanized rear U-clamp gripping a post at (0, 0, z) behind sign back y_plate."""
        # Wrap slightly past y=0 around +Y back side of post
        wing_x = post_r + 0.036
        # Rear strap bar
        self.add_box((0.0, post_r + 0.012, z), (wing_x * 2.0, 0.016, height), mat_name)
        # Side legs reaching forward to sign back plate
        depth = max(0.02, (post_r + 0.012) - y_plate)
        mid_y = y_plate + depth * 0.5
        for sx in (-1.0, 1.0):
            self.add_box((sx * (post_r + 0.008), mid_y, z), (0.016, depth, height), mat_name)
            # Small flanged wing + bolt head
            self.add_box((sx * (post_r + 0.030), y_plate + 0.010, z), (0.038, 0.014, height), mat_name)
            self.add_box((sx * (post_r + 0.034), y_plate + 0.024, z), (0.016, 0.014, 0.016), "Mat_GalvDark")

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


# ---------------------------------------------------------------------------
# 1. env_lamp_cobra_a.glb
# ---------------------------------------------------------------------------
def build_lamp_cobra_a(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    mb = MeshBuilder(
        "EnvLampCobraA",
        [
            mats["galv_steel"],
            mats["galv_dark"],
            mats["cobra_shell"],
            mats["cobra_patina"],
            mats["iron_dark"],
            mats["lamp_lens_a"],
        ],
    )
    # Base grout pad & octagonal flange plate
    mb.add_tapered_prism((0.0, 0.0, -0.20), (0.0, 0.0, 0.01), 0.25, 0.25, 8, "Mat_GalvDark", twist_rad=math.pi / 8)
    mb.add_tapered_prism((0.0, 0.0, 0.00), (0.0, 0.0, 0.055), 0.28, 0.27, 8, "Mat_GalvSteel", twist_rad=math.pi / 8)
    # 4 anchor bolts + gusset stiffener ribs
    for k in range(4):
        ang = k * math.pi * 0.5 + math.pi * 0.25
        bx = math.cos(ang) * 0.205
        by = math.sin(ang) * 0.205
        mb.add_tapered_prism((bx, by, 0.05), (bx, by, 0.095), 0.022, 0.020, 6, "Mat_IronDark")
        # Gusset rib along cardinal angles
        gang = k * math.pi * 0.5
        gx = math.cos(gang) * 0.165
        gy = math.sin(gang) * 0.165
        mb.add_box((gx, gy, 0.175), (0.095, 0.020, 0.24), "Mat_GalvSteel", rot_euler=(0.0, 0.0, gang))

    # Tapered galvanized mast (z = 0.05 .. 8.10m)
    mb.add_tapered_prism((0.0, 0.0, 0.05), (0.0, 0.0, 1.45), 0.128, 0.112, 8, "Mat_GalvSteel", twist_rad=math.pi / 8)
    # Subtle lower service inspection hatch on -Y face
    mb.add_box((0.0, -0.115, 0.92), (0.11, 0.022, 0.34), "Mat_GalvDark")
    # Transition collar + patina accent band
    mb.add_tapered_prism((0.0, 0.0, 1.42), (0.0, 0.0, 1.54), 0.124, 0.118, 8, "Mat_GalvDark", twist_rad=math.pi / 8)
    mb.add_tapered_prism((0.0, 0.0, 1.52), (0.0, 0.0, 8.08), 0.106, 0.068, 8, "Mat_GalvSteel", twist_rad=math.pi / 8)
    # Top cap finial
    mb.add_tapered_prism((0.0, 0.0, 8.06), (0.0, 0.0, 8.12), 0.082, 0.062, 8, "Mat_GalvDark", twist_rad=math.pi / 8)
    # Subtle rust/patina collar near neck
    mb.add_tapered_prism((0.0, 0.0, 7.36), (0.0, 0.0, 7.64), 0.094, 0.091, 8, "Mat_CobraPatina", twist_rad=math.pi / 8)

    # Graceful curved gooseneck arm projecting to cobra rear socket (x=2.04, z=8.26)
    arm_pts = [
        (0.05, 0.0, 7.50),
        (0.32, 0.0, 7.72),
        (0.72, 0.0, 8.02),
        (1.18, 0.0, 8.24),
        (1.62, 0.0, 8.32),
        (2.04, 0.0, 8.26),
    ]
    arm_r = [0.052, 0.048, 0.045, 0.043, 0.041, 0.040]
    mb.add_tube_path(arm_pts, arm_r, 6, "Mat_GalvSteel", cap_start=True, cap_end=True)

    # Sculpted retro cobra hood centered over lens (2.42, 0.0, 8.16)
    # Neck sleeve + patina hinge collar
    mb.add_tapered_prism((1.95, 0.0, 8.26), (2.10, 0.0, 8.26), 0.070, 0.090, 6, "Mat_CobraPatina")
    # Hood body built from sculpted loft rings along X (rear x=2.06 -> nose x=2.81)
    # Each tuple: (x, half_w_y, z_bottom, z_top)
    profiles = [
        (2.06, 0.11, 8.19, 8.33),
        (2.18, 0.18, 8.17, 8.38),
        (2.38, 0.24, 8.16, 8.40),
        (2.58, 0.22, 8.16, 8.37),
        (2.74, 0.14, 8.17, 8.31),
        (2.81, 0.07, 8.19, 8.26),
    ]
    rings = []
    for px, hw, zb, zt in profiles:
        zm = (zb + zt) * 0.5
        zh = (zt - zb) * 0.5
        # 7-point streamlined cobra cross-section (flat recessed underside, domed top)
        pts_yz = [
            (-hw, zb),
            (hw, zb),
            (hw * 0.96, zm + zh * 0.15),
            (hw * 0.62, zt - zh * 0.14),
            (0.0, zt),
            (-hw * 0.62, zt - zh * 0.14),
            (-hw * 0.96, zm + zh * 0.15),
        ]
        rings.append([mb.bm.verts.new((px, py, pz)) for py, pz in pts_yz])
    hood_faces = []
    plen = len(rings[0])
    for i in range(len(rings) - 1):
        for s in range(plen):
            sn = (s + 1) % plen
            hood_faces.append(mb.bm.faces.new((rings[i][s], rings[i][sn], rings[i + 1][sn], rings[i + 1][s])))
    hood_faces.append(mb.bm.faces.new(list(reversed(rings[0]))))
    hood_faces.append(mb.bm.faces.new(rings[-1]))
    mb._assign_mat(hood_faces, "Mat_CobraShell")

    # 3 flush-seated raised cooling ribs hugging the cobra top spine + rear patina latch accent
    for rx, rw, rz in ((2.22, 0.22, 8.368), (2.34, 0.28, 8.382), (2.46, 0.26, 8.374)):
        mb.add_box((rx, 0.0, rz), (0.030, rw, 0.036), "Mat_GalvDark")
    mb.add_box((2.14, 0.0, 8.17), (0.075, 0.14, 0.030), "Mat_CobraPatina")

    # Recessed dark bezel collar framing the lens
    mb.add_box((2.42, 0.0, 8.165), (0.48, 0.30, 0.024), "Mat_IronDark")

    # Recessed frosted diffuser lens centered strictly at Blender (2.42, 0.0, 8.16)
    mb.add_box((2.42, 0.0, 8.16), (0.42, 0.24, 0.030), "Mat_LampLens_A")
    return mb.finalize()


# ---------------------------------------------------------------------------
# 2. env_lamp_utility_b.glb
# ---------------------------------------------------------------------------
def build_lamp_utility_b(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    mb = MeshBuilder(
        "EnvLampUtilityB",
        [
            mats["concrete_pole"],
            mats["concrete_base"],
            mats["galv_steel"],
            mats["galv_dark"],
            mats["timber_cross"],
            mats["porcelain"],
            mats["cable_dark"],
            mats["shade_slate"],
            mats["enamel_white"],
            mats["lamp_lens_b"],
        ],
    )
    # Concrete base plinth + 7.4m tapered octagonal concrete pole (z = -0.20 .. 7.40m)
    mb.add_tapered_prism((0.0, 0.0, -0.20), (0.0, 0.0, 0.22), 0.19, 0.175, 8, "Mat_ConcreteBase", twist_rad=math.pi / 8)
    mb.add_tapered_prism((0.0, 0.0, 0.20), (0.0, 0.0, 7.40), 0.155, 0.088, 8, "Mat_ConcretePole", twist_rad=math.pi / 8)
    # Beveled concrete crown cap
    mb.add_tapered_prism((0.0, 0.0, 7.40), (0.0, 0.0, 7.47), 0.095, 0.045, 8, "Mat_ConcreteBase", twist_rad=math.pi / 8)

    # Alternating metal climbing rungs along ±Y sides
    for i, rz in enumerate((2.15, 2.75, 3.35, 3.95, 4.55, 5.15, 5.75)):
        sy = -1.0 if i % 2 == 0 else 1.0
        t = (rz - 0.20) / 7.20
        pr = 0.155 + (0.088 - 0.155) * t
        mb.add_box((0.0, sy * (pr + 0.068), rz), (0.022, 0.145, 0.022), "Mat_GalvDark")
        # Turned-up foot guard tip
        mb.add_box((0.0, sy * (pr + 0.132), rz + 0.022), (0.022, 0.022, 0.052), "Mat_GalvDark")

    # Steel collar clamp bands for lamp arm & cross-arm
    for cz, cr in ((5.86, 0.112), (6.36, 0.108), (7.05, 0.100)):
        mb.add_tapered_prism((0.0, 0.0, cz - 0.036), (0.0, 0.0, cz + 0.036), cr, cr, 6, "Mat_GalvDark", twist_rad=math.pi / 6)

    # Wooden cross-arm along Blender Y (±0.80m) at z=7.05m, bolted to -X pole face
    mb.add_box((-0.145, 0.0, 7.05), (0.105, 1.60, 0.125), "Mat_TimberCross")
    # Diagonal steel V-braces connecting cross-arm to pole
    for sy in (-1.0, 1.0):
        mb.add_tapered_prism((-0.11, sy * 0.46, 6.99), (-0.095, sy * 0.03, 6.56), 0.016, 0.016, 4, "Mat_GalvSteel")
    # Center bolt plate
    mb.add_box((-0.095, 0.0, 6.56), (0.04, 0.09, 0.08), "Mat_GalvDark")

    # 3 porcelain ceramic insulators along cross-arm (y = -0.66, 0.0, +0.66)
    ins_ys = (-0.66, 0.0, 0.66)
    for iy in ins_ys:
        # Steel pin
        mb.add_tapered_prism((-0.145, iy, 7.10), (-0.145, iy, 7.20), 0.018, 0.015, 5, "Mat_GalvDark")
        # Double-skirt porcelain bell
        mb.add_tapered_prism((-0.145, iy, 7.18), (-0.145, iy, 7.24), 0.062, 0.038, 6, "Mat_PorcelainInsulator")
        mb.add_tapered_prism((-0.145, iy, 7.24), (-0.145, iy, 7.31), 0.048, 0.026, 6, "Mat_PorcelainInsulator")

    # Subtle short insulated cable loops between insulators + downward drip tails
    for y_a, y_b in ((-0.66, 0.0), (0.0, 0.66)):
        loop_pts = [
            (-0.145, y_a, 7.29),
            (-0.168, (y_a + y_b) * 0.5, 7.16),
            (-0.145, y_b, 7.29),
        ]
        mb.add_tube_path(loop_pts, 0.011, 4, "Mat_CableDark")
    for sy in (-1.0, 1.0):
        tail = [(-0.145, sy * 0.66, 7.29), (-0.155, sy * 0.77, 7.22), (-0.155, sy * 0.83, 7.12)]
        mb.add_tube_path(tail, 0.010, 4, "Mat_CableDark")

    # Angled curved pipe arm projecting to +X = 1.82m
    arm_pts = [
        (0.08, 0.0, 6.36),
        (0.55, 0.0, 6.55),
        (1.08, 0.0, 6.76),
        (1.52, 0.0, 6.88),
        (1.74, 0.0, 6.87),
        (1.82, 0.0, 6.78),
    ]
    mb.add_tube_path(arm_pts, 0.032, 6, "Mat_GalvSteel")
    # Lower angled pipe brace strut
    mb.add_tapered_prism((0.08, 0.0, 5.86), (0.90, 0.0, 6.68), 0.020, 0.020, 4, "Mat_GalvDark")

    # Retro radial metal shade + frosted lens centered strictly at Blender (1.82, 0.0, 6.60)
    mb.add_tapered_prism((1.82, 0.0, 6.74), (1.82, 0.0, 6.82), 0.092, 0.056, 8, "Mat_GalvDark")
    # Outer enameled slate shade skirt
    mb.add_tapered_prism((1.82, 0.0, 6.63), (1.82, 0.0, 6.75), 0.305, 0.096, 10, "Mat_ShadeSlate")
    # Crisp white underside reflector lip
    mb.add_tapered_prism((1.82, 0.0, 6.622), (1.82, 0.0, 6.652), 0.296, 0.235, 10, "Mat_EnamelWhite")
    # Recessed frosted lens dome centered at (1.82, 0.0, 6.60)
    mb.add_tapered_prism((1.82, 0.0, 6.55), (1.82, 0.0, 6.65), 0.098, 0.118, 8, "Mat_LampLens_B")
    return mb.finalize()


# ---------------------------------------------------------------------------
# 3. env_lamp_timber_c.glb
# ---------------------------------------------------------------------------
def build_lamp_timber_c(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    mb = MeshBuilder(
        "EnvLampTimberC",
        [
            mats["timber_dark"],
            mats["timber_cap"],
            mats["iron_dark"],
            mats["enamel_green"],
            mats["enamel_white"],
            mats["lamp_lens_c"],
        ],
    )
    # Iron base shoe + ground plate + bolt heads
    mb.add_box((0.0, 0.0, 0.02), (0.31, 0.31, 0.045), "Mat_IronDark")
    mb.add_box((0.0, 0.0, 0.24), (0.232, 0.232, 0.44), "Mat_IronDark")
    for sx in (-1.0, 1.0):
        for bz in (0.14, 0.34):
            mb.add_box((sx * 0.122, -0.04, bz), (0.018, 0.028, 0.028), "Mat_IronDark")
            mb.add_box((sx * 0.122, 0.04, bz), (0.018, 0.028, 0.028), "Mat_IronDark")

    # 5.4m chamfered dark timber post (z = -0.20 .. 5.40m)
    mb.add_chamfered_post(-0.20, 5.40, 0.105, 0.088, 0.024, 0.020, "Mat_TimberDark")
    # Pyramidal beveled timber weather cap
    mb.add_tapered_prism((0.0, 0.0, 5.40), (0.0, 0.0, 5.51), 0.145, 0.028, 4, "Mat_TimberCap", twist_rad=math.pi * 0.25)

    # Bolted steel strap bands clamping post joints
    for sz in (4.18, 4.98):
        mb.add_box((0.0, 0.0, sz), (0.205, 0.205, 0.085), "Mat_IronDark")
        for sy in (-1.0, 1.0):
            mb.add_box((0.0, sy * 0.108, sz), (0.032, 0.016, 0.032), "Mat_IronDark")

    # Horizontal timber arm projecting to +X = 1.40m at z=4.98m
    mb.add_box((0.60, 0.0, 4.98), (1.60, 0.125, 0.138), "Mat_TimberDark")
    # Iron cap strap at arm outer tip & rear bolt cap
    mb.add_box((1.38, 0.0, 4.98), (0.055, 0.138, 0.152), "Mat_IronDark")
    mb.add_box((-0.18, 0.0, 4.98), (0.045, 0.138, 0.152), "Mat_IronDark")

    # Diagonal timber knee brace from (0.06, 0, 4.18) up to (0.94, 0, 4.94)
    p0 = Vector((0.06, 0.0, 4.18))
    p1 = Vector((0.94, 0.0, 4.94))
    delta = p1 - p0
    mid = (p0 + p1) * 0.5
    ang_y = -math.atan2(delta.z, delta.x)
    mb.add_box((mid.x, mid.y, mid.z), (delta.length, 0.10, 0.105), "Mat_TimberDark", rot_euler=(0.0, ang_y, 0.0))

    # Dark iron hanging drop stem + vintage enamel barn shade centered at x=1.28
    mb.add_tapered_prism((1.28, 0.0, 4.80), (1.28, 0.0, 4.96), 0.022, 0.022, 6, "Mat_IronDark")
    mb.add_tapered_prism((1.28, 0.0, 4.74), (1.28, 0.0, 4.82), 0.088, 0.048, 8, "Mat_IronDark")
    # Dark-green enamel flared barn shade
    mb.add_tapered_prism((1.28, 0.0, 4.66), (1.28, 0.0, 4.76), 0.285, 0.088, 10, "Mat_EnamelGreen")
    # White enamel underside reflector rim
    mb.add_tapered_prism((1.28, 0.0, 4.652), (1.28, 0.0, 4.680), 0.276, 0.215, 10, "Mat_EnamelWhite")

    # Thin dark wire bulb cage (4 curved ribs + bottom guard ring)
    cage_z_top = 4.665
    cage_z_mid = 4.585
    cage_z_bot = 4.520
    for k in range(4):
        ang = k * math.pi * 0.5 + math.pi * 0.25
        ca, sa = math.cos(ang), math.sin(ang)
        rib = [
            (1.28 + ca * 0.105, sa * 0.105, cage_z_top),
            (1.28 + ca * 0.118, sa * 0.118, cage_z_mid),
            (1.28 + ca * 0.072, sa * 0.072, cage_z_bot),
            (1.28, 0.0, cage_z_bot - 0.012),
        ]
        mb.add_tube_path(rib, 0.006, 4, "Mat_IronDark")
    # Lower horizontal wire guard ring
    ring_pts = [
        (1.28 + math.cos(2 * math.pi * i / 8) * 0.116, math.sin(2 * math.pi * i / 8) * 0.116, cage_z_mid)
        for i in range(9)
    ]
    mb.add_tube_path(ring_pts, 0.0055, 4, "Mat_IronDark", cap_start=False, cap_end=False)

    # Warm bulb centered strictly at Blender (1.28, 0.0, 4.62)
    mb.add_tapered_prism((1.28, 0.0, 4.555), (1.28, 0.0, 4.630), 0.056, 0.072, 8, "Mat_LampLens_C")
    mb.add_tapered_prism((1.28, 0.0, 4.630), (1.28, 0.0, 4.685), 0.072, 0.044, 8, "Mat_LampLens_C")
    return mb.finalize()


# ---------------------------------------------------------------------------
# 4. env_lamp_bollard_c.glb
# ---------------------------------------------------------------------------
def build_lamp_bollard_c(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    mb = MeshBuilder(
        "EnvLampBollardC",
        [
            mats["timber_dark"],
            mats["timber_cap"],
            mats["iron_dark"],
            mats["bollard_slit"],
        ],
    )
    # Iron base collar + ground flange + bolts
    mb.add_box((0.0, 0.0, 0.015), (0.255, 0.255, 0.036), "Mat_IronDark")
    mb.add_chamfered_post(-0.15, 0.20, 0.112, 0.110, 0.024, 0.024, "Mat_IronDark")
    for k in range(4):
        ang = k * math.pi * 0.5
        mb.add_box(
            (math.cos(ang) * 0.114, math.sin(ang) * 0.114, 0.12),
            (0.018, 0.024, 0.024),
            "Mat_IronDark",
            rot_euler=(0.0, 0.0, ang),
        )

    # Lower chamfered timber body (z = 0.18 .. 0.69m)
    mb.add_chamfered_post(0.18, 0.69, 0.100, 0.100, 0.022, 0.022, "Mat_TimberDark")
    # Thin iron trim band framing bottom of light slit
    mb.add_chamfered_post(0.675, 0.702, 0.104, 0.104, 0.022, 0.022, "Mat_IronDark")

    # Recessed glowing slit window around z = 0.76m (0.70 .. 0.82m)
    mb.add_chamfered_post(0.70, 0.82, 0.068, 0.068, 0.012, 0.012, "Mat_BollardSlit")
    # 4 corner timber/iron window mullions framing the recessed slit
    for sx in (-1.0, 1.0):
        for sy in (-1.0, 1.0):
            mb.add_box((sx * 0.078, sy * 0.078, 0.76), (0.042, 0.042, 0.132), "Mat_IronDark")
    # Thin center louver ring for refined close-up craft
    mb.add_box((0.0, 0.0, 0.76), (0.168, 0.168, 0.014), "Mat_IronDark")

    # Upper chamfered timber head block (z = 0.82 .. 0.99m)
    mb.add_chamfered_post(0.815, 0.840, 0.104, 0.104, 0.022, 0.022, "Mat_IronDark")
    mb.add_chamfered_post(0.835, 1.00, 0.100, 0.100, 0.022, 0.022, "Mat_TimberDark")

    # Angled overhanging wooden cap (highest at +Y z=1.05, sloping down toward -Y z=1.00)
    mb.add_box((0.0, 0.0, 1.022), (0.245, 0.248, 0.052), "Mat_TimberCap", rot_euler=(math.radians(10.0), 0.0, 0.0))
    return mb.finalize()


# ---------------------------------------------------------------------------
# 5. env_sign_chevron.glb
# ---------------------------------------------------------------------------
def build_sign_chevron(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    mb = MeshBuilder(
        "EnvSignChevron",
        [
            mats["galv_steel"],
            mats["galv_dark"],
            mats["sign_yellow"],
            mats["sign_black"],
            mats["sign_back"],
        ],
    )
    # Galvanized post (z = -0.15 .. 2.05m) + soil sleeve collar
    mb.add_tapered_prism((0.0, 0.032, -0.15), (0.0, 0.032, 0.06), 0.048, 0.045, 8, "Mat_GalvDark")
    mb.add_tapered_prism((0.0, 0.032, -0.15), (0.0, 0.032, 2.00), 0.035, 0.035, 8, "Mat_GalvSteel")
    mb.add_tapered_prism((0.0, 0.032, 1.99), (0.0, 0.032, 2.05), 0.041, 0.037, 8, "Mat_GalvDark")

    # Rear U-clamps gripping post behind sign (sign back y = -0.006)
    mb_shift = 0.032
    for cz in (1.56, 1.88):
        mb.add_box((0.0, mb_shift + 0.036, cz), (0.145, 0.016, 0.048), "Mat_GalvDark")
        for sx in (-1.0, 1.0):
            mb.add_box((sx * 0.044, mb_shift - 0.002, cz), (0.016, 0.072, 0.048), "Mat_GalvDark")
            mb.add_box((sx * 0.064, mb_shift - 0.022, cz), (0.036, 0.014, 0.048), "Mat_GalvSteel")
            mb.add_box((sx * 0.066, mb_shift - 0.008, cz), (0.016, 0.016, 0.016), "Mat_SignBlack")

    # Folded yellow metal board (0.86 x 0.62m) centered at (0, 0, 1.72), front strictly -Y at y = -0.032m
    mb.add_rect_slab_front_y(
        center_xz=(0.0, 1.72),
        width=0.86,
        height=0.62,
        y_front=-0.032,
        y_back=-0.004,
        mat_front="Mat_SignYellow",
        mat_edge="Mat_SignBlack",
        mat_back="Mat_SignBackAlum",
        border_w=0.028,
        mat_border="Mat_SignBlack",
        border_raise_y=0.0,
        corner_bevel=0.030,
    )
    return mb.finalize()


# ---------------------------------------------------------------------------
# 6. env_sign_diamond.glb
# ---------------------------------------------------------------------------
def build_sign_diamond(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    mb = MeshBuilder(
        "EnvSignDiamond",
        [
            mats["galv_steel"],
            mats["galv_dark"],
            mats["sign_yellow"],
            mats["sign_black"],
            mats["sign_back"],
        ],
    )
    # Galvanized post (z = -0.15 .. 2.50m)
    mb.add_tapered_prism((0.0, 0.032, -0.15), (0.0, 0.032, 0.06), 0.048, 0.045, 8, "Mat_GalvDark")
    mb.add_tapered_prism((0.0, 0.032, -0.15), (0.0, 0.032, 2.46), 0.035, 0.035, 8, "Mat_GalvSteel")
    mb.add_tapered_prism((0.0, 0.032, 2.45), (0.0, 0.032, 2.50), 0.041, 0.037, 8, "Mat_GalvDark")

    # Rear clamps & backing stiffener strap
    mb.add_box((0.0, 0.004, 2.28), (0.055, 0.016, 0.68), "Mat_GalvDark")
    for cz in (2.06, 2.40):
        mb.add_box((0.0, 0.068, cz), (0.145, 0.016, 0.048), "Mat_GalvDark")
        for sx in (-1.0, 1.0):
            mb.add_box((sx * 0.044, 0.032, cz), (0.016, 0.070, 0.048), "Mat_GalvDark")
            mb.add_box((sx * 0.064, 0.012, cz), (0.036, 0.014, 0.048), "Mat_GalvSteel")

    # 45°-rotated yellow diamond board (0.92 x 0.92m) centered at (0, 0, 2.35), front face -Y @ y = -0.032m
    half = 0.46
    in_half = 0.422
    rot45 = math.pi * 0.25

    def rot_pt(u: float, v: float) -> tuple[float, float]:
        rx = u * math.cos(rot45) - v * math.sin(rot45)
        rz = u * math.sin(rot45) + v * math.cos(rot45)
        return (rx, 2.35 + rz)

    # Slight chamfered diamond points for crisp manufactured edge
    ch = 0.042
    outer_uv = [
        (-half + ch, -half), (half - ch, -half),
        (half, -half + ch), (half, half - ch),
        (half - ch, half), (-half + ch, half),
        (-half, half - ch), (-half, -half + ch),
    ]
    ich = 0.025
    inner_uv = [
        (-in_half + ich, -in_half), (in_half - ich, -in_half),
        (in_half, -in_half + ich), (in_half, in_half - ich),
        (in_half - ich, in_half), (-in_half + ich, in_half),
        (-in_half, in_half - ich), (-in_half, -in_half + ich),
    ]
    y_f, y_b = -0.032, -0.004
    vf = [mb.bm.verts.new((rot_pt(u, v)[0], y_f, rot_pt(u, v)[1])) for u, v in outer_uv]
    vb = [mb.bm.verts.new((rot_pt(u, v)[0], y_b, rot_pt(u, v)[1])) for u, v in outer_uv]
    vi = [mb.bm.verts.new((rot_pt(u, v)[0], y_f, rot_pt(u, v)[1])) for u, v in inner_uv]

    mb._assign_mat([mb.bm.faces.new(vb)], "Mat_SignBackAlum")
    sides = []
    ring = []
    for i in range(8):
        j = (i + 1) % 8
        sides.append(mb.bm.faces.new((vf[i], vf[j], vb[j], vb[i])))
        ring.append(mb.bm.faces.new((vf[j], vf[i], vi[i], vi[j])))
    mb._assign_mat(sides, "Mat_SignBlack")
    mb._assign_mat(ring, "Mat_SignBlack")
    mb._assign_mat([mb.bm.faces.new(list(reversed(vi)))], "Mat_SignYellow")
    return mb.finalize()


# ---------------------------------------------------------------------------
# 7. env_sign_speed.glb
# ---------------------------------------------------------------------------
def build_sign_speed(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    mb = MeshBuilder(
        "EnvSignSpeed",
        [
            mats["galv_steel"],
            mats["galv_dark"],
            mats["sign_red"],
            mats["sign_white"],
            mats["sign_back"],
        ],
    )
    # Galvanized post (z = -0.15 .. 2.50m)
    mb.add_tapered_prism((0.0, 0.032, -0.15), (0.0, 0.032, 0.06), 0.048, 0.045, 8, "Mat_GalvDark")
    mb.add_tapered_prism((0.0, 0.032, -0.15), (0.0, 0.032, 2.46), 0.035, 0.035, 8, "Mat_GalvSteel")
    mb.add_tapered_prism((0.0, 0.032, 2.45), (0.0, 0.032, 2.50), 0.041, 0.037, 8, "Mat_GalvDark")

    # Rear clamps
    mb.add_box((0.0, 0.004, 2.28), (0.052, 0.016, 0.56), "Mat_GalvDark")
    for cz in (2.06, 2.40):
        mb.add_box((0.0, 0.068, cz), (0.145, 0.016, 0.048), "Mat_GalvDark")
        for sx in (-1.0, 1.0):
            mb.add_box((sx * 0.044, 0.032, cz), (0.016, 0.070, 0.048), "Mat_GalvDark")
            mb.add_box((sx * 0.064, 0.012, cz), (0.036, 0.014, 0.048), "Mat_GalvSteel")

    # Circular sign centered at (0, 0, 2.35), outer red rim r=0.48m, white inner face r=0.38m
    # Front faces coplanar at y = -0.032m facing Blender -Y (= Godot +Z)
    segs = 24
    cz = 2.35
    r_out = 0.48
    r_in = 0.38
    y_f, y_b = -0.032, -0.004
    vf, vb, vi = [], [], []
    for i in range(segs):
        ang = 2.0 * math.pi * i / segs
        ca, sa = math.cos(ang), math.sin(ang)
        vf.append(mb.bm.verts.new((ca * r_out, y_f, cz + sa * r_out)))
        vb.append(mb.bm.verts.new((ca * r_out, y_b, cz + sa * r_out)))
        vi.append(mb.bm.verts.new((ca * r_in, y_f, cz + sa * r_in)))

    mb._assign_mat([mb.bm.faces.new(vb)], "Mat_SignBackAlum")
    sides, rim = [], []
    for i in range(segs):
        j = (i + 1) % segs
        sides.append(mb.bm.faces.new((vf[i], vf[j], vb[j], vb[i])))
        rim.append(mb.bm.faces.new((vf[j], vf[i], vi[i], vi[j])))
    mb._assign_mat(sides, "Mat_SignBackAlum")
    mb._assign_mat(rim, "Mat_SignRed")
    mb._assign_mat([mb.bm.faces.new(list(reversed(vi)))], "Mat_SignWhite")
    return mb.finalize()


# ---------------------------------------------------------------------------
# 8. env_sign_highway.glb
# ---------------------------------------------------------------------------
def build_sign_highway(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    mb = MeshBuilder(
        "EnvSignHighway",
        [
            mats["galv_steel"],
            mats["galv_dark"],
            mats["concrete_base"],
            mats["sign_green"],
            mats["sign_white"],
            mats["sign_back"],
        ],
    )
    # Twin galvanized posts at x = ±0.92m (z = -0.15 .. 2.75m)
    for sx in (-1.0, 1.0):
        px = sx * 0.92
        mb.add_tapered_prism((px, 0.088, -0.15), (px, 0.088, 0.09), 0.082, 0.072, 8, "Mat_ConcreteBase")
        mb.add_tapered_prism((px, 0.088, -0.15), (px, 0.088, 2.70), 0.048, 0.048, 8, "Mat_GalvSteel")
        mb.add_tapered_prism((px, 0.088, 2.69), (px, 0.088, 2.75), 0.056, 0.050, 8, "Mat_GalvDark")

    # Rear horizontal I-channel rails connecting the twin posts behind panel (panel back y=-0.012)
    for rz in (2.30, 3.04):
        # I-channel web
        mb.add_box((0.0, 0.014, rz), (2.64, 0.048, 0.022), "Mat_GalvDark")
        # Top & bottom flanges
        mb.add_box((0.0, 0.014, rz + 0.036), (2.64, 0.054, 0.016), "Mat_GalvSteel")
        mb.add_box((0.0, 0.014, rz - 0.036), (2.64, 0.054, 0.016), "Mat_GalvSteel")
        # Post mounting clamp saddles at x = ±0.92
        for sx in (-1.0, 1.0):
            px = sx * 0.92
            mb.add_box((px, 0.088, rz), (0.145, 0.115, 0.105), "Mat_GalvDark")
            mb.add_box((px, 0.146, rz), (0.165, 0.018, 0.092), "Mat_GalvSteel")

    # Green highway panel (2.86 x 1.24m) centered at (0, 0, 2.68)
    # Front face strictly at y = -0.042m; raised white border at y = -0.050m (clears Godot Label3D @ z=+0.06m)
    mb.add_rect_slab_front_y(
        center_xz=(0.0, 2.68),
        width=2.86,
        height=1.24,
        y_front=-0.042,
        y_back=-0.010,
        mat_front="Mat_SignGreen",
        mat_edge="Mat_SignBackAlum",
        mat_back="Mat_SignBackAlum",
        border_w=0.044,
        mat_border="Mat_SignWhite",
        border_raise_y=0.008,
        corner_bevel=0.045,
    )
    return mb.finalize()


# ---------------------------------------------------------------------------
# 9. env_delineator_post.glb
# ---------------------------------------------------------------------------
def build_delineator_post(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    mb = MeshBuilder(
        "EnvDelineatorPost",
        [
            mats["delin_white"],
            mats["delin_scuff"],
            mats["delin_red"],
        ],
    )
    # Classic 90s beveled flat-front roadside delineator profile (wider on X, slim on Y)
    def delin_ring(hw_x: float, hw_y: float, ch: float, z_left: float, z_right: float | None = None) -> list[bmesh.types.BMVert]:
        zr = z_left if z_right is None else z_right
        pts = [
            (hw_x - ch, -hw_y, zr),
            (hw_x, -hw_y + ch * 0.7, zr),
            (hw_x, hw_y - ch * 0.7, zr),
            (hw_x - ch, hw_y, zr),
            (-hw_x + ch, hw_y, z_left),
            (-hw_x, hw_y - ch * 0.7, z_left),
            (-hw_x, -hw_y + ch * 0.7, z_left),
            (-hw_x + ch, -hw_y, z_left),
        ]
        return [mb.bm.verts.new(p) for p in pts]

    # Stack rings cleanly so the reflective red band around z=0.84m is recessed by ~5mm!
    r_bot = delin_ring(0.060, 0.032, 0.012, -0.12)
    r_scuff = delin_ring(0.059, 0.031, 0.012, 0.06)
    r_band0 = delin_ring(0.057, 0.030, 0.011, 0.74, 0.79)
    r_red0 = delin_ring(0.051, 0.025, 0.010, 0.74, 0.79)
    r_red1 = delin_ring(0.051, 0.025, 0.010, 0.89, 0.94)
    r_band1 = delin_ring(0.057, 0.030, 0.011, 0.89, 0.94)
    r_top = delin_ring(0.056, 0.029, 0.011, 1.01, 1.08)

    def bridge(ra: list[bmesh.types.BMVert], rb: list[bmesh.types.BMVert], mat_name: str) -> None:
        faces = []
        for i in range(8):
            j = (i + 1) % 8
            faces.append(mb.bm.faces.new((ra[i], ra[j], rb[j], rb[i])))
        mb._assign_mat(faces, mat_name)

    bridge(r_bot, r_scuff, "Mat_DelinScuff")
    bridge(r_scuff, r_band0, "Mat_DelinWhite")
    bridge(r_band0, r_red0, "Mat_DelinWhite")
    bridge(r_red0, r_red1, "Mat_DelinRed")
    bridge(r_red1, r_band1, "Mat_DelinWhite")
    bridge(r_band1, r_top, "Mat_DelinWhite")
    mb._assign_mat([mb.bm.faces.new(list(reversed(r_bot)))], "Mat_DelinScuff")
    mb._assign_mat([mb.bm.faces.new(r_top)], "Mat_DelinWhite")
    return mb.finalize()


# ---------------------------------------------------------------------------
# Measurements & glTF Export
# ---------------------------------------------------------------------------
def tri_count(obj: bpy.types.Object) -> int:
    deps = bpy.context.evaluated_depsgraph_get()
    eval_obj = obj.evaluated_get(deps)
    mesh = eval_obj.to_mesh()
    mesh.calc_loop_triangles()
    cnt = len(mesh.loop_triangles)
    eval_obj.to_mesh_clear()
    return cnt


def mat_face_bbox(obj: bpy.types.Object, mat_name: str) -> tuple[Vector, Vector, Vector] | None:
    mesh = obj.data
    idx = None
    for i, m in enumerate(mesh.materials):
        if m and m.name == mat_name:
            idx = i
            break
    if idx is None:
        return None
    pts = []
    for p in mesh.polygons:
        if p.material_index == idx:
            for vi in p.vertices:
                pts.append(mesh.vertices[vi].co)
    if not pts:
        return None
    vmin = Vector((min(v.x for v in pts), min(v.y for v in pts), min(v.z for v in pts)))
    vmax = Vector((max(v.x for v in pts), max(v.y for v in pts), max(v.z for v in pts)))
    center = (vmin + vmax) * 0.5
    return vmin, vmax, center


def blender_to_godot(v: Vector) -> tuple[float, float, float]:
    return (round(v.x, 4), round(v.z, 4), round(-v.y, 4))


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
    tris = tri_count(obj)
    bb_min = Vector((min(v.co.x for v in obj.data.vertices), min(v.co.y for v in obj.data.vertices), min(v.co.z for v in obj.data.vertices)))
    bb_max = Vector((max(v.co.x for v in obj.data.vertices), max(v.co.y for v in obj.data.vertices), max(v.co.z for v in obj.data.vertices)))
    print(f"[EXPORT_GLB] {os.path.basename(filepath)} tris={tris} z=({bb_min.z:.3f}..{bb_max.z:.3f}) x=({bb_min.x:.3f}..{bb_max.x:.3f}) y=({bb_min.y:.3f}..{bb_max.y:.3f})")


def report_anchor_coords(assets: list[tuple[bpy.types.Object, str, Vector]]) -> None:
    checks = {
        "env_lamp_cobra_a.glb": "Mat_LampLens_A",
        "env_lamp_utility_b.glb": "Mat_LampLens_B",
        "env_lamp_timber_c.glb": "Mat_LampLens_C",
        "env_lamp_bollard_c.glb": "Mat_BollardSlit",
        "env_delineator_post.glb": "Mat_DelinRed",
    }
    sign_mats = {
        "env_sign_chevron.glb": "Mat_SignYellow",
        "env_sign_diamond.glb": "Mat_SignYellow",
        "env_sign_speed.glb": "Mat_SignWhite",
        "env_sign_highway.glb": "Mat_SignGreen",
    }
    for obj, fn, _ in assets:
        if fn in checks:
            info = mat_face_bbox(obj, checks[fn])
            if info:
                vmin, vmax, ctr = info
                print(f"[ANCHOR] {fn} {checks[fn]} blender_center=({ctr.x:.4f}, {ctr.y:.4f}, {ctr.z:.4f}) godot_center={blender_to_godot(ctr)} z=({vmin.z:.3f}..{vmax.z:.3f})")
        if fn in sign_mats:
            info = mat_face_bbox(obj, sign_mats[fn])
            if info:
                vmin, vmax, ctr = info
                print(f"[SIGN_FRONT] {fn} {sign_mats[fn]} blender_min_y={vmin.y:.4f} godot_front_z={-vmin.y:.4f} center_godot={blender_to_godot(Vector((ctr.x, vmin.y, ctr.z)))}")
            if fn == "env_sign_highway.glb":
                binfo = mat_face_bbox(obj, "Mat_SignWhite")
                if binfo:
                    print(f"[SIGN_BORDER] {fn} Mat_SignWhite blender_min_y={binfo[0].y:.4f} godot_front_z={-binfo[0].y:.4f}")


# ---------------------------------------------------------------------------
# Cycles Audit Contact Sheets
# ---------------------------------------------------------------------------
def _stitch_grid(tmp_paths: list[str], cols: int, rows: int, panel_w: int, panel_h: int, out_path: str, name: str) -> None:
    sheet_w = panel_w * cols
    sheet_h = panel_h * rows
    sheet = bpy.data.images.new(name, width=sheet_w, height=sheet_h, alpha=False)
    out_pixels = [0.0] * (sheet_w * sheet_h * 4)
    for idx, tmp_png in enumerate(tmp_paths):
        col = idx % cols
        row_from_top = idx // cols
        oy = (rows - 1 - row_from_top) * panel_h
        ox = col * panel_w
        img = bpy.data.images.load(tmp_png)
        px = list(img.pixels)
        for r in range(panel_h):
            s = r * panel_w * 4
            d = ((oy + r) * sheet_w + ox) * 4
            out_pixels[d : d + panel_w * 4] = px[s : s + panel_w * 4]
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


def render_audit_sheets() -> None:
    os.makedirs(AUDIT_DIR, exist_ok=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 20
    scene.cycles.use_denoising = False
    scene.render.image_settings.file_format = "PNG"
    panel_w, panel_h = 560, 420
    scene.render.resolution_x = panel_w
    scene.render.resolution_y = panel_h

    world = bpy.data.worlds.new("FurnitureAuditWorld")
    scene.world = world
    world.use_nodes = True
    bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = (0.58, 0.66, 0.78, 1.0)
    bg.inputs["Strength"].default_value = 0.78

    floor_bm = bmesh.new()
    bmesh.ops.create_grid(floor_bm, x_segments=1, y_segments=1, size=240.0)
    floor_mesh = bpy.data.meshes.new("AuditFloor")
    floor_bm.to_mesh(floor_mesh)
    floor_bm.free()
    floor_obj = bpy.data.objects.new("AuditFloor", floor_mesh)
    bpy.context.collection.objects.link(floor_obj)
    floor_obj.data.materials.append(make_material("Mat_AuditFloor", "#7E7970", roughness=0.92))

    # Warm crisp afternoon sun + subtle cool rim fill so front -Y faces & dark timber read clearly
    sun_data = bpy.data.lights.new("AuditSun", type="SUN")
    sun_data.energy = 3.1
    sun_data.color = (1.0, 0.94, 0.84)
    sun_obj = bpy.data.objects.new("AuditSun", sun_data)
    sun_obj.rotation_euler = (math.radians(48.0), math.radians(10.0), math.radians(-30.0))
    bpy.context.collection.objects.link(sun_obj)

    fill_data = bpy.data.lights.new("AuditFill", type="SUN")
    fill_data.energy = 1.05
    fill_data.color = (0.80, 0.88, 1.0)
    fill_obj = bpy.data.objects.new("AuditFill", fill_data)
    fill_obj.rotation_euler = (math.radians(62.0), math.radians(0.0), math.radians(150.0))
    bpy.context.collection.objects.link(fill_obj)

    cam_data = bpy.data.cameras.new("AuditCam")
    cam_data.lens = 38.0
    cam_obj = bpy.data.objects.new("AuditCam", cam_data)
    bpy.context.collection.objects.link(cam_obj)
    scene.camera = cam_obj

    def render_views(views: list[tuple[str, Vector, Vector]]) -> list[str]:
        paths = []
        for label, pos, target in views:
            cam_obj.location = pos
            cam_obj.rotation_euler = (target - pos).to_track_quat("-Z", "Y").to_euler()
            tmp_png = os.path.join(AUDIT_DIR, f"_tmp_furn_{label}.png")
            scene.render.filepath = tmp_png
            bpy.ops.render.render(write_still=True)
            paths.append(tmp_png)
        return paths

    # Sheet 1: 4x2 grid — top row full silhouette, bottom row close-up craft detail
    lamp_views = [
        # Top row (full view)
        ("cobra_full", Vector((4.5, -14.2, 5.1)), Vector((1.25, 0.0, 4.35))),
        ("utility_full", Vector((12.8, -12.0, 4.4)), Vector((10.65, 0.0, 3.8))),
        ("timber_full", Vector((21.0, -8.5, 3.2)), Vector((19.55, 0.0, 2.75))),
        ("bollard_full", Vector((27.15, -2.0, 0.82)), Vector((26.0, 0.0, 0.50))),
        # Bottom row (close-ups of heads, cross-arm, wire cage, slit)
        ("cobra_close", Vector((3.3, -2.15, 7.82)), Vector((2.28, 0.0, 8.22))),
        ("utility_close", Vector((12.1, -3.55, 6.20)), Vector((10.72, 0.0, 6.72))),
        ("timber_close", Vector((21.15, -1.95, 4.42)), Vector((20.12, 0.0, 4.72))),
        ("bollard_close", Vector((26.52, -0.78, 0.84)), Vector((26.0, 0.0, 0.76))),
    ]
    lamp_paths = render_views(lamp_views)
    _stitch_grid(lamp_paths, 4, 2, panel_w, panel_h, LAMPS_AUDIT_PNG, "EnvLampsAudit")

    # Sheet 2: 3x2 grid — 5 front 3/4 views + rear hardware close-up
    sign_views = [
        ("chevron_front", Vector((34.45, -2.95, 1.80)), Vector((34.0, 0.0, 1.38))),
        ("diamond_front", Vector((38.55, -3.45, 2.30)), Vector((38.0, 0.0, 1.85))),
        ("speed_front", Vector((42.55, -3.45, 2.30)), Vector((42.0, 0.0, 1.85))),
        ("highway_front", Vector((48.95, -5.60, 2.55)), Vector((48.0, 0.0, 2.05))),
        ("delin_front", Vector((54.78, -1.85, 0.84)), Vector((54.0, 0.0, 0.56))),
        ("highway_rear", Vector((46.45, 4.35, 2.75)), Vector((48.0, 0.0, 2.35))),
    ]
    sign_paths = render_views(sign_views)
    _stitch_grid(sign_paths, 3, 2, panel_w, panel_h, SIGNS_AUDIT_PNG, "EnvSignsAudit")

    for o in (floor_obj, sun_obj, fill_obj, cam_obj):
        bpy.data.objects.remove(o, do_unlink=True)


def main() -> None:
    clear_scene()
    mats = create_materials()

    assets = [
        (build_lamp_cobra_a(mats), "env_lamp_cobra_a.glb", Vector((0.0, 0.0, 0.0))),
        (build_lamp_utility_b(mats), "env_lamp_utility_b.glb", Vector((10.0, 0.0, 0.0))),
        (build_lamp_timber_c(mats), "env_lamp_timber_c.glb", Vector((19.0, 0.0, 0.0))),
        (build_lamp_bollard_c(mats), "env_lamp_bollard_c.glb", Vector((26.0, 0.0, 0.0))),
        (build_sign_chevron(mats), "env_sign_chevron.glb", Vector((34.0, 0.0, 0.0))),
        (build_sign_diamond(mats), "env_sign_diamond.glb", Vector((38.0, 0.0, 0.0))),
        (build_sign_speed(mats), "env_sign_speed.glb", Vector((42.0, 0.0, 0.0))),
        (build_sign_highway(mats), "env_sign_highway.glb", Vector((48.0, 0.0, 0.0))),
        (build_delineator_post(mats), "env_delineator_post.glb", Vector((54.0, 0.0, 0.0))),
    ]

    for obj, filename, showcase_loc in assets:
        export_glb_single(obj, os.path.join(MODELS_DIR, filename))
        obj.location = showcase_loc

    report_anchor_coords(assets)
    render_audit_sheets()

    os.makedirs(os.path.dirname(BLEND_PATH), exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=BLEND_PATH)
    print(f"[BLEND_SAVED] {BLEND_PATH}")


if __name__ == "__main__":
    main()
