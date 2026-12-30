"""Paints the watercolor clouds that hide the places a Toon has not visited.

Run it with Blender's own python, which has numpy:
python tools/worldmap/clouds.py assets/gui/worldmap
"""
import struct
import sys
import zlib

import numpy as np

SCALE = 2
LIT = np.array([1.0, 0.995, 0.985])
SKY = np.array([0.80, 0.87, 0.97])
DUSK = np.array([0.60, 0.62, 0.84])


def smooth(low, high, x):
    t = np.clip((x - low) / (high - low), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def noise(rng, shape, cells):
    """Soft blotches between -1 and 1."""
    tall = max(int(round(cells * shape[0] / float(shape[1]))), 2)
    grid = rng.rand(tall + 1, cells + 1) * 2.0 - 1.0
    y = np.linspace(0.0, tall - 0.001, shape[0])
    x = np.linspace(0.0, cells - 0.001, shape[1])
    top, left = y.astype(int), x.astype(int)
    down, across = smooth(0.0, 1.0, y - top)[:, None], smooth(0.0, 1.0, x - left)[None, :]
    high = grid[top][:, left] * (1.0 - across) + grid[top][:, left + 1] * across
    low = grid[top + 1][:, left] * (1.0 - across) + grid[top + 1][:, left + 1] * across
    return high * (1.0 - down) + low * down


def save(picture, path):
    h, w = picture.shape[:2]
    rows = b"".join(b"\0" + row.tobytes() for row in picture)
    def part(name, data):
        return struct.pack(">I", len(data)) + name + data + struct.pack(">I", zlib.crc32(name + data))
    with open(path, "wb") as out:
        out.write(b"\x89PNG\r\n\x1a\n" + part(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)) + part(b"IDAT", zlib.compress(rows, 9)) + part(b"IEND", b""))


def cloud(seed, wide, tall):
    rng = np.random.RandomState(seed)
    w, h = wide * SCALE, tall * SCALE
    unit = min(w, h)
    ys, xs = np.mgrid[0:h, 0:w].astype(np.float64)
    # The edge of a puff wanders like a wet brush.
    xs += (noise(rng, (h, w), 14) * 0.022 + noise(rng, (h, w), 40) * 0.008) * unit
    ys += (noise(rng, (h, w), 14) * 0.022 + noise(rng, (h, w), 40) * 0.008) * unit
    bloom = noise(rng, (h, w), 9) * 0.6 + noise(rng, (h, w), 26) * 0.4
    puffs = []
    tries = 0
    while len(puffs) < 62 and tries < 5000:
        tries += 1
        a, b = rng.rand(2) * 2.0 - 1.0
        far = (abs(a) ** 2.6 + abs(b) ** 2.6) ** (1.0 / 2.6)
        if far > 0.86:
            continue
        r = (0.235 - 0.12 * far + rng.rand() * 0.05) * unit
        x = w * 0.5 + a * (w * 0.5 - r * 0.72)
        y = h * 0.5 + b * (h * 0.5 - r * 0.72)
        if any((x - p[0]) ** 2 + (y - p[1]) ** 2 < (0.42 * (r + p[2])) ** 2 for p in puffs):
            continue
        puffs.append((x, y, r))
    puffs.sort(key=lambda p: p[1] + p[2] * 0.4)
    color = np.ones((h, w, 3)) * SKY
    alpha = np.zeros((h, w))
    # A soft floor under the puffs, so no land shows between them.
    a = np.abs(xs / w * 2.0 - 1.0)
    b = np.abs(ys / h * 2.0 - 1.0)
    alpha = 1.0 - smooth(0.66, 0.84, (a ** 2.6 + b ** 2.6) ** (1.0 / 2.6))
    for x, y, r in puffs:
        dx, dy = (xs - x) / r, (ys - y) / r
        far = np.sqrt(dx * dx + dy * dy)
        mask = 1.0 - smooth(0.90, 1.0, far)
        # Light from above and a little to the left. Low parts melt into the next puff.
        up = -dy * 0.86 - dx * 0.34 + bloom * 0.22
        paint = SKY + (LIT - SKY) * smooth(-0.15, 0.55, up)[..., None]
        paint = paint + (DUSK - paint) * (smooth(0.05, 1.05, -up) * 0.62)[..., None]
        melt = mask * (1.0 - 0.75 * smooth(0.1, 0.95, dy))
        # Paint gathers in a thin line along the top edge.
        line = smooth(0.86, 0.94, far) * (1.0 - smooth(0.94, 1.0, far)) * smooth(-0.1, 0.5, -dy)
        paint = paint * (1.0 - 0.10 * line[..., None])
        color += (paint - color) * melt[..., None]
        alpha = np.maximum(alpha, mask)
    # The whole cloud is a little darker at the bottom, on grainy paper.
    low = smooth(0.45, 1.0, ys / h)[..., None]
    color = color * (1.0 - low * np.array([0.13, 0.11, 0.05]))
    color *= 1.0 + noise(rng, (h, w), w // 5)[..., None] * 0.022
    picture = np.dstack([np.clip(color, 0, 1), np.clip(alpha, 0, 1)])
    picture = picture.reshape(tall, SCALE, wide, SCALE, 4).mean(axis=(1, 3))
    return (picture * 255).astype(np.uint8)


if __name__ == "__main__":
    for title, seed, wide, tall in [("cloud_wide_a", 4, 512, 320), ("cloud_wide_b", 11, 512, 320), ("cloud_tall_a", 7, 384, 420), ("cloud_tall_b", 23, 384, 420)]:
        save(cloud(seed, wide, tall), "%s/%s.png" % (sys.argv[1], title))
