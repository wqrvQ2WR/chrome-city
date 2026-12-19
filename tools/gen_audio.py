#!/usr/bin/env python3
"""효과음과 음악을 샘플 단위로 합성해 audio/*.wav 로 저장한다. (파일을 받지 않는다)"""
import numpy as np, wave, os

SR = 22050
rng = np.random.default_rng(7)
OUT = os.path.join(os.path.dirname(__file__), "..", "audio")
os.makedirs(OUT, exist_ok=True)


def t_(dur):
    return np.arange(int(SR * dur)) / SR


def env(n, a=0.002, k=8.0):
    x = np.arange(n) / SR
    e = np.exp(-k * x / (n / SR))
    att = np.minimum(1.0, x / a)
    return e * att


def noise(n):
    return rng.uniform(-1, 1, n)


def lp(x, a):
    y = np.zeros_like(x); s = 0.0
    for i in range(len(x)):
        s += a * (x[i] - s); y[i] = s
    return y


def hp(x, a):
    return x - lp(x, a)


def sine_sweep(f0, f1, dur):
    t = t_(dur)
    f = f0 * (f1 / f0) ** (t / dur)
    return np.sin(2 * np.pi * np.cumsum(f) / SR)


def saw(f, dur):
    t = t_(dur); return 2 * ((t * f) % 1.0) - 1


def square(f, dur):
    t = t_(dur); return np.sign(np.sin(2 * np.pi * f * t))


def save(name, x, gain=0.9):
    x = np.asarray(x, dtype=np.float64)
    m = np.max(np.abs(x)) or 1.0
    x = x / m * gain
    pcm = (np.clip(x, -1, 1) * 32767).astype("<i2")
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(pcm.tobytes())
    print(f"{name:14s} {len(x)/SR:5.2f}s  peak={np.max(np.abs(x)):.2f}  rms={np.sqrt(np.mean(x**2)):.3f}")


def shot(dur, f0, f1, nz, lpa, k=9):
    n = int(SR * dur)
    body = sine_sweep(f0, f1, dur) * env(n, 0.001, k)
    crack = lp(noise(n), lpa) * env(n, 0.0005, k * 1.6)
    return body * 0.8 + crack * nz


# ---------- 효과음 ----------
save("shot_pistol", shot(0.28, 260, 55, 1.4, 0.55))
save("shot_smg", shot(0.14, 340, 90, 1.1, 0.6, 12))
save("shot_shotgun", shot(0.55, 150, 35, 2.2, 0.35, 6))
save("enemy_shot", shot(0.2, 420, 120, 0.9, 0.5, 10) * 0.8)
n = int(SR * 0.08); save("hit", (sine_sweep(900, 260, 0.08) * env(n, 0.001, 8) + hp(noise(n), 0.3) * env(n) * 0.5))
n = int(SR * 0.05); save("headshot", sine_sweep(1800, 700, 0.12)[: int(SR * 0.12)] * env(int(SR * 0.12), 0.001, 6) + 0.3 * square(1200, 0.12) * env(int(SR * 0.12), 0.001, 12))
n = int(SR * 0.4)
save("hurt", (saw(140, 0.4) * 0.6 * env(n, 0.002, 6) + lp(noise(n), 0.2) * env(n, 0.001, 8)) * (1 + 0 * t_(0.4)))
n = int(SR * 0.5)
rl = np.zeros(n)
for at, f in [(0.02, 700), (0.28, 1100)]:
    m = int(SR * 0.05); seg = square(f, 0.05) * env(m, 0.0005, 10); rl[int(at * SR): int(at * SR) + m] += seg
    rl[int(at * SR): int(at * SR) + m] += hp(noise(m), 0.3) * env(m, 0.0005, 10) * 0.6
save("reload", rl)
# 해킹 업로드: 거친 상승 아르페지오
parts = []
for i, f in enumerate([330, 440, 554, 740, 988, 1318]):
    m = int(SR * 0.055); parts.append(square(f, 0.055) * env(m, 0.001, 5) * (1 if i % 2 == 0 else 0.7))
hk = np.concatenate(parts); hk += hp(noise(len(hk)), 0.4) * 0.25
save("hack", hk)
n = int(SR * 0.9)
save("scan", sine_sweep(120, 900, 0.9) * env(n, 0.05, 3) * 0.6 + sine_sweep(60, 30, 0.9) * 0.5)
n = int(SR * 0.28); sw = np.linspace(0.05, 0.9, n)
save("dash", lp(noise(n), 0.12) * np.hanning(n) * 1.2 + sine_sweep(200, 1400, 0.28) * np.hanning(n) * 0.4)
m = int(SR * 0.09)
save("pickup", np.concatenate([sine_sweep(880, 880, 0.09) * env(m, 0.001, 5), sine_sweep(1320, 1320, 0.14) * env(int(SR * 0.14), 0.001, 5)]))
lv = np.concatenate([square(f, 0.11) * env(int(SR * 0.11), 0.001, 4) * 0.6 + sine_sweep(f, f, 0.11) * 0.5 * env(int(SR * 0.11), 0.001, 4) for f in [523, 659, 784, 1046, 1318]])
save("levelup", lv)
n = int(SR * 0.7); save("die", lp(noise(n), 0.15) * env(n, 0.002, 5) * 0.9 + sine_sweep(220, 30, 0.7) * env(n, 0.002, 4))
n = int(SR * 1.4); save("explosion", lp(noise(n), 0.08) * env(n, 0.002, 4) + sine_sweep(90, 25, 1.4) * env(n, 0.002, 3) * 1.2)
n = int(SR * 0.35); save("click", square(1500, 0.03)[: int(SR * 0.03)] * env(int(SR * 0.03), 0.0005, 8))
n = int(SR * 0.3); save("ui", sine_sweep(1200, 1800, 0.07) * env(int(SR * 0.07), 0.001, 6))
save("slam", sine_sweep(100, 22, 0.9) * env(int(SR * 0.9), 0.001, 4) + lp(noise(int(SR * 0.9)), 0.05) * env(int(SR * 0.9), 0.001, 5))

# 빗소리 루프 (3초, 끝점 크로스페이드)
n = int(SR * 3.0)
r = hp(lp(noise(n + SR // 2), 0.45), 0.02)
fade = SR // 2
loop = r[:n].copy()
loop[:fade] = loop[:fade] * np.linspace(0, 1, fade) + r[n:n + fade] * np.linspace(1, 0, fade)
save("rain", loop, 0.5)

# ---------- 음악 (100bpm, 8마디 어둡고 무거운 신스웨이브) ----------
BPM = 100; beat = 60 / BPM; bar = beat * 4
total = bar * 8
N = int(SR * total)
mix = np.zeros(N)
mtof = lambda m: 440 * 2 ** ((m - 69) / 12)
roots = [45, 41, 43, 40]  # A F G E (낮은 옥타브)


def put(buf, at, seg):
    i = int(at * SR)
    j = min(len(buf), i + len(seg))
    buf[i:j] += seg[: j - i]


for b in range(8):
    root = roots[(b // 2) % 4]
    t0 = b * bar
    for s in range(16):                       # 16분음 베이스/아르페지오
        at = t0 + s * beat / 4
        if s % 2 == 0:
            f = mtof(root + (12 if s % 8 == 6 else 0))
            seg = lp(saw(f, 0.2), 0.10 + 0.05 * (s % 4 == 0)) * env(int(SR * 0.2), 0.002, 7) * 0.8
            put(mix, at, seg)
        arp = [0, 3, 7, 10][s % 4] + 24 + root
        seg = lp(square(mtof(arp + (12 if s % 8 >= 4 else 0)), 0.12), 0.35) * env(int(SR * 0.12), 0.001, 7) * 0.12
        put(mix, at, seg)
    for q in range(4):                        # 킥
        at = t0 + q * beat
        put(mix, at, sine_sweep(150, 42, 0.18) * env(int(SR * 0.18), 0.001, 6) * 1.1)
    for q in range(8):                        # 하이햇 / 스네어
        at = t0 + q * beat / 2 + beat / 4 * 0
        m = int(SR * 0.04)
        put(mix, at + beat / 4, hp(noise(m), 0.4) * env(m, 0.0005, 9) * 0.18)
    for q in (1, 3):
        at = t0 + q * beat; m = int(SR * 0.16)
        put(mix, at, (hp(noise(m), 0.12) * 0.55 + sine_sweep(220, 160, 0.16) * 0.4) * env(m, 0.001, 7) * 0.6)
    if b % 2 == 0:                            # 패드
        for iv in (0, 3, 7, 10):
            dur = bar * 2
            seg = lp(saw(mtof(root + 24 + iv), dur) + saw(mtof(root + 24 + iv) * 1.004, dur), 0.04)
            seg *= np.minimum(1, t_(dur) / 0.6) * np.minimum(1, (dur - t_(dur)) / 0.6) * 0.07
            put(mix, t0, seg)
save("music", mix, 0.85)
