"""방패병·세우는 나무 방패의 굽기 설정(tools/bake/jobs/shield_*.json, silla_wood_shield_kk.json) 만들기.

몸은 있는 졸병(명량 창병 56·노량 갑주 보병 69·여진 졸병), 방패는 KayKit(CC0) 메시를 나무 결로 칠해 몸 앞에 세운다
(tools/bake/shield_prop.gd). 동작: 대기·걷기·밀치기(attack)·버티기(guard)·무너짐(break)·맞음·넘어짐·죽음.

쓰기: python tools/bake/make_shield_jobs.py
"""
import io
import json
import sys

import make_myeong_jobs as base
import make_noryang_jobs as noryang

KNIGHT = "res://assets/models/kaykit/Knight.glb"


def shield(node, color, height=1.0, **more):
    d = {"scene": KNIGHT, "node": node, "color": color, "height": height, "forward": 0.38, "bone": "Spine"}
    d.update(more)
    return d


WA = shield("Rectangle_Shield", "#8c5f36", 1.05)
NORTH = shield("Round_Shield", "#6e5034", 0.82)


def body(key_src):
    """졸병 동작에 방패 자세를 얹는다: 밀치기 = 공격 동작 + 방패 내지름, 버티기 = 대기, 무너짐 = 맞음 + 방패 떨어짐."""
    got = {a["key"]: a for a in key_src}
    guard = dict(got["idle"], key="guard", frames=2, fps=3.0, shield="hold")
    broke = dict(got["hit"], key="break", frames=6, fps=10.0, shield="break")
    broke.pop("times", None)
    out = [got["idle"], got["run"], dict(got["attack"], shield="push"), guard, broke, got["hit"],
           dict(got["down"], shield="down"), dict(got["death"], shield="down")]
    return out


def north_anims():
    own = json.load(io.open("tools/bake/jobs/jurchen_soldier.json", encoding="utf-8"))["anims"]
    got = [a for a in own if a["key"] in ("idle", "run", "attack", "hit")]
    return got + [base.down(), base.death()]


def main():
    table = {
        "shield_wa_56": ("myeong_ashigaru", WA),
        "shield_wa_69": ("noryang_ashigaru", WA),
        "shield_north": ("jurchen_soldier", NORTH),
    }
    for name, (like, shield_cfg) in table.items():
        job = json.load(io.open("tools/bake/jobs/%s.json" % like, encoding="utf-8"))
        job["name"] = name
        anims = job["anims"] if like != "jurchen_soldier" else north_anims()
        for a in anims:
            if a.get("from", "").endswith("myeong_skull_ninja/web.glb"):
                a["aim"] = True
        job["anims"] = body(anims)
        job["shield"] = shield_cfg
        if like == "noryang_ashigaru":  # 왼손 언월도 자리에 방패: 언월도는 지운다
            job["rigid"] = [dict(r, hide=True, hide_bone="Spine", hide_point=[0.0, 1.0, -0.15]) if r["bone"] == "LeftHand" else r
                            for r in noryang.RIGID["noryang_ashigaru"]]
        save(job)
    stand = json.load(io.open("tools/bake/jobs/jurchen_soldier.json", encoding="utf-8"))
    stand.update(name="silla_wood_shield_kk", frame=192, ortho_size=1.7,
                 shield=shield("Rectangle_Shield", "#8c5f36", 1.2, forward=0.0, hide_model=True))
    stand["anims"] = [dict(stand["anims"][0], frames=1, loop=True)]
    save(stand)
    print("구운 뒤: python tools/bake/make_shield_jobs.py --stand (앞면 한 칸만 남김)")


def crop_stand():
    """세워 두는 방패: 8방향으로 구운 것에서 화면을 보는 칸(방향 2)만 남기고 한 방향 시트로 (늘 영웅 쪽 앞면)."""
    from PIL import Image

    root = "assets/sprites/silla_wood_shield_kk"
    im = Image.open(root + "/idle.png").convert("RGBA")
    f = im.width
    if im.height == f:
        return
    im.crop((0, 2 * f, f, 3 * f)).save(root + "/idle.png")
    res = io.open(root + "/silla_wood_shield_kk.tres", encoding="utf-8").read()
    res = res.replace("directions = 8", "directions = 1")
    io.open(root + "/silla_wood_shield_kk.tres", "w", encoding="utf-8", newline="\n").write(res)


def save(job):
    io.open("tools/bake/jobs/%s.json" % job["name"], "w", encoding="utf-8", newline="\n").write(
        json.dumps(job, ensure_ascii=False, indent=2) + "\n")
    print(job["name"], [a["key"] for a in job["anims"]])


if __name__ == "__main__":
    crop_stand() if "--stand" in sys.argv else main()
