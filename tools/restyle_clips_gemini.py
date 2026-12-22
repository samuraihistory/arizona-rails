#!/usr/bin/env python3
"""Restyle ride clips with Gemini Omni video editing (Gemini API).

    python3 tools/restyle_clips_gemini.py <clips_dir> <out_dir> --prompt PROMPT.txt [--ref photo.jpg]
        [--only 1,2] [--resolution 720p] [--model gemini-omni-1.2-flash]

For each clip_NN.mp4: uploads it with the Files API, asks Gemini Omni to edit
it with the prompt (and optional style reference photo), waits for the
result, and saves out_dir/clip_NN.mp4 at the same length. Skips clips
already done, so it can be re-run after a failure. Raw API responses are
saved next to each result for checking.

The API key is not read from anywhere here: in Claude Code cloud sessions it
is added by the network proxy for generativelanguage.googleapis.com. Run
elsewhere, set GEMINI_API_KEY.
"""
import base64, json, os, subprocess, sys, time, urllib.request, urllib.error

HOST = "https://generativelanguage.googleapis.com"
KEY = os.environ.get("GEMINI_API_KEY", "set-by-proxy")


def opt(name, default=None):
    return sys.argv[sys.argv.index(name) + 1] if name in sys.argv else default


def call(method, url, body=None, headers=None, raw=False):
    h = {"x-goog-api-key": KEY}
    h.update(headers or {})
    data = body if isinstance(body, (bytes, type(None))) else json.dumps(body).encode()
    if data is not None and "Content-Type" not in h and not isinstance(body, bytes):
        h["Content-Type"] = "application/json"
    req = urllib.request.Request(url, data=data, headers=h, method=method)
    try:
        with urllib.request.urlopen(req, timeout=600) as r:
            return (r.read(), dict(r.headers)) if raw else json.loads(r.read() or b"{}")
    except urllib.error.HTTPError as e:
        raise SystemExit(f"{method} {url.split('?')[0]} -> HTTP {e.code}: {e.read().decode()[:2000]}")


def upload(path, mime):
    size = os.path.getsize(path)
    _, hdr = call("POST", f"{HOST}/upload/v1beta/files", {"file": {"display_name": os.path.basename(path)}}, {
        "X-Goog-Upload-Protocol": "resumable", "X-Goog-Upload-Command": "start",
        "X-Goog-Upload-Header-Content-Length": str(size), "X-Goog-Upload-Header-Content-Type": mime,
        "Content-Type": "application/json"}, raw=True)
    url = {k.lower(): v for k, v in hdr.items()}["x-goog-upload-url"]
    res = call("POST", url, open(path, "rb").read(), {
        "X-Goog-Upload-Offset": "0", "X-Goog-Upload-Command": "upload, finalize", "Content-Length": str(size)})
    f = res.get("file", res)
    while f.get("state") not in (None, "ACTIVE"):
        if f.get("state") == "FAILED":
            raise SystemExit("upload processing failed: " + json.dumps(f))
        time.sleep(3)
        f = call("GET", f"{HOST}/v1beta/{f['name']}")
    return f["uri"]


def find_video(obj):
    """The output video, as {data} or {uri}, wherever it sits in the interaction."""
    if isinstance(obj, dict):
        if obj.get("type") == "video" and ("data" in obj or "uri" in obj) and obj.get("role") != "user":
            return obj
        for k in ("outputs", "steps", "content", "output", "model_output", "output_video"):
            if k in obj:
                v = find_video(obj[k])
                if v:
                    return v
        for v in obj.values():
            r = find_video(v) if isinstance(v, (dict, list)) else None
            if r:
                return r
    elif isinstance(obj, list):
        for v in reversed(obj):
            r = find_video(v)
            if r:
                return r
    return None


def main():
    clips_dir, out_dir = sys.argv[1], sys.argv[2]
    prompt = open(opt("--prompt")).read().strip()
    ref = opt("--ref")
    model = opt("--model", "gemini-omni-1.2-flash")
    res = opt("--resolution", "720p")
    only = {int(x) for x in opt("--only", "").split(",") if x}
    os.makedirs(out_dir, exist_ok=True)
    ref_uri = upload(ref, "image/jpeg") if ref else None
    for name in sorted(f for f in os.listdir(clips_dir) if f.startswith("clip_") and f.endswith(".mp4")):
        n = int(name[5:7])
        out = os.path.join(out_dir, name)
        if (only and n not in only) or os.path.exists(out):
            continue
        src = os.path.join(clips_dir, name)
        d = float(subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", src],
                                 capture_output=True, text=True).stdout)
        print(f"{name}: uploading ({d:.1f} s)", flush=True)
        vid_uri = upload(src, "video/mp4")
        inputs = [{"type": "text", "text": prompt}, {"type": "video", "uri": vid_uri, "mime_type": "video/mp4"}]
        if ref_uri:
            inputs.append({"type": "image", "uri": ref_uri, "mime_type": "image/jpeg"})
        body = {"model": model, "input": inputs, "background": True,
                "response_format": [{"type": "video", "resolution": res, "duration": f"{round(d)}s", "aspect_ratio": "16:9"}],
                "generation_config": {"video_config": {"task": "edit"}}}
        job = call("POST", f"{HOST}/v1beta/interactions", body)
        json.dump(job, open(out + ".start.json", "w"), indent=1)
        jid = job.get("id") or job.get("name")
        print(f"{name}: job {jid} {job.get('status')}", flush=True)
        t0 = time.time()
        while job.get("status") in ("in_progress", "queued", "running", None) and not find_video(job):
            time.sleep(15)
            job = call("GET", f"{HOST}/v1beta/interactions/{jid}")
            if time.time() - t0 > 1800:
                raise SystemExit(f"{name}: still not done after 30 minutes")
        json.dump({k: v for k, v in job.items()}, open(out + ".result.json", "w"), indent=1, default=str)
        v = find_video(job)
        if not v:
            raise SystemExit(f"{name}: no video in the response (status {job.get('status')}); see {out}.result.json")
        if "data" in v:
            open(out, "wb").write(base64.b64decode(v["data"]))
        else:
            uri = v["uri"]
            url = uri if uri.startswith("http") else f"{HOST}/v1beta/{uri.split('/v1beta/')[-1]}"
            url += (":download?alt=media" if "/files/" in url and ":download" not in url and "alt=media" not in url else "")
            data, _ = call("GET", url, raw=True)
            open(out, "wb").write(data)
        print(f"{name}: done in {time.time() - t0:.0f} s -> {out}", flush=True)


if __name__ == "__main__":
    main()
