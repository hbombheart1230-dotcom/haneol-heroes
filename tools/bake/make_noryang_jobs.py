"""노량 적 일곱의 굽기 설정(tools/bake/jobs/noryang_*.json) 만들기. 명량 도구(make_myeong_jobs.py)의 동작 옮겨 쓰기를 그대로 쓴다.

모델은 Meshy 웹 뼈대(assets/models/meshy/<이름>/web.glb). 총병만 조총 사격 동작을 한산 조총병에게서 빌린다.

쓰기: python tools/bake/make_noryang_jobs.py
"""
import make_myeong_jobs as base

GUNNER = base.M + "waegun_gunner/animated_extra1.glb"
GRIP, MUZZLE = [-0.34, 0.86, 0.45], [-0.43, 0.71, 0.76]  # 조총 무사의 총 (기본 자세, 모델 점 그림에서 읽음)
## 시마즈: 검은 옻칠 갑옷에 금 장식 (붉은 구루시마와 구분, 가문 문장은 넣지 않는다). 밝기 4단: 어둠·붉은 옻칠 → 검정, 밝은 판 → 금.
## 우두머리 설정이 대비·채도를 더 올리므로 금은 어두운 놋빛으로 둔다 (밝게 하면 게임에서 노랗게 번진다).
# 시마즈 갑옷: 청동빛+금 (사용자 2026-12-05, 검정은 "시커메 죽죽"). 붉은색은 적 예고 전용이라 피함.
EXTRA = {"noryang_shimazu": {"recolor": {"stops": ["#1b2822", "#568470", "#a07a38", "#dcc283"],
                                         "mix": 1.0, "gain": 1.75, "contrast": 1.1, "roughness": 0.6, "specular": 0.25}}}


def jobs():
    out = {}
    for n in ("noryang_ashigaru", "noryang_assassin"):
        out[n] = ("waegun_soldier", base.trash())
    shot = base.borrowed(base.elite_job("waegun_gunner"), "attack", GUNNER)
    shot["level"] = {"bone": "RightHand", "from": GRIP, "to": MUZZLE}  # 옮긴 동작은 총구가 바닥을 본다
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
    "noryang_gunner": {"bone": "RightHand", "boxes": [GRIP + MUZZLE + [0.065]]},
}
## 긴 도포·옷자락·칼집이 팔다리에 묶여 늘어나는 모델.
TIGHTEN = ("noryang_ashigaru", "noryang_ironclad", "noryang_ninja", "noryang_lantern", "noryang_shimazu")

if __name__ == "__main__":
    base.main(jobs(), RIGID, TIGHTEN, EXTRA)
