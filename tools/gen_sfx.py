#!/usr/bin/env python3
"""Генератор ретро-звуков для игры (чистый stdlib: wave/math/random).

Использование: python3 gen_sfx.py  — пишет WAV в ../assets/sfx/
"""
import math
import os
import random
import struct
import wave

SR = 22050
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "sfx")
random.seed(7)


def write(name, samples):
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, name + ".wav")
    with wave.open(path, "w") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(SR)
        f.writeframes(b"".join(
            struct.pack("<h", int(max(-1.0, min(1.0, s)) * 30000)) for s in samples))
    print(f"{path}: {len(samples) / SR:.2f}s")


def n_samples(dur):
    return int(SR * dur)


def decay(i, n, power=2.0):
    return (1.0 - i / n) ** power


def saw(ph):
    return 2.0 * (ph - math.floor(ph + 0.5))


def square(ph):
    return 1.0 if (ph % 1.0) < 0.5 else -1.0


def gen_swing():
    # свист меча: дифференцированный шум (металлический звон) + нисходящий писк
    n = n_samples(0.16)
    out, prev, ph = [], 0.0, 0.0
    for i in range(n):
        t = i / n
        noise = random.uniform(-1, 1)
        hiss = (noise - prev) * 0.5  # высокочастотная составляющая
        prev = noise
        ph += (700.0 - 420.0 * t) / SR
        out.append((hiss * 0.8 + square(ph) * 0.12) * decay(i, n, 1.6))
    return out


def gen_cast():
    # заклинание: восходящие синусы + искристый шум
    n = n_samples(0.34)
    out, ph1, ph2 = [], 0.0, 0.0
    for i in range(n):
        t = i / n
        ph1 += (300.0 + 700.0 * t) / SR
        ph2 += (600.0 + 1400.0 * t) / SR
        sparkle = random.uniform(-1, 1) * 0.12 * (1 if random.random() < 0.3 else 0)
        out.append((math.sin(ph1 * math.tau) * 0.5 +
                    math.sin(ph2 * math.tau) * 0.28 + sparkle) * decay(i, n, 1.2))
    return out


def gen_dash():
    # перекат: шумовой свист с плавным входом-выходом (скользящее среднее = глухость)
    n = n_samples(0.22)
    out, buf = [], [0.0] * 6
    for i in range(n):
        t = i / n
        buf.pop(0)
        buf.append(random.uniform(-1, 1))
        lp = sum(buf) / len(buf)
        envl = math.sin(t * math.pi)  # вход и выход
        out.append(lp * envl * 0.9)
    return out


def gen_player_hurt():
    n = n_samples(0.25)
    out, ph = [], 0.0
    for i in range(n):
        t = i / n
        ph += (230.0 - 140.0 * t) / SR
        out.append((saw(ph) * 0.55 + random.uniform(-1, 1) * 0.15) * decay(i, n, 1.4))
    return out


def gen_enemy_hit():
    n = n_samples(0.12)
    out, ph = [], 0.0
    for i in range(n):
        ph += 150.0 / SR
        out.append((random.uniform(-1, 1) * 0.55 + square(ph) * 0.3) * decay(i, n, 2.2))
    return out


def gen_enemy_die():
    n = n_samples(0.4)
    out, ph = [], 0.0
    for i in range(n):
        t = i / n
        ph += (300.0 - 220.0 * t) / SR
        out.append((square(ph) * 0.4 + random.uniform(-1, 1) * 0.25 * t) * decay(i, n, 1.3))
    return out


def gen_enemy_attack():
    # рык: низкая пила с вибрато
    n = n_samples(0.22)
    out, ph = [], 0.0
    for i in range(n):
        t = i / n
        vib = 1.0 + 0.12 * math.sin(t * 40.0)
        ph += 110.0 * vib / SR
        out.append((saw(ph) * 0.5 + random.uniform(-1, 1) * 0.1) * decay(i, n, 1.0))
    return out


def gen_pickup():
    out = []
    for freq in (700.0, 1050.0):
        n = n_samples(0.07)
        ph = 0.0
        for i in range(n):
            ph += freq / SR
            out.append(square(ph) * 0.3 * decay(i, n, 1.0))
    return out


def gen_gaze():
    # взгляд Горгоны: зловещий нисходящий вой
    n = n_samples(0.5)
    out, ph = [], 0.0
    for i in range(n):
        t = i / n
        ph += (820.0 - 600.0 * t) / SR
        shimmer = math.sin(t * 70.0) * 0.12
        out.append((math.sin(ph * math.tau) * (0.5 + shimmer)) * decay(i, n, 1.1))
    return out


if __name__ == "__main__":
    write("swing", gen_swing())
    write("cast", gen_cast())
    write("dash", gen_dash())
    write("player_hurt", gen_player_hurt())
    write("enemy_hit", gen_enemy_hit())
    write("enemy_die", gen_enemy_die())
    write("enemy_attack", gen_enemy_attack())
    write("pickup", gen_pickup())
    write("gaze", gen_gaze())
