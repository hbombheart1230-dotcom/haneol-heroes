#!/usr/bin/env python
"""광고 59초·스토어 그림 촬영표 (33). 장면마다 capture.yml 명령을 찍어 준다. 실행은 하지 않는다.

python tools/shots/promo_shots.py                목록
python tools/shots/promo_shots.py C01 <전체 SHA>  그 장면의 명령
콘티와 글은 노트 폴더 promo33/plan.md. 상태(패·기술·아군)의 뜻은 promo_state.gd.
"""
import re
import sys

AP = "res://tools/shots/store_ap.gd"
MENU = "res://tools/shots/store_menu.gd"
FILM = "HH_SHOT_EVERY=1,HH_SHOT_FPS=60,HH_SHOT_MP4=1,HH_SHOT_NO_COMBO=1"
STILL = "HH_SHOT_EVERY=1,HH_SHOT_FPS=60,HH_SHOT_NO_COMBO=1,HH_SHOT_NO_BARS=1"  # 기술을 쓰는 장면은 + HH_SHOT_BEST=1
YI = ("yi_sun_sin", "hansan_1592")
YI2 = ("yi_sun_sin", "myeongnyang_1597")
GW = ("gwanggaeto", "manchuria_395")
SE = ("sejong", "gyeongbokgung_1433")
SA = ("shin_saimdang", "chochungdo")

# id: (무엇, (영웅, 전장), 모드·초·때, 상태 env)
FILM_SHOTS = {
    "C01": ("첫 2초: 다 모은 칼바람(번지는 바람)이 떼를 쓸어 냄", YI, "waves 5 6",
            "HH_SHOT_FOES=10,HH_SHOT_BUILD=charge.3.3.sweep,HH_SHOT_CAST=charge,HH_SHOT_CAST_AT=0.8"),
    "C02": ("한 손가락: 패 없이 걷기·내닫기·베기", YI, "waves 10 2", "HH_SHOT_FOES=5"),
    "C03": ("해룡참(부서지는 용)", YI, "waves 5 5",
            "HH_SHOT_FOES=8,HH_SHOT_BUILD=tap.3.3.sweep,HH_SHOT_CAST=tap,HH_SHOT_CAST_AT=0.8"),
    "C04": ("아군 지원: 학익진", YI, "waves 7 6", "HH_SHOT_FOES=8,HH_SHOT_ALLY=0.5"),
    "C05": ("사임당 화폭(풀리는 화폭)", SA, "waves 7 5",
            "HH_SHOT_FOES=8,HH_SHOT_BUILD=charge.3.3.sweep,HH_SHOT_CAST=charge,HH_SHOT_CAST_AT=0.6"),
    "C06": ("사임당 매화(꽃비)", SA, "waves 5 5",
            "HH_SHOT_FOES=8,HH_SHOT_BUILD=counter.3.3.focus,HH_SHOT_CAST=counter,HH_SHOT_CAST_AT=0.6"),
    "C07": ("세종 정음진(흩날리는 글자)", SE, "waves 5 5",
            "HH_SHOT_FOES=8,HH_SHOT_BUILD=tap.3.3.sweep,HH_SHOT_CAST=tap,HH_SHOT_CAST_AT=0.8"),
    "C08": ("세종 성좌진(터지는 별)", SE, "waves 5 5",
            "HH_SHOT_FOES=8,HH_SHOT_BUILD=charge.3.3.sweep,HH_SHOT_CAST=charge,HH_SHOT_CAST_AT=0.8"),
    "C09": ("광개토 낙뢰(벼락 기둥)", GW, "waves 5 5",
            "HH_SHOT_FOES=8,HH_SHOT_BUILD=charge.3.3.focus,HH_SHOT_CAST=charge,HH_SHOT_CAST_AT=0.8"),
    "C10": ("광개토 정복자의 일격(번지는 땅)", GW, "waves 6 6",
            "HH_SHOT_FOES=8,HH_SHOT_BUILD=counter.3.3.sweep,HH_SHOT_CAST=counter,HH_SHOT_CAST_AT=0.8"),
    "C11": ("변형 고르기: 붓으로 이름 쓰기", YI, "major 5 1", "HH_SHOT_PICK=1.2"),
    "C12": ("구루시마 등장 카드", YI2, "boss 7 0", ""),
    "C13": ("구루시마 싸움: 예고를 보고 피하고 반격", YI2, "boss 20 6",
            "HH_SHOT_BUILD=charge.3.3.sweep-counter.3.3.sweep"),
    "C14": ("끝내기: 울돌목(뻗는 검)", YI2, "boss 8 6",
            "HH_SHOT_KILL=1,HH_SHOT_BOSS_HP=0.05,HH_SHOT_BUILD=counter.3.3.sweep-charge.3.3.sweep,HH_SHOT_CAST=counter,HH_SHOT_CAST_AT=1.0"),
}
STILL_SHOTS = {
    "S1": ("한 손가락 / 칼바람", YI, "waves 12 6", "HH_SHOT_FOES=10,HH_SHOT_BUILD=charge.3.3.sweep,"
           "HH_SHOT_CAST=charge,HH_SHOT_CAST_AT=0.8,HH_SHOT_CAST_EVERY=3"),
    "S3": ("실제 역사 / 구루시마 등장", YI2, "boss 7 0", ""),
    "S4": ("손맛 / 정복자의 일격", GW, "waves 12 6", "HH_SHOT_FOES=10,HH_SHOT_BUILD=counter.3.3.sweep,"
           "HH_SHOT_CAST=counter,HH_SHOT_CAST_AT=0.8,HH_SHOT_CAST_EVERY=3"),
    "S5": ("아군 지원 / 학익진", YI, "waves 6 6", "HH_SHOT_FOES=8,HH_SHOT_ALLY=0.5"),
    "S6": ("우리말 / 변형 고르기", YI, "major 3 1", ""),
    "S7": ("우리 가락 / 세종 정음진", SE, "waves 12 5", "HH_SHOT_FOES=8,HH_SHOT_BUILD=tap.3.3.sweep,"
           "HH_SHOT_CAST=tap,HH_SHOT_CAST_AT=0.8,HH_SHOT_CAST_EVERY=3"),
    "S8": ("그림 속 싸움 / 사임당 화폭", SA, "waves 12 5", "HH_SHOT_FOES=8,HH_SHOT_BUILD=charge.3.3.sweep,"
           "HH_SHOT_CAST=charge,HH_SHOT_CAST_AT=0.8,HH_SHOT_CAST_EVERY=3"),
}


def command(key: str, sha: str) -> str:
    if key == "S2":  # 영웅 고르기는 판이 아니라 메뉴
        script, args, env, fps, size = MENU, "{OUT} ko", "HH_LANG=ko", 30, "1440x2560"
    else:
        film = key in FILM_SHOTS
        what, (hero, stage), args, extra = (FILM_SHOTS if film else STILL_SHOTS)[key]
        script, args = AP, "{OUT} " + args
        env = f"HH_AP_STAGE={stage},HH_AP_HERO={hero},HH_AP_SEEDS=11,HH_AP_MISS=0,HH_LANG=ko," + (FILM if film else STILL)
        env += "," + extra if extra else ""
        if not film and "HH_SHOT_CAST=" in extra:  # 등장 카드·패 고르기·아군은 기술과 상관없이 모든 칸
            env += ",HH_SHOT_BEST=1"
        fps, size = 60, "1080x1920" if film else "1440x2560"
    return (f"MSYS_NO_PATHCONV=1 gh workflow run capture.yml --ref ci/capture -f ref={sha} -f script={script} "
            f"-f args='{args}' -f resolution={size} -f fixed_fps={fps} -f timeout_min=38 -f hh_env={env}")


def main() -> int:
    if len(sys.argv) < 3:
        for k, v in {**FILM_SHOTS, **STILL_SHOTS}.items():
            print(k, v[0], "·", v[1][0], v[1][1], "·", v[2])
        print("S2 우리 영웅 넷 / 영웅 고르기 · store_menu.gd")
        return 0
    key, sha = sys.argv[1:3]
    if not re.fullmatch(r"[0-9a-f]{40}", sha) or (key != "S2" and key not in FILM_SHOTS and key not in STILL_SHOTS):
        print("장면 이름과 40자 SHA가 필요합니다", file=sys.stderr)
        return 2
    print(command(key, sha))
    return 0


if __name__ == "__main__":
    sys.exit(main())
