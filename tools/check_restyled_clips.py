#!/usr/bin/env python3
"""Check restyled clips against the originals before joining them.

    python3 tools/check_restyled_clips.py <original_clips_dir> <restyled_dir>

For each clip_NN.mp4 pair: length and frame rate, resolution, and how well
the layout still matches (edge structure of the scene, ignoring color and
style) at five points in the clip. A score near the start-of-clip score
throughout means the restyle kept the track and hills in place; a falling
score means it drifted. Needs opencv-python-headless.
"""
import os, subprocess, sys
import cv2, numpy as np


def info(p):
    out = subprocess.run(["ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries",
                          "stream=width,height,r_frame_rate:format=duration", "-of", "default=nw=1", p],
                         capture_output=True, text=True).stdout
    d = dict(l.split("=", 1) for l in out.split() if "=" in l)
    n, m = d["r_frame_rate"].split("/")
    return int(d["width"]), int(d["height"]), float(n) / float(m), float(d["duration"])


def structure(f):
    g = cv2.GaussianBlur(cv2.cvtColor(cv2.resize(f, (160, 90)), cv2.COLOR_BGR2GRAY).astype(np.float32), (5, 5), 0)
    e = np.hypot(cv2.Sobel(g, cv2.CV_32F, 1, 0), cv2.Sobel(g, cv2.CV_32F, 0, 1))
    e[55:, 40:110] = 0       # the engine, which the AI may redraw
    return ((e - e.mean()) / (e.std() + 1e-6)).ravel()


def frame_at(p, t):
    cap = cv2.VideoCapture(p)
    cap.set(cv2.CAP_PROP_POS_MSEC, t * 1000)
    ok, f = cap.read()
    return f if ok else None


orig_dir, new_dir = sys.argv[1], sys.argv[2]
for name in sorted(f for f in os.listdir(new_dir) if f.startswith("clip_") and f.endswith(".mp4")):
    o, r = os.path.join(orig_dir, name), os.path.join(new_dir, name)
    if not os.path.exists(o):
        print(f"{name}: no original to compare"); continue
    ow, oh, ofps, od = info(o)
    rw, rh, rfps, rd = info(r)
    flags = []
    if abs(rd - od) > 0.2: flags.append(f"LENGTH {rd:.1f}s vs {od:.1f}s")
    if abs(rfps - ofps) > 0.1: flags.append(f"FRAME RATE {rfps:.0f} vs {ofps:.0f}")
    if rh < 720: flags.append(f"low resolution {rw}x{rh}")
    scores = []
    for t in np.linspace(0.3, min(od, rd) - 0.3, 5):
        a, b = frame_at(o, t), frame_at(r, t)
        scores.append(float(structure(a) @ structure(b)) / (160 * 90) if a is not None and b is not None else float("nan"))
    if min(scores) < 0.45: flags.append("LAYOUT may have drifted")
    print(f"{name}: {rw}x{rh}, {rfps:.0f} fps, {rd:.1f} s; layout match {' '.join(f'{s:.2f}' for s in scores)}"
          + ("  <- " + "; ".join(flags) if flags else "  ok"))
