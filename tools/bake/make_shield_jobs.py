"""방패병의 굽기 설정(tools/bake/jobs/shield_*.json) 만들기.

몸은 있는 졸병(명량 창병 56·노량 갑주 보병 69·여진 졸병·비려 졸병), 방패는 KayKit(CC0) 메시를 나무 결로 칠해 몸 앞에 세운다
(tools/bake/shield_prop.gd). 동작: 대기·걷기·밀치기(attack)·버티기(guard)·무너짐(break)·맞음·넘어짐·죽음.

쓰기: python tools/bake/make_shield_jobs.py
"""
import io
import json
import bright_look as BL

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


def north_anims(like):
    own = json.load(io.open("tools/bake/jobs/%s.json" % like, encoding="utf-8"))["anims"]
    got = [a for a in own if a["key"] in ("idle", "run", "attack", "hit")]
    return got + [base.down(), base.death()]


## 방패병은 안 넘어진다(슈퍼아머): 쓰는 세 시트엔 넘어짐(down)을 굽지 않는다 (a3fc1648, test_shield_art NO_DOWN). 안 쓰는 69판은 그대로.
NO_DOWN = ("shield_wa_56", "shield_north", "shield_biryeo")


def main():
    table = {
        "shield_wa_56": ("myeong_ashigaru", WA),
        "shield_wa_69": ("noryang_ashigaru", WA),
        "shield_north": ("jurchen_soldier", NORTH),  # 여진 (4군 6진)
        "shield_biryeo": ("biryeo_soldier", NORTH),  # 비려 (요동)
    }
    for name, (like, shield_cfg) in table.items():
        job = json.load(io.open("tools/bake/jobs/%s.json" % like, encoding="utf-8"))
        job["name"] = name
        if like in BL.SHEETS:  # 빌린 본 작업이 밝은 굽기(256px)로 바뀌어도 방패병은 예전 굽기 그대로 (적 자료 배율이 160px 기준)
            job.pop("light", None)
            job.update(frame=BL.OLD_FRAME, lossy_quality=0.5,
                       ink={"inner_line": 0.1, "line_px": 1.6, "wash_amount": 0.5, "grain": 0.05})
        anims = north_anims(like) if shield_cfg is NORTH else job["anims"]
        for a in anims:
            if a.get("from", "").endswith("myeong_skull_ninja/web.glb"):
                a["aim"] = True
        job["anims"] = [a for a in body(anims) if not (a["key"] == "down" and name in NO_DOWN)]
        job["shield"] = shield_cfg
        if like == "noryang_ashigaru":  # 왼손 언월도 자리에 방패: 언월도는 지운다
            job["rigid"] = [dict(r, hide=True, hide_bone="Spine", hide_point=[0.0, 1.0, -0.15]) if r["bone"] == "LeftHand" else r
                            for r in noryang.RIGID["noryang_ashigaru"]]
        save(job)


def save(job):
    io.open("tools/bake/jobs/%s.json" % job["name"], "w", encoding="utf-8", newline="\n").write(
        json.dumps(job, ensure_ascii=False, indent=2) + "\n")
    print(job["name"], [a["key"] for a in job["anims"]])


if __name__ == "__main__":
    main()
