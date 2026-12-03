"""노량 적 일곱의 굽기 설정(tools/bake/jobs/noryang_*.json) 만들기. 명량 도구(make_myeong_jobs.py)의 동작 옮겨 쓰기를 그대로 쓴다.

모델은 Meshy 웹 뼈대(assets/models/meshy/<이름>/web.glb). 총병만 조총 사격 동작을 한산 조총병에게서 빌린다.

쓰기: python tools/bake/make_noryang_jobs.py
"""
import make_myeong_jobs as base

GUNNER = base.M + "waegun_gunner/animated_extra1.glb"


def jobs():
    out = {}
    for n in ("noryang_ashigaru", "noryang_assassin"):
        out[n] = ("waegun_soldier", base.trash())
    shot = base.borrowed(base.elite_job("waegun_gunner"), "attack", GUNNER)
    out["noryang_gunner"] = ("waegun_gunner", [
        base.idle(), base.run(), shot, base.hit(), base.down(), base.fly(), base.death()])
    myeong = base.jobs()
    out["noryang_ironclad"] = myeong["myeong_inferno"]
    out["noryang_ninja"] = myeong["myeong_shadow"]
    out["noryang_lantern"] = myeong["myeong_ronin"]
    out["noryang_shimazu"] = myeong["myeong_kurushima"]
    return out


## 갑주 보병: 긴 언월도는 왼손, 칼은 오른손 (두 점을 잇는 원통 [p0, p1, 반지름], 모델 앞·옆 점 그림에서 읽음).
RIGID = {
    "noryang_ashigaru": [
        {"bone": "LeftHand", "boxes": [
            [0.11, 0.11, -0.63, 0.2, 0.45, -0.32, 0.045],
            [0.28, 0.8, 0.0, 0.42, 1.34, 0.47, 0.055],
            [0.42, 1.34, 0.47, 0.45, 1.52, 0.63, 0.09],
        ]},
        {"bone": "RightHand", "boxes": [[-0.39, 0.64, -0.19, -0.435, 0.19, 0.33, 0.075]]},
    ],
}
## 긴 도포·옷자락·칼집이 팔다리에 묶여 늘어나는 모델.
TIGHTEN = ("noryang_ashigaru", "noryang_ironclad", "noryang_ninja", "noryang_lantern", "noryang_shimazu")

if __name__ == "__main__":
    base.main(jobs(), RIGID, TIGHTEN)
