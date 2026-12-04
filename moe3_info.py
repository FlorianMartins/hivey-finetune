"""The 3-bit MoE file as the engine must name it: pinned revision, size, sha256 (the hub's, checked against the local file)."""
import hashlib
import json
import urllib.request

d = json.load(urllib.request.urlopen("https://huggingface.co/api/models/unsloth/Qwen3.6-35B-A3B-GGUF?blobs=true", timeout=30))
print("revision", d["sha"])
for s in d["siblings"]:
    if s["rfilename"] == "Qwen3.6-35B-A3B-UD-Q3_K_XL.gguf":
        print("hub", s["size"], (s.get("lfs") or {}).get("sha256"))
h = hashlib.sha256()
n = 0
with open("/root/projects/hivey-local-ai-cache/models/Qwen3.6-35B-A3B-UD-Q3_K_XL.gguf", "rb") as f:
    while chunk := f.read(1 << 24):
        h.update(chunk)
        n += len(chunk)
print("local", n, h.hexdigest())
