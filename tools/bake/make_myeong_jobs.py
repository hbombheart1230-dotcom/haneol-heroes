"""명량 적 일곱의 굽기 설정(tools/bake/jobs/myeong_*.json) 만들기.

모델은 Meshy 웹 뼈대(assets/models/meshy/<이름>/web.glb). 동작은 새로 사지 않고 있는 것을 옮겨 쓴다:
대기·걷기·공격·맞음 = 한산 왜군 API 뼈대 동작("from"), 쓰러짐·죽음 = 해골 자객 웹 파일의 Dead.
틀 크기·수묵·압축은 한산 같은 급 설정을 그대로 본뜬다.

쓰기: python tools/bake/make_myeong_jobs.py [--force=이름,이름]
**이미 있는 일감은 덮어쓰지 않는다** (write): 만든 뒤 JSON에서 손으로 고친 것(팔 묶기·창 겨눔·방패 상자, 12-29)이 정본이다.
처음부터 다시 만들 때만 --force에 이름을 적는다. 이 main을 빌려 쓰는 다른 make_*_jobs.py도 같다.
"""
import io
import json
import os
import sys
import bright_look as BL

M = "res://assets/models/meshy/"
DEAD = M + "myeong_skull_ninja/web.glb"
SOLDIER = (M + "waegun_soldier/animated.glb", M + "waegun_soldier/animated_extra1.glb")
HEAVY = M + "waegun_heavy/animated.glb"
ELITE = (M + "waegun_elite/animated.glb", M + "waegun_elite/animated_extra1.glb")
BOSS = (M + "waegun_commander/animated.glb", M + "waegun_commander/animated_extra1.glb")


def clip(key, src, frm, frames, fps, loop=False, **more):
    d = {"key": key, "src": src, "from": frm, "frames": frames, "fps": fps, "loop": loop}
    d.update(more)
    return d


def idle(frm=SOLDIER[0]):
    return clip("idle", "Idle", frm, 4, 6.0, True, start=0.0, end=1.6)


def run(fps=8.0):
    return clip("run", "Walk_Fight_Forward", HEAVY, 8, fps, True)


def hit(frm=SOLDIER[0]):
    return clip("hit", "Hit_Reaction", frm, 3, 12.0, times=[0.15, 0.35, 0.6])


def down():
    return clip("down", "Dead", DEAD, 8, 10.0, times=[0.31, 1.56, 1.72, 1.87, 1.95, 2.03, 2.34, 2.97])


def death():
    return clip("death", "Dead", DEAD, 6, 10.0, yaw=180, start=1.4, end=2.5)


def fly():
    return clip("fly", "Dead", DEAD, 6, 12.0, yaw=180, start=1.5, end=2.0)


THRUST = clip("attack", "Thrust_Slash", SOLDIER[1], 6, 10.0, strike=2.1, times=[1.45, 1.65, 1.8, 2.1, 2.3, 2.6])  # yaw 없음: 옮긴 몸은 이미 앞을 본다 (180이면 등을 보이고 친다, 12-29)


def trash():
    return [idle(), run(), dict(THRUST), hit(), down(), fly(), death()]


def elite_job(src):
    base = json.load(io.open("tools/bake/jobs/%s.json" % src, encoding="utf-8"))
    return {a["key"]: a for a in base["anims"]}


def borrowed(base, key, frm):
    d = dict(base[key])
    d["from"] = frm
    d["src"] = d["src"].replace(" ", "_").replace("-", "_")
    return d


def jobs():
    out = {}
    for n in ("myeong_ashigaru", "myeong_skull_ninja", "myeong_dark_ninja"):
        out[n] = ("waegun_soldier", trash())
    out["myeong_shadow"] = ("waegun_gunner", trash())
    out["myeong_ronin"] = ("waegun_gunner", [idle(), run(), dict(THRUST), hit(), down(), death()])
    el = elite_job("waegun_elite")
    out["myeong_inferno"] = ("waegun_elite", [
        idle(ELITE[0]), run(), borrowed(el, "attack", ELITE[1]), hit(ELITE[0]),
        clip("shout", "Idle", ELITE[0], 6, 8.0), down(), death()])
    bo = elite_job("waegun_commander")
    out["myeong_kurushima"] = ("waegun_commander", [
        borrowed(bo, "idle", BOSS[0]), borrowed(bo, "run", BOSS[0]), borrowed(bo, "attack", BOSS[1]),
        borrowed(bo, "hit", BOSS[0]), borrowed(bo, "attack2", BOSS[0]),
        clip("charge", "Walk_Fight_Forward", BOSS[0], 8, 12.0, True),
        clip("slam", "Heavy_Hammer_Swing", HEAVY, 6, 10.0),
        clip("shout", "Charged_Spell_Cast", BOSS[1], 6, 8.0), death()])
    return out


## 손에 든 긴 무기를 한 손에 단단히 묶기 (tools/bake/rigid_weapon.gd, 숫자 일곱 = 두 점을 잇는 원통 [p0, p1, 반지름]).
## 창병: 창대는 바닥에서 앞으로 기운 곧은 선, 위쪽 창날은 넓어서 따로.
RIGID = {
    "myeong_ashigaru": {"bone": "RightHand", "boxes": [
        [-0.09, 0.0, 0.01, -0.11, 1.15, 0.255, 0.05],
        [-0.11, 1.15, 0.255, -0.14, 1.72, 0.41, 0.09],
    ]},
}


## 긴 도포·망토·칼집이 팔다리에 묶여 늘어나는 모델.
TIGHTEN = ("myeong_ashigaru", "myeong_dark_ninja", "myeong_ronin", "myeong_shadow")


## 자동 뼈대가 다리 살을 손에 묶은 몸 (SkinTighten "to_legs", m)
TO_LEGS = {"myeong_ashigaru": 0.12, "myeong_dark_ninja": 0.1}
## 걷기 8칸 재생 속도: 이동 속도에 맞춤 (221→14, 150→11, 140→10, 120→9; 2026-12-04 걷기 미끄러짐). 노량도 여기.
RUN_FPS = {"myeong_ashigaru": 14.0, "myeong_skull_ninja": 14.0, "myeong_dark_ninja": 14.0, "myeong_inferno": 11.0,
           "myeong_shadow": 10.0, "myeong_ronin": 9.0, "noryang_ashigaru": 14.0, "noryang_assassin": 14.0,
           "noryang_gunner": 11.0, "noryang_ironclad": 11.0, "noryang_ninja": 10.0, "noryang_lantern": 9.0}


def write(job):
    """일감 JSON을 쓴다. 이미 있으면 그대로 두고 False (--force=이름,이름에 적은 것만 덮어쓴다)."""
    path = "tools/bake/jobs/%s.json" % job["name"]
    force = [n for a in sys.argv[1:] if a.startswith("--force=") for n in a[8:].split(",")]
    if os.path.exists(path) and job["name"] not in force:
        print("그대로 둠 (이미 있음, 덮어쓰려면 --force=%s): %s" % (job["name"], path))
        return False
    io.open(path, "w", encoding="utf-8", newline="\n").write(json.dumps(job, ensure_ascii=False, indent=2) + "\n")
    return True


def main(table=None, rigid=RIGID, tighten=TIGHTEN, extra=None):
    for name, (like, anims) in (table or jobs()).items():
        base = json.load(io.open("tools/bake/jobs/%s.json" % like, encoding="utf-8"))
        job = {"name": name, "model": M + name + "/web.glb"}
        job.update({k: base[k] for k in ("ortho_size", "frame", "style", "ink", "lossy_quality")})
        for a in anims:
            if a.get("from") == job["model"]:
                del a["from"]  # 자기 파일의 동작은 그대로
            elif "from" in a:
                a["aim"] = True  # 뼈 축·기본 자세가 달라 방향을 맞춰 옮긴다
        for a in anims:
            if a["key"] == "run":
                a["fps"] = RUN_FPS.get(name, a["fps"])
        job["anims"] = anims
        if name in tighten:
            job["tighten"] = {"arm": 0.14, "leg": 0.18}
            if name in TO_LEGS:
                job["tighten"]["to_legs"] = TO_LEGS[name]
        if name in rigid:
            job["rigid"] = rigid[name]
        job.update((extra or {}).get(name, {}))
        if name in BL.SHEETS:  # 1장보다 칙칙했던 시트: 밝은 굽기 (tools/bake/bright_look.py)
            job.update(BL.look(job))
        if write(job):
            print(name, [a["key"] for a in anims])


if __name__ == "__main__":
    main()
