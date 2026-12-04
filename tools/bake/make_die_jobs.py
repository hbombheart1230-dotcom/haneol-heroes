"""비려·여진 시트에 죽음·날아감 동작 더하기 (왜군 시트와 같은 원본 동작). 있던 칸은 다시 굽지 않는다.

쓰기: python tools/bake/make_die_jobs.py jobs    → tools/bake/jobs/<이름>_die.json (새 동작만)
      (그 이름들을 bake_sprites.gd --only= 로 굽는다)
      python tools/bake/make_die_jobs.py merge   → 구운 칸을 원래 시트에 붙이고, 원래 작업 파일에도 적고, 임시 것을 지운다
"""
import io
import json
import os
import shutil
import subprocess
import sys

# 새 동작을 빌려 올 왜군 작업 (같은 역할)
ROLE = {
    "biryeo_soldier": ("waegun_soldier", ["fly", "death"]),
    "biryeo_archer": ("waegun_soldier", ["fly", "death"]),
    "jurchen_soldier": ("waegun_soldier", ["fly", "death"]),
    "jurchen_archer": ("waegun_soldier", ["fly", "death"]),
    "biryeo_heavy": ("waegun_heavy", ["death"]),
    "jurchen_heavy": ("waegun_heavy", ["death"]),
    "biryeo_elite": ("waegun_elite", ["death"]),
    "jurchen_elite": ("waegun_elite", ["death"]),
}


def load(name):
    return json.load(io.open("tools/bake/jobs/%s.json" % name, encoding="utf-8"))


def save(job):
    io.open("tools/bake/jobs/%s.json" % job["name"], "w", encoding="utf-8", newline="\n").write(
        json.dumps(job, ensure_ascii=False, indent=2) + "\n")


def new_anims(name):
    donor, keys = ROLE[name]
    out = [dict(a) for a in load(donor)["anims"] if a["key"] in keys]
    for a in out:
        if "meshyrig" in load(name)["model"]:  # MeshyWeb 뼈대: 빌려 온 동작은 방향 맞추기
            a["aim"] = True
    return out


def jobs():
    for name in ROLE:
        job = load(name)
        job["name"] = name + "_die"
        job["anims"] = new_anims(name)
        save(job)
    print(" ".join(n + "_die" for n in ROLE))


def merge():
    for name in ROLE:
        tmp = name + "_die"
        anims = new_anims(name)
        quality = load(name).get("lossy_quality", 0.5)
        for a in anims:
            subprocess.check_call([sys.executable, "tools/bake/merge_sheet_anim.py", name, a["key"], tmp])
            io.open("assets/sprites/%s/%s.png.import" % (name, a["key"]), "w", encoding="utf-8", newline="\n").write(
                '[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n\n'
                "compress/mode=1\ncompress/lossy_quality=%s\nmipmaps/generate=false\n" % quality)
        job = load(name)
        job["anims"] = [a for a in job["anims"] if a["key"] not in [b["key"] for b in anims]] + anims
        save(job)
        os.remove("tools/bake/jobs/%s.json" % tmp)
        shutil.rmtree("assets/sprites/" + tmp)


if __name__ == "__main__":
    {"jobs": jobs, "merge": merge}[sys.argv[1]]()
