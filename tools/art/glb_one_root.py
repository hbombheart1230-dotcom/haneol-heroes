"""glTF(.glb) 장면 뿌리가 둘 이상이면(메시 노드와 뼈대 노드가 따로) 둘째부터 첫 뿌리 아래로 옮긴다.
Godot 가져오기가 스킨 메시와 Skeleton3D를 잇지 못해 아무것도 안 그려지던 커뮤니티 늑대(Lobo, 12-08)용.
JSON 덩이만 고치고 바이너리 덩이는 그대로 둔다.  사용: python tools/art/glb_one_root.py <파일.glb>...
"""
import json, struct, sys


def fix(path):
    b = open(path, "rb").read()
    magic, ver, _ = struct.unpack("<III", b[:12])
    jlen, jtype = struct.unpack("<II", b[12:20])
    j = json.loads(b[20:20 + jlen])
    rest = b[20 + jlen:]
    scene = j["scenes"][j.get("scene", 0)]
    roots = scene["nodes"]
    if len(roots) < 2:
        print(path, "one root already"); return
    first = j["nodes"][roots[0]]
    first.setdefault("children", []).extend(roots[1:])
    scene["nodes"] = [roots[0]]
    js = json.dumps(j, separators=(",", ":")).encode("utf-8")
    js += b" " * ((4 - len(js) % 4) % 4)
    out = struct.pack("<III", magic, ver, 12 + 8 + len(js) + len(rest)) + struct.pack("<II", len(js), jtype) + js + rest
    open(path, "wb").write(out)
    print(path, "moved roots", roots[1:], "under", roots[0])


if __name__ == "__main__":
    for p in sys.argv[1:]:
        fix(p)
