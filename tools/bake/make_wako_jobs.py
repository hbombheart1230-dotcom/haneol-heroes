"""왜구 궁수 (대마도 1419, 조총 대신 활) 굽기 설정: 노량 갑주 보병(69) 몸에서 무기를 지우고 손에 활(ShieldProp "bow"),
활쏘기는 여진 궁수의 Archery_Shot_1.

쓰기: python tools/bake/make_wako_jobs.py  → tools/bake/jobs/tsushima_archer.json
"""
import io
import json

NAME = "tsushima_archer"


def load(name):
    return json.load(io.open("tools/bake/jobs/%s.json" % name, encoding="utf-8"))


def main():
    job = load("noryang_ashigaru")
    job["name"] = NAME
    # 두 손의 긴 무기는 지운다
    job["rigid"] = [dict(r, hide=True, hide_bone="Spine", hide_point=[0.0, 1.0, -0.15]) for r in job["rigid"]]
    job["shield"] = {"shape": "bow", "bone": "LeftHand", "height": 1.05, "color": "#6b4a2e", "pull": 0.4, "turn": 35.0}
    bow = load("jurchen_archer")
    shot = dict(next(a for a in bow["anims"] if a["key"] == "attack"), aim=True)
    shot["from"] = shot.get("from", bow["model"])
    anims = []
    for a in job["anims"]:
        a = dict(shot) if a["key"] == "attack" else a
        a["shield"] = "down" if a["key"] in ("down", "fly", "death") else "hand"
        anims.append(a)
    job["anims"] = anims
    io.open("tools/bake/jobs/%s.json" % NAME, "w", encoding="utf-8", newline="\n").write(
        json.dumps(job, ensure_ascii=False, indent=2) + "\n")
    print(NAME, [a["key"] for a in anims])


if __name__ == "__main__":
    main()
