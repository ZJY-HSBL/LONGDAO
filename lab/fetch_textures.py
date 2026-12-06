import hashlib, json, pathlib, urllib.request
root=pathlib.Path(__file__).resolve().parent
out=root/"assets"
out.mkdir(exist_ok=True)
report=[]
def get(url,limit):
    req=urllib.request.Request(url,headers={"User-Agent":"LONGDAO game preview / github.com/ZJY-HSBL/LONGDAO"})
    with urllib.request.urlopen(req,timeout=40) as r:
        data=r.read(limit+1)
    if len(data)>limit: raise ValueError("asset exceeds limit")
    return data
for asset in ("park_dirt","rock_wall_02","brown_planks_07","withered_grass"):
    meta=json.loads(get("https://api.polyhaven.com/files/"+asset,4000000))
    for key in ("diff","nor_gl","rough"):
        aliases={"diff":("Diffuse","diff","Color","col"),"nor_gl":("nor_gl","Normal GL","Normal","normal"),"rough":("Rough","rough","Roughness")}[key]
        obj=next((meta[a]["1k"]["jpg"] for a in aliases if a in meta and "jpg" in meta[a].get("1k",{})),None)
        if obj is None:
            raise ValueError(f"Missing {asset}/{key}; available groups: {list(meta)}")
        print("PBR map",asset,key,obj["url"],flush=True)
        data=get(obj["url"],5000000)
        if not data.startswith(b"\xff\xd8"): raise ValueError("not JPEG: "+asset)
        if len(data)!=int(obj["size"]) or hashlib.md5(data).hexdigest()!=obj["md5"]: raise ValueError("upstream integrity mismatch: "+asset+"/"+key)
        name=asset+"_"+key+".jpg"
        (out/name).write_bytes(data)
        report.append({"file":name,"source":"https://polyhaven.com/a/"+asset,"url":obj["url"],"license":"CC0-1.0","sha256":hashlib.sha256(data).hexdigest(),"md5":obj["md5"],"size":len(data)})
(root/"out").mkdir(exist_ok=True)
(root/"out"/"texture_report.json").write_text(json.dumps(report,indent=2))
print("PBR_TEXTURES_OK",len(report))
