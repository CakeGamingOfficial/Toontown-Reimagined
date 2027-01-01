"""The doodles' small pictures, painted again much bigger, with smooth outlines and soft fur.

Run it in Blender:  blender -b -P tools/doodles/sharpen.py -- FROM TO [WORD]
WORD picks only the pictures with it in their name.
Each picture is enlarged smoothly, then every soft edge is pulled tight, the way a
drawing looks when it is inked again at a bigger size. The colors stay the same.
"""
import sys
from pathlib import Path

import bpy
import numpy as np


def cubic(a, up, axis):
    a = np.moveaxis(a, axis, 0)
    n = a.shape[0]
    at = (np.arange(n * up) + 0.5) / up - 0.5
    low = np.floor(at).astype(int)
    f = (at - low).reshape((-1,) + (1,) * (a.ndim - 1))
    p = [a[np.clip(low + k, 0, n - 1)] for k in (-1, 0, 1, 2)]
    out = p[1] + 0.5 * f * (p[2] - p[0] + f * (2 * p[0] - 5 * p[1] + 4 * p[2] - p[3] + f * (3 * (p[1] - p[2]) + p[3] - p[0])))
    return np.moveaxis(out, 0, axis)


def soft(a, r):
    k = np.exp(-0.5 * (np.arange(-3 * r, 3 * r + 1) / r) ** 2)
    k = (k / k.sum()).astype(np.float32)
    for axis in (0, 1):
        wide = [(0, 0)] * a.ndim
        wide[axis] = (3 * r, 3 * r)
        b = np.pad(a, wide, mode="edge")
        a = sum(w * np.take(b, np.arange(a.shape[axis]) + i, axis=axis) for i, w in enumerate(k))
    return a


def round_off(a, r):
    """A blur wide enough to lose the stair steps of the small picture. tighten pulls it crisp again."""
    k = np.exp(-0.5 * (np.arange(-int(3 * r), int(3 * r) + 1) / r) ** 2)
    k = (k / k.sum()).astype(np.float32)
    h = len(k) // 2
    for axis in (0, 1):
        wide = [(0, 0)] * a.ndim
        wide[axis] = (h, h)
        b = np.pad(a, wide, mode="edge")
        a = sum(w * np.take(b, np.arange(a.shape[axis]) + i, axis=axis) for i, w in enumerate(k))
    return a


def fur(tall, wide, seed):
    """Short strokes that run down the coat, in a few lengths."""
    dice = np.random.default_rng(seed)
    total = np.zeros((tall, wide))
    for long, thin, much in ((22, 1.6, 0.6), (11, 0.9, 0.4)):
        grid = dice.normal(size=(tall, wide))
        fy = np.fft.fftfreq(tall)[:, None]
        fx = np.fft.rfftfreq(wide)[None, :]
        # The strokes lean a little, first one way and then the other.
        for lean in (0.16, -0.16):
            run, across = fy + fx * lean, fx - fy * lean
            keep = np.exp(-2 * np.pi ** 2 * ((run * long) ** 2 + (across * thin) ** 2))
            one = np.fft.irfft2(np.fft.rfft2(grid) * keep, s=(tall, wide))
            total += much * one / one.std()
    return np.tanh(total * 0.6)


def tighten(a, turns=40, dt=0.25):
    """Osher and Rudin's shock filter: color runs back to the edge it leaked from."""
    for turn in range(turns):
        g = soft(a.mean(axis=2, keepdims=True) if a.shape[2] > 1 else a, 2)[..., 0]
        gy, gx = np.gradient(g)
        gyy, gyx = np.gradient(gy)
        gxy, gxx = np.gradient(gx)
        bend = gx * gx * gxx + 2 * gx * gy * gxy + gy * gy * gyy
        # Soft shading is not an edge, and stays soft.
        steep = np.clip((np.sqrt(gx * gx + gy * gy) - 0.005) / 0.01, 0, 1)
        side = (np.tanh(bend * 4e7) * steep)[..., None].astype(np.float32)
        b = np.pad(a, ((1, 1), (1, 1), (0, 0)), mode="edge")
        xp, xm = b[1:-1, 2:] - a, a - b[1:-1, :-2]
        yp, ym = b[2:, 1:-1] - a, a - b[:-2, 1:-1]
        least = lambda p, q: np.where(p * q > 0, np.sign(p) * np.minimum(abs(p), abs(q)), 0)
        slope = np.sqrt(least(xp, xm) ** 2 + least(yp, ym) ** 2)
        a = a - dt * side * slope
    return a


def main():
    words = sys.argv[sys.argv.index("--") + 1:]
    source, target = Path(words[0]), Path(words[1])
    target.mkdir(parents=True, exist_ok=True)
    for path in sorted(source.glob("*.png")):
        if len(words) > 2 and words[2] not in path.name:
            continue
        im = bpy.data.images.load(str(path))
        im.alpha_mode = "CHANNEL_PACKED"
        im.colorspace_settings.name = "Non-Color"
        w, h = im.size
        px = np.array(im.pixels[:], np.float32).reshape(h, w, 4)
        up = 4
        # See-through spots have no color of their own, so they must not bleed in.
        seen = px[..., 3:]
        flat = np.concatenate([px[..., :3] * seen, seen], axis=2).astype(np.float64)
        big = cubic(cubic(flat, up, 0), up, 1).astype(np.float32)
        big = tighten(big, 5 * up)
        if max(w, h) * up < 1000 and "Emotes" not in path.name:
            # Once more, and wide enough to round off the stair steps of the small picture.
            up *= 2
            thin = "Girls" in path.name or "Foot" in path.name
            wide, turns = (2.5, 22) if thin else (4.0, 34)
            big = round_off(cubic(cubic(big, 2, 0), 2, 1), wide)
            if "Eye" in path.name:
                # The outline is black on nothing, so the color and the edge are inked apart.
                big = np.concatenate([tighten(big[..., :3], turns, 0.45), tighten(big[..., 3:], turns, 0.45)], axis=2)
            else:
                big = tighten(big, turns, 0.45)
        seen = np.clip(big[..., 3:], 0, 1)
        color = np.clip(big[..., :3] / np.maximum(seen, 1e-3), 0, 1)
        if "Eye" in path.name:
            color = np.clip(big[..., :3], 0, 1)
            color *= np.clip((color.mean(axis=2, keepdims=True) - 0.12) / 0.2, 0, 1)
        if "ean" in path.name and "Eye" not in path.name:
            stroke = fur(h * up, w * up, len(path.name))[..., None]
            color = np.clip(color * (1.0 + 0.045 * stroke) - 0.012, 0, 1)
        out = bpy.data.images.new(path.stem, w * up, h * up, alpha=True)
        out.alpha_mode = "CHANNEL_PACKED"
        out.colorspace_settings.name = "Non-Color"
        out.pixels.foreach_set(np.concatenate([color, seen], axis=2).astype(np.float32).ravel())
        out.filepath_raw = str(target / path.name)
        out.file_format = "PNG"
        out.save()
        print(path.name, w, h, "->", w * up, h * up, flush=True)


main()
