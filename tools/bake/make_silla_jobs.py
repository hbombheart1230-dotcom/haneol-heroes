"""신라 구원(400) 고분 시대 왜 일곱 굽기 설정 (2026-12-08, 원화 Codex → Meshy API 이미지→3D·자동 뼈대·Dead).

모델 = assets/models/meshy/silla_wae_*/web.glb (Meshy 자동 뼈대 + Dead 하나). 명량·2·3장 방식 그대로:
대기·걷기·공격·맞음은 한산 왜군·여진 궁수 동작을 옮기고(aim), 쓰러짐·죽음은 자기 파일의 Dead.
시트 칸 이름은 지금 신라가 빌려 쓰는 시트와 같게 (우두머리 = waegun_commander, 창 장 = waegun_elite,
궁수·궁수 장 = waegun_gunner, 졸병 = waegun_soldier, 중장 = waegun_heavy, 방패병 = shield_wa_56).
방패병은 원화에 방패가 붙어 있어 따로 붙이는 방패 소품(shield_prop)을 쓰지 않는다: 버티기 = 대기 두 칸, 무너짐 = 맞음.

쓰기: python tools/bake/make_silla_jobs.py
"""
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import make_ch23_jobs as C  # noqa: E402
import make_myeong_jobs as MJ  # noqa: E402
from make_myeong_jobs import ELITE, M, clip, elite_job, hit, idle, run  # noqa: E402


def jobs():
    bo = elite_job("waegun_commander")
    own = C.own
    return {
        "silla_wae_chief": ("waegun_commander", C._boss(bo, "silla_wae_chief")),
        # 새 우두머리 (12-08 사용자 '응 승인', 옛 장수 그림은 졸병 silla_wae_veteran으로): 금동관·남빛 망토 대수장, 칸은 옛 장수와 같게
        "silla_great_chief": ("waegun_commander", C._boss(bo, "silla_great_chief")),
        "silla_wae_soldier": ("waegun_soldier", C._trash("silla_wae_soldier")),
        "silla_wae_archer": ("waegun_gunner", [idle(), run(), C.shot(), hit()] + own("silla_wae_archer")[:1]
                             + [C.fly("silla_wae_archer")] + own("silla_wae_archer")[1:]),
        "silla_wae_heavy": ("waegun_heavy", [idle(), run(), dict(MJ.THRUST), hit()] + own("silla_wae_heavy")[1:]),
        "silla_wae_shield": ("shield_wa_56", [
            idle(), run(), dict(MJ.THRUST),
            dict(idle(), key="guard", frames=2, fps=3.0), dict(hit(), key="break", frames=6, fps=10.0),
            hit()] + own("silla_wae_shield")[1:]),  # 방패병은 안 넘어짐 (NO_DOWN)
        "silla_wae_spear_cpt": ("waegun_elite", [idle(ELITE[0]), run(), dict(MJ.THRUST), hit(ELITE[0]),
                                                 clip("shout", "Idle", ELITE[0], 6, 8.0)] + own("silla_wae_spear_cpt")),
        "silla_wae_archer_cpt": ("waegun_gunner", [idle(), run(), C.shot(), hit()] + own("silla_wae_archer_cpt")[:1]
                                 + [C.fly("silla_wae_archer_cpt")] + own("silla_wae_archer_cpt")[1:]),
    }


## 손 무기를 한 손뼈에 묶기 (rigid_weapon.gd). 좌표는 기본 자세 꼭짓점을 앞·옆으로 찍어 읽음 (2026-12-07).
## 칼·창 = 캡슐 [p0, p1, r], 활·큰 방패 = 상자 (몸에서 x로 떨어져 있어 상자가 몸을 안 잡음).
RIGID = {
    "silla_wae_soldier": {"bone": "RightHand", "boxes": [[-0.39, 0.86, -0.07, -0.38, 0.1, 0.22, 0.045]]},
    "silla_wae_chief": {"bone": "RightHand", "boxes": [[-0.11, 0.0, 0.278, -0.11, 1.2, 0.278, 0.04]]},
    # 칼끝 (-0.88, 0.02, 0.45) → 손 (점 줄 맞추기, 12-08)
    "silla_great_chief": {"bone": "RightHand", "boxes": [[-0.88, 0.02, 0.452, -0.49, 0.85, 0.06, 0.045]]},
    "silla_wae_archer": {"bone": "LeftHand", "boxes": [[0.25, -0.01, -0.01, 0.39, 1.75, 0.11]]},
    "silla_wae_heavy": {"bone": "RightHand", "boxes": [[-0.212, 0.0, 0.159, -0.216, 1.76, 0.158, 0.04]]},
    "silla_wae_shield": [
        # 큰 방패는 두꺼운 널: 앞면 (z 0.13~0.2, 몸 앞면은 x ≤ 0.111) + 옆·뒷면 (x ≥ 0.19, 왼다리 바깥). 왼팔도 같이 잡혀
        # 방패 든 팔이 몸에 붙는다. 손에 묶으면 걷기 팔 흔들림에 휘둘려 몸통(Spine)에 묶음
        {"bone": "Spine", "boxes": [[0.114, -0.01, 0.125, 0.37, 1.5, 0.21], [0.19, -0.01, -0.21, 0.5, 1.5, 0.125]]},
        {"bone": "RightHand", "boxes": [[-0.365, 0.8, 0.0, -0.478, 0.27, 0.193, 0.045]]}],
    "silla_wae_spear_cpt": {"bone": "RightHand", "boxes": [
        [-0.32, 0.0, 0.176, -0.325, 1.35, 0.175, 0.035], [-0.325, 1.35, 0.175, -0.326, 1.71, 0.174, 0.06]]},
    "silla_wae_archer_cpt": {"bone": "LeftHand", "boxes": [[0.25, -0.01, 0.13, 0.44, 1.75, 0.23]]},
}


if __name__ == "__main__":
    table = {n: (like, anims) for n, (like, anims) in jobs().items()}
    # 새 우두머리: 금동관(1.95m)·펼친 망토가 옛 장수 칸(2.6)을 넘어 넓힘
    MJ.main(table=table, rigid=RIGID, tighten=(), extra={"silla_great_chief": {"ortho_size": 2.9}})
