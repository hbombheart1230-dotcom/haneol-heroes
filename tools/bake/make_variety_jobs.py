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


## 다시 칠하기 (12-09 사용자: Agent 몸이 어둡고 탁함 → 한복 색으로 다시 칠해 다시 굽기). tools/bake/recolor.gdshader 4단 밝기 사다리.
## 역할 색 출처: 노트 color_dull/revive_12-08.md 전통색 표 (감색·비색·토황·천청·연두). 붉은 갑옷 왜 수군은 빨강 그대로
## (빌리던 waegun_elite 붉은 갑옷 평균 141,51,57; 사용자 12-08 "빨강이 차라리 나아"). 보라·다홍·주홍 쓰지 않음.
## 4군 6진 바닥이 모래빛이라 그 무대 적에는 토황을 쓰지 않음. 먹 그림 괴물(묵포도·객귀 먹)은 무대 동료(mk_*)처럼 먹 사다리, 밝기만 올림. Agent 텍스처가 어두워(밝은 4분위 ~100/255) gain을 키움.
PALETTES = {
    "gam": ["#12151c", "#2f3d58", "#5d7299", "#d9d6cc"],      # 감색 紺色 (칼·갑옷)
    "bi": ["#101716", "#2e4d48", "#6fa49a", "#dcdccd"],       # 비색 翡色 (활·총)
    "toh": ["#17120e", "#5a3e26", "#a4774a", "#e6dcc6"],      # 토황 土黃色 (털옷·청동·무거움)
    "cheon": ["#10151b", "#33506a", "#79a6c8", "#e0e2da"],    # 천청 天靑色 (무당)
    "yeon": ["#121610", "#3f5a2a", "#93b862", "#e4e6cc"],     # 연두 軟豆色 (그림 속 두꺼비)
    "red": ["#141110", "#4a1a18", "#ae2e2e", "#e8c890"],      # 왜 수군: 따뜻한 먹 → 검붉음 → 붉은 갑옷(색상 0°) + 금빛 끝.
    # 게임 정예 army_tint(파랑)는 붉은 화소에 곱하지 않음 (enemy_live·enemy_rim.gdshader red_keep) → 구운 빨강 그대로 보임
    "meok": ["#0c0d10", "#33373f", "#80858d", "#dcd8ce"],     # 먹
}
COLOR_OF = {
    "yodong_elite_captain": "gam", "tsushima_elite_captain": "gam", "silla_elite_captain": "toh",
    "gu_khitan_shaman": "cheon", "gu_khitan_bow": "bi", "gu_jurchen_horn": "toh", "gu_yan_wall_archer": "bi",
    "gu_ink_beast": "meok", "gu_ink_rain_frog": "meok", "gu_painted_toad": "yeon",
    "my_raid_warrior": "red", "my_gun_leader": "red", "ny_fire_warrior": "red", "ny_twin_blade": "gam", "ny_drum_signal": "red",
    "fg_hunt_bowman": "bi", "fg_forest_brave": "gam", "fg_horn_driver": "cheon",
    "mk_ink_mantis": "meok", "mk_beetle_drummer": "meok",
}


## 부위별 색 (12-09 사용자 "단일색 말고 다양한 색" → "한복색 규칙 빼자, 영웅이랑 너무 다르잖아"): 영웅 색 무리에 맞춤.
## 영웅 idle 시트 실측 (순신·광개토·세종): 채도 중앙 0.35~0.77, 밝기 중앙 0.50~0.77·상위 10% 0.86~0.95, 큰 색 2~3개
## (따뜻한 빨강·금빛 + 차가운 파랑). 그래서 부위 색을 채도·밝기 높게, 하이라이트를 밝게(highlight 0.7, gain 2.0).
## 시료로 보니 몸통은 대부분 매끈한 곳(armor)으로 잡혀 armor가 대표 색, coat는 그 사이 천.
## head 머리·투구, coat 몸통 옷, armor 몸통·다리의 매끈한 곳(갑옷·옻칠), belt 허리띠, legs 바지·각반, hands 손·무기.
REGIONS = {
    # 묵포도 (먹 그림 벌레): 옥빛 초록 갑옷 + 먹 남색 옷 + 금빛 띠 + 보라 다리 + 밝은 연두 머리
    "mk_ink_mantis": {"head": "#8fcf52", "coat": "#24324a", "armor": "#3fa36b", "belt": "#e0a63a", "legs": "#7a4fa0", "hands": "#2a2a30"},
    # 4군 6진 여진: 짙은 파랑 갑옷 + 털옷 갈색 + 주황 띠 + 크림 털모자 + 가죽 다리 + 나무 무기
    "fg_forest_brave": {"head": "#d9c7a0", "coat": "#8a5a32", "armor": "#2f5fa8", "belt": "#e07a2a", "legs": "#4a3424", "hands": "#a0703c"},
    # 노량 왜 수군: 참빨강 갑옷 + 검은 투구 + 짙은 남색 옷 + 금빛 띠 + 남색 바지 + 밝은 쇠 무기
    "ny_fire_warrior": {"head": "#1c1a1c", "coat": "#22284a", "armor": "#c42a2a", "belt": "#e2b04a", "legs": "#3a3f8a", "hands": "#b8c0c8"},
}


def recolor(name):
    if name in REGIONS:
        return {"recolor": {"regions": REGIONS[name], "armor_rough": 0.6, "highlight": 0.6, "shadow_hue": 1.0, "mix": 0.95, "gain": 2.0, "contrast": 1.25,
                            "roughness": 0.65, "specular": 0.25}}
    return {"recolor": {"stops": PALETTES[COLOR_OF[name]], "mix": 0.9, "gain": 1.8, "contrast": 1.15,
                        "roughness": 0.65, "specular": 0.25}}


if __name__ == "__main__":
    t = all_jobs()
    MJ.main(table=t, rigid={}, tighten=(), extra={n: recolor(n) for n in t})
