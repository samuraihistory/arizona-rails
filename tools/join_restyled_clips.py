#!/usr/bin/env python3
"""Join restyled clips back into one ride video, blending each overlap.

    python3 tools/join_restyled_clips.py <clips_dir> <out.mp4> [--step 10] [--overlap 1] [--size 1280x720]

The clips are clip_01.mp4, clip_02.mp4 ... cut from the ride every `step`
seconds, each `step + overlap` seconds long (the last may be shorter). Each
seam is a straight cross-dissolve over the overlap, so a change of light or
color between clips fades instead of jumping. All clips are scaled to --size
at 24 fps first, because restyle tools may return a different resolution.
Then run tools/import_ride_video.py on the result.
"""
import os, subprocess, sys

clips_dir, out = sys.argv[1], sys.argv[2]
def opt(name, default):
    return sys.argv[sys.argv.index(name) + 1] if name in sys.argv else default
step = float(opt("--step", "10"))
ov = float(opt("--overlap", "1"))
w, h = opt("--size", "1280x720").split("x")
clips = sorted(f for f in os.listdir(clips_dir) if f.startswith("clip_") and f.endswith(".mp4"))
if not clips:
    raise SystemExit("no clip_NN.mp4 files in " + clips_dir)

def dur(p):
    return float(subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", p],
                                capture_output=True, text=True).stdout)

args, filt = [], []
total = 0.0
for i, c in enumerate(clips):
    p = os.path.join(clips_dir, c)
    d = dur(p)
    # Trim each clip to its slot: step + overlap seconds (the clip's own end may be shorter).
    keep = min(d, step + ov) if i < len(clips) - 1 else d
    args += ["-i", p]
    filt.append(f"[{i}:v]scale={w}:{h}:flags=lanczos,fps=24,setsar=1,trim=0:{keep:.3f},setpts=PTS-STARTPTS[v{i}]")
    if i == 0:
        total = keep
        last = "v0"
    else:
        offset = total - ov
        filt.append(f"[{last}][v{i}]xfade=transition=fade:duration={ov}:offset={offset:.3f}[x{i}]")
        last = f"x{i}"
        total = offset + keep
subprocess.run(["ffmpeg", "-v", "error", "-y", *args, "-filter_complex", ";".join(filt), "-map", f"[{last}]",
                "-c:v", "libx264", "-crf", "18", "-preset", "slow", "-pix_fmt", "yuv420p", out], check=True)
print(f"joined {len(clips)} clips -> {out} ({dur(out):.2f} s, expected {total:.2f} s)")
