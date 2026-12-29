#!/usr/bin/env python3
"""
Reusable Real-World Road Shape Importer for Coastline '94.
Converts either:
  - --osrm "lon1,lat1;lon2,lat2;..." (real road polyline via OSRM + Copernicus DEM via Open-Meteo)
  - --gpx "<path.gpx>" (local GPX track, with optional Open-Meteo elevation fallback)
into a uniform 6.0m-spaced 3D polyline JSON ready for GrandTourRules.
"""

import argparse
import json
import math
import os
import sys
import urllib.request
import xml.etree.ElementTree as ET


CHUNK_STEPS = 60  # Matches GrandTourRules (60 * 6.0m = 360m per chunk)
DS_METERS = 6.0
START_APRON_M = 90.0
END_FLAT_M = 90.0
MAX_GRADE_DEG = 5.6


def fetch_json(url: str, timeout: int = 30) -> dict:
    req = urllib.request.Request(url, headers={"User-Agent": "Coastline94-RoadImporter/1.0"})
    with urllib.request.urlopen(req, timeout=timeout) as resp:
        return json.loads(resp.read().decode("utf-8"))


def fetch_osrm_latlons(coords_str: str) -> list[tuple[float, float]]:
    url = f"https://router.project-osrm.org/route/v1/driving/{coords_str}?overview=full&geometries=geojson"
    print(f"[IMPORT] Querying OSRM: {url}")
    data = fetch_json(url)
    if data.get("code") != "Ok" or not data.get("routes"):
        raise RuntimeError(f"OSRM returned error: {data.get('code')} {data.get('message', '')}")
    route = data["routes"][0]
    coords = route["geometry"]["coordinates"]  # [lon, lat]
    print(f"[IMPORT] OSRM returned {len(coords)} raw points, real_distance={route.get('distance', 0)/1000.0:.2f} km")
    return [(float(c[1]), float(c[0])) for c in coords]


def load_gpx_points(gpx_path: str) -> tuple[list[tuple[float, float]], list[float]]:
    tree = ET.parse(gpx_path)
    root = tree.getroot()
    latlons: list[tuple[float, float]] = []
    eles: list[float] = []
    has_all_ele = True
    for elem in root.iter():
        if elem.tag.endswith("trkpt") or elem.tag.endswith("rtept"):
            lat = float(elem.attrib["lat"])
            lon = float(elem.attrib["lon"])
            latlons.append((lat, lon))
            ele_node = None
            for ch in elem:
                if ch.tag.endswith("ele") and ch.text:
                    ele_node = ch
                    break
            if ele_node is not None and ele_node.text is not None:
                eles.append(float(ele_node.text.strip()))
            else:
                has_all_ele = False
                eles.append(0.0)
    if not latlons:
        raise RuntimeError(f"No trkpt/rtept points found in {gpx_path}")
    return latlons, (eles if has_all_ele else [])


def subsample_latlons(latlons: list[tuple[float, float]], max_pts: int = 360) -> list[tuple[float, float]]:
    if len(latlons) <= max_pts:
        return latlons
    step = (len(latlons) - 1) / float(max_pts - 1)
    out = [latlons[int(round(i * step))] for i in range(max_pts)]
    out[0] = latlons[0]
    out[-1] = latlons[-1]
    return out


def fetch_elevations_open_meteo(latlons: list[tuple[float, float]]) -> list[float]:
    sample_pts = subsample_latlons(latlons, 360)
    sample_eles: list[float] = []
    batch_size = 90
    print(f"[IMPORT] Fetching elevations from Open-Meteo for {len(sample_pts)} anchor points...")
    for i in range(0, len(sample_pts), batch_size):
        batch = sample_pts[i:i + batch_size]
        lats = ",".join(f"{p[0]:.5f}" for p in batch)
        lons = ",".join(f"{p[1]:.5f}" for p in batch)
        url = f"https://api.open-meteo.com/v1/elevation?latitude={lats}&longitude={lons}"
        data = fetch_json(url)
        vals = data.get("elevation")
        if not isinstance(vals, list) or len(vals) != len(batch):
            raise RuntimeError(f"Unexpected elevation response at batch {i}")
        sample_eles.extend([float(v) if v is not None else 0.0 for v in vals])

    # Interpolate back onto full latlons polyline by cumulative horizontal index
    if len(latlons) == len(sample_pts):
        return sample_eles
    out: list[float] = []
    n_s = len(sample_pts)
    n_f = len(latlons)
    for fi in range(n_f):
        u = (fi / float(n_f - 1)) * float(n_s - 1)
        lo = int(math.floor(u))
        hi = min(n_s - 1, lo + 1)
        t = u - lo
        out.append(sample_eles[lo] * (1.0 - t) + sample_eles[hi] * t)
    return out


def project_local_xz(latlons: list[tuple[float, float]]) -> tuple[list[tuple[float, float]], float]:
    lat0, lon0 = latlons[0]
    m_per_lat = 111320.0
    m_per_lon = 111320.0 * math.cos(math.radians(lat0))
    pts: list[tuple[float, float]] = []
    real_len = 0.0
    for i, (lat, lon) in enumerate(latlons):
        east = (lon - lon0) * m_per_lon
        north = (lat - lat0) * m_per_lat
        # Godot coordinates: +X = East, -Z = North
        x, z = east, -north
        if i > 0:
            real_len += math.hypot(x - pts[-1][0], z - pts[-1][1])
        pts.append((x, z))
    return pts, real_len


def smooth_1d(vals: list[float], half_win: int) -> list[float]:
    n = len(vals)
    out = [0.0] * n
    for i in range(n):
        lo = max(0, i - half_win)
        hi = min(n - 1, i + half_win)
        out[i] = sum(vals[lo:hi + 1]) / float(hi - lo + 1)
    return out


def resample_uniform_3d(pts: list[tuple[float, float, float]], ds: float) -> list[tuple[float, float, float]]:
    if len(pts) < 2:
        return pts
    cum = [0.0]
    for i in range(1, len(pts)):
        dx = pts[i][0] - pts[i - 1][0]
        dy = pts[i][1] - pts[i - 1][1]
        dz = pts[i][2] - pts[i - 1][2]
        cum.append(cum[-1] + math.sqrt(dx * dx + dy * dy + dz * dz))
    total_len = cum[-1]
    n_seg = int(math.floor(total_len / ds))
    if n_seg < 2:
        return pts
    out: list[tuple[float, float, float]] = []
    j = 0
    for k in range(n_seg + 1):
        target = k * ds
        while j + 1 < len(cum) and cum[j + 1] < target:
            j += 1
        if j + 1 >= len(cum):
            out.append(pts[-1])
        else:
            seg = max(1e-6, cum[j + 1] - cum[j])
            t = (target - cum[j]) / seg
            a, b = pts[j], pts[j + 1]
            out.append((
                a[0] + (b[0] - a[0]) * t,
                a[1] + (b[1] - a[1]) * t,
                a[2] + (b[2] - a[2]) * t,
            ))
    return out


def build_godot_road(
    xz_pts: list[tuple[float, float]],
    eles: list[float],
    horiz_scale: float,
    elev_scale: float,
) -> tuple[list[list[float]], float, float, float, float]:
    # Scale horizontally
    s_pts = [(p[0] * horiz_scale, p[1] * horiz_scale) for p in xz_pts]

    # Measure smoothed initial heading over first ~120m (scaled) and rotate to align with Godot -Z (0, -1)
    dx_init = s_pts[min(len(s_pts) - 1, 10)][0] - s_pts[0][0]
    dz_init = s_pts[min(len(s_pts) - 1, 10)][1] - s_pts[0][1]
    init_len = max(1e-6, math.hypot(dx_init, dz_init))
    # Rotate angle so (dx_init, dz_init) -> (0, -init_len)
    ang = math.atan2(dx_init, -dz_init)
    ca, sa = math.cos(ang), math.sin(ang)

    min_ele = min(eles)
    max_ele = max(eles)
    e0 = eles[0]
    rot_pts: list[tuple[float, float, float]] = []
    for (x, z), e in zip(s_pts, eles):
        rx = x * ca + z * sa
        rz = -x * sa + z * ca
        ry = (e - e0) * elev_scale
        rot_pts.append((rx, ry, rz))

    # Resample raw scaled real road to uniform ds=6.0m
    uni = resample_uniform_3d(rot_pts, DS_METERS)

    # Smooth X, Y, Z gently (preserves hairpins, removes GPS micro-jitter)
    xs = smooth_1d([p[0] for p in uni], 2)
    ys = smooth_1d([p[1] for p in uni], 5)
    zs = smooth_1d([p[2] for p in uni], 2)

    # Re-anchor smoothly behind flat departure apron: (0,0,20) -> (0,0,-70)
    apron_steps = int(round(START_APRON_M / DS_METERS))  # 15 steps = 90m
    apron: list[tuple[float, float, float]] = [
        (0.0, 0.0, 20.0 - i * DS_METERS) for i in range(apron_steps + 1)
    ]
    shift_x = 0.0 - xs[0]
    shift_y = 0.0 - ys[0]
    shift_z = (20.0 - START_APRON_M) - zs[0]
    blend_steps = 12
    shifted: list[tuple[float, float, float]] = []
    for i in range(1, len(uni)):
        px = xs[i] + shift_x
        py = ys[i] + shift_y
        pz = zs[i] + shift_z
        if i <= blend_steps:
            t = i / float(blend_steps)
            h = t * t * (3.0 - 2.0 * t)
            # Ease lateral X & Y gently off the straight apron heading
            px = px * h
            py = py * h
        shifted.append((px, py, pz))

    combined = apron + shifted
    uniform = resample_uniform_3d(combined, DS_METERS)

    # Trim to exact multiple of CHUNK_STEPS (60 * 6m = 360m)
    chunk_count = (len(uniform) - 1) // CHUNK_STEPS
    if chunk_count < 1:
        raise RuntimeError(f"Road too short after scaling: only {len(uniform)} points")
    target_pts = chunk_count * CHUNK_STEPS + 1
    uniform = uniform[:target_pts]

    # Clamp max grade <= MAX_GRADE_DEG and flatten last END_FLAT_M for finish plaza
    inland_floor_y = 2.5
    max_dy = DS_METERS * math.tan(math.radians(MAX_GRADE_DEG))
    out_ys = [0.0] * len(uniform)
    flat_start_idx = max(1, len(uniform) - 1 - int(round(END_FLAT_M / DS_METERS)))
    reached_floor = False
    for i in range(1, len(uniform)):
        if i <= apron_steps:
            out_ys[i] = 0.0
        elif i >= flat_start_idx:
            out_ys[i] = out_ys[i - 1]
        else:
            dy = uniform[i][1] - uniform[i - 1][1]
            # Keep inland route safely above OCEAN_Y (-4.5m) with zero step on departure climb
            cand_y = out_ys[i - 1] + max(-max_dy, min(max_dy, dy))
            if not reached_floor:
                out_ys[i] = max(0.0, cand_y)
                if out_ys[i] >= inland_floor_y:
                    reached_floor = True
            else:
                out_ys[i] = max(inland_floor_y, cand_y)

    # Second light smoothing pass on Y while locking apron & finish flat
    ys_final = smooth_1d(out_ys, 3)
    for i in range(apron_steps + 1):
        ys_final[i] = 0.0
    fin_y = ys_final[flat_start_idx]
    for i in range(flat_start_idx, len(ys_final)):
        ys_final[i] = fin_y

    # Measure true max slope after smoothing
    max_slope_deg = 0.0
    for i in range(1, len(uniform)):
        dx = uniform[i][0] - uniform[i - 1][0]
        dz = uniform[i][2] - uniform[i - 1][2]
        dy = ys_final[i] - ys_final[i - 1]
        dh = max(1e-5, math.hypot(dx, dz))
        deg = math.degrees(math.atan2(abs(dy), dh))
        if deg > max_slope_deg:
            max_slope_deg = deg

    pts_json = [
        [round(uniform[i][0], 3), round(ys_final[i], 3), round(uniform[i][2], 3)]
        for i in range(len(uniform))
    ]
    game_km = (len(pts_json) - 1) * DS_METERS / 1000.0
    return pts_json, game_km, min_ele, max_ele, max_slope_deg


def check_route_spurs(pts_json: list[list[float]]) -> tuple[int, int]:
    """Detect razor-sharp 180-degree dead-end U-turns and close non-adjacent self-overlaps."""
    n = len(pts_json)
    spurs = 0
    for i in range(5, n - 5):
        v1x = pts_json[i][0] - pts_json[i - 3][0]
        v1z = pts_json[i][2] - pts_json[i - 3][2]
        v2x = pts_json[i + 3][0] - pts_json[i][0]
        v2z = pts_json[i + 3][2] - pts_json[i][2]
        l1 = math.hypot(v1x, v1z)
        l2 = math.hypot(v2x, v2z)
        if l1 > 1.0 and l2 > 1.0:
            dot = (v1x * v2x + v1z * v2z) / (l1 * l2)
            if dot < -0.90:
                spurs += 1
    overlaps = 0
    for i in range(0, n, 5):
        for j in range(i + 25, n, 5):
            if math.hypot(pts_json[i][0] - pts_json[j][0], pts_json[i][2] - pts_json[j][2]) < 15.0:
                overlaps += 1
                break
    return spurs, overlaps


def main() -> int:
    parser = argparse.ArgumentParser(description="Import real-world road shape & elevation for Coastline '94.")
    parser.add_argument("--name", required=True, help="Display name of the route")
    parser.add_argument("--osrm", help="Semicolon-separated lon,lat waypoints for OSRM routing")
    parser.add_argument("--gpx", help="Path to local GPX file")
    parser.add_argument("--scale", type=float, default=0.30, help="Horizontal scale multiplier")
    parser.add_argument("--elev-scale", type=float, default=0.12, help="Vertical elevation scale multiplier")
    parser.add_argument("--out", required=True, help="Output JSON file path")
    args = parser.parse_args()

    if bool(args.osrm) == bool(args.gpx):
        parser.error("Provide exactly one of --osrm or --gpx")

    if args.osrm:
        source_label = "OSRM + Open-Meteo Copernicus DEM"
        latlons = fetch_osrm_latlons(args.osrm)
        eles = fetch_elevations_open_meteo(latlons)
    else:
        source_label = f"GPX ({os.path.basename(args.gpx)})"
        latlons, eles = load_gpx_points(args.gpx)
        if not eles:
            eles = fetch_elevations_open_meteo(latlons)

    xz_pts, real_m = project_local_xz(latlons)
    pts_json, game_km, min_ele, max_ele, max_slope_deg = build_godot_road(
        xz_pts, eles, args.scale, args.elev_scale
    )
    spurs, overlaps = check_route_spurs(pts_json)
    chunk_count = (len(pts_json) - 1) // CHUNK_STEPS

    os.makedirs(os.path.dirname(os.path.abspath(args.out)), exist_ok=True)
    payload = {
        "name": args.name,
        "source": source_label,
        "real_km": round(real_m / 1000.0, 2),
        "game_km": round(game_km, 2),
        "scale": args.scale,
        "elev_scale": args.elev_scale,
        "chunk_count": chunk_count,
        "min_ele_m": round(min_ele, 1),
        "max_ele_m": round(max_ele, 1),
        "max_slope_deg": round(max_slope_deg, 2),
        "pts": pts_json,
    }
    with open(args.out, "w", encoding="utf-8") as f:
        json.dump(payload, f, separators=(",", ":"))

    if spurs > 0 or overlaps > 0:
        print(f"[IMPORT] WARNING: Detected dead-end spurs={spurs}, close self-overlaps={overlaps}! Check waypoints.")
    print(
        f"[IMPORT] OK -> {args.out}\n"
        f"  real_km={payload['real_km']} game_km={payload['game_km']} "
        f"chunks={chunk_count} pts={len(pts_json)} "
        f"ele=[{payload['min_ele_m']}..{payload['max_ele_m']}]m "
        f"max_slope={payload['max_slope_deg']}deg "
        f"spurs={spurs} overlaps={overlaps} "
        f"start={pts_json[0]} end={pts_json[-1]}"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
