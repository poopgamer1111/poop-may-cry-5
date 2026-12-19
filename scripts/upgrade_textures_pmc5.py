"""Upgrade photorealistic PBR textures (1K-2K cobbles, mosaic, face, hair, leather, muscle, porcelain) & combat SFX."""

from __future__ import annotations

import math
import random
import wave
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(r"C:\Users\Damian\.gemini\antigravity\scratch\poop-may-cry")
TEX_DIR = ROOT / "game" / "assets" / "textures"
AUDIO_DIR = ROOT / "game" / "assets" / "audio"
TEX_DIR.mkdir(parents=True, exist_ok=True)
AUDIO_DIR.mkdir(parents=True, exist_ok=True)
SR = 22050


def fbm(sz_y: int, sz_x: int, seed: int, octaves: tuple[int, ...] = (4, 8, 16, 32, 64, 128)) -> np.ndarray:
    rng = np.random.default_rng(seed)
    acc = np.zeros((sz_y, sz_x), dtype=np.float32)
    w, tw = 1.0, 0.0
    for g in octaves:
        sm = rng.random((g, max(2, int(g * sz_x / sz_y))), dtype=np.float32)
        im = Image.fromarray((sm * 255).astype(np.uint8)).resize((sz_x, sz_y), Image.Resampling.BICUBIC)
        acc += (np.asarray(im, dtype=np.float32) / 255.0) * w
        tw += w
        w *= 0.52
    return np.clip(acc / tw, 0.0, 1.0)


def h2n(h: np.ndarray, strength: float = 4.2) -> Image.Image:
    dx = (np.roll(h, -1, axis=1) - np.roll(h, 1, axis=1)) * 0.5 * strength
    dy = (np.roll(h, -1, axis=0) - np.roll(h, 1, axis=0)) * 0.5 * strength
    nx, ny, nz = -dx, -dy, np.ones_like(h)
    nm = np.sqrt(nx * nx + ny * ny + nz * nz) + 1e-6
    rgb = np.stack([
        np.clip((nx / nm * 0.5 + 0.5) * 255, 0, 255),
        np.clip((ny / nm * 0.5 + 0.5) * 255, 0, 255),
        np.clip((nz / nm * 0.5 + 0.5) * 255, 0, 255),
    ], axis=-1).astype(np.uint8)
    return Image.fromarray(rgb)


def save_rgb(arr: np.ndarray, name: str) -> None:
    Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8)).save(TEX_DIR / name)


def save_rgba(arr: np.ndarray, name: str) -> None:
    Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8)).save(TEX_DIR / name)


def save_gray(arr: np.ndarray, name: str) -> None:
    Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8)).save(TEX_DIR / name)


def save_wav(name: str, sig: np.ndarray, peak: float = 0.88) -> None:
    arr = np.asarray(sig, dtype=np.float32)
    m = float(np.max(np.abs(arr)))
    if m > 1e-6:
        arr = arr / m * peak
    pcm = np.clip(arr * 32767.0, -32767, 32767).astype(np.int16)
    with wave.open(str(AUDIO_DIR / name), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm.tobytes())


def generate_wet_cobble_2k() -> None:
    sz = 2048
    cells = 14
    rng = np.random.default_rng(707)
    jx = rng.uniform(0.18, 0.82, (cells, cells)).astype(np.float32)
    jy = rng.uniform(0.18, 0.82, (cells, cells)).astype(np.float32)
    tint_grid = rng.uniform(-14.0, 14.0, (cells, cells)).astype(np.float32)
    tilt_grid = rng.uniform(-0.08, 0.08, (cells, cells)).astype(np.float32)

    gy, gx = np.mgrid[0:sz, 0:sz].astype(np.float32) * (cells / sz)
    ix = np.floor(gx).astype(np.int32)
    iy = np.floor(gy).astype(np.int32)

    d1 = np.full((sz, sz), 99.0, dtype=np.float32)
    d2 = np.full((sz, sz), 99.0, dtype=np.float32)
    stone_tint = np.zeros((sz, sz), dtype=np.float32)
    stone_tilt = np.zeros((sz, sz), dtype=np.float32)

    for oy in (-1, 0, 1):
        for ox in (-1, 0, 1):
            nx = (ix + ox) % cells
            ny = (iy + oy) % cells
            px = (ix + ox) + jx[ny, nx]
            py = (iy + oy) + jy[ny, nx]
            dist = np.hypot(gx - px, gy - py)
            m1 = dist < d1
            d2 = np.where(m1, d1, np.minimum(d2, dist))
            d1 = np.where(m1, dist, d1)
            stone_tint = np.where(m1, tint_grid[ny, nx], stone_tint)
            stone_tilt = np.where(m1, tilt_grid[ny, nx], stone_tilt)

    edge = d2 - d1
    stone_mask = np.clip((edge - 0.045) * 14.0, 0.0, 1.0)
    bevel = np.clip((edge - 0.045) * 5.0, 0.0, 1.0) ** 0.65

    grain = fbm(sz, sz, 708, (8, 16, 32, 64, 128, 256))
    micro = fbm(sz, sz, 709, (32, 64, 128, 256))
    moss = np.clip((fbm(sz, sz, 710, (6, 12, 24)) - 0.58) * 3.2, 0.0, 1.0) * (1.0 - stone_mask * 0.72)

    sr = 68.0 + stone_tint + (grain - 0.5) * 34.0 + (micro - 0.5) * 15.0 + stone_tilt * 80.0
    sg = 70.0 + stone_tint * 0.95 + (grain - 0.5) * 32.0 + (micro - 0.5) * 15.0 + stone_tilt * 75.0
    sb = 78.0 + stone_tint * 0.90 + (grain - 0.5) * 30.0 + (micro - 0.5) * 13.0 + stone_tilt * 65.0

    mr, mg, mb = 32.0 + grain * 14.0, 27.0 + grain * 12.0, 23.0 + grain * 10.0
    rr = mr * (1.0 - stone_mask) + sr * stone_mask
    gg = mg * (1.0 - stone_mask) + sg * stone_mask
    bb = mb * (1.0 - stone_mask) + sb * stone_mask
    rr = rr * (1.0 - moss * 0.45) + 34.0 * (moss * 0.45)
    gg = gg * (1.0 - moss * 0.45) + 52.0 * (moss * 0.45)
    bb = bb * (1.0 - moss * 0.45) + 28.0 * (moss * 0.45)

    save_rgb(np.stack([rr, gg, bb], axis=-1), "wet_cobble_albedo.png")
    h2n(bevel * (0.58 + grain * 0.30 + micro * 0.12), 5.4).save(TEX_DIR / "wet_cobble_normal.png")
    save_gray(225.0 - stone_mask * 85.0 + (micro - 0.5) * 32.0, "wet_cobble_rough.png")


def generate_cathedral_mosaic_2k() -> None:
    sz = 2048
    yy = np.linspace(-1.0, 1.0, sz)[:, None]
    xx = np.linspace(-1.0, 1.0, sz)[None, :]
    r = np.hypot(xx, yy)
    ang = np.arctan2(yy, xx)

    n1 = fbm(sz, sz, 111, (8, 16, 32, 64, 128))
    n2 = fbm(sz, sz, 112, (32, 64, 128, 256))
    vein_cr = np.clip(1.0 - np.abs(n1 - 0.5) * 18.0, 0.0, 1.0) ** 2.0

    ring_outer = np.exp(-((r - 0.90) * 38.0) ** 2)
    ring_mid = np.exp(-((r - 0.66) * 40.0) ** 2)
    ring_inner = np.exp(-((r - 0.36) * 42.0) ** 2)
    ring_core = np.exp(-((r - 0.14) * 46.0) ** 2)
    spokes = np.exp(-((np.abs(np.sin(ang * 4.0)) * r - 0.025) * 28.0) ** 2) * (r < 0.90)
    spokes_sub = np.exp(-((np.abs(np.sin(ang * 8.0)) * r - 0.012) * 36.0) ** 2) * (r > 0.36) * (r < 0.90)
    rune_ring = ((r > 0.74) & (r < 0.84) & (np.cos(ang * 16.0) > 0.62)).astype(np.float32) * 0.78

    # Carved basalt stone joint seams
    rad_seam = (np.abs(np.sin(ang * 8.0)) * r < 0.008) & (r > 0.14) & (r < 0.92)
    cir_seam = (np.abs(r - 0.51) < 0.005) | (np.abs(r - 0.25) < 0.005)
    seam = np.logical_or(rad_seam, cir_seam).astype(np.float32)

    gold = np.clip(ring_outer + ring_mid + ring_inner + ring_core + spokes * 0.95 + spokes_sub * 0.55 + rune_ring, 0.0, 1.0)
    slate_tile = (np.sin(ang * 8.0) * 0.5 + 0.5) * 14.0
    base_r = (42.0 + n1 * 24.0 + n2 * 12.0 + slate_tile - seam * 18.0 - vein_cr * 12.0)
    base_g = (41.0 + n1 * 22.0 + n2 * 12.0 + slate_tile - seam * 18.0 - vein_cr * 11.0)
    base_b = (47.0 + n1 * 22.0 + n2 * 12.0 + slate_tile - seam * 16.0 - vein_cr * 10.0)

    mr = base_r * (1.0 - gold) + (214.0 + n2 * 24.0) * gold
    mg = base_g * (1.0 - gold) + (166.0 + n2 * 18.0) * gold
    mb = base_b * (1.0 - gold) + (74.0 + n2 * 10.0) * gold

    circle_alpha = np.clip((0.96 - r) * 32.0, 0.0, 1.0) * 255.0
    save_rgba(np.stack([mr, mg, mb, circle_alpha], axis=-1), "cathedral_mosaic_albedo.png")
    h2n(n1 * 0.40 + n2 * 0.22 + gold * 0.48 - seam * 0.35 - vein_cr * 0.20, 4.8).save(TEX_DIR / "cathedral_mosaic_normal.png")
    save_gray(168.0 - gold * 118.0 + seam * 40.0 + n1 * 26.0, "cathedral_mosaic_rough.png")


def generate_realistic_hero_textures() -> None:
    sz = 1024
    yy = np.linspace(0.0, 1.0, sz)[:, None]
    xx = np.linspace(0.0, 1.0, sz)[None, :]

    # 1. hero_face_albedo/normal (1024x1024: u=0.5 is -Z front nose bridge!)
    pores = fbm(sz, sz, 920, (32, 64, 128, 256))
    skin_var = fbm(sz, sz, 921, (6, 12, 24))
    nose_dx = np.abs(xx - 0.5)
    # Eye sockets (u = 0.5 +/- 0.052, v ~ 0.31)
    orb_l = np.exp(-(((xx - 0.448) / 0.036) ** 2 + ((yy - 0.31) / 0.032) ** 2))
    orb_r = np.exp(-(((xx - 0.552) / 0.036) ** 2 + ((yy - 0.31) / 0.032) ** 2))
    sockets = np.clip(orb_l + orb_r, 0.0, 1.0)
    # Brow shadow & cheekbones & faint 5-o'clock jaw stubble
    brow = np.exp(-(((yy - 0.23) / 0.025) ** 2)) * np.exp(-((nose_dx / 0.14) ** 2))
    lips = np.exp(-(((yy - 0.545) / 0.012) ** 2)) * np.exp(-((nose_dx / 0.045) ** 2))
    stubble = np.clip((yy - 0.52) * 5.0, 0.0, 1.0) * (1.0 - np.clip((yy - 0.68) * 5.0, 0.0, 1.0)) * np.exp(-((nose_dx / 0.16) ** 2)) * (0.4 + pores * 0.6)

    fr = 216.0 + (skin_var - 0.5) * 18.0 - sockets * 52.0 - brow * 28.0 - stubble * 28.0 - lips * 16.0
    fg = 176.0 + (skin_var - 0.5) * 16.0 - sockets * 50.0 - brow * 26.0 - stubble * 26.0 - lips * 44.0
    fb = 152.0 + (skin_var - 0.5) * 14.0 - sockets * 44.0 - brow * 22.0 - stubble * 20.0 - lips * 38.0
    save_rgb(np.stack([fr, fg, fb], axis=-1), "hero_face_albedo.png")
    h2n(pores * 0.45 - sockets * 0.35 + brow * 0.25, 2.8).save(TEX_DIR / "hero_face_normal.png")

    # 2. hero_hair_albedo/normal (anisotropic gleaming silver-platinum hair strands)
    strands = fbm(sz, sz, 930, (64, 128, 256))
    streak_v = fbm(sz, sz // 8, 931, (16, 32, 64))
    streak_full = np.asarray(Image.fromarray((streak_v * 255).astype(np.uint8)).resize((sz, sz), Image.Resampling.BICUBIC), dtype=np.float32) / 255.0
    sheen = 0.68 + streak_full * 0.34 + (strands - 0.5) * 0.16
    hr = 198.0 * sheen + yy * 24.0
    hg = 205.0 * sheen + yy * 24.0
    hb = 218.0 * sheen + yy * 26.0
    save_rgb(np.stack([hr, hg, hb], axis=-1), "hero_hair_albedo.png")
    h2n(streak_full * 0.7 + strands * 0.3, 4.6).save(TEX_DIR / "hero_hair_normal.png")

    # 3. coat_leather_albedo/normal/rough (deep weathered oxblood-crimson distressed leather + stitching)
    nl1 = fbm(sz, sz, 401, (24, 48, 96, 192))
    nl2 = fbm(sz, sz, 402, (4, 8, 16))
    crease = np.clip(1.0 - np.abs(nl2 - 0.5) * 14.0, 0.0, 1.0)
    seam_v = ((np.abs(xx - 0.15) < 0.004) | (np.abs(xx - 0.85) < 0.004)).astype(np.float32)
    lr = 104.0 + (nl1 - 0.5) * 28.0 - crease * 26.0 + seam_v * 18.0
    lg = 26.0 + (nl1 - 0.5) * 14.0 - crease * 12.0 + seam_v * 8.0
    lb = 24.0 + (nl1 - 0.5) * 12.0 - crease * 10.0 + seam_v * 6.0
    save_rgb(np.stack([lr, lg, lb], axis=-1), "coat_leather_albedo.png")
    h2n(nl1 * 0.65 - crease * 0.35 - seam_v * 0.4, 4.2).save(TEX_DIR / "coat_leather_normal.png")
    save_gray(112.0 + nl1 * 52.0 - crease * 32.0, "coat_leather_rough.png")


def generate_realistic_enemy_textures() -> None:
    sz = 1024
    # 1. muscle_flesh (grotesque dark-fantasy sinewy anatomy & pulsing branching veins — ZERO horizontal rings!)
    nm1 = fbm(sz, sz, 601, (8, 16, 32, 64, 128))
    nm2 = fbm(sz, sz, 602, (16, 32, 64, 128))
    bundle = np.sin(nm1 * math.pi * 8.0 + nm2 * 4.5) * 0.5 + 0.5
    veins = np.clip(1.0 - np.abs(nm2 - 0.5) * 20.0, 0.0, 1.0) ** 1.6
    mr = 112.0 + bundle * 38.0 - veins * 42.0 + (nm1 - 0.5) * 22.0
    mg = 46.0 + bundle * 16.0 - veins * 22.0 + (nm1 - 0.5) * 12.0
    mb = 44.0 + bundle * 14.0 + veins * 16.0 + (nm1 - 0.5) * 12.0
    save_rgb(np.stack([mr, mg, mb], axis=-1), "muscle_flesh_albedo.png")
    h2n(bundle * 0.55 + veins * 0.35 + nm1 * 0.25, 4.6).save(TEX_DIR / "muscle_flesh_normal.png")
    save_gray(88.0 + bundle * 42.0 - veins * 35.0, "muscle_flesh_rough.png")

    # 2. porcelain_demon (aged baroque ivory marble + fine delicate craze fractures + subtle patina)
    np1 = fbm(sz, sz, 501, (4, 8, 16, 32, 64))
    np2 = fbm(sz, sz, 502, (32, 64, 128))
    craze = np.clip(1.0 - np.abs(np1 - 0.5) * 32.0, 0.0, 1.0) ** 2.2
    craze2 = np.clip(1.0 - np.abs(np2 - 0.48) * 36.0, 0.0, 1.0) ** 2.4 * 0.5
    cracks = np.clip(craze + craze2, 0.0, 1.0)
    pr = 212.0 + (np1 - 0.5) * 24.0 - cracks * 110.0
    pg = 204.0 + (np1 - 0.5) * 22.0 - cracks * 108.0
    pb = 186.0 + (np1 - 0.5) * 20.0 - cracks * 96.0
    save_rgb(np.stack([pr, pg, pb], axis=-1), "porcelain_demon_albedo.png")
    h2n(np1 * 0.35 + np2 * 0.15 - cracks * 0.55, 3.8).save(TEX_DIR / "porcelain_demon_normal.png")
    save_gray(52.0 + cracks * 125.0 + np2 * 30.0, "porcelain_demon_rough.png")


def generate_stained_glass() -> None:
    sz = 1024
    yy = np.linspace(-1.0, 1.0, sz)[:, None]
    xx = np.linspace(-1.0, 1.0, sz)[None, :]
    r = np.hypot(xx, yy)
    ang = np.arctan2(yy, xx)
    n1 = fbm(sz, sz, 905, (8, 16, 32, 64))

    spokes = np.exp(-((np.abs(np.sin(ang * 6.0)) * r) * 26.0) ** 2)
    rings = np.exp(-((r - 0.22) * 36.0) ** 2) + np.exp(-((r - 0.52) * 34.0) ** 2) + np.exp(-((r - 0.80) * 30.0) ** 2) + np.exp(-((r - 0.94) * 28.0) ** 2)
    petals = np.exp(-((r - (0.66 + 0.09 * np.cos(ang * 12.0))) * 36.0) ** 2)
    lead = np.clip(spokes + rings + petals, 0.0, 1.0)

    sector = np.floor((ang + math.pi) / (math.tau / 12.0)) % 3
    cr = np.where(sector == 0, 215.0, np.where(sector == 1, 54.0, 240.0))
    cg = np.where(sector == 0, 42.0, np.where(sector == 1, 118.0, 165.0))
    cb = np.where(sector == 0, 56.0, np.where(sector == 1, 228.0, 42.0))

    core = (r < 0.22).astype(np.float32)
    cr = cr * (1.0 - core) + 255.0 * core; cg = cg * (1.0 - core) + 195.0 * core; cb = cb * (1.0 - core) + 75.0 * core
    shade = 0.72 + n1 * 0.40
    mask = np.clip((0.97 - r) * 24.0, 0.0, 1.0)
    save_rgb(np.stack([np.where(lead > 0.45, 22.0, cr * shade) * mask, np.where(lead > 0.45, 20.0, cg * shade) * mask, np.where(lead > 0.45, 24.0, cb * shade) * mask], axis=-1), "stained_glass_albedo.png")
    es = (1.0 - np.clip(lead * 1.15, 0.0, 1.0)) * mask
    save_rgb(np.stack([cr * es * shade, cg * es * shade, cb * es * shade], axis=-1), "stained_glass_emit.png")


def generate_tattered_banner() -> None:
    w, h = 512, 1024
    weave = fbm(h, w, 811, (16, 32, 64, 128))
    grime = fbm(h, w, 812, (4, 8, 16))
    arr = np.zeros((h, w, 4), dtype=np.float32)
    yy = np.linspace(0.0, 1.0, h)[:, None]
    xx = np.linspace(0.0, 1.0, w)[None, :]
    arr[..., 0] = 112.0 + weave * 28.0 - grime * 34.0
    arr[..., 1] = 24.0 + weave * 12.0 - grime * 10.0
    arr[..., 2] = 26.0 + weave * 12.0 - grime * 8.0
    arr[..., 3] = 255.0
    border = (((xx > 0.06) & (xx < 0.11)) | ((xx > 0.89) & (xx < 0.94))) & (yy < 0.84)
    arr[border, 0] = 205.0; arr[border, 1] = 160.0; arr[border, 2] = 64.0
    v_cut = 0.72 + np.abs(xx - 0.5) * 0.48
    tear = np.sin(xx * 38.0) * 0.025 + (grime - 0.5) * 0.08
    arr[..., 3] = np.where((yy > v_cut + tear) | (xx < 0.02) | (xx > 0.98), 0.0, 255.0)

    img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8))
    draw = ImageDraw.Draw(img)
    cx, cy = w // 2, int(h * 0.36)
    draw.ellipse([cx - 110, cy - 110, cx + 110, cy + 110], outline=(218, 174, 72, 240), width=10)
    draw.polygon([(cx, cy - 140), (cx + 22, cy - 60), (cx + 14, cy + 85), (cx - 14, cy + 85), (cx - 22, cy - 60)], fill=(215, 172, 74, 245))
    draw.rectangle([cx - 65, cy + 80, cx + 65, cy + 98], fill=(215, 172, 74, 245))
    draw.rectangle([cx - 10, cy + 98, cx + 10, cy + 145], fill=(168, 118, 48, 245))
    img.save(TEX_DIR / "banner_albedo.png")


def generate_extra_sfx() -> None:
    def tone_seq(freqs: list[float], dur: float) -> np.ndarray:
        t = np.linspace(0, dur, int(SR * dur), endpoint=False)
        sig = np.zeros_like(t)
        for i, f in enumerate(freqs):
            t0 = (i / len(freqs)) * (dur * 0.55)
            mask = (t >= t0)
            sig[mask] += np.sin(2 * math.pi * f * (t[mask] - t0)) * np.exp(-(t[mask] - t0) * 5.0)
        return sig

    save_wav("sfx_victory.wav", tone_seq([293.66, 369.99, 440.0, 587.33], 0.95), 0.90)

    d = 0.85
    t = np.linspace(0, d, int(SR * d), endpoint=False)
    roar = (
        np.sin(np.cumsum(2 * math.pi * (110.0 * np.exp(-t * 1.4) + 46.0) / SR))
        + 0.45 * np.sin(np.cumsum(2 * math.pi * (165.0 * np.exp(-t * 1.2) + 68.0) / SR))
    ) * np.sin(math.pi * t / d) * np.exp(-t * 1.8)
    save_wav("sfx_phase_roar.wav", roar, 0.94)


def main() -> None:
    generate_wet_cobble_2k()
    generate_cathedral_mosaic_2k()
    generate_realistic_hero_textures()
    generate_realistic_enemy_textures()
    generate_stained_glass()
    generate_tattered_banner()

    sz = 1024
    n2 = fbm(sz, sz, 222)
    fil = np.clip(1.0 - np.abs(n2 - 0.5) * 18.0, 0.0, 1.0) ** 1.6
    save_rgb(np.stack([36 + n2 * 22 + fil * 175, 32 + n2 * 18 + fil * 132, 38 + n2 * 22 + fil * 52], axis=-1), "obsidian_gold_albedo.png")
    h2n(n2 * 0.6 + fil * 0.4, 4.4).save(TEX_DIR / "obsidian_gold_normal.png")
    save_gray(92.0 - fil * 52.0 + n2 * 40.0, "obsidian_gold_rough.png")

    n3 = fbm(sz, sz, 333)
    vein = np.clip(1.0 - np.abs(n3 - 0.5) * 15.0, 0.0, 1.0) ** 1.4
    save_rgb(np.stack([42 + vein * 95, 58 + vein * 155, 24 + vein * 28], axis=-1), "toxic_blight_albedo.png")
    save_rgb(np.stack([vein * 145, vein * 245, vein * 42], axis=-1), "toxic_blight_emit.png")

    generate_extra_sfx()
    print("Masterpiece photorealistic PBR textures & audio OK.")


if __name__ == "__main__":
    main()
