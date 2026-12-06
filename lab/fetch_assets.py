import hashlib, json, pathlib, struct, urllib.request
root = pathlib.Path(__file__).resolve().parent
manifest = json.loads((root / "assets.json").read_text(encoding="utf8"))
out = root / "assets"
out.mkdir(exist_ok=True)
report = []
for a in manifest:
    path = out / a["file"]
    if path.exists():
        raw = path.read_bytes()
    else:
        req = urllib.request.Request(a["url"], headers={"User-Agent": "LONGDAO-asset-lab/1"})
        with urllib.request.urlopen(req, timeout=60) as response:
            raw = response.read(a["bytes"] + 1)
    if len(raw) != a["bytes"]:
        raise ValueError(f"size mismatch: {a['id']}")
    blob = hashlib.sha1(f"blob {len(raw)}\0".encode() + raw).hexdigest()
    if blob != a["git_blob"]:
        raise ValueError(f"Git blob mismatch: {a['id']}")
    magic, version, length = struct.unpack_from("<4sII", raw)
    if magic != b"glTF" or version != 2 or length != len(raw):
        raise ValueError("invalid GLB")
    size, kind = struct.unpack_from("<I4s", raw, 12)
    if kind != b"JSON" or 20+size > len(raw):
        raise ValueError("invalid JSON chunk")
    data = json.loads(raw[20:20+size])
    if a["id"] in ("human", "horse", "knight") and (not data.get("skins") or not data.get("animations")):
        raise ValueError(f"missing skeleton or animation: {a['id']}")
    path.write_bytes(raw)
    report.append({"id":a["id"],"sha256":hashlib.sha256(raw).hexdigest(),"meshes":len(data.get("meshes",[])),"skins":len(data.get("skins", [])),"animation_clips":[x.get("name","") for x in data.get("animations", [])],"license":a["license"],"nodes":[n.get("name","") for n in data.get("nodes",[])]})
(root / "out").mkdir(exist_ok=True)
(root / "out" / "glb_report.json").write_text(json.dumps(report, indent=2), encoding="utf8")
print("GLB_VALIDATION_OK")
