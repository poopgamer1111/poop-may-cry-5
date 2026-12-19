import math
import wave
from pathlib import Path
import numpy as np
from scipy.signal import butter, sosfilt

SR = 44100
OUT_DIR = Path(r"C:\Users\Damian\.gemini\antigravity\scratch\poop-may-cry\game\assets\audio")
OUT_DIR.mkdir(parents=True, exist_ok=True)
RNG = np.random.default_rng(4242)


def bp(sig: np.ndarray, lo: float, hi: float, order: int = 3) -> np.ndarray:
    nyq = SR * 0.5
    lo_n = max(1e-4, min(0.95, lo / nyq))
    hi_n = max(lo_n + 1e-4, min(0.98, hi / nyq))
    sos = butter(order, [lo_n, hi_n], btype="bandpass", output="sos")
    return sosfilt(sos, sig)


def lp(sig: np.ndarray, cutoff: float, order: int = 3) -> np.ndarray:
    sos = butter(order, max(1e-4, min(0.98, cutoff / (SR * 0.5))), btype="lowpass", output="sos")
    return sosfilt(sos, sig)


def hp(sig: np.ndarray, cutoff: float, order: int = 3) -> np.ndarray:
    sos = butter(order, max(1e-4, min(0.98, cutoff / (SR * 0.5))), btype="highpass", output="sos")
    return sosfilt(sos, sig)


def swept_noise(dur: float, f_start: float, f_end: float, bw: float = 0.45) -> np.ndarray:
    n = int(SR * dur)
    src = RNG.standard_normal(n).astype(np.float64)
    chunks = 10
    out = np.zeros(n, dtype=np.float64)
    step = n // chunks
    for i in range(chunks):
        s0 = max(0, i * step - 256)
        s1 = min(n, (i + 1) * step + 256)
        if s1 <= s0:
            continue
        u = i / max(1, chunks - 1)
        fc = f_start * ((f_end / max(20.0, f_start)) ** u)
        seg = bp(src[s0:s1], max(60.0, fc * (1.0 - bw)), min(SR * 0.46, fc * (1.0 + bw)), 2)
        win = np.hanning(len(seg))
        out[s0:s1] += seg * win
    return out


def mini_reverb(sig: np.ndarray, mix: float = 0.22) -> np.ndarray:
    delays_ms = [17.0, 29.0, 43.0, 61.0]
    gains = [0.46, 0.36, 0.26, 0.18]
    wet = np.zeros_like(sig)
    for dms, g in zip(delays_ms, gains):
        d = int(SR * dms / 1000.0)
        if d < len(sig):
            wet[d:] += sig[:-d] * g
    wet = lp(wet, 5200.0, 2)
    return sig * (1.0 - mix * 0.5) + wet * mix


def env_ad(dur: float, attack: float = 0.008, decay_k: float = 8.0) -> np.ndarray:
    n = int(SR * dur)
    t = np.linspace(0.0, dur, n, endpoint=False)
    att = np.clip(t / max(0.001, attack), 0.0, 1.0)
    dec = np.exp(-np.maximum(0.0, t - attack) * decay_k)
    return att * dec


def chirp(dur: float, f0: float, f1: float) -> np.ndarray:
    n = int(SR * dur)
    t = np.linspace(0.0, dur, n, endpoint=False)
    freq = f0 * ((f1 / max(1.0, f0)) ** (t / max(1e-4, dur)))
    return np.sin(np.cumsum(2.0 * math.pi * freq / SR))


def save_wav(name: str, sig: np.ndarray, peak: float = 0.92, sat: float = 1.35) -> None:
    sig = np.nan_to_num(sig, nan=0.0, posinf=0.0, neginf=0.0)
    mx = float(np.max(np.abs(sig)))
    if mx > 1e-6:
        sig = sig / mx
    sig = np.tanh(sig * sat) / math.tanh(sat) * peak
    # Tiny fade-out to guarantee zero clicks
    fade_n = min(len(sig) // 8, int(SR * 0.006))
    if fade_n > 2:
        sig[-fade_n:] *= np.linspace(1.0, 0.0, fade_n)
    pcm = np.clip(sig * 32767.0, -32767, 32767).astype(np.int16)
    with wave.open(str(OUT_DIR / name), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm.tobytes())


def make_combo_swing(idx: int) -> np.ndarray:
    dur = [0.22, 0.24, 0.28, 0.32, 0.44][idx - 1]
    t = np.linspace(0.0, dur, int(SR * dur), endpoint=False)
    f_hi = [2800, 3200, 3600, 2600, 4200][idx - 1]
    f_lo = [520, 440, 360, 250, 160][idx - 1]
    whoosh = swept_noise(dur, f_hi, f_lo, 0.52) * np.sin(math.pi * t / dur) ** 0.85
    steel_f = [1480, 1720, 1980, 1240, 880][idx - 1]
    steel = (np.sin(2 * math.pi * steel_f * t) + 0.45 * np.sin(2 * math.pi * steel_f * 1.51 * t)) * env_ad(dur, 0.015, 16.0 - idx * 1.5)
    punch = chirp(dur, 170 + idx * 18, 52 - idx * 4) * env_ad(dur, 0.006, 15.0 - idx * 1.8) * (0.28 + idx * 0.14)
    if idx == 5:
        shimmer = bp(RNG.standard_normal(len(t)), 3200, 9500, 2) * env_ad(dur, 0.012, 9.0) * 0.45
        sig = whoosh * 0.95 + steel * 0.40 + punch * 0.85 + shimmer
    else:
        sig = whoosh * 0.90 + steel * (0.24 + idx * 0.04) + punch
    return mini_reverb(sig, 0.18 + idx * 0.03)


def make_impact(kind: str) -> np.ndarray:
    if kind == "light":
        dur = 0.20
        t = np.linspace(0.0, dur, int(SR * dur), endpoint=False)
        thump = chirp(dur, 195, 58) * env_ad(dur, 0.003, 24.0) * 0.95
        crunch = bp(RNG.standard_normal(len(t)), 700, 4200, 2) * env_ad(dur, 0.002, 28.0) * 0.72
        snap = hp(RNG.standard_normal(len(t)), 3800, 2) * env_ad(dur, 0.001, 45.0) * 0.45
        return mini_reverb(thump + crunch + snap, 0.15)
    elif kind == "heavy":
        dur = 0.38
        t = np.linspace(0.0, dur, int(SR * dur), endpoint=False)
        sub = chirp(dur, 145, 38) * env_ad(dur, 0.004, 10.5) * 1.35
        body = bp(RNG.standard_normal(len(t)), 280, 2400, 2) * env_ad(dur, 0.003, 14.0) * 0.85
        metal = (np.sin(2 * math.pi * 620 * t) * 0.35 + np.sin(2 * math.pi * 980 * t) * 0.22) * env_ad(dur, 0.002, 18.0)
        return mini_reverb(sub + body + metal, 0.28)
    else:  # crit / porcelain shatter!
        dur = 0.56
        t = np.linspace(0.0, dur, int(SR * dur), endpoint=False)
        sub = chirp(dur, 210, 34) * env_ad(dur, 0.003, 7.5) * 1.4
        crack = hp(RNG.standard_normal(len(t)), 2600, 2) * env_ad(dur, 0.001, 22.0) * 0.95
        shards = np.zeros_like(t)
        for sf, dly in [(2840, 0.0), (3620, 0.018), (4410, 0.036), (5120, 0.055), (3190, 0.082)]:
            m = t >= dly
            shards[m] += np.sin(2 * math.pi * sf * (t[m] - dly)) * np.exp(-(t[m] - dly) * 26.0) * 0.22
        return mini_reverb(sub + crack + shards, 0.36)


def make_coin_clink(bright: float = 1.0) -> np.ndarray:
    dur = 0.36
    t = np.linspace(0.0, dur, int(SR * dur), endpoint=False)
    sig = np.zeros_like(t)
    notes = [(2093.0 * bright, 0.0), (2637.0 * bright, 0.048), (3520.0 * bright, 0.095)]
    for f, t0 in notes:
        m = t >= t0
        dt = t[m] - t0
        sig[m] += (np.sin(2 * math.pi * f * dt) + 0.35 * np.sin(2 * math.pi * f * 2.02 * dt)) * np.exp(-dt * 14.0) * (1.0 - np.exp(-dt * 300.0))
    return mini_reverb(sig, 0.24)


def make_bgm_combat() -> np.ndarray:
    # 128 BPM dark gothic action rock/metal loop (8 bars = 15.0 seconds)
    bpm = 128.0
    beat = 60.0 / bpm
    dur = beat * 32.0
    n = int(SR * dur)
    t = np.linspace(0.0, dur, n, endpoint=False)
    mix = np.zeros(n, dtype=np.float64)

    # Kick drum on every 4-on-floor + syncopated double-kicks
    kicks = [i * beat for i in range(32)] + [7.5 * beat, 15.5 * beat, 23.5 * beat, 31.5 * beat]
    for kt in kicks:
        i0 = int(kt * SR)
        ln = int(0.18 * SR)
        if i0 + ln < n:
            dt = np.linspace(0.0, 0.18, ln, endpoint=False)
            mix[i0:i0 + ln] += np.sin(np.cumsum(2 * math.pi * (135 * np.exp(-dt * 26) + 42) / SR)) * np.exp(-dt * 16) * 0.65

    # Snare on 2 and 4
    for s in range(1, 32, 2):
        i0 = int(s * beat * SR)
        ln = int(0.16 * SR)
        if i0 + ln < n:
            dt = np.linspace(0.0, 0.16, ln, endpoint=False)
            sn = bp(RNG.standard_normal(ln), 900, 5200, 2) * np.exp(-dt * 20) * 0.42
            sn_t = np.sin(2 * math.pi * 190 * dt) * np.exp(-dt * 28) * 0.22
            mix[i0:i0 + ln] += sn + sn_t

    # Driving distorted bass/guitar power-chord riff (D minor gothic progression)
    prog = [73.42, 73.42, 58.27, 65.41, 73.42, 87.31, 65.41, 55.00]
    for b_idx in range(32):
        root = prog[(b_idx // 4) % len(prog)]
        for sub in [0.0, 0.5]:
            i0 = int((b_idx + sub) * beat * SR)
            ln = int(beat * 0.48 * SR)
            if i0 + ln < n:
                dt = np.linspace(0.0, beat * 0.48, ln, endpoint=False)
                saw = (2 * ((root * dt) % 1.0) - 1.0) + 0.7 * (2 * ((root * 1.498 * dt) % 1.0) - 1.0)
                palm = 0.65 if sub == 0.5 else 0.95
                mix[i0:i0 + ln] += np.tanh(saw * 2.4) * np.exp(-dt * 4.5) * 0.20 * palm

    # Gothic synth choir / arpeggio lead in D minor
    arp = [293.66, 349.23, 440.0, 523.25, 440.0, 349.23, 329.63, 293.66]
    for i in range(64):
        i0 = int((i * beat * 0.5) * SR)
        ln = int(beat * 0.46 * SR)
        if i0 + ln < n:
            dt = np.linspace(0.0, beat * 0.46, ln, endpoint=False)
            f = arp[i % len(arp)] * (1.0 if i < 32 else 1.12246 if i % 8 == 3 else 1.0)
            lead = (np.sin(2 * math.pi * f * dt) + 0.35 * np.sin(2 * math.pi * f * 2 * dt)) * np.exp(-dt * 5.2)
            mix[i0:i0 + ln] += lead * 0.14

    return lp(mini_reverb(mix, 0.20), 9500.0, 2)


def make_bgm_hub() -> np.ndarray:
    # Calm 84 BPM dark sanctuary organ & harp loop (11.4 seconds)
    dur = 12.0
    n = int(SR * dur)
    t = np.linspace(0.0, dur, n, endpoint=False)
    mix = np.zeros(n, dtype=np.float64)
    chords = [
        [146.83, 220.00, 261.63, 349.23],  # Dm7
        [116.54, 174.61, 220.00, 293.66],  # Bbmaj7
        [130.81, 196.00, 246.94, 329.63],  # Cmaj7
        [110.00, 164.81, 220.00, 261.63],  # Am
    ]
    c_len = dur / 4.0
    for ci, ch in enumerate(chords):
        i0 = int(ci * c_len * SR)
        ln = int(c_len * SR)
        dt = np.linspace(0.0, c_len, ln, endpoint=False)
        env = np.sin(math.pi * dt / c_len) ** 0.55
        pad = np.zeros(ln)
        for f in ch:
            pad += (np.sin(2 * math.pi * f * dt) + 0.3 * np.sin(2 * math.pi * f * 2.0 * dt) + 0.1 * np.sin(2 * math.pi * f * 0.5 * dt)) * 0.14
        mix[i0:i0 + ln] += pad * env
        for hi, f in enumerate(ch):
            hs = i0 + int(hi * 0.52 * SR)
            hl = min(n - hs, int(1.6 * SR))
            if hl > 10:
                ht = np.linspace(0.0, hl / SR, hl, endpoint=False)
                mix[hs:hs + hl] += np.sin(2 * math.pi * f * 2.0 * ht) * np.exp(-ht * 2.6) * 0.12
    return lp(mini_reverb(mix, 0.34), 4800.0, 2)


def main() -> None:
    # 5 escalating combo swooshes
    for i in range(1, 6):
        save_wav(f"sfx_combo_{i}.wav", make_combo_swing(i), 0.90)

    # Juicy layered hits
    save_wav("sfx_hit_light.wav", make_impact("light"), 0.88)
    save_wav("sfx_hit_heavy.wav", make_impact("heavy"), 0.94)
    save_wav("sfx_hit_crit.wav", make_impact("crit"), 0.96)

    # Core weapon & combat slashes (rebuilt cleanly!)
    save_wav("sfx_slash_light_1.wav", make_combo_swing(1), 0.88)
    save_wav("sfx_slash_light_2.wav", make_combo_swing(2), 0.90)
    save_wav("sfx_slash_spin.wav", swept_noise(0.40, 2400, 420, 0.58) * 1.1 + chirp(0.40, 320, 95) * env_ad(0.40, 0.01, 6.0) * 0.45, 0.90)
    c4 = make_combo_swing(4)
    ih = make_impact("heavy")
    n_sh = max(len(c4), len(ih))
    sh_mix = np.zeros(n_sh, dtype=np.float64)
    sh_mix[:len(c4)] += c4
    sh_mix[:len(ih)] += ih * 0.45
    save_wav("sfx_slash_heavy.wav", sh_mix, 0.94)
    save_wav("sfx_launcher.wav", swept_noise(0.32, 340, 3800, 0.48) + chirp(0.32, 160, 620) * env_ad(0.32, 0.01, 7.0) * 0.65, 0.90)
    save_wav("sfx_stinger.wav", swept_noise(0.28, 3600, 900, 0.45) + chirp(0.28, 920, 140) * env_ad(0.28, 0.004, 11.0) * 0.72, 0.92)
    save_wav("sfx_million_stab.wav", np.concatenate([make_combo_swing((i % 3) + 1)[:int(SR * 0.085)] for i in range(6)]), 0.88)
    save_wav("sfx_helm_breaker.wav", mini_reverb(chirp(0.60, 420, 34) * env_ad(0.60, 0.005, 5.2) * 1.35 + bp(RNG.standard_normal(int(SR * 0.60)), 180, 2200, 2) * env_ad(0.60, 0.004, 7.0), 0.35), 0.96)

    # Skills
    save_wav("sfx_drive_wave.wav", mini_reverb(swept_noise(0.46, 3200, 260, 0.6) + chirp(0.46, 520, 72) * env_ad(0.46, 0.01, 6.5) * 0.75, 0.32), 0.92)
    save_wav("sfx_round_trip.wav", mini_reverb(swept_noise(0.55, 1400, 2800, 0.5) * (0.65 + 0.35 * np.sin(2 * math.pi * 11 * np.linspace(0, 0.55, int(SR * 0.55)))), 0.28), 0.88)
    jc_t = np.linspace(0.0, 0.62, int(SR * 0.62), endpoint=False)
    jc = (hp(RNG.standard_normal(len(jc_t)), 3400, 2) * env_ad(0.62, 0.002, 11.0) + np.sin(2 * math.pi * 2480 * jc_t) * env_ad(0.62, 0.002, 9.0) * 0.45 + chirp(0.62, 1100, 58) * env_ad(0.62, 0.01, 5.8) * 0.85)
    save_wav("sfx_judgment_cut.wav", mini_reverb(jc, 0.40), 0.95)
    save_wav("sfx_stink_revolver.wav", mini_reverb(swept_noise(0.52, 480, 3200, 0.6) * (0.55 + 0.45 * np.sin(2 * math.pi * 15 * np.linspace(0, 0.52, int(SR * 0.52)))), 0.30), 0.90)
    save_wav("sfx_meteor.wav", mini_reverb(chirp(0.65, 290, 36) * env_ad(0.65, 0.006, 4.8) * 1.4 + lp(RNG.standard_normal(int(SR * 0.65)), 900, 2) * env_ad(0.65, 0.01, 5.2), 0.38), 0.95)
    save_wav("sfx_poop_gun.wav", chirp(0.18, 420, 75) * env_ad(0.18, 0.003, 18.0) + bp(RNG.standard_normal(int(SR * 0.18)), 300, 1400, 2) * env_ad(0.18, 0.002, 22.0) * 0.8, 0.86)

    # Dodge / Parry / Guard / DT / Switch
    save_wav("sfx_trickster_dash.wav", swept_noise(0.22, 4200, 520, 0.55) * env_ad(0.22, 0.01, 10.0), 0.82)
    save_wav("sfx_perfect_dodge.wav", mini_reverb(chirp(0.38, 680, 1620) * env_ad(0.38, 0.006, 7.0) + hp(RNG.standard_normal(int(SR * 0.38)), 4200, 2) * env_ad(0.38, 0.005, 11.0) * 0.4, 0.32), 0.88)
    dt_t = np.linspace(0.0, 0.82, int(SR * 0.82), endpoint=False)
    save_wav("sfx_devil_trigger.wav", mini_reverb(chirp(0.82, 85, 420) * env_ad(0.82, 0.03, 3.0) * 0.9 + np.tanh(chirp(0.82, 120, 52) * 3.0) * env_ad(0.82, 0.01, 3.2) * 0.85, 0.40), 0.96)
    p_t = np.linspace(0.0, 0.44, int(SR * 0.44), endpoint=False)
    ring_parry = (np.sin(2 * math.pi * 1175 * p_t) + 0.6 * np.sin(2 * math.pi * 2349 * p_t) + 0.4 * np.sin(2 * math.pi * 3520 * p_t)) * env_ad(0.44, 0.002, 7.8)
    ih_p = make_impact("heavy")
    rp_mix = ring_parry.copy()
    rp_mix[:min(len(rp_mix), len(ih_p))] += ih_p[:min(len(rp_mix), len(ih_p))] * 0.42
    save_wav("sfx_parry.wav", mini_reverb(rp_mix, 0.35), 0.94)
    save_wav("sfx_deflect.wav", mini_reverb((np.sin(2 * math.pi * 1865 * p_t) + 0.5 * np.sin(2 * math.pi * 3136 * p_t)) * env_ad(0.44, 0.002, 11.0), 0.28), 0.86)
    save_wav("sfx_poise_break.wav", make_impact("crit"), 0.96)
    save_wav("sfx_royal_release.wav", mini_reverb(make_impact("crit") + chirp(0.56, 480, 48) * env_ad(0.56, 0.005, 4.5) * 0.9, 0.42), 0.96)
    sw_t = np.linspace(0.0, 0.16, int(SR * 0.16), endpoint=False)
    save_wav("sfx_weapon_switch.wav", (np.sin(2 * math.pi * 1420 * sw_t) + 0.5 * np.sin(2 * math.pi * 2840 * sw_t)) * env_ad(0.16, 0.002, 24.0) + hp(RNG.standard_normal(len(sw_t)), 3600, 2) * env_ad(0.16, 0.001, 32.0) * 0.5, 0.84)

    # Taunt / Rank S / Victory
    tn_t = np.linspace(0.0, 0.46, int(SR * 0.46), endpoint=False)
    save_wav("sfx_taunt.wav", mini_reverb(chirp(0.46, 220, 440) * env_ad(0.46, 0.02, 6.0), 0.25), 0.82)
    rs_t = np.linspace(0.0, 0.78, int(SR * 0.78), endpoint=False)
    rs = sum(np.sin(2 * math.pi * f * rs_t) * env_ad(0.78, 0.01 + i * 0.03, 4.2) for i, f in enumerate([587.33, 739.99, 880.0, 1174.66]))
    save_wav("sfx_rank_s.wav", mini_reverb(rs, 0.36), 0.92)
    vc_t = np.linspace(0.0, 1.05, int(SR * 1.05), endpoint=False)
    vc = np.zeros_like(vc_t)
    for i, f in enumerate([293.66, 369.99, 440.0, 587.33, 880.0]):
        t0 = i * 0.09
        m = vc_t >= t0
        vc[m] += (np.sin(2 * math.pi * f * (vc_t[m] - t0)) + 0.3 * np.sin(2 * math.pi * f * 2 * (vc_t[m] - t0))) * np.exp(-(vc_t[m] - t0) * 3.2)
    save_wav("sfx_victory.wav", mini_reverb(vc, 0.42), 0.94)

    # Enemy / Boss SFX
    er_t = np.linspace(0.0, 0.62, int(SR * 0.62), endpoint=False)
    er = np.tanh((chirp(0.62, 130, 58) + 0.6 * chirp(0.62, 195, 82)) * 2.2) * np.sin(math.pi * er_t / 0.62) * 0.9 + bp(RNG.standard_normal(len(er_t)), 140, 880, 2) * np.sin(math.pi * er_t / 0.62) * 0.4
    save_wav("sfx_enemy_roar.wav", mini_reverb(er, 0.32), 0.92)
    pr_t = np.linspace(0.0, 0.95, int(SR * 0.95), endpoint=False)
    pr = np.tanh((chirp(0.95, 118, 42) + 0.7 * chirp(0.95, 178, 63)) * 2.8) * np.sin(math.pi * pr_t / 0.95) ** 0.7 + lp(RNG.standard_normal(len(pr_t)), 700, 2) * np.sin(math.pi * pr_t / 0.95) * 0.45
    save_wav("sfx_phase_roar.wav", mini_reverb(pr, 0.42), 0.96)
    bt_t = np.linspace(0.0, 0.34, int(SR * 0.34), endpoint=False)
    save_wav("sfx_boss_telegraph.wav", mini_reverb((np.sin(2 * math.pi * 880 * bt_t) + 0.55 * np.sin(2 * math.pi * 1318.5 * bt_t)) * env_ad(0.34, 0.004, 8.5), 0.34), 0.88)
    save_wav("sfx_toilet_attack.wav", swept_noise(0.28, 1200, 220, 0.65) + chirp(0.28, 180, 52) * env_ad(0.28, 0.005, 11.0) * 0.85, 0.88)

    # Coins, Shop & Hub UI SFX
    save_wav("sfx_coin_drop.wav", make_coin_clink(0.88), 0.76)
    save_wav("sfx_coin_pickup.wav", make_coin_clink(1.12), 0.84)
    save_wav("sfx_orb_pickup.wav", make_coin_clink(1.05), 0.80)
    sh_t = np.linspace(0.0, 0.42, int(SR * 0.42), endpoint=False)
    sh = np.zeros_like(sh_t)
    for f, t0 in [(523.25, 0.0), (659.25, 0.055), (783.99, 0.11), (1046.5, 0.17)]:
        m = sh_t >= t0
        sh[m] += np.sin(2 * math.pi * f * (sh_t[m] - t0)) * np.exp(-(sh_t[m] - t0) * 9.5)
    save_wav("sfx_shop_buy.wav", mini_reverb(sh, 0.28), 0.88)
    fg_t = np.linspace(0.0, 0.52, int(SR * 0.52), endpoint=False)
    anvil = (np.sin(2 * math.pi * 1244 * fg_t) + 0.65 * np.sin(2 * math.pi * 2489 * fg_t) + 0.42 * np.sin(2 * math.pi * 3190 * fg_t)) * env_ad(0.52, 0.002, 6.2)
    anv_mix = anvil.copy()
    ih_a = make_impact("heavy")
    anv_mix[:min(len(anv_mix), len(ih_a))] += ih_a[:min(len(anv_mix), len(ih_a))] * 0.35
    save_wav("sfx_forge_upgrade.wav", mini_reverb(anv_mix, 0.36), 0.94)
    lk_t = np.linspace(0.0, 0.18, int(SR * 0.18), endpoint=False)
    save_wav("sfx_ui_locked.wav", (np.sin(2 * math.pi * 196 * lk_t) + np.sin(2 * math.pi * 185 * lk_t)) * env_ad(0.18, 0.004, 16.0), 0.78)

    # Music loops
    save_wav("bgm_dmc_combat.wav", make_bgm_combat(), 0.72, 1.15)
    save_wav("bgm_hub_sanctuary.wav", make_bgm_hub(), 0.68, 1.05)

    wavs = sorted(OUT_DIR.glob("*.wav"))
    print(f"Rebuilt {len(wavs)} crisp 44.1kHz DSP audio files OK.")


if __name__ == "__main__":
    main()
