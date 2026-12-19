"""Generate high-poly realistic sculpted binary glTF 2.0 (.glb) meshes for Poop May Cry 5 Masterpiece Edition.

Strict Godot 3D Coordinate Convention across ALL character & enemy models:
  -Z = FRONT (forward direction)
  +Z = BACK
  +X = RIGHT
  -X = LEFT
  +Y = UP
Every loft and solid primitive is automatically checked by signed volume so
surface triangles ALWAYS wind outward.
"""

from __future__ import annotations

import json
import math
import struct
from pathlib import Path

import numpy as np

OUT_DIR = Path(r"C:\Users\Damian\.gemini\antigravity\scratch\poop-may-cry\game\assets\models")
OUT_DIR.mkdir(parents=True, exist_ok=True)


def _euler_mat(rx: float, ry: float, rz: float) -> np.ndarray:
    ax, ay, az = math.radians(rx), math.radians(ry), math.radians(rz)
    mx = np.array([[1, 0, 0], [0, math.cos(ax), -math.sin(ax)], [0, math.sin(ax), math.cos(ax)]], dtype=np.float32)
    my = np.array([[math.cos(ay), 0, math.sin(ay)], [0, 1, 0], [-math.sin(ay), 0, math.cos(ay)]], dtype=np.float32)
    mz = np.array([[math.cos(az), -math.sin(az), 0], [math.sin(az), math.cos(az), 0], [0, 0, 1]], dtype=np.float32)
    return my @ mx @ mz


def ring_ellipse(rx: float, rz: float, y: float, segs: int = 20, cx: float = 0.0, cz: float = 0.0) -> np.ndarray:
    pts = np.zeros((segs, 3), dtype=np.float32)
    for j in range(segs):
        a = (j / segs) * math.tau
        pts[j] = [cx + math.cos(a) * rx, y, cz + math.sin(a) * rz]
    return pts


def ring_bevel_rect(hx: float, hz: float, y: float, bevel: float = 0.22, cx: float = 0.0, cz: float = 0.0) -> np.ndarray:
    b = min(bevel, hx * 0.45, hz * 0.45)
    pts = np.array([
        [cx + hx, y, cz + hz - b],
        [cx + hx - b, y, cz + hz],
        [cx - hx + b, y, cz + hz],
        [cx - hx, y, cz + hz - b],
        [cx - hx, y, cz - hz + b],
        [cx - hx + b, y, cz - hz],
        [cx + hx - b, y, cz - hz],
        [cx + hx, y, cz - hz + b],
    ], dtype=np.float32)
    return pts


class MeshBuilder:
    def __init__(self) -> None:
        self.positions: list[list[float]] = []
        self.uvs: list[list[float]] = []
        self.indices: list[int] = []

    def _fix_part_winding(self, idx_start: int) -> None:
        """Flip triangle winding on closed solids if signed volume is negative."""
        tris = np.array(self.indices[idx_start:], dtype=np.int32).reshape(-1, 3)
        if len(tris) == 0:
            return
        pos = np.array(self.positions, dtype=np.float32)
        c = np.mean(pos[np.unique(tris)], axis=0)
        v0 = pos[tris[:, 0]] - c
        v1 = pos[tris[:, 1]] - c
        v2 = pos[tris[:, 2]] - c
        vol6 = float(np.sum(np.einsum("ij,ij->i", v0, np.cross(v1 - v0, v2 - v0))))
        if vol6 < 0.0:
            for k in range(idx_start, len(self.indices), 3):
                self.indices[k + 1], self.indices[k + 2] = self.indices[k + 2], self.indices[k + 1]

    def add_grid_surface(self, grid_pts: np.ndarray, grid_uvs: np.ndarray, closed_u: bool = False, flip: bool = False) -> None:
        r_cnt, c_cnt, _ = grid_pts.shape
        base = len(self.positions)
        for r in range(r_cnt):
            for c in range(c_cnt):
                self.positions.append([float(x) for x in grid_pts[r, c]])
                self.uvs.append([float(x) for x in grid_uvs[r, c]])
        c_max = c_cnt if closed_u else c_cnt - 1
        for r in range(r_cnt - 1):
            for c in range(c_max):
                c_next = (c + 1) % c_cnt
                i00 = base + r * c_cnt + c
                i10 = base + (r + 1) * c_cnt + c
                i01 = base + r * c_cnt + c_next
                i11 = base + (r + 1) * c_cnt + c_next
                if not flip:
                    self.indices.extend([i00, i10, i11, i00, i11, i01])
                else:
                    self.indices.extend([i00, i11, i10, i00, i01, i11])

    def add_lathe(self, profile: list[tuple[float, float]], segs: int = 28, v_scale: float = 1.0, cap_bottom: bool = True, cap_top: bool = True, cx: float = 0.0, cz: float = 0.0) -> None:
        idx_start = len(self.indices)
        r_cnt = len(profile)
        pts = np.zeros((r_cnt, segs + 1, 3), dtype=np.float32)
        uvs = np.zeros((r_cnt, segs + 1, 2), dtype=np.float32)
        for i, (rad, y) in enumerate(profile):
            v = (i / max(1, r_cnt - 1)) * v_scale
            for j in range(segs + 1):
                u = j / segs
                ang = u * math.tau
                pts[i, j] = [cx + math.cos(ang) * rad, y, cz + math.sin(ang) * rad]
                uvs[i, j] = [u, v]
        self.add_grid_surface(pts, uvs, closed_u=False, flip=False)

        if cap_bottom and profile[0][0] > 1e-4:
            self._add_cap(profile[0][0], profile[0][1], segs, top=False, cx=cx, cz=cz)
        if cap_top and profile[-1][0] > 1e-4:
            self._add_cap(profile[-1][0], profile[-1][1], segs, top=True, cx=cx, cz=cz)
        if cap_bottom and cap_top:
            self._fix_part_winding(idx_start)

    def _add_cap(self, rad: float, y: float, segs: int, top: bool, cx: float = 0.0, cz: float = 0.0) -> None:
        center_idx = len(self.positions)
        self.positions.append([float(cx), float(y), float(cz)])
        self.uvs.append([0.5, 0.5])
        ring_start = len(self.positions)
        for j in range(segs + 1):
            ang = (j / segs) * math.tau
            self.positions.append([cx + math.cos(ang) * rad, float(y), cz + math.sin(ang) * rad])
            self.uvs.append([0.5 + 0.5 * math.cos(ang), 0.5 + 0.5 * math.sin(ang)])
        for j in range(segs):
            if top:
                self.indices.extend([center_idx, ring_start + j + 1, ring_start + j])
            else:
                self.indices.extend([center_idx, ring_start + j, ring_start + j + 1])

    def add_loft(self, rings: list[tuple[np.ndarray, float]], cap_ends: bool = True, front_face_uv: bool = False) -> None:
        idx_start = len(self.indices)
        r_cnt = len(rings)
        c_cnt = len(rings[0][0])
        pts = np.zeros((r_cnt, c_cnt + 1, 3), dtype=np.float32)
        uvs = np.zeros((r_cnt, c_cnt + 1, 2), dtype=np.float32)
        for r, (r_pts, v) in enumerate(rings):
            pts[r, :c_cnt] = r_pts
            pts[r, c_cnt] = r_pts[0]
            for c in range(c_cnt + 1):
                if front_face_uv:
                    px, _py, pz = pts[r, c]
                    # Center u = 0.5 strictly on -Z face, v = 1 - v (top=0, bottom=1)
                    ang = math.atan2(float(px), float(-pz))
                    u_f = 0.5 + ang / math.tau
                    uvs[r, c] = [u_f, 1.0 - v]
                else:
                    uvs[r, c] = [c / c_cnt, v]
        self.add_grid_surface(pts, uvs, closed_u=False, flip=False)

        if cap_ends:
            for end_pts, is_top in [(rings[0][0], False), (rings[-1][0], True)]:
                c_pos = np.mean(end_pts, axis=0)
                c_idx = len(self.positions)
                self.positions.append([float(x) for x in c_pos])
                self.uvs.append([0.5, 0.0 if is_top else 1.0])
                start = len(self.positions)
                for j in range(c_cnt + 1):
                    p = end_pts[j % c_cnt]
                    self.positions.append([float(x) for x in p])
                    self.uvs.append([0.5, 0.0 if is_top else 1.0])
                for j in range(c_cnt):
                    if is_top:
                        self.indices.extend([c_idx, start + j + 1, start + j])
                    else:
                        self.indices.extend([c_idx, start + j, start + j + 1])
            self._fix_part_winding(idx_start)

    def add_box(self, sx: float, sy: float, sz: float, cx: float = 0, cy: float = 0, cz: float = 0, rx_deg: float = 0, ry_deg: float = 0, rz_deg: float = 0, uv_scale: tuple[float, float] = (1.0, 1.0)) -> None:
        hx, hy, hz = sx * 0.5, sy * 0.5, sz * 0.5
        corners = np.array([
            [-hx, -hy, hz], [hx, -hy, hz], [hx, hy, hz], [-hx, hy, hz],
            [hx, -hy, -hz], [-hx, -hy, -hz], [-hx, hy, -hz], [hx, hy, -hz],
        ], dtype=np.float32)
        rot = _euler_mat(rx_deg, ry_deg, rz_deg)
        corners = (corners @ rot.T) + np.array([cx, cy, cz], dtype=np.float32)
        faces = [
            (0, 1, 2, 3), (4, 5, 6, 7), (5, 0, 3, 6),
            (1, 4, 7, 2), (3, 2, 7, 6), (5, 4, 1, 0),
        ]
        ux, uy = uv_scale
        for a, b, c, d in faces:
            base = len(self.positions)
            self.positions.extend([[float(x) for x in corners[i]] for i in (a, b, c, d)])
            self.uvs.extend([[0.0, 0.0], [ux, 0.0], [ux, uy], [0.0, uy]])
            self.indices.extend([base, base + 1, base + 2, base, base + 2, base + 3])

    def add_tube_along_curve(self, points: list[tuple[np.ndarray, float]], segs: int = 10) -> None:
        rings = []
        n = len(points)
        for i, (p, r) in enumerate(points):
            if i == 0:
                tangent = points[1][0] - p
            elif i == n - 1:
                tangent = p - points[n - 2][0]
            else:
                tangent = points[i + 1][0] - points[i - 1][0]
            tl = float(np.linalg.norm(tangent))
            t_vec = tangent / max(tl, 1e-6)
            ref = np.array([0.0, 0.0, 1.0], dtype=np.float32) if abs(float(t_vec[2])) < 0.85 else np.array([1.0, 0.0, 0.0], dtype=np.float32)
            right = np.cross(t_vec, ref)
            right /= max(float(np.linalg.norm(right)), 1e-6)
            up = np.cross(right, t_vec)
            ring = np.zeros((segs, 3), dtype=np.float32)
            for j in range(segs):
                a = (j / segs) * math.tau
                ring[j] = p + (right * math.cos(a) + up * math.sin(a)) * r
            rings.append((ring, i / max(1, n - 1)))
        self.add_loft(rings, cap_ends=True)

    def export_glb(self, path: Path) -> None:
        pos = np.array(self.positions, dtype=np.float32)
        uv = np.array(self.uvs, dtype=np.float32)
        idx = np.array(self.indices, dtype=np.uint32)

        tris = idx.reshape(-1, 3)
        v0 = pos[tris[:, 0]]
        v1 = pos[tris[:, 1]]
        v2 = pos[tris[:, 2]]
        fn = np.cross(v1 - v0, v2 - v0)

        v_nrm = np.zeros_like(pos)
        np.add.at(v_nrm, tris[:, 0], fn)
        np.add.at(v_nrm, tris[:, 1], fn)
        np.add.at(v_nrm, tris[:, 2], fn)

        weld_map: dict[tuple[int, int, int], np.ndarray] = {}
        keys = [tuple(np.round(p * 10000).astype(int).tolist()) for p in pos]
        for k, n in zip(keys, v_nrm):
            if k in weld_map:
                weld_map[k] = weld_map[k] + n
            else:
                weld_map[k] = n.copy()
        for i, k in enumerate(keys):
            v_nrm[i] = weld_map[k]

        lengths = np.linalg.norm(v_nrm, axis=1, keepdims=True)
        v_nrm = np.where(lengths > 1e-6, v_nrm / np.maximum(lengths, 1e-6), np.array([0.0, 1.0, 0.0], dtype=np.float32)).astype(np.float32)

        pos_bytes = pos.tobytes()
        nrm_bytes = v_nrm.tobytes()
        uv_bytes = uv.tobytes()
        idx_bytes = idx.tobytes()

        off_pos = 0
        off_nrm = off_pos + len(pos_bytes)
        off_uv = off_nrm + len(nrm_bytes)
        off_idx = off_uv + len(uv_bytes)
        bin_data = bytearray(pos_bytes + nrm_bytes + uv_bytes + idx_bytes)
        while len(bin_data) % 4 != 0:
            bin_data.append(0)

        p_min = [float(x) for x in pos.min(axis=0)]
        p_max = [float(x) for x in pos.max(axis=0)]

        gltf = {
            "asset": {"version": "2.0", "generator": "PoopMayCry5 Sculptor v3 Masterpiece"},
            "scene": 0,
            "scenes": [{"nodes": [0]}],
            "nodes": [{"mesh": 0}],
            "meshes": [{
                "primitives": [{
                    "attributes": {"POSITION": 0, "NORMAL": 1, "TEXCOORD_0": 2},
                    "indices": 3,
                }]
            }],
            "buffers": [{"byteLength": len(bin_data)}],
            "bufferViews": [
                {"buffer": 0, "byteOffset": off_pos, "byteLength": len(pos_bytes), "target": 34962},
                {"buffer": 0, "byteOffset": off_nrm, "byteLength": len(nrm_bytes), "target": 34962},
                {"buffer": 0, "byteOffset": off_uv, "byteLength": len(uv_bytes), "target": 34962},
                {"buffer": 0, "byteOffset": off_idx, "byteLength": len(idx_bytes), "target": 34963},
            ],
            "accessors": [
                {"bufferView": 0, "componentType": 5126, "count": len(pos), "type": "VEC3", "min": p_min, "max": p_max},
                {"bufferView": 1, "componentType": 5126, "count": len(v_nrm), "type": "VEC3"},
                {"bufferView": 2, "componentType": 5126, "count": len(uv), "type": "VEC2"},
                {"bufferView": 3, "componentType": 5125, "count": len(idx), "type": "SCALAR"},
            ],
        }
        json_bytes = bytearray(json.dumps(gltf, separators=(",", ":")).encode("utf-8"))
        while len(json_bytes) % 4 != 0:
            json_bytes.append(0x20)

        total_len = 12 + 8 + len(json_bytes) + 8 + len(bin_data)
        with open(path, "wb") as f:
            f.write(struct.pack("<III", 0x46546C67, 2, total_len))
            f.write(struct.pack("<II", len(json_bytes), 0x4E4F534A))
            f.write(json_bytes)
            f.write(struct.pack("<II", len(bin_data), 0x004E4942))
            f.write(bin_data)


def build_hero_models() -> None:
    # 1. hero_torso_armor.glb (athletic tapered Gothic trench upper body + high collar + hip transition)
    m = MeshBuilder()
    m.add_loft([
        (ring_ellipse(0.165, 0.120, -0.22, 24), 0.0),
        (ring_ellipse(0.162, 0.118, -0.06, 24), 0.25),
        (ring_ellipse(0.255, 0.158, 0.17, 24, 0, -0.01), 0.65),
        (ring_ellipse(0.242, 0.146, 0.30, 24, 0, 0.0), 0.90),
        (ring_ellipse(0.132, 0.112, 0.35, 24), 1.0),
    ])
    for side in (-1.0, 1.0):
        m.add_box(0.090, 0.38, 0.048, side * 0.098, 0.14, -0.132, 6.0, side * 14.0, side * -12.0)
    col_rings = []
    for i in range(5):
        t = i / 4.0
        arc = []
        segs = 12
        for j in range(segs):
            a = -0.18 * math.pi + (j / (segs - 1)) * 1.36 * math.pi
            rad = 0.138 + t * 0.034
            arc.append([math.cos(a) * rad, 0.32 + t * 0.14, 0.02 + math.sin(a) * rad * 0.92])
        loop = []
        for p in arc: loop.append(p)
        for p in reversed(arc): loop.append([p[0] * 0.88, p[1], p[2] * 0.88 - 0.012])
        col_rings.append((np.array(loop, dtype=np.float32), t))
    m.add_loft(col_rings)
    m.add_box(0.054, 0.50, 0.29, 0.0, 0.12, 0.0, 0.0, 0.0, 38.0)
    m.add_box(0.35, 0.070, 0.27, 0.0, -0.12, 0.0)
    m.add_box(0.08, 0.08, 0.04, 0.0, -0.12, -0.145) # Silver belt buckle
    m.export_glb(OUT_DIR / "hero_torso_armor.glb")

    # 2. hero_head_face.glb (Sculpted dark hunter face with ears, nose bridge, brow & chin, clean frontal UVs!)
    mf = MeshBuilder()
    mf.add_loft([
        (ring_ellipse(0.062, 0.068, -0.05, 24, 0, 0.016), 0.0),
        (ring_ellipse(0.060, 0.064, 0.02, 24, 0, 0.010), 0.18),
        (ring_ellipse(0.084, 0.104, 0.068, 24, 0, -0.022), 0.36), # Defined jaw & chin
        (ring_ellipse(0.105, 0.118, 0.135, 24, 0, -0.012), 0.64), # Cheekbones
        (ring_ellipse(0.104, 0.120, 0.195, 24, 0, -0.008), 0.84), # Brow ridge
        (ring_ellipse(0.074, 0.086, 0.246, 24, 0, 0.01), 0.96),
        (ring_ellipse(0.024, 0.028, 0.264, 24, 0, 0.015), 1.0),
    ], front_face_uv=True)
    # Sculpted nose bridge at -Z
    mf.add_loft([
        (ring_ellipse(0.015, 0.024, 0.112, 10, 0, -0.122), 0.0),
        (ring_ellipse(0.011, 0.019, 0.136, 10, 0, -0.130), 0.5),
        (ring_ellipse(0.010, 0.012, 0.165, 10, 0, -0.118), 1.0),
    ], front_face_uv=True)
    # Subtle ears at +/-X
    for side in (-1.0, 1.0):
        mf.add_box(0.022, 0.056, 0.032, side * 0.106, 0.142, 0.012, 0, 0, side * -8.0)
    mf.export_glb(OUT_DIR / "hero_head_face.glb")

    # 3. hero_hair_locks.glb (22 layered swept-back silver strands + asymmetric bangs!)
    mh = MeshBuilder()
    mh.add_loft([
        (ring_ellipse(0.108, 0.115, 0.135, 20, 0, 0.022), 0.0),
        (ring_ellipse(0.120, 0.126, 0.205, 20, 0, 0.016), 0.55),
        (ring_ellipse(0.068, 0.078, 0.270, 20, 0, 0.015), 1.0),
    ])
    for tier, (y_off, len_z, spread) in enumerate([(0.22, 0.19, 1.15), (0.17, 0.21, 1.05)]):
        cnt = 11
        for k in range(cnt):
            ang = -spread + (k / (cnt - 1)) * 2.0 * spread
            sx = math.sin(ang) * (0.095 - tier * 0.008)
            sz = 0.028 + math.cos(ang) * 0.055
            spike = []
            for s in range(6):
                t = s / 5.0
                rad = max(0.004, 0.035 * (1.0 - t * 0.88))
                p = np.array([sx * (1.0 + t * 0.72), y_off - t * 0.10 + math.sin(t * 2.4) * 0.028, sz + t * len_z], dtype=np.float32)
                spike.append((p, rad))
            mh.add_tube_along_curve(spike, segs=8)
    for side_x, z_off, dip in [(-0.088, -0.084, 0.070), (-0.042, -0.104, 0.055), (0.018, -0.108, 0.072), (0.068, -0.096, 0.058), (0.092, -0.078, 0.068)]:
        bang = []
        for s in range(6):
            t = s / 5.0
            rad = max(0.004, 0.025 * (1.0 - t * 0.86))
            p = np.array([side_x + t * 0.022, 0.236 - t * dip, z_off - math.sin(t * math.pi) * 0.030], dtype=np.float32)
            bang.append((p, rad))
        mh.add_tube_along_curve(bang, segs=8)
    mh.export_glb(OUT_DIR / "hero_hair_locks.glb")

    # 4. Coat panels
    mc = MeshBuilder()
    for half_sign in (-1.0, 1.0):
        r_cnt, c_cnt = 12, 8
        pts = np.zeros((r_cnt, c_cnt, 3), dtype=np.float32)
        uvs = np.zeros((r_cnt, c_cnt, 2), dtype=np.float32)
        for r in range(r_cnt):
            v = r / (r_cnt - 1)
            y = -v * 0.88
            inner_x = half_sign * (0.006 + v * 0.045)
            outer_x = half_sign * (0.19 + v * 0.20)
            curve_z = 0.02 + 0.14 * (v ** 1.25)
            for c in range(c_cnt):
                u = c / (c_cnt - 1)
                x = inner_x + (outer_x - inner_x) * u
                pleat = math.sin(u * math.pi * 2.5) * 0.024 * v
                pts[r, c] = [x, y, curve_z + pleat]
                uvs[r, c] = [u, v]
        mc.add_grid_surface(pts, uvs, closed_u=False, flip=(half_sign < 0))
        pts_in = pts.copy(); pts_in[:, :, 2] -= 0.028
        mc.add_grid_surface(pts_in, uvs, closed_u=False, flip=(half_sign > 0))
    mc.export_glb(OUT_DIR / "hero_coat_back.glb")

    ms_coat = MeshBuilder()
    r_cnt, c_cnt = 11, 10
    pts = np.zeros((r_cnt, c_cnt, 3), dtype=np.float32)
    uvs = np.zeros((r_cnt, c_cnt, 2), dtype=np.float32)
    for r in range(r_cnt):
        v = r / (r_cnt - 1)
        y = -v * 0.82
        z_flare = 0.05 * (v ** 1.2)
        for c in range(c_cnt):
            u = c / (c_cnt - 1)
            z = (-0.11 + u * 0.25) * (1.0 + v * 0.35) + z_flare
            x = math.sin(u * math.pi) * 0.035 + 0.04 * v
            pts[r, c] = [x, y, z]
            uvs[r, c] = [u, v]
    ms_coat.add_grid_surface(pts, uvs, closed_u=False, flip=False)
    pts2 = pts.copy(); pts2[:, :, 0] -= 0.026
    ms_coat.add_grid_surface(pts2, uvs, closed_u=False, flip=True)
    ms_coat.export_glb(OUT_DIR / "hero_coat_side.glb")

    # 5. Pauldron, Arms, Athletic Thighs, Boots
    mp = MeshBuilder()
    mp.add_loft([
        (ring_ellipse(0.145, 0.135, -0.04, 16), 0.0),
        (ring_ellipse(0.168, 0.150, 0.04, 16), 0.45),
        (ring_ellipse(0.118, 0.108, 0.105, 16), 0.85),
        (ring_ellipse(0.035, 0.035, 0.135, 16), 1.0),
    ])
    mp.add_box(0.045, 0.12, 0.26, 0.0, 0.085, 0.0)
    mp.export_glb(OUT_DIR / "hero_pauldron.glb")

    ml = MeshBuilder()
    ml.add_loft([
        (ring_ellipse(0.070, 0.070, 0.0, 16), 0.0),
        (ring_ellipse(0.086, 0.084, -0.14, 16), 0.45),
        (ring_ellipse(0.066, 0.066, -0.31, 16), 1.0),
    ])
    ml.export_glb(OUT_DIR / "hero_limb.glb")

    mfa = MeshBuilder()
    mfa.add_loft([
        (ring_ellipse(0.060, 0.062, 0.0, 16), 0.0),
        (ring_ellipse(0.070, 0.074, -0.12, 16), 0.4),
        (ring_ellipse(0.054, 0.058, -0.25, 16), 0.8),
        (ring_ellipse(0.056, 0.064, -0.33, 16, 0.0, -0.015), 1.0),
    ])
    mfa.export_glb(OUT_DIR / "hero_forearm.glb")

    mth = MeshBuilder()
    mth.add_loft([
        (ring_ellipse(0.098, 0.096, 0.0, 18), 0.0),
        (ring_ellipse(0.090, 0.092, -0.22, 18), 0.5),
        (ring_ellipse(0.074, 0.078, -0.44, 18, 0.0, -0.01), 1.0),
    ])
    mth.add_box(0.105, 0.12, 0.050, 0.0, -0.41, -0.078)
    mth.add_box(0.195, 0.04, 0.185, 0.0, -0.16, 0.0) # Thigh strap
    mth.export_glb(OUT_DIR / "hero_thigh.glb")

    mb = MeshBuilder()
    mb.add_loft([
        (ring_ellipse(0.078, 0.084, 0.0, 18), 0.0),
        (ring_ellipse(0.070, 0.082, -0.25, 18), 0.62),
        (ring_ellipse(0.074, 0.136, -0.38, 18, 0, -0.048), 0.90),
        (ring_ellipse(0.072, 0.144, -0.45, 18, 0, -0.055), 1.0),
    ])
    mb.add_box(0.09, 0.24, 0.04, 0.0, -0.14, -0.074) # Shin greave plate
    mb.export_glb(OUT_DIR / "hero_boot.glb")

    # 6. Webbed Demon Wings (RIGHT +X and LEFT -X)
    for suffix, s_x in [("r", 1.0), ("l", -1.0)]:
        mw = MeshBuilder()
        arm_pts = [
            (np.array([s_x * 0.00, 0.00, 0.00], dtype=np.float32), 0.055),
            (np.array([s_x * 0.34, 0.42, 0.12], dtype=np.float32), 0.048),
            (np.array([s_x * 0.72, 0.76, 0.22], dtype=np.float32), 0.044),
            (np.array([s_x * 0.94, 0.68, 0.26], dtype=np.float32), 0.036),
        ]
        mw.add_tube_along_curve(arm_pts, segs=10)
        thumb_pts = [
            (np.array([s_x * 0.72, 0.76, 0.22], dtype=np.float32), 0.032),
            (np.array([s_x * 0.76, 0.98, 0.18], dtype=np.float32), 0.018),
            (np.array([s_x * 0.70, 1.14, 0.12], dtype=np.float32), 0.005),
        ]
        mw.add_tube_along_curve(thumb_pts, segs=8)

        wrist = np.array([s_x * 0.92, 0.66, 0.25], dtype=np.float32)
        tip_targets = [
            np.array([s_x * 2.02, 0.88, 0.42], dtype=np.float32),
            np.array([s_x * 1.98, 0.22, 0.46], dtype=np.float32),
            np.array([s_x * 1.66, -0.44, 0.44], dtype=np.float32),
            np.array([s_x * 1.18, -0.82, 0.38], dtype=np.float32),
            np.array([s_x * 0.60, -0.92, 0.28], dtype=np.float32),
        ]
        finger_curves = []
        for idx_f, tip in enumerate(tip_targets):
            mid = wrist * 0.45 + tip * 0.55 + np.array([0.0, 0.12 - idx_f * 0.02, 0.06], dtype=np.float32)
            curve = []; c_pts = []
            for s in range(7):
                t = s / 6.0
                pt = ((1 - t) ** 2) * wrist + 2 * (1 - t) * t * mid + (t ** 2) * tip
                c_pts.append(pt)
                curve.append((pt, max(0.006, 0.032 * (1.0 - t * 0.82))))
            mw.add_tube_along_curve(curve, segs=8)
            finger_curves.append(c_pts)

        root_curve = [np.array([s_x * 0.04, 0.02 - (s / 6.0) * 0.72, 0.04 + (s / 6.0) * 0.14], dtype=np.float32) for s in range(7)]
        panels = list(zip(finger_curves[:-1], finger_curves[1:])) + [(finger_curves[-1], root_curve)]
        for c_a, c_b in panels:
            r_cnt, c_cnt = 7, 7
            g_pts = np.zeros((r_cnt, c_cnt, 3), dtype=np.float32)
            g_uvs = np.zeros((r_cnt, c_cnt, 2), dtype=np.float32)
            for r in range(r_cnt):
                v = r / (r_cnt - 1)
                for c in range(c_cnt):
                    u = c / (c_cnt - 1)
                    p = c_a[r] * (1.0 - u) + c_b[r] * u
                    scallop = math.sin(u * math.pi) * (v ** 1.6) * 0.16
                    g_pts[r, c] = p + np.array([s_x * -scallop * 0.35, scallop * 0.9, 0.03 * math.sin(u * math.pi)], dtype=np.float32)
                    g_uvs[r, c] = [u, v]
            mw.add_grid_surface(g_pts, g_uvs, closed_u=False, flip=False)

        mw.export_glb(OUT_DIR / f"demon_wing_{suffix}.glb")
        if suffix == "r": mw.export_glb(OUT_DIR / "demon_wing.glb")

    # 7. Weapons (Sword, Dual Blades, Hammer)
    ms = MeshBuilder()
    blade_rings = []
    for i in range(19):
        t = i / 18.0
        y = 0.28 + t * 1.56
        w = (0.145 - t * 0.048) * (1.0 + 0.15 * math.sin(t * 16.0))
        if i == 18: w = 0.008
        th = 0.040 * (1.0 - t * 0.62)
        ring = np.array([[0.0, y, -w], [th, y, -w * 0.36], [th, y, w * 0.36], [0.0, y, w], [-th, y, w * 0.36], [-th, y, -w * 0.36]], dtype=np.float32)
        blade_rings.append((ring, t))
    ms.add_loft(blade_rings)
    for side in (-1.0, 1.0):
        guard = [(np.array([0.0, 0.26 + ((s / 6.0) ** 1.5) * 0.16, side * (s / 6.0) * 0.30], dtype=np.float32), 0.056 * (1.0 - (s / 6.0) * 0.68)) for s in range(7)]
        ms.add_tube_along_curve(guard, segs=10)
    ms.add_lathe([(0.036, -0.06), (0.040, 0.08), (0.044, 0.24)], segs=14)
    pom = [(np.array([math.cos((i / 13.0) * 2.4 * math.tau) * 0.05 * (1 - i / 13.0), -0.06 - (i / 13.0) * 0.14, math.sin((i / 13.0) * 2.4 * math.tau) * 0.05 * (1 - i / 13.0)], dtype=np.float32), max(0.007, 0.042 * (1.0 - (i / 13.0) * 0.85))) for i in range(14)]
    ms.add_tube_along_curve(pom, segs=10)
    ms.export_glb(OUT_DIR / "poop_sword_ornate.glb")

    mdc = MeshBuilder()
    dc_rings = []
    for i in range(15):
        t = i / 14.0
        y = 0.18 + t * 0.98
        curve_z = -0.11 * math.sin(t * math.pi * 0.82)
        w = (0.095 - t * 0.038) if i < 14 else 0.006
        th = 0.024 * (1.0 - t * 0.65)
        ring = np.array([[0.0, y, curve_z - w], [th, y, curve_z - w * 0.25], [th, y, curve_z + w * 0.45], [0.0, y, curve_z + w * 0.65], [-th, y, curve_z + w * 0.45], [-th, y, curve_z - w * 0.25]], dtype=np.float32)
        dc_rings.append((ring, t))
    mdc.add_loft(dc_rings)
    mdc.add_lathe([(0.028, -0.04), (0.032, 0.16), (0.065, 0.19), (0.035, 0.21)], segs=12)
    mdc.add_box(0.035, 0.22, 0.14, 0.0, 0.09, -0.06)
    mdc.export_glb(OUT_DIR / "dual_cleavers.glb")

    mh_w = MeshBuilder()
    mh_w.add_lathe([(0.044, -0.12), (0.042, 0.70), (0.052, 1.55), (0.070, 1.75), (0.030, 2.02)], segs=14)
    mh_w.add_box(0.36, 0.38, 0.76, 0.0, 1.72, 0.0)
    mh_w.add_box(0.42, 0.44, 0.12, 0.0, 1.72, -0.34)
    mh_w.add_box(0.42, 0.44, 0.12, 0.0, 1.72, 0.34)
    mh_w.add_box(0.22, 0.18, 0.22, 0.0, 1.98, 0.0)
    mh_w.export_glb(OUT_DIR / "sewer_breaker.glb")


def build_cathedral_models() -> None:
    # 1. gothic_pillar.glb (12m fluted column)
    mp = MeshBuilder()
    prof = [(1.45, 0.0), (1.45, 0.50), (1.22, 0.70), (1.02, 1.05), (0.92, 1.35), (0.86, 5.8), (0.82, 10.2), (1.04, 10.7), (1.30, 11.2), (1.38, 11.7), (1.38, 12.1)]
    pts = np.zeros((len(prof), 25, 3), dtype=np.float32)
    uvs = np.zeros((len(prof), 25, 2), dtype=np.float32)
    for i, (rad, y) in enumerate(prof):
        flute_amp = 0.065 if (1.2 < y < 10.4) else 0.0
        for j in range(25):
            u = j / 24.0; a = u * math.tau
            rr = rad - flute_amp * abs(math.sin(a * 6.0))
            pts[i, j] = [math.cos(a) * rr, y, math.sin(a) * rr]
            uvs[i, j] = [u * 2.0, y / 4.0]
    mp.add_grid_surface(pts, uvs, closed_u=False, flip=False)
    mp.export_glb(OUT_DIR / "gothic_pillar.glb")

    # 2. gothic_arch.glb
    ma = MeshBuilder()
    for side in (-1.0, 1.0):
        ma.add_box(1.15, 6.2, 1.25, side * 2.8, 3.1, 0.0, uv_scale=(1.0, 3.0))
        arch_rings = [(ring_bevel_rect(0.56, 0.64, 6.2 + 3.9 * math.sin((s / 12.0) * math.pi * 0.49), 0.14, side * 2.8 * math.cos((s / 12.0) * math.pi * 0.49), 0.0), s / 12.0) for s in range(13)]
        ma.add_loft(arch_rings)
    ma.add_box(0.85, 0.95, 1.38, 0.0, 10.1, 0.0)
    ma.export_glb(OUT_DIR / "gothic_arch.glb")

    # 3. gothic_facade.glb (Monumental North Facade with unobstructed Rose Window frame at y=11.8!)
    mf = MeshBuilder()
    for sx in (-10.5, 10.5):
        mf.add_box(5.8, 21.0, 2.8, sx, 10.5, 0.0, uv_scale=(2.0, 5.0))
        mf.add_loft([(ring_bevel_rect(2.8, 1.4, 21.0, 0.3, sx, 0.0), 0.0), (ring_bevel_rect(0.3, 0.3, 27.5, 0.05, sx, 0.0), 1.0)])
    mf.add_box(15.6, 4.2, 2.0, 0.0, 19.2, 0.0, uv_scale=(4.0, 1.5))
    mf.add_box(4.2, 17.5, 2.0, -5.8, 8.75, 0.0, uv_scale=(1.5, 4.0))
    mf.add_box(4.2, 17.5, 2.0, 5.8, 8.75, 0.0, uv_scale=(1.5, 4.0))
    mf.add_box(15.6, 7.6, 1.8, 0.0, 3.8, 0.0, uv_scale=(3.5, 2.0)) # Solid lower cathedral apse wall below Rose Window
    segs = 28
    for j in range(segs):
        a = ((j + 0.5) / segs) * math.tau
        rad_m = 3.85
        mf.add_box(0.95, 0.85, 1.8, math.cos(a) * rad_m, 11.8 + math.sin(a) * rad_m, 0.15, 0.0, 0.0, math.degrees(a))
    mf.export_glb(OUT_DIR / "gothic_facade.glb")

    # 4. gothic_brazier.glb
    mb = MeshBuilder()
    mb.add_lathe([(0.58, 0.0), (0.40, 0.26), (0.25, 0.78), (0.30, 1.12), (0.66, 1.38), (0.72, 1.58), (0.60, 1.58), (0.32, 1.32)], segs=20)
    mb.export_glb(OUT_DIR / "gothic_brazier.glb")

    # 5. cathedral_banner.glb
    mban = MeshBuilder()
    mban.add_box(1.65, 0.10, 0.10, 0.0, 0.0, 0.0)
    r_cnt, c_cnt = 18, 9
    pts = np.zeros((r_cnt, c_cnt, 3), dtype=np.float32)
    uvs = np.zeros((r_cnt, c_cnt, 2), dtype=np.float32)
    for r in range(r_cnt):
        v = r / (r_cnt - 1)
        for c in range(c_cnt):
            u = c / (c_cnt - 1)
            pts[r, c] = [(u - 0.5) * 1.45, -v * 5.2, math.sin(u * math.pi) * 0.04]
            uvs[r, c] = [u, v]
    mban.add_grid_surface(pts, uvs, closed_u=False, flip=False)
    mban.export_glb(OUT_DIR / "cathedral_banner.glb")

    # 6. divinity_statue.glb
    md = MeshBuilder()
    md.add_lathe([(1.90, 0.0), (1.80, 0.45), (1.50, 0.68), (1.22, 1.12), (0.94, 1.98), (0.74, 2.70), (0.86, 3.10), (0.52, 3.52), (0.44, 4.02), (0.24, 4.38), (0.04, 4.65)], segs=24, v_scale=2.0)
    for side in (-1.0, 1.0):
        md.add_box(1.55, 2.05, 0.16, side * 1.10, 2.85, 0.48, -8.0, side * 18.0, side * 18.0)
    md.export_glb(OUT_DIR / "divinity_statue.glb")

    # 7. NEW: gothic_wall_segment.glb (8m wide sculpted stone balustrade + blind arches + coping + iron spear pickets!)
    mw = MeshBuilder()
    mw.add_box(8.0, 2.2, 1.25, 0.0, 1.1, 0.0, uv_scale=(3.0, 1.5))    # Main recessed ashlar base
    mw.add_box(8.2, 0.28, 1.50, 0.0, 2.34, 0.0, uv_scale=(3.0, 0.4))   # Beveled stone coping ledge
    mw.add_box(8.2, 0.42, 1.52, 0.0, 0.21, 0.0, uv_scale=(3.0, 0.4))   # Plinth base
    for px in (-3.8, 0.0, 3.8):
        mw.add_box(0.85, 2.85, 1.55, px, 1.42, 0.0, uv_scale=(0.8, 1.8)) # Buttress piers
    for sp in np.linspace(-3.3, 3.3, 13):
        mw.add_box(0.08, 0.95, 0.08, float(sp), 2.95, 0.0)             # Iron railing spears
        mw.add_loft([(ring_ellipse(0.07, 0.07, 3.42, 6, float(sp), 0.0), 0.0), (ring_ellipse(0.01, 0.01, 3.65, 6, float(sp), 0.0), 1.0)])
    mw.add_box(7.8, 0.08, 0.12, 0.0, 3.25, 0.0)
    mw.export_glb(OUT_DIR / "gothic_wall_segment.glb")

    # 8. NEW: stone_rubble.glb (Broken masonry blocks & fallen fluted column drum!)
    mrub = MeshBuilder()
    mrub.add_box(1.15, 0.55, 0.85, -0.4, 0.25, 0.1, 8.0, 24.0, -10.0)
    mrub.add_box(0.75, 0.42, 0.65, 0.55, 0.20, -0.35, -12.0, -35.0, 6.0)
    mrub.add_box(0.50, 0.35, 0.52, 0.05, 0.52, 0.25, 18.0, 12.0, -22.0)
    mrub.add_lathe([(0.48, -0.55), (0.46, 0.55)], segs=14, cx=0.75, cz=0.55)
    mrub.export_glb(OUT_DIR / "stone_rubble.glb")

    # 9. NEW: iron_candelabra.glb (Tall 2.8m Gothic wrought-iron candelabra stand)
    mcan = MeshBuilder()
    mcan.add_lathe([(0.52, 0.0), (0.36, 0.14), (0.14, 0.35), (0.06, 1.35), (0.11, 1.55), (0.05, 2.35), (0.20, 2.45), (0.16, 2.52)], segs=14)
    for sx in (-0.36, 0.36):
        mcan.add_box(0.36, 0.05, 0.05, sx * 0.5, 2.18, 0.0, 0, 0, -18.0 if sx > 0 else 18.0)
        mcan.add_lathe([(0.12, 2.22), (0.15, 2.32)], segs=12, cx=sx, cz=0.0)
    mcan.export_glb(OUT_DIR / "iron_candelabra.glb")


def build_enemy_models() -> None:
    # Strict -Z = FRONT, +Z = BACK across ALL enemy meshes!
    mb = MeshBuilder()
    mb.add_lathe([(0.44, 0.35), (0.35, 0.55), (0.33, 0.85), (0.50, 1.15), (0.64, 1.42), (0.66, 1.56), (0.55, 1.58), (0.42, 1.45), (0.26, 1.25)], segs=26, v_scale=1.5)
    mb.export_glb(OUT_DIR / "toilet_bowl_sculpted.glb")

    # Sculpted Baroque Gothic Porcelain Cistern (chamfered crown, arch relief, brass pipework, menacing brow!)
    mc = MeshBuilder()
    mc.add_loft([
        (ring_bevel_rect(0.46, 0.21, 1.40, 0.10, 0.0, 0.36), 0.0),
        (ring_bevel_rect(0.51, 0.23, 1.78, 0.12, 0.0, 0.36), 0.45),
        (ring_bevel_rect(0.50, 0.22, 2.24, 0.12, 0.0, 0.36), 0.88),
        (ring_bevel_rect(0.58, 0.26, 2.34, 0.14, 0.0, 0.36), 0.96),
        (ring_bevel_rect(0.54, 0.24, 2.42, 0.12, 0.0, 0.36), 1.0),
    ])
    # Sculpted menacing front brow ledge overhanging -Z face above eyes
    mc.add_box(0.78, 0.10, 0.18, 0.0, 1.88, -0.34, 12.0, 0.0, 0.0)
    # Brass side flush handle + curved pipe trim
    mc.add_box(0.16, 0.07, 0.12, 0.56, 2.12, 0.34)
    mc.add_lathe([(0.06, 1.05), (0.06, 1.50)], segs=10, cx=0.0, cz=0.38)
    mc.export_glb(OUT_DIR / "toilet_cistern_sculpted.glb")

    # Muscular Deltoid -> Bicep -> Forearm -> Clenched Clawed Fist bent FORWARD (-Z)!
    ma = MeshBuilder()
    ma.add_loft([
        (ring_ellipse(0.25, 0.25, 0.0, 18), 0.0),
        (ring_ellipse(0.29, 0.28, -0.14, 18), 0.20),
        (ring_ellipse(0.22, 0.23, -0.36, 18, 0.02, -0.02), 0.45),
        (ring_ellipse(0.16, 0.16, -0.50, 18), 0.60),
        (ring_ellipse(0.21, 0.20, -0.68, 18, 0, -0.07), 0.78),
        (ring_ellipse(0.15, 0.16, -0.86, 18, 0, -0.14), 0.90),
        (ring_ellipse(0.21, 0.22, -1.03, 18, 0, -0.18), 1.0),
    ])
    ma.export_glb(OUT_DIR / "muscle_arm_sculpted.glb")

    ml = MeshBuilder()
    ml.add_loft([
        (ring_ellipse(0.22, 0.22, 0.0, 18), 0.0),
        (ring_ellipse(0.24, 0.25, -0.18, 18), 0.30),
        (ring_ellipse(0.16, 0.17, -0.38, 18), 0.55),
        (ring_ellipse(0.19, 0.20, -0.54, 18, 0, 0.02), 0.75),
        (ring_ellipse(0.13, 0.15, -0.72, 18), 0.90),
        (ring_ellipse(0.17, 0.26, -0.80, 18, 0, -0.09), 1.0),
    ])
    ml.export_glb(OUT_DIR / "muscle_leg_sculpted.glb")

    ms = MeshBuilder()
    ms.add_box(1.18, 1.78, 0.16, 0, 0, 0)
    ms.add_box(0.32, 1.88, 0.22, 0, 0, -0.04)
    ms.add_box(1.24, 0.28, 0.22, 0, 0.2, -0.04)
    ms.export_glb(OUT_DIR / "cistern_shield.glb")

    mh = MeshBuilder()
    mh.add_lathe([(0.055, -0.6), (0.055, 2.65)], segs=12)
    mh.add_box(0.10, 0.68, 0.78, 0.0, 2.15, -0.34)
    mh.add_lathe([(0.25, 2.65), (0.14, 2.90), (0.02, 3.22)], segs=16)
    mh.export_glb(OUT_DIR / "halberd_plunger.glb")

    mcrown = MeshBuilder()
    mcrown.add_lathe([(0.56, 0.0), (0.60, 0.16), (0.58, 0.28), (0.48, 0.30), (0.46, 0.0)], segs=20)
    for k in range(5):
        a = -0.9 + (k / 4.0) * 1.8
        sx = math.sin(a) * 0.54; sz = -math.cos(a) * 0.54
        h_spike = 0.65 if k == 2 else 0.45
        mcrown.add_loft([(ring_ellipse(0.08, 0.08, 0.24, 8, sx, sz), 0.0), (ring_ellipse(0.015, 0.015, 0.24 + h_spike, 8, sx * 1.05, sz * 1.05), 1.0)])
    for side in (-1.0, 1.0):
        horn = [(np.array([side * (0.48 + (s / 6.0) * 0.55), 0.18 + math.sin((s / 6.0) * 2.2) * 0.55, 0.08 + (s / 6.0) * 0.45], dtype=np.float32), max(0.01, 0.11 * (1.0 - (s / 6.0) * 0.85))) for s in range(7)]
        mcrown.add_tube_along_curve(horn, segs=10)
    mcrown.export_glb(OUT_DIR / "boss_crown.glb")

    mg = MeshBuilder()
    mg.add_loft([(ring_ellipse(0.45, 0.38, 0.7, 16), 0.0), (ring_ellipse(0.68, 0.52, 1.25, 16), 0.4), (ring_ellipse(0.78, 0.56, 1.85, 16), 0.8), (ring_ellipse(0.42, 0.38, 2.25, 16), 1.0)])
    mg.export_glb(OUT_DIR / "golem_torso.glb")

    mp = MeshBuilder()
    coil = [(np.array([math.cos((i / 27.0) * 2.8 * math.tau) * 0.11 * (1 - i / 27.0), (i / 27.0) * 0.44, math.sin((i / 27.0) * 2.8 * math.tau) * 0.11 * (1 - i / 27.0)], dtype=np.float32), max(0.01, 0.105 * (1.0 - (i / 27.0) * 0.88) * (1.0 + 0.12 * math.sin((i / 27.0) * 20.0)))) for i in range(28)]
    mp.add_tube_along_curve(coil, segs=12)
    mp.export_glb(OUT_DIR / "poop_coil_hd.glb")


def main() -> None:
    build_hero_models()
    build_cathedral_models()
    build_enemy_models()
    glbs = sorted(OUT_DIR.glob("*.glb"))
    print(f"Generated {len(glbs)} sculpted GLB models (v3 Masterpiece Edition).")
    for g in glbs:
        assert g.stat().st_size > 200, f"Invalid GLB: {g}"


if __name__ == "__main__":
    main()
