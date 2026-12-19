"""Generate 8 crisp procedural 9-slice Dark Gothic Fantasy UI PNGs (numpy + zlib + struct)."""
import os
import struct
import zlib
import numpy as np

OUT_DIR = r"C:\Users\Damian\.gemini\antigravity\scratch\poop-may-cry\game\assets\textures\ui"
os.makedirs(OUT_DIR, exist_ok=True)


def write_png(path: str, rgba: np.ndarray) -> None:
    h, w, c = rgba.shape
    assert c == 4 and rgba.dtype == np.uint8
    raw = b"".join(b"\x00" + rgba[y].tobytes() for y in range(h))

    def chunk(tag: bytes, data: bytes) -> bytes:
        crc = zlib.crc32(tag + data) & 0xFFFFFFFF
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", crc)

    ihdr = struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(raw, 6)) + chunk(b"IEND", b"")
    with open(path, "wb") as f:
        f.write(png)


def fbm_noise(h: int, w: int, seed: int = 1) -> np.ndarray:
    rng = np.random.default_rng(seed)
    acc = np.zeros((h, w), dtype=np.float32)
    amp = 0.5
    for scale in (4, 8, 16, 32):
        gh, gw = max(2, h // scale), max(2, w // scale)
        grid = rng.random((gh, gw)).astype(np.float32)
        y_idx = np.linspace(0, gh - 1, h)
        x_idx = np.linspace(0, gw - 1, w)
        y0 = np.floor(y_idx).astype(int)
        x0 = np.floor(x_idx).astype(int)
        y1 = np.minimum(y0 + 1, gh - 1)
        x1 = np.minimum(x0 + 1, gw - 1)
        wy = (y_idx - y0)[:, None]
        wx = (x_idx - x0)[None, :]
        top = grid[y0][:, x0] * (1 - wx) + grid[y0][:, x1] * wx
        bot = grid[y1][:, x0] * (1 - wx) + grid[y1][:, x1] * wx
        acc += (top * (1 - wy) + bot * wy) * amp
        amp *= 0.5
    acc = (acc - acc.min()) / max(1e-5, acc.max() - acc.min())
    return acc


def clamp_u8(arr: np.ndarray) -> np.ndarray:
    return np.clip(arr, 0, 255).astype(np.uint8)


def make_panel(w: int, h: int, bg_rgb: tuple, border_rgb: tuple, inner_rgb: tuple, seed: int, spikes: bool = False) -> np.ndarray:
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    n = fbm_noise(h, w, seed)
    # Stone / obsidian weathered base + vignette
    cx, cy = (w - 1) * 0.5, (h - 1) * 0.5
    dist = np.sqrt(((xx - cx) / cx) ** 2 + ((yy - cy) / cy) ** 2)
    vig = np.clip(1.0 - dist * 0.34, 0.58, 1.0)
    tex_mod = 0.86 + n * 0.28

    rgba = np.zeros((h, w, 4), dtype=np.float32)
    for i in range(3):
        rgba[:, :, i] = bg_rgb[i] * tex_mod * vig
    rgba[:, :, 3] = 242.0

    # Distance to nearest edge
    dx = np.minimum(xx, w - 1 - xx)
    dy = np.minimum(yy, h - 1 - yy)
    de = np.minimum(dx, dy)

    # Outer dark chamfer border
    outer_dark = de < 3.0
    rgba[outer_dark, :3] = (10, 8, 10)
    rgba[outer_dark, 3] = 250.0

    # Primary engraved antique gold / crimson border (3..7px)
    b1 = (de >= 3.0) & (de < 7.0)
    bevel = 1.15 - np.abs(de - 4.8) * 0.12
    for i in range(3):
        rgba[b1, i] = np.clip(border_rgb[i] * bevel[b1] * (0.85 + n[b1] * 0.3), 0, 255)
    rgba[b1, 3] = 255.0

    # Dark recessed channel (7..10px)
    ch = (de >= 7.0) & (de < 10.5)
    rgba[ch, :3] = (14, 10, 12)
    rgba[ch, 3] = 252.0

    # Inner fine etched filigree line (10.5..12.5px)
    b2 = (de >= 10.5) & (de < 12.6)
    for i in range(3):
        rgba[b2, i] = inner_rgb[i] * (0.88 + n[b2] * 0.24)
    rgba[b2, 3] = 255.0

    # Subtle inner drop shadow (12.6..22px)
    sh = (de >= 12.6) & (de < 22.0)
    sh_f = 0.60 + 0.40 * ((de[sh] - 12.6) / 9.4)
    rgba[sh, :3] *= sh_f[:, None]

    # Ornate corner filigree brackets & brass rivets
    corner_box = (dx < 26.0) & (dy < 26.0)
    diag = np.abs(dx - dy)
    filigree = corner_box & (
        ((dx < 18.0) & (dy < 18.0) & (dx > 12.0) & (dy > 12.0))
        | ((dx + dy > 20.0) & (dx + dy < 24.0))
        | ((diag < 1.8) & (dx < 24.0) & (dx > 8.0))
    )
    for i in range(3):
        rgba[filigree, i] = min(255.0, border_rgb[i] * 1.18)

    # Brass corner rivets
    riv_d = np.sqrt((dx - 15.0) ** 2 + (dy - 15.0) ** 2)
    riv = riv_d < 3.4
    for i in range(3):
        rgba[riv, i] = np.minimum(255.0, border_rgb[i] * (1.28 - riv_d[riv] * 0.14))

    if spikes:
        # Gothic crimson spikes / notched diamond in middle of borders
        mid_x = np.abs(xx - cx)
        mid_y = np.abs(yy - cy)
        crest = ((mid_x < 10.0) & (dy < 13.0) & ((mid_x + np.abs(dy - 7.0)) < 7.5)) | (
            (mid_y < 10.0) & (dx < 13.0) & ((mid_y + np.abs(dx - 7.0)) < 7.5)
        )
        for i in range(3):
            rgba[crest, i] = min(255.0, border_rgb[i] * 1.25)

    # Cut tiny 2px rounded gothic corners transparent
    cut = (dx + dy) < 3.5
    rgba[cut, 3] = 0.0
    return clamp_u8(rgba)


def make_button(w: int, h: int, bg_top: tuple, bg_bot: tuple, border_rgb: tuple, seed: int, alpha_bg: float = 246.0) -> np.ndarray:
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    n = fbm_noise(h, w, seed)
    t = yy / max(1.0, h - 1.0)
    rgba = np.zeros((h, w, 4), dtype=np.float32)
    for i in range(3):
        base = bg_top[i] * (1.0 - t) + bg_bot[i] * t
        rgba[:, :, i] = base * (0.86 + n * 0.28)
    rgba[:, :, 3] = alpha_bg

    dx = np.minimum(xx, w - 1 - xx)
    dy = np.minimum(yy, h - 1 - yy)
    de = np.minimum(dx, dy)

    # Outer dark outline
    m0 = de < 1.8
    rgba[m0, :3] = (8, 6, 8)
    rgba[m0, 3] = 255.0

    # Beveled metallic rim
    m1 = (de >= 1.8) & (de < 4.5)
    top_hi = np.where(yy < h * 0.5, 1.18, 0.86)
    for i in range(3):
        rgba[m1, i] = np.clip(border_rgb[i] * top_hi[m1] * (0.88 + n[m1] * 0.24), 0, 255)
    rgba[m1, 3] = 255.0

    # Subtle inner hairline
    m2 = (de >= 6.0) & (de < 7.2)
    for i in range(3):
        rgba[m2, i] = border_rgb[i] * 0.65

    # Corner diamond studs
    stud = (np.abs(dx - 8.5) + np.abs(dy - 8.5)) < 3.2
    for i in range(3):
        rgba[stud, i] = min(255.0, border_rgb[i] * 1.25)

    # Gothic chamfered corners
    cut = (dx + dy) < 4.5
    rgba[cut, 3] = 0.0
    return clamp_u8(rgba)


def make_bar_frame(w: int, h: int) -> np.ndarray:
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    n = fbm_noise(h, w, 17)
    dx = np.minimum(xx, w - 1 - xx)
    dy = np.minimum(yy, h - 1 - yy)
    de = np.minimum(dx, dy)
    rgba = np.zeros((h, w, 4), dtype=np.float32)
    # Recessed dark trough
    rgba[:, :, 0] = 16.0 * (0.85 + n * 0.3)
    rgba[:, :, 1] = 12.0 * (0.85 + n * 0.3)
    rgba[:, :, 2] = 14.0 * (0.85 + n * 0.3)
    rgba[:, :, 3] = 235.0
    # Dark inner shadow at top
    sh = (dy >= 4.0) & (dy < 8.0)
    rgba[sh, :3] *= 0.52
    # Bronze engraved border
    rim = (de >= 1.2) & (de < 3.8)
    for i, val in enumerate((164, 128, 72)):
        rgba[rim, i] = val * (0.88 + n[rim] * 0.25)
    rgba[rim, 3] = 255.0
    out = de < 1.2
    rgba[out, :3] = (8, 6, 8)
    rgba[out, 3] = 255.0
    cut = (dx + dy) < 2.8
    rgba[cut, 3] = 0.0
    return clamp_u8(rgba)


def make_divider(w: int = 512, h: int = 24) -> np.ndarray:
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    cx, cy = (w - 1) * 0.5, (h - 1) * 0.5
    dist_c = np.abs(xx - cx)
    rgba = np.zeros((h, w, 4), dtype=np.float32)

    # Tapered antique-gold central line
    fade_x = np.clip(1.0 - (dist_c / cx) ** 1.6, 0.0, 1.0)
    line_y = np.abs(yy - cy)
    line_a = np.clip(1.0 - line_y / 1.9, 0.0, 1.0) * fade_x

    # Side filigree wings around center crest
    wing = (dist_c > 16.0) & (dist_c < 80.0) & (np.abs(line_y - 4.0 * np.sin((dist_c - 16.0) / 14.0)) < 1.3)
    line_a = np.maximum(line_a, wing.astype(np.float32) * 0.85)

    # Central diamond gothic crest
    diamond = (np.abs(xx - cx) / 12.0 + np.abs(yy - cy) / 9.0) <= 1.0
    diamond_in = (np.abs(xx - cx) / 6.0 + np.abs(yy - cy) / 4.5) <= 1.0
    # Flanking tiny diamonds
    d2 = ((np.abs(np.abs(xx - cx) - 24.0) / 5.0) + np.abs(yy - cy) / 4.0) <= 1.0

    gold = np.array([212.0, 168.0, 88.0], dtype=np.float32)
    crimson = np.array([150.0, 32.0, 30.0], dtype=np.float32)
    rgba[:, :, :3] = gold
    rgba[:, :, 3] = line_a * 240.0
    rgba[diamond, :3] = gold * 1.15
    rgba[diamond, 3] = 255.0
    rgba[diamond_in, :3] = crimson
    rgba[diamond_in, 3] = 255.0
    rgba[d2, :3] = gold * 1.10
    rgba[d2, 3] = 255.0
    return clamp_u8(rgba)


def main() -> None:
    write_png(os.path.join(OUT_DIR, "ui_panel_gothic.png"), make_panel(256, 256, (22, 18, 22), (176, 136, 74), (112, 82, 46), 11, False))
    write_png(os.path.join(OUT_DIR, "ui_panel_crimson.png"), make_panel(256, 256, (30, 12, 16), (192, 62, 52), (176, 134, 72), 23, True))
    write_png(os.path.join(OUT_DIR, "ui_btn_normal.png"), make_button(256, 64, (40, 32, 36), (22, 18, 22), (154, 118, 66), 31))
    write_png(os.path.join(OUT_DIR, "ui_btn_hover.png"), make_button(256, 64, (74, 42, 30), (38, 22, 18), (228, 178, 86), 37))
    write_png(os.path.join(OUT_DIR, "ui_btn_pressed.png"), make_button(256, 64, (24, 12, 14), (48, 18, 20), (198, 72, 54), 41))
    write_png(os.path.join(OUT_DIR, "ui_btn_disabled.png"), make_button(256, 64, (24, 22, 26), (16, 14, 18), (74, 66, 60), 47, 210.0))
    write_png(os.path.join(OUT_DIR, "ui_bar_frame.png"), make_bar_frame(256, 32))
    write_png(os.path.join(OUT_DIR, "ui_divider_ornate.png"), make_divider(512, 24))
    print("GOTHIC_UI_8_TEXTURES_OK")


if __name__ == "__main__":
    main()
