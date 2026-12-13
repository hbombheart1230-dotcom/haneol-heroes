"""2·3장 Meshy API 뼈대 모델 굽기 설정 (2026-12-07, 메인 Meshy 뼈대 배치 build/plan/meshy_api_rig_12-07.md).

모델 = assets/models/meshy/<모델>/web.glb (Meshy 자동 뼈대 + Dead 하나). 명량 방식(make_myeong_jobs.py) 그대로:
대기·걷기·공격·맞음은 한산 왜군·여진 궁수 동작을 옮기고(aim), 쓰러짐·죽음은 자기 파일의 Dead.

쓰기: python tools/bake/make_ch23_jobs.py
"""
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import make_myeong_jobs as MJ  # noqa: E402
from make_myeong_jobs import BOSS, ELITE, HEAVY, M, SOLDIER, borrowed, clip, elite_job, hit, idle, run  # noqa: E402

ARCHER = M + "jurchen_archer/jurchen_archer_v2_web_meshyrig.glb"


def own(model):
    """자기 web.glb의 Dead로 쓰러짐·죽음 (명량 down·death와 같은 구간)."""
    f = M + model + "/web.glb"
    return [clip("down", "Dead", f, 8, 10.0, times=[0.31, 1.56, 1.72, 1.87, 1.95, 2.03, 2.34, 2.97]),
            clip("death", "Dead", f, 6, 10.0, yaw=180, start=1.4, end=2.5)]


def fly(model):
    return clip("fly", "Dead", M + model + "/web.glb", 6, 12.0, yaw=180, start=1.5, end=2.0)


def shot():
    return clip("attack", "Archery_Shot_1", ARCHER, 6, 10.0)


# 시트 이름: (모델 폴더, 본뜰 굽기 설정, 동작)
def jobs():
    bo = elite_job("waegun_commander")
    return {
        # 요동 우두머리 모용희 — 시트 자리 murongxi (지금은 와키자카 그림을 가리킴)
        "murongxi": ("yodong_murongxi", "waegun_commander", [
            borrowed(bo, "idle", BOSS[0]), borrowed(bo, "run", BOSS[0]), borrowed(bo, "attack", BOSS[1]),
            borrowed(bo, "hit", BOSS[0]), borrowed(bo, "attack2", BOSS[0]),
            clip("charge", "Walk_Fight_Forward", BOSS[0], 8, 12.0, True),
            clip("slam", "Heavy_Hammer_Swing", HEAVY, 6, 10.0),
            clip("shout", "Charged_Spell_Cast", BOSS[1], 6, 8.0), own("yodong_murongxi")[1]]),
        # 초충도 2 창 개구리 · 묵포도 비 개구리 (중간, 지금 방아깨비 그림)
        "cc2_frog": ("cc2_frog", "waegun_elite", [idle(ELITE[0]), run(), dict(MJ.THRUST), hit(ELITE[0])] + own("cc2_frog")[1:]),  # 중간: 안 넘어짐 → down 없음 (test_sprites)
        "mk_frog": ("mk_frog", "waegun_elite", [idle(ELITE[0]), run(), dict(MJ.THRUST), hit(ELITE[0])] + own("mk_frog")[1:]),  # 중간: 안 넘어짐 → down 없음
        # 4군 6진 털가죽 궁수 (중간, 지금 활 시트 임시)
        "fg_archer": ("fg_archer", "waegun_gunner", [idle(), run(), shot(), hit()] + own("fg_archer")),
        # 요동 후연 창병 (졸병 새 모델)
        "yodong_spear": ("yodong_spear", "waegun_soldier", [idle(), run(), dict(MJ.THRUST), hit()] + own("yodong_spear")[:1]
                         + [fly("yodong_spear")] + own("yodong_spear")[1:]),
        # 초충도 2 메뚜기 궁수 (졸병 새 모델, 벌레에 사람 뼈대 — 눈으로 확인)
        "cc2_hopper_a": ("cc2_hopper_a", "cc_grasshopper", [idle(), run(), shot(), hit()] + own("cc2_hopper_a")),
        # ── 2차 뼈대 (12-07): 면 줄인 뒤 Meshy 자동 뼈대 ──
        # 우두머리 셋 — 시트 자리는 지금 1장 우두머리 그림을 가리키는 폴더 그대로 (tsushima_chief·four_garrisons_chief·mukpodo_squirrel)
        "tsushima_chief": ("tsushima_chief", "waegun_commander", _boss(bo, "tsushima_chief")),
        "four_garrisons_chief": ("four_garrisons_chief", "waegun_commander", _boss(bo, "four_garrisons_chief")),
        "mukpodo_squirrel": ("mukpodo_squirrel", "waegun_commander", _boss(bo, "mukpodo_squirrel")),
        # 중간 둘
        "tsushima_ronin": ("tsushima_ronin", "waegun_elite", [idle(ELITE[0]), run(), dict(MJ.THRUST), hit(ELITE[0]),
                                                             clip("shout", "Idle", ELITE[0], 6, 8.0)] + own("tsushima_ronin")),
        "yodong_archer": ("yodong_archer", "waegun_gunner", [idle(), run(), shot(), hit()] + own("yodong_archer")),
        # 졸병 (요동 후연 보병, 대마도 왜구 둘, 초충도 2 벌레 셋)
        "yodong_soldier": ("yodong_soldier", "waegun_soldier", _trash("yodong_soldier")),
        "tsushima_wako_a": ("tsushima_wako_a", "waegun_soldier", _trash("tsushima_wako_a")),
        "tsushima_wako_c": ("tsushima_wako_c", "waegun_soldier", _trash("tsushima_wako_c")),
        "cc2_insect": ("cc2_insect", "cc_grasshopper", _trash("cc2_insect")),
        "cc2_stalker": ("cc2_stalker", "cc_grasshopper", _trash("cc2_stalker")),
        "cc2_wasp": ("cc2_wasp", "cc_grasshopper", _trash("cc2_wasp")),
    }


def _boss(bo, model):
    return [borrowed(bo, "idle", BOSS[0]), borrowed(bo, "run", BOSS[0]), borrowed(bo, "attack", BOSS[1]),
            borrowed(bo, "hit", BOSS[0]), borrowed(bo, "attack2", BOSS[0]),
            clip("charge", "Walk_Fight_Forward", BOSS[0], 8, 12.0, True),
            clip("slam", "Heavy_Hammer_Swing", HEAVY, 6, 10.0),
            clip("shout", "Charged_Spell_Cast", BOSS[1], 6, 8.0), own(model)[1]]


def _trash(model):
    return [idle(), run(), dict(MJ.THRUST), hit()] + own(model)[:1] + [fly(model)] + own(model)[1:]


# 굽고 눈으로 본 뒤 고친 값 (12-07): 큰 동물·벌레가 칸을 넘쳐 카메라를 넓힘, 묵포도는 흑백이라 먹색으로 다시 칠함.
FIX = {
    # 12-13 사용자 결정: 묵포도 대장 = 복면 산적 다람쥐 (Meshy 커뮤니티 019ddf5a "Werewolf Warrior", CC0, 웹 리메시 100K + 이족 뼈대).
    # 원래 텍스처 색 그대로 (다시 칠하기 없음), 두 단검은 손뼈에만 묶음 (캡슐: 칼끝 → 주먹 아래, 메시 좌표 m).
    "mukpodo_squirrel": {"model": M + "mukpodo_bandit/web.glb", "ortho_size": 3.4,  # 키 1.9m + 큰 꼬리·벌린 다리: 2.8은 칸 밖으로 잘림
                         "rigid": [{"bone": "LeftHand", "boxes": [[0.79, 0.04, 1.32, 0.6, 0.5, 1.12, 0.13]]},
                                   {"bone": "RightHand", "boxes": [[-0.905, 0.04, 1.32, -0.73, 0.5, 1.12, 0.13]]}]},
    "cc2_hopper_a": {"ortho_size": 3.8},
    "cc2_wasp": {"ortho_size": 4.0},
    "cc2_stalker": {"ortho_size": 3.0},
    "mk_frog": {"recolor": {"stops": ["#0c0c0c", "#3a3a3a", "#7a7a7a", "#d8d4cc"], "mix": 1.0, "gain": 1.2,
                            "contrast": 1.2, "roughness": 0.7, "specular": 0.2}},
}


if __name__ == "__main__":
    # MJ.main은 job["model"] = M + 시트 이름 + "/web.glb" — 시트 이름 ≠ 모델 폴더(murongxi)는 extra로 덮어 쓴다.
    models = {n: m for n, (m, _l, _a) in jobs().items()}
    extra = {n: {"model": M + m + "/web.glb"} for n, m in models.items() if n != m}
    for n, f in FIX.items():
        extra.setdefault(n, {}).update(f)
    table = {n: (like, anims) for n, (_m, like, anims) in jobs().items()}
    MJ.main(table=table, rigid={}, tighten=(), extra=extra)
