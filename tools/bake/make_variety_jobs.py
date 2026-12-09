"""객귀·정예 다양화 (2026-12-09, 메인 전달 사용자 승인 — Meshy Agent 크레딧): 다른 적 시트를 빌려 쓰던 정예·객귀에 자기 몸.

모델 = assets/models/meshy/<적>/web.glb — Meshy Agent로 그림 → 3D(리메시 10만 면 아래), 웹 '이족' 뼈대(MeshyRig 이름) +
'쓰러지다'(Fall_Down, 4.67초) 한 동작만 붙여 받음 (원본 .glb는 저장소에 없음, 장부: 노트 meshy_web_ledger_12-08.md).
대기·걷기·공격·맞음은 한산 왜군 동작을 옮기고(aim — make_myeong_jobs와 같은 방식), 쓰러짐·죽음은 자기 파일의 Fall_Down.
칸 이름은 지금 빌려 쓰는 시트와 같게 (그 적 자료가 부르는 동작 그대로).

쓰기: python tools/bake/make_variety_jobs.py
"""
import io
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(__file__))
import make_myeong_jobs as MJ  # noqa: E402
from make_myeong_jobs import HEAVY, M, clip, hit, idle, run  # noqa: E402

## 자기 Fall_Down 구간 (굽고 눈으로 본 값): 무너지기 시작 → 바닥에 닿음.
FALL_START = 1.0
FALL_END = 2.4


def own_death(model):
    return clip("death", "Fall_Down", M + model + "/web.glb", 6, 10.0, start=FALL_START, end=FALL_END)


def own_down(model):
    """넘어졌다 일어남: Fall_Down 앞(쓰러짐) → 누움 → 거꾸로(일어남). 칸은 넘어진 정도로 고른다."""
    t = [0.0, FALL_START, (FALL_START + FALL_END) / 2, FALL_END, FALL_END, (FALL_START + FALL_END) / 2, FALL_START, 0.0]
    return clip("down", "Fall_Down", M + model + "/web.glb", 8, 10.0, times=t)


## 정예 대장 셋 (물결 정예, 2장 요동·대마도·신라): 빌리던 무거운 졸병 시트 대신.
SWING = clip("attack", "Heavy_Hammer_Swing", HEAVY, 6, 10.0, strike=1.47, times=[0.5, 0.83, 1.0, 1.16, 1.47, 1.83])


def jobs():
    return {
        # 후연 망령 정예병: 극(戟) 찌르기 (kind 6 줄 찌르기), 넘어지지 않는 정예
        "yodong_elite_captain": ("silla_wae_heavy", [idle(), run(), dict(MJ.THRUST), hit(), own_death("yodong_elite_captain")]),
        # 왜구 망령 정예병: 노다치 휘두르기 (kind 0 둘레), hit_weight가 있어 넘어진다
        "tsushima_elite_captain": ("silla_wae_heavy", [idle(), run(), dict(SWING), hit(),
                                                       own_down("tsushima_elite_captain"), own_death("tsushima_elite_captain")]),
        # 왜 망령 정예병 (신라 400년): 고분 시대 판갑·직도·좁은 방패, 줄 찌르기 (kind 6)
        "silla_elite_captain": ("silla_wae_heavy", [idle(), run(), dict(MJ.THRUST), hit(), own_death("silla_elite_captain")]),
    }


## 객귀·정예 (빌리던 시트 → 자기 몸): 빌리던 시트의 칸을 그대로 두고, 동작은 빌리던 작업의 것을 새 뼈대로 옮긴다(aim).
## 쓰러짐·날아감·죽음만 자기 Fall_Down. 칸 이름이 같아야 적 자료(공격·외침 칸)를 고치지 않아도 된다.
BORROWED = {
    "gu_khitan_shaman": "biryeo_soldier",
    "gu_khitan_bow": "biryeo_archer",
    "gu_jurchen_horn": "jurchen_soldier",
    "gu_yan_wall_archer": "yodong_archer",
    "gu_ink_beast": "mk_beast",
    "gu_ink_rain_frog": "mk_frog",
    "gu_painted_toad": "cc2_toad",
    "my_raid_warrior": "waegun_elite",
    "my_gun_leader": "waegun_gunner",
    "ny_fire_warrior": "myeong_inferno",
    "ny_twin_blade": "myeong_shadow",
    "ny_drum_signal": "waegun_drum_soldier",
    "fg_hunt_bowman": "jurchen_archer",
    "fg_forest_brave": "jurchen_elite",
    "fg_horn_driver": "jurchen_soldier",
    "mk_ink_mantis": "mk_mantis",
    "mk_beetle_drummer": "cc_beetle",
}


## 넘어지지 않는 적 (정예·슈퍼아머, 무게 등급 없음): 빌리던 시트에 넘어짐이 있어도 싣지 않는다 (tests/test_sprites.gd
## test_unfallable_enemies_ship_no_down_sheet — 보이지 않는 그림은 APK 용량만 먹음).
NO_DOWN = {"gu_khitan_shaman", "gu_khitan_bow", "gu_jurchen_horn", "fg_hunt_bowman", "fg_horn_driver", "mk_beetle_drummer"}


def own_fly(model):
    """날아감: 무너지기 시작하는 앞 반 (뒤로 젖혀짐)."""
    return clip("fly", "Fall_Down", M + model + "/web.glb", 6, 12.0, start=FALL_START, end=(FALL_START + FALL_END) / 2)


def borrowed_anims(name, like):
    base = json.load(io.open("tools/bake/jobs/%s.json" % like, encoding="utf-8"))
    own = {"down": own_down, "fly": own_fly, "death": own_death}
    out = []
    for a in base["anims"]:
        if a["key"] == "down" and name in NO_DOWN:
            continue
        if a["key"] in own:
            out.append(own[a["key"]](name))
            continue
        a = dict(a)
        a.setdefault("from", base["model"])  # 빌리던 모델의 클립을 새 뼈대로
        out.append(a)
    return out


def all_jobs():
    t = jobs()
    t.update({n: (like, borrowed_anims(n, like)) for n, like in BORROWED.items()
              if os.path.exists("assets/models/meshy/%s/web.glb" % n)})
    return t


## 색 (12-09 사용자 "원화 색감대로 다 돌려"): 다시 칠하기를 모두 뺀다. 원래 텍스처 색 그대로, 굽기 빛만 원화 밝기에 맞춘다.
## 첫 굽기가 어둡고 탁했던 까닭: Agent 텍스처 albedo가 원래 어둡고(밝기 중앙 0.22~0.33) 굽기 빛(주광 1.2·주변 0.6)이 약했고,
## 빌린 작업의 먹 번짐(wash 0.5, 영웅 0.25)이 종이·먹 색으로 섞었음. Agent 원화 실측 밝기 중앙 0.28~0.34·상위 0.56~0.67.
LIGHT = {"key": 1.7, "ambient": 1.1}
## 칸 크기 (12-09 사용자 승인: 세부가 살게 영웅처럼, APK +25~30MB 감수): 160 → 256px, 같은 ortho 2.4라 화면 크기를 지키려면
## 적 자료 sprite_scale을 160/256배로 (tools/bake/make_variety_jobs.py --scale 이 한 번 고침, 굽기 전에만). 저장 품질 0.75 (먹 시트 기본 0.5).
## 테두리 폭(rim_width·ink_px_override)은 텍스처 화소 단위라 256/160배로 따로 올림 (5→8, 먹선 1.5·2.0→2.4·3.2, 독립 검토 12-09).
FRAME = 256
INK = {"inner_line": 0.0, "line_px": 1.6, "wash_amount": 0.25, "grain": 0.0}  # 영웅 순신 작업과 같음


def look(name, base_ink):
    ink = dict(base_ink or {})
    ink.update(INK)
    return {"light": LIGHT, "ink": ink, "frame": FRAME, "lossy_quality": 0.75}


def rescale_enemy_data(old=160, new=FRAME):
    """적 자료 sprite_scale을 old/new배로 (한 번만: 이미 바뀐 것은 시트 frame_size로 알아서 건너뜀)."""
    for n in all_jobs():
        p = "data/enemies/%s.tres" % n
        t = io.open(p, encoding="utf-8").read()
        m = re.search(r"^sprite_scale = ([0-9.]+)$", t, re.M)
        sheet = io.open("assets/sprites/%s/%s.tres" % (n, n), encoding="utf-8").read()
        if not m or ("frame_size = %d" % new) in sheet:
            continue
        v = round(float(m.group(1)) * old / new, 4)
        io.open(p, "w", encoding="utf-8", newline="\n").write(t.replace(m.group(0), "sprite_scale = %s" % v))
        print(n, m.group(1), "->", v)


if __name__ == "__main__":
    if "--scale" in sys.argv:
        rescale_enemy_data()
        sys.exit(0)
    t = all_jobs()
    MJ.main(table=t, rigid={}, tighten=(), extra={n: look(n, None) for n in t})
