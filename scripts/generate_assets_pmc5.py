"""Generate realistic 1024x1024 PBR textures and intense DMC5-style combat audio for Poop May Cry 5."""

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


def fbm_noise(h: int, w: int, seed: int = 42, octaves: tuple[int, ...] = (4, 8, 16, 32, 64, 128)) -> np.ndarray:
    rng = np.random.default_rng(seed)
    acc = np.zeros((h, w), dtype=np.float32)
    weight = 1.0
    total_w = 0.0
    for grid in octaves:
        small = rng.random((grid, grid), dtype=np.float32)
        img = Image.fromarray((small * 255.0).astype(np.uint8)).resize((w, h), Image.Resampling.BICUBIC)
        acc += (np.asarray(img, dtype=np.float32) / 255.0) * weight
        total_w += weight
        weight *= 0.52
    return np.clip(acc / max(total_w, 1e-5), 0.0, 1.0)


def height_to_normal(height: np.ndarray, strength: float = 3.8) -> Image.Image:
    h = height.astype(np.float32)
    dx = (np.roll(h, -1, axis=1) - np.roll(h, 1, axis=1)) * 0.5 * strength
    dy = (np.roll(h, -1, axis=0) - np.roll(h, 1, axis=0)) * 0.5 * strength
    nx = -dx
    ny = -dy
    nz = np.ones_like(h)
    norm = np.sqrt(nx * nx + ny * ny + nz * nz) + 1e-6
    rgb = np.stack([
        np.clip((nx / norm * 0.5 + 0.5) * 255.0, 0, 255),
        np.clip((ny / norm * 0.5 + 0.5) * 255.0, 0, 255),
        np.clip((nz / norm * 0.5 + 0.5) * 255.0, 0, 255),
    ], axis=-1).astype(np.uint8)
    return Image.fromarray(rgb)


def save_rgb(arr: np.ndarray, name: str) -> None:
    Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8)).save(TEX_DIR / name)


def save_gray(arr: np.ndarray, name: str) -> None:
    Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8)).save(TEX_DIR / name)


def generate_textures() -> None:
    sz = 1024
    yy = np.linspace(0.0, 1.0, sz)[:, None]
    xx = np.linspace(0.0, 1.0, sz)[None, :]

    # 1. wet_cobble_albedo/normal/rough (1024x1024 dark wet gothic basalt + mud/poop mortar + rainwater puddles)
    n_c1 = fbm_noise(sz, sz, 101)
    n_c2 = fbm_noise(sz, sz, 102, (8, 16, 32, 64, 128))
    n_pud = fbm_noise(sz, sz, 103, (4, 8, 16))
    rng = np.random.default_rng(104)
    centers = []
    for py in np.linspace(0.05, 0.95, 10):
        for px in np.linspace(0.05, 0.95, 10):
            centers.append((px + rng.uniform(-0.028, 0.028), py + rng.uniform(-0.028, 0.028), rng.uniform(-10.0, 10.0)))
    d1 = np.full((sz, sz), 99.0, dtype=np.float32)
    d2 = np.full((sz, sz), 99.0, dtype=np.float32)
    stone_tint = np.zeros((sz, sz), dtype=np.float32)
    for cx, cy, tint in centers:
        dx = np.minimum(np.abs(xx - cx), 1.0 - np.abs(xx - cx))
        dy = np.minimum(np.abs(yy - cy), 1.0 - np.abs(yy - cy))
        dist = np.sqrt(dx * dx + dy * dy)
        m1 = dist < d1
        d2 = np.where(m1, d1, np.minimum(d2, dist))
        d1 = np.where(m1, dist, d1)
        stone_tint = np.where(m1, tint, stone_tint)
    stone_mask = np.clip((d2 - d1) * 34.0, 0.0, 1.0)
    puddle = np.clip((n_pud - 0.50) * 4.5, 0.0, 1.0)

    sr = 58.0 + stone_tint + (n_c2 - 0.5) * 26.0
    sg = 55.0 + stone_tint * 0.95 + (n_c2 - 0.5) * 24.0
    sb = 52.0 + stone_tint * 0.85 + (n_c2 - 0.5) * 22.0
    mr, mg, mb = 44.0 + n_c1 * 16.0, 31.0 + n_c1 * 11.0, 19.0 + n_c1 * 8.0
    rr = (mr * (1.0 - stone_mask) + sr * stone_mask) * (1.0 - puddle * 0.25)
    gg = (mg * (1.0 - stone_mask) + sg * stone_mask) * (1.0 - puddle * 0.25)
    bb = (mb * (1.0 - stone_mask) + sb * stone_mask) * (1.0 - puddle * 0.22)
    save_rgb(np.stack([rr, gg, bb], axis=-1), "wet_cobble_albedo.png")
    h_cob = stone_mask * (0.5 + n_c2 * 0.5) * (1.0 - puddle * 0.75)
    height_to_normal(h_cob, 4.8).save(TEX_DIR / "wet_cobble_normal.png")
    rough = (205.0 - stone_mask * 50.0 + n_c1 * 28.0) * (1.0 - puddle * 0.88) + 18.0 * puddle
    save_gray(rough, "wet_cobble_rough.png")

    # 2. gothic_stone_albedo/normal/rough (1024x1024 Red Grave cathedral stone)
    ng1 = fbm_noise(sz, sz, 201)
    ng2 = fbm_noise(sz, sz, 202, (8, 16, 32, 64, 128))
    row = np.floor(yy * 12.0)
    grout_y = np.abs(np.sin(yy * 12.0 * math.pi)) < 0.05
    grout_x = np.abs(np.sin((xx * 6.0 + (row % 2) * 0.5) * math.pi)) < 0.045
    grout = np.logical_or(grout_y, grout_x).astype(np.float32)
    streak = np.clip((fbm_noise(sz, sz, 203, (16, 32, 64)) - 0.52) * 3.0, 0.0, 1.0)
    gr = 74.0 + (ng1 - 0.5) * 28.0 + (ng2 - 0.5) * 16.0 - grout * 30.0 - streak * 18.0
    gg = 70.0 + (ng1 - 0.5) * 26.0 + (ng2 - 0.5) * 16.0 - grout * 28.0 - streak * 20.0
    gb = 66.0 + (ng1 - 0.5) * 22.0 + (ng2 - 0.5) * 14.0 - grout * 25.0 - streak * 22.0
    save_rgb(np.stack([gr, gg, gb], axis=-1), "gothic_stone_albedo.png")
    height_to_normal((1.0 - grout) * (0.4 + ng2 * 0.6), 4.4).save(TEX_DIR / "gothic_stone_normal.png")
    save_gray(175.0 + grout * 55.0 - streak * 60.0 + ng1 * 30.0, "gothic_stone_rough.png")

    # 3. poop_blade_albedo/normal/rough/emit (1024x1024 obsidian-bronze organic steel + glowing amber veins)
    nb1 = fbm_noise(sz, sz, 301)
    nb2 = fbm_noise(sz, sz, 302, (8, 16, 32, 64, 128))
    vein = np.clip(1.0 - np.abs(nb1 - 0.5) * 16.0, 0.0, 1.0) ** 1.5
    br = 68.0 + (nb2 - 0.5) * 34.0 + vein * 135.0
    bg = 44.0 + (nb2 - 0.5) * 24.0 + vein * 72.0
    bb = 24.0 + (nb2 - 0.5) * 14.0 + vein * 14.0
    save_rgb(np.stack([br, bg, bb], axis=-1), "poop_blade_albedo.png")
    height_to_normal(nb2 * 0.7 + vein * 0.3, 4.2).save(TEX_DIR / "poop_blade_normal.png")
    save_gray(105.0 + nb2 * 60.0 - vein * 55.0, "poop_blade_rough.png")
    er = vein * 255.0
    eg = vein * 145.0
    eb = vein * 28.0
    save_rgb(np.stack([er, eg, eb], axis=-1), "poop_blade_emit.png")

    # 4. coat_leather_albedo/normal/rough (1024x1024 realistic Dante crimson-brown leather grain)
    nl1 = fbm_noise(sz, sz, 401, (16, 32, 64, 128))
    nl2 = fbm_noise(sz, sz, 402, (4, 8, 16))
    crease = np.clip(1.0 - np.abs(nl2 - 0.5) * 12.0, 0.0, 1.0)
    lr = 92.0 + (nl1 - 0.5) * 24.0 - crease * 24.0
    lg = 28.0 + (nl1 - 0.5) * 14.0 - crease * 12.0
    lb = 24.0 + (nl1 - 0.5) * 12.0 - crease * 10.0
    save_rgb(np.stack([lr, lg, lb], axis=-1), "coat_leather_albedo.png")
    height_to_normal(nl1 * 0.65 - crease * 0.35, 3.6).save(TEX_DIR / "coat_leather_normal.png")
    save_gray(118.0 + nl1 * 48.0 - crease * 30.0, "coat_leather_rough.png")

    # 5. porcelain_demon_albedo/normal/rough (1024x1024 battle-cracked glossy demonic porcelain)
    np1 = fbm_noise(sz, sz, 501)
    pr = 196.0 + (np1 - 0.5) * 28.0
    pg = 188.0 + (np1 - 0.5) * 26.0
    pb = 170.0 + (np1 - 0.5) * 24.0
    img_p = Image.fromarray(np.clip(np.stack([pr, pg, pb], axis=-1), 0, 255).astype(np.uint8)).convert("RGBA")
    ov = Image.new("RGBA", (sz, sz), (0, 0, 0, 0))
    od = ImageDraw.Draw(ov)
    py_rng = random.Random(502)
    for _ in range(42):
        x0, y0 = py_rng.randint(0, sz), py_rng.randint(0, sz)
        od.line([(x0, y0), (x0 + py_rng.randint(-18, 18), y0 + py_rng.randint(40, 180))], fill=(72, 48, 22, 130), width=py_rng.randint(4, 14))
    for _ in range(28):
        cx, cy = py_rng.randint(10, sz - 10), py_rng.randint(10, sz - 10)
        pts = [(cx, cy)]
        for _s in range(7):
            cx += py_rng.randint(-42, 42)
            cy += py_rng.randint(-42, 42)
            pts.append((cx, cy))
        od.line(pts, fill=(30, 24, 20, 220), width=2)
    ov = ov.filter(ImageFilter.GaussianBlur(radius=0.8))
    Image.alpha_composite(img_p, ov).convert("RGB").save(TEX_DIR / "porcelain_demon_albedo.png")
    ov_a = np.asarray(ov.split()[3], dtype=np.float32) / 255.0
    height_to_normal(np1 * 0.45 - ov_a * 0.55, 3.6).save(TEX_DIR / "porcelain_demon_normal.png")
    save_gray(65.0 + ov_a * 110.0 + np1 * 35.0, "porcelain_demon_rough.png")

    # 6. muscle_flesh_albedo/normal (1024x1024 striated dark sinewy muscle fibers)
    nm1 = fbm_noise(sz, sz, 601, (8, 16, 32, 64, 128))
    striation = np.sin((yy * 46.0 + nm1 * 4.0) * math.pi) * 0.5 + 0.5
    mr = 118.0 + striation * 34.0 + (nm1 - 0.5) * 26.0
    mg = 52.0 + striation * 16.0 + (nm1 - 0.5) * 14.0
    mb = 46.0 + striation * 14.0 + (nm1 - 0.5) * 14.0
    save_rgb(np.stack([mr, mg, mb], axis=-1), "muscle_flesh_albedo.png")
    height_to_normal(striation * 0.55 + nm1 * 0.45, 4.4).save(TEX_DIR / "muscle_flesh_normal.png")

    # 7. bronze_ornate_albedo/normal (1024x1024 tarnished gothic bronze)
    nbr1 = fbm_noise(sz, sz, 701)
    nbr2 = fbm_noise(sz, sz, 702, (16, 32, 64, 128))
    orn = np.sin(xx * 24.0 * math.pi) * np.sin(yy * 24.0 * math.pi) * 0.5 + 0.5
    br_r = 142.0 + (nbr1 - 0.5) * 32.0 + (nbr2 - 0.5) * 20.0 + orn * 16.0
    br_g = 108.0 + (nbr1 - 0.5) * 26.0 + (nbr2 - 0.5) * 16.0 + orn * 12.0
    br_b = 56.0 + (nbr1 - 0.5) * 18.0 + orn * 6.0
    save_rgb(np.stack([br_r, br_g, br_b], axis=-1), "bronze_ornate_albedo.png")
    height_to_normal(nbr1 * 0.4 + nbr2 * 0.4 + orn * 0.2, 3.8).save(TEX_DIR / "bronze_ornate_normal.png")

    # 8. icon.png (512x512)
    ib = fbm_noise(512, 512, 801)
    icon = Image.fromarray(np.clip(np.stack([32 + ib * 35, 16 + ib * 18, 18 + ib * 14], axis=-1), 0, 255).astype(np.uint8)).convert("RGBA")
    idraw = ImageDraw.Draw(icon)
    idraw.rounded_rectangle([14, 14, 498, 498], radius=72, outline=(228, 162, 54, 255), width=14)
    idraw.ellipse([86, 86, 426, 426], outline=(186, 48, 36, 230), width=10, fill=(38, 18, 16, 210))
    idraw.polygon([(256, 60), (298, 140), (282, 348), (230, 348), (214, 140)], fill=(142, 86, 36, 255), outline=(255, 206, 82, 255))
    idraw.rectangle([182, 342, 330, 368], fill=(198, 146, 54, 255), outline=(28, 18, 12, 255), width=4)
    idraw.rectangle([240, 368, 272, 446], fill=(94, 48, 24, 255), outline=(28, 18, 12, 255), width=4)
    icon.convert("RGB").save(TEX_DIR / "icon.png")


def save_wav(filename: str, samples: np.ndarray, peak: float = 0.85) -> None:
    arr = np.asarray(samples, dtype=np.float32)
    m = float(np.max(np.abs(arr)))
    if m > 1e-6:
        arr = arr / m * peak
    pcm = np.clip(arr * 32767.0, -32767, 32767).astype(np.int16)
    with wave.open(str(AUDIO_DIR / filename), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm.tobytes())


def generate_audio() -> None:
    rng = np.random.default_rng(900)

    # 1. bgm_dmc_combat.wav (16s driving dark industrial-rock/synth-bass loop in D minor)
    dur = 16.0
    n = int(SR * dur)
    t = np.linspace(0.0, dur, n, endpoint=False)
    # 128 BPM -> 32 beats in 15s; use 120 BPM -> 32 beats in 16.0s!
    beat_pos = (t * 2.0) % 1.0 # 2 beats per sec = 120 BPM
    bar_idx = np.floor(t * 0.5).astype(int) % 4
    roots = np.array([73.42, 73.42, 87.31, 65.41]) # D2, D2, F2, C2
    freq_bass = roots[bar_idx]
    saw_bass = (2.0 * ((t * freq_bass) % 1.0) - 1.0) * (0.4 + 0.6 * np.exp(-beat_pos * 5.0))
    kick = np.sin(2.0 * math.pi * (110.0 * np.exp(-beat_pos * 18.0) + 42.0) * beat_pos) * np.exp(-beat_pos * 10.0)
    snare_pos = ((t * 2.0 + 0.5) % 1.0)
    snare = np.convolve(rng.normal(0, 0.5, n), np.ones(6) / 6.0, mode="same") * np.exp(-snare_pos * 18.0) * ((np.floor(t * 2.0) % 2) == 1)
    pad = 0.25 * np.sin(2.0 * math.pi * 146.83 * t) + 0.18 * np.sin(2.0 * math.pi * 220.0 * t)
    save_wav("bgm_dmc_combat.wav", saw_bass * 0.35 + kick * 0.55 + snare * 0.35 + pad * 0.35, peak=0.40)

    def swoosh(f0: float, f1: float, d: float, bite: float = 0.5) -> np.ndarray:
        tt = np.linspace(0.0, d, int(SR * d), endpoint=False)
        air = np.convolve(rng.normal(0, 1, len(tt)), np.ones(6) / 6.0, mode="same") * np.sin(math.pi * tt / d)
        tone = np.sin(np.cumsum(2.0 * math.pi * (f0 - (f0 - f1) * (tt / d)) / SR)) * np.exp(-tt * 11.0)
        return air * (1.0 - bite) + tone * bite

    save_wav("sfx_slash_light_1.wav", swoosh(620, 150, 0.16, 0.45), 0.82)
    save_wav("sfx_slash_light_2.wav", swoosh(760, 180, 0.16, 0.45), 0.82)
    save_wav("sfx_slash_spin.wav", swoosh(840, 140, 0.26, 0.55), 0.86)
    save_wav("sfx_slash_heavy.wav", swoosh(440, 70, 0.32, 0.70), 0.90)
    save_wav("sfx_stinger.wav", swoosh(980, 220, 0.22, 0.65), 0.88)
    save_wav("sfx_million_stab.wav", swoosh(900, 320, 0.11, 0.60), 0.80)
    save_wav("sfx_launcher.wav", swoosh(220, 780, 0.26, 0.65), 0.86)
    save_wav("sfx_helm_breaker.wav", swoosh(560, 58, 0.38, 0.75), 0.92)
    save_wav("sfx_drive_wave.wav", swoosh(480, 120, 0.36, 0.72), 0.88)
    save_wav("sfx_round_trip.wav", swoosh(700, 340, 0.30, 0.55), 0.82)

    # sfx_judgment_cut.wav (Vergil dimensional razor chime + glass shatter)
    d = 0.55
    tt = np.linspace(0.0, d, int(SR * d), endpoint=False)
    jc = (
        np.sin(2.0 * math.pi * 1180.0 * tt) * np.exp(-tt * 8.0)
        + np.sin(2.0 * math.pi * 1760.0 * tt) * np.exp(-tt * 10.0)
        + np.sin(2.0 * math.pi * 240.0 * np.exp(-tt * 12.0) * tt) * np.exp(-tt * 6.0)
    )
    save_wav("sfx_judgment_cut.wav", jc + rng.normal(0, 0.25, len(tt)) * np.exp(-tt * 16.0), 0.90)

    save_wav("sfx_poop_gun.wav", swoosh(420, 110, 0.14, 0.65), 0.80)
    save_wav("sfx_trickster_dash.wav", swoosh(520, 220, 0.18, 0.25), 0.76)

    d = 0.45
    tt = np.linspace(0.0, d, int(SR * d), endpoint=False)
    pd = np.sin(2.0 * math.pi * (420.0 * np.exp(-tt * 9.0) + 60.0) * tt) * np.exp(-tt * 5.0) + np.sin(2.0 * math.pi * 1046.5 * tt) * np.exp(-tt * 7.0)
    save_wav("sfx_perfect_dodge.wav", pd, 0.88)

    d = 0.75
    tt = np.linspace(0.0, d, int(SR * d), endpoint=False)
    dt_s = np.sin(np.cumsum(2.0 * math.pi * (120.0 + 420.0 * (tt / d)) / SR)) * np.exp(-tt * 2.8)
    save_wav("sfx_devil_trigger.wav", dt_s + rng.normal(0, 0.25, len(tt)) * np.exp(-tt * 4.0), 0.90)

    d = 0.22
    tt = np.linspace(0.0, d, int(SR * d), endpoint=False)
    hit = np.sin(np.cumsum(2.0 * math.pi * (240.0 * np.exp(-tt * 18.0) + 65.0) / SR)) * np.exp(-tt * 14.0) + np.sin(2.0 * math.pi * 1640.0 * tt) * np.exp(-tt * 30.0)
    save_wav("sfx_hit_heavy.wav", hit, 0.88)

    def chord(freqs: list[float], dur_s: float = 0.7, decay: float = 4.0) -> np.ndarray:
        tc = np.linspace(0.0, dur_s, int(SR * dur_s), endpoint=False)
        sig = np.zeros_like(tc)
        for i, fr in enumerate(freqs):
            st = i * 0.05
            dt = np.maximum(0.0, tc - st)
            sig += (tc >= st) * np.sin(2.0 * math.pi * fr * dt) * np.exp(-dt * decay)
        return sig

    save_wav("sfx_rank_s.wav", chord([440.0, 554.37, 659.25, 880.0], 0.85, 3.6), 0.90)
    save_wav("sfx_orb_pickup.wav", chord([587.33, 880.0], 0.28, 10.0), 0.74)

    d = 0.95
    tt = np.linspace(0.0, d, int(SR * d), endpoint=False)
    roar = (np.sin(2.0 * math.pi * (105.0 - 35.0 * (tt / d)) * tt) + 0.6 * np.sin(2.0 * math.pi * 155.0 * tt)) * np.sin(math.pi * tt / d)
    save_wav("sfx_enemy_roar.wav", roar + rng.normal(0, 0.35, len(tt)) * np.sin(math.pi * tt / d), 0.88)


def main() -> None:
    generate_textures()
    generate_audio()
    texs = sorted(TEX_DIR.glob("*.png"))
    auds = sorted(AUDIO_DIR.glob("*.wav"))
    print(f"Generated {len(texs)} textures and {len(auds)} audio files.")
    for f in texs + auds:
        assert f.stat().st_size > 0, f"Empty file: {f}"


if __name__ == "__main__":
    main()
