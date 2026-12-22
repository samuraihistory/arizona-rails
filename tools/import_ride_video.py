#!/usr/bin/env python3
"""Turn a (restyled) ride video back into game frames.

    python3 tools/import_ride_video.py <video.mp4> <original ride.json> <out_dir> [--start-frame N]

The video must keep the recorded camera move: same speed and start, any frame
rate (AI tools usually return 24 fps). Frame k of the video, at time t = k/fps,
shows the train at s = s_from + t * speed, where s_from and speed come from the
original ride.json (--start-frame shifts the start when the video is one
clip of a longer ride). Writes JPEG frames and a new ride.json for VideoRide.
"""
import json, os, subprocess, sys

video, ride_path, out = sys.argv[1], sys.argv[2], sys.argv[3]
start_frame = int(sys.argv[sys.argv.index("--start-frame") + 1]) if "--start-frame" in sys.argv else 0
ride = json.load(open(ride_path))
speed = ride["mph"] * 0.44704
s0 = ride["s_from"] + start_frame * ride["meters_per_frame"]
probe = subprocess.run(["ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries",
                        "stream=r_frame_rate", "-of", "csv=p=0", video], capture_output=True, text=True).stdout.strip()
num, den = (probe.split("/") + ["1"])[:2]
fps = float(num) / float(den)
os.makedirs(out, exist_ok=True)
subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", video, "-q:v", "3", os.path.join(out, "frame_%05d.jpg")], check=True)
n = len([f for f in os.listdir(out) if f.startswith("frame_") and f.endswith(".jpg")])
# ffmpeg numbers from 1; VideoRide counts from 0, so shift names.
for k in range(1, n + 1):
    os.replace(os.path.join(out, "frame_%05d.jpg" % k), os.path.join(out, "f_%05d.jpg" % (k - 1)))
s = [round(s0 + k / fps * speed, 3) for k in range(n)]
json.dump({"s": s, "frame_pattern": "f_%05d.jpg", "fps": fps, "mph": ride["mph"], "source_video": os.path.basename(video),
           "note": "Imported by tools/import_ride_video.py; frame k shows the train front at s[k]."},
          open(os.path.join(out, "ride.json"), "w"))
print(f"{n} frames at {fps:.2f} fps, s {s[0]:.1f}-{s[-1]:.1f} m -> {out}")
