"""빌린 그림 바꾸기 (2026-12-08, 사용자 '추천대로' A+B 11종): 다른 적 시트를 빌려 쓰던 적에 자기 시트.

모델 = assets/models/meshy/<적>/web.glb — Meshy 커뮤니티 모델을 로컬에서 30만 면 이하로 줄여
Meshy 자동 뼈대 + Dead (build/codex_art/borrowed/rig_borrowed.py). 명량·2·3장 방식 그대로:
대기·걷기·공격·맞음은 한산 왜군 동작을 옮기고(aim), 쓰러짐(·죽음)은 자기 파일의 Dead.
칸 이름은 지금 빌려 쓰는 시트와 같게 (북잡이 넷 = waegun_drum_soldier: idle·run·attack·hit·down).

쓰기: python tools/bake/make_borrowed_jobs.py
"""
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import make_ch23_jobs as C  # noqa: E402
import make_myeong_jobs as MJ  # noqa: E402
from make_myeong_jobs import ELITE, HEAVY, M, clip, hit, idle, run  # noqa: E402


def drummer(model):
    """북잡이 자리 (부르기·버프 중간): 내려치기 공격 + 자기 Dead로 쓰러짐·날아감·죽음
    (죽음·날아감은 12-08 Meshy 동작 채우기: 정예라 처치 때 쓰러짐이 보인다)."""
    return ([idle(), run(12.7), clip("attack", "Heavy_Hammer_Swing", HEAVY, 6, 10.0), hit()] + C.own(model)[:1]
            + [C.fly(model)] + C.own(model)[1:])


def rider(model):
    """창 장 자리 (waegun_elite 칸: 돌진 run·찌르기 attack·외침 shout + 쓰러짐·죽음)."""
    return [idle(ELITE[0]), run(5.5), dict(MJ.THRUST), hit(ELITE[0]), clip("shout", "Idle", ELITE[0], 6, 8.0)] + C.own(model)


def beast(model, attack):
    """벌레·짐승 졸병 자리 (cc_beetle·cc_mantis 칸 넷) + 자기 Dead로 죽음."""
    return [idle(), run(), attack, hit()] + C.own(model)[1:]


SLAM = clip("attack", "Heavy_Hammer_Swing", HEAVY, 6, 10.0)


def jobs():
    t = {n: ("waegun_drum_soldier", drummer(n)) for n in ("fg_driver", "silla_shaman", "tsushima_sand", "yodong_horn")}
    # 쏘는 칸 = 시위를 놓는 1.0초 (빌리던 tsushima_archer와 같게; 없으면 6칸의 60%인 3칸 — 당기는 중에 화살이 나감, 12-08 검토)
    shot = dict(C.shot(), strike=1.0, times=[0.0, 0.27, 0.45, 0.64, 0.82, 1.0])
    t["tsushima_crossbow"] = ("tsushima_archer", [idle(), run(), shot, hit()] + C.own("tsushima_crossbow")[:1]
                              + [C.fly("tsushima_crossbow")] + C.own("tsushima_crossbow")[1:])
    t["fg_rider"] = ("waegun_elite", rider("fg_rider"))
    t["yodong_rider"] = ("waegun_elite", rider("yodong_rider"))
    t["cc2_toad"] = ("cc_beetle", beast("cc2_toad", dict(SLAM)))
    t["mk_squirrel"] = ("cc_beetle", beast("mk_squirrel", dict(SLAM)))
    t["mk_beast"] = ("cc_mantis", beast("mk_beast", dict(MJ.THRUST)))
    return t


MOUNTED_ORTHO = 3.0  # 말 길이(약 2m)가 칸을 넘지 않게 (북잡이 기본 2.2)

## 굽고 눈으로 본 뒤 고친 값.
FIX = {
    # 요동 뿔나팔수: 창병 모델 왼손에 내려받은 굽은 나무 뿔나팔 (props_horn/horn.glb, CC0 커뮤니티)
    "fg_driver": {"ortho_size": MOUNTED_ORTHO},
    "fg_rider": {"ortho_size": MOUNTED_ORTHO},
    # 묵포도는 흑백 그림 무대라 먹색으로 다시 칠함 (make_ch23_jobs mk_frog과 같은 값)
    # 큰 짐승은 칸을 넘쳐(12-08 첫 굽기 잘림) 카메라를 넓힘
    "mk_squirrel": {"recolor": C.FIX["mk_frog"]["recolor"], "ortho_size": 3.4},
    "mk_beast": {"recolor": C.FIX["mk_frog"]["recolor"], "ortho_size": 4.2},
    "cc2_toad": {"ortho_size": 3.0},
    "yodong_horn": {"prop": [{"shape": "glb", "path": M + "props_horn/horn.glb", "bone": "LeftHand",
                              "pos": [0, 0, 0], "rot": [0, 0, 0], "scale": 0.3}]},
}

## 말 탄 모델 (자동 뼈대가 말을 사람 다리·팔로 봐 말이 구겨짐, 12-08 첫 굽기): 말(탄 사람 다리 아래·말 머리·꼬리)을
## 엉덩이(Hips) 하나에 묶어 통째로 움직이고, 위로는 탄 사람 몸·팔·머리만 움직인다. 상자 좌표 = 기본 자세 꼭짓점 앞·옆 찍기.
RIGID = {
    "fg_driver": {"bone": "Hips", "boxes": [[-2, -1, -2, 2, 1.05, 2], [-2, -1, 0.3, 2, 1.4, 2]]},
    # 말 등·엉덩이(뒤 z < -0.12)는 1.35까지, 머리·목(앞 z > 0.42)은 1.3까지
    "fg_rider": {"bone": "Hips", "boxes": [[-2, -1, -2, 2, 1.0, 2], [-2, -1, 0.42, 2, 1.3, 2], [-2, -1, -2, 2, 1.35, -0.12]]},
}


if __name__ == "__main__":
    table = {n: (like, anims) for n, (like, anims) in jobs().items()}
    MJ.main(table=table, rigid=RIGID, tighten=(), extra=FIX)
