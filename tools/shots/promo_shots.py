#!/usr/bin/env python
"""광고 59초·스토어 그림 촬영표 (33). 장면마다 capture.yml 명령을 찍어 준다. 실행은 하지 않는다.

python tools/shots/promo_shots.py                목록
python tools/shots/promo_shots.py C01 <전체 SHA> [en]  그 장면의 명령 (en = 게임 말을 영어로: 영어 스토어 그림)
콘티와 글은 노트 폴더 promo33/plan.md. 상태(패·기술·아군)의 뜻은 promo_state.gd.
"""
import re
import sys

AP = "res://tools/shots/store_ap.gd"
MENU = "res://tools/shots/store_menu.gd"
FILM = "HH_SHOT_EVERY=1,HH_SHOT_FPS=60,HH_SHOT_MP4=1,HH_SHOT_CRF=20,HH_SHOT_NO_COMBO=1,HH_SHOT_NO_BARS=1"
STILL = "HH_SHOT_EVERY=1,HH_SHOT_FPS=60,HH_SHOT_NO_COMBO=1,HH_SHOT_NO_BARS=1"  # 기술을 쓰는 장면은 + HH_SHOT_BEST=1
YI = ("yi_sun_sin", "hansan_1592")
YI2 = ("yi_sun_sin", "myeongnyang_1597")
GW = ("gwanggaeto", "manchuria_395")
GW2 = ("gwanggaeto", "silla_relief_400")  # 만주 5~6물결(적 본진)은 바닥이 보라라 사임당처럼 보임 (12-28)
SE = ("sejong", "tsushima_1419")  # 경복궁은 어두워 금빛 글자와 영웅이 묻힘 (12-28 시험)
SA = ("shin_saimdang", "chochungdo")

# id: (무엇, (영웅, 전장), 모드·초·때, 상태 env)
FILM_SHOTS = {
    "C01": ("첫 2초: 다 모은 칼바람(번지는 바람) 하나만", YI, "waves 5 6",
            "HH_SHOT_FOES=10,HH_SHOT_BUILD=charge.3.3.sweep,HH_SHOT_CAST=charge,HH_SHOT_CAST_AT=0.8,HH_SHOT_SOLO=1"),
    "C02": ("한 손가락: 패 없이 걷기·내닫기·베기", YI, "waves 12 2", "HH_SHOT_FOES=5"),
    "C03": ("해룡참(부서지는 용)", YI, "waves 5 4",  # 한산 3~4물결 갑판이 밝음, 5~6은 까맘
            "HH_SHOT_FOES=8,HH_SHOT_BUILD=tap.3.3.sweep,HH_SHOT_CAST=tap,HH_SHOT_CAST_AT=0.8,HH_SHOT_SOLO=1"),
    "C04": ("아군 지원: 학익진 (기술은 쉼)", YI, "waves 7 3", "HH_SHOT_FOES=10,HH_SHOT_ALLY=0.5,HH_SHOT_SOLO=1"),
    "C05": ("사임당 화폭(풀리는 화폭)", SA, "waves 7 5",
            "HH_SHOT_FOES=8,HH_SHOT_BUILD=charge.3.3.sweep,HH_SHOT_CAST=charge,HH_SHOT_CAST_AT=0.6,HH_SHOT_SOLO=1"),
    "C07": ("세종 정음진(흩날리는 글자)", SE, "waves 7 5",
            "HH_SHOT_FOES=8,HH_SHOT_BUILD=tap.3.3.sweep,HH_SHOT_CAST=tap,HH_SHOT_CAST_AT=0.8,HH_SHOT_CAST_EVERY=2.4,HH_SHOT_SOLO=1"),
    "C09": ("광개토 낙뢰(벼락 기둥)", GW2, "waves 5 2",
            "HH_SHOT_FOES=8,HH_SHOT_BUILD=charge.3.3.focus,HH_SHOT_CAST=charge,HH_SHOT_CAST_AT=0.8,HH_SHOT_SOLO=1"),
    "C10": ("광개토 정복자의 일격(번지는 땅)", GW, "waves 6 6",
            "HH_SHOT_FOES=8,HH_SHOT_BUILD=counter.3.3.sweep,HH_SHOT_CAST=counter,HH_SHOT_CAST_AT=0.8,HH_SHOT_SOLO=1"),
    # 어느 기술이 먼저 차는지는 판마다 달라, 고른 뒤 바로 그 기술이 나가는 칸을 쓴다
    "C11": ("변형 고르기: 붓으로 이름 쓰기, 고른 뒤의 싸움", YI, "major 9 1", "HH_SHOT_PICK=1.6"),
    "C12": ("구루시마 등장 카드", YI2, "boss 7 0", ""),
    "C13A": ("구루시마 싸움: 예고를 못 보고 맞음", YI2, "boss 15 6",
             "HH_AP_MISS=1,HH_SHOT_BUILD=charge.3.3.sweep-counter.3.3.sweep"),
    "C13B": ("구루시마 싸움: 피하고 반격", YI2, "boss 20 6",
             "HH_SHOT_BUILD=charge.3.3.sweep-counter.3.3.sweep"),
    "C14": ("끝내기: 울돌목(뻗는 검)", YI2, "frenzy 8 1",
            "HH_SHOT_KILL=1,HH_SHOT_SOLO=1,HH_SHOT_BUILD=counter.3.3.sweep-charge.3.3.sweep,"
            "HH_SHOT_CAST=counter,HH_SHOT_CAST_AT=1.0,HH_SHOT_CAST_EVERY=1.5"),
}
# 59초 판 v4 (12-28): 원정·함께 싸우기·땅에서 싸우는 아군 지원·다른 대장 둘. 배가 나오는 전장은 아군 지원에 쓰지 않는다
SOLO8 = "HH_SHOT_FOES=8,HH_SHOT_SOLO=1,HH_SHOT_CAST_AT=0.6,"
FILM_SHOTS.update({
    "E1": ("원정: 순신이 신라 구원에서 파도격", ("yi_sun_sin", "silla_relief_400"), "waves 5 2", SOLO8 + "HH_SHOT_BUILD=dash.3.3.sweep,HH_SHOT_CAST=dash,HH_SHOT_CAST_EVERY=2.5"),
    "E2": ("원정: 광개토가 초충도에서 정복자의 일격", ("gwanggaeto", "chochungdo"), "waves 7 5", SOLO8 + "HH_SHOT_BUILD=counter.3.3.sweep,HH_SHOT_CAST=counter,HH_SHOT_CAST_EVERY=3"),
    "E3": ("원정: 세종이 만주에서 성좌진", ("sejong", "manchuria_395"), "waves 7 2", SOLO8 + "HH_SHOT_BUILD=charge.3.3.sweep,HH_SHOT_CAST=charge"),
    "E4": ("원정: 사임당이 4군에서 매화 만개", ("shin_saimdang", "four_garrisons_1443"), "waves 5 3", SOLO8 + "HH_SHOT_BUILD=counter.3.3.sweep,HH_SHOT_CAST=counter,HH_SHOT_CAST_EVERY=3"),
    "H1": ("함께 싸우기: 신라 구원의 순신이 광개토를 부름", ("yi_sun_sin", "silla_relief_400"), "waves 5 3", "HH_SHOT_FOES=10,HH_SHOT_SOLO=1,HH_SHOT_SUMMON=0.6"),
    "H2": ("함께 싸우기: 초충도의 세종이 사임당을 부름", ("sejong", "chochungdo"), "waves 5 3", "HH_SHOT_FOES=10,HH_SHOT_SOLO=1,HH_SHOT_SUMMON=0.6"),
    "H3": ("함께 싸우기: 신라 구원의 사임당이 광개토를 부름", ("shin_saimdang", "silla_relief_400"), "waves 5 2", "HH_SHOT_FOES=9,HH_SHOT_SOLO=1,HH_SHOT_SUMMON=0.6"),
    "E5": ("원정: 순신이 초충도에서 파도격 (33 SHA로)", ("yi_sun_sin", "chochungdo"), "waves 5 3", SOLO8 + "HH_SHOT_BUILD=dash.3.3.sweep,HH_SHOT_CAST=dash,HH_SHOT_CAST_EVERY=2"),
    "A1": ("아군 지원: 만주 고구려 기병", GW, "waves 5 2", "HH_SHOT_FOES=12,HH_SHOT_ALLY=0.4,HH_SHOT_SOLO=1"),
    "A2": ("아군 지원: 요동 화살 비", ("gwanggaeto", "yodong_402"), "waves 6 2", "HH_SHOT_FOES=8,HH_SHOT_ALLY=0.4,HH_SHOT_SOLO=1"),
    "B1": ("시마즈 싸움", ("yi_sun_sin", "noryang_1598"), "boss 12 6", "HH_SHOT_BUILD=dash.3.3.sweep-counter.3.3.sweep,HH_SHOT_SOLO=1,HH_SHOT_CAST=counter,HH_SHOT_CAST_AT=1,HH_SHOT_CAST_EVERY=3"),
    "B2": ("모용희 싸움", ("gwanggaeto", "yodong_402"), "boss 12 6", "HH_SHOT_BUILD=tap.3.3.sweep-counter.3.3.sweep"),
    "B3": ("4군 6진 대장 싸움 (노량은 바닥이 어두움)", ("sejong", "four_garrisons_1443"), "boss 9 6", "HH_SHOT_BUILD=tap.3.3.sweep-counter.3.3.sweep,HH_SHOT_CAST=tap,HH_SHOT_CAST_AT=1,HH_SHOT_CAST_EVERY=2.5"),
    "B4": ("초충도 대장 싸움", ("shin_saimdang", "chochungdo"), "boss 9 6", "HH_SHOT_BUILD=charge.3.3.sweep-counter.3.3.sweep,HH_SHOT_CAST=charge,HH_SHOT_CAST_AT=1,HH_SHOT_CAST_EVERY=2.5"),
    "P1": ("패 고르기 화면", GW2, "cards 5 3", "HH_SHOT_PICK=1.8"),
    "Y1": ("해룡참, 배 없는 땅에서 (34만 느림, 35에서 33 빠르기로 돌아옴)", ("yi_sun_sin", "silla_relief_400"), "waves 6 2", SOLO8 + "HH_SHOT_BUILD=tap.3.3.sweep,HH_SHOT_CAST=tap,HH_SHOT_CAST_EVERY=2.2"),
    "K1": ("칼바람(번지는 바람), 신라 구원 (35)", ("yi_sun_sin", "silla_relief_400"), "waves 6 2", SOLO8 + "HH_SHOT_BUILD=charge.3.3.sweep,HH_SHOT_CAST=charge,HH_SHOT_CAST_EVERY=2.6,HH_SHOT_STAY=1.8"),
    "K2": ("칼바람(번지는 바람), 초충도 (35)", ("yi_sun_sin", "chochungdo"), "waves 6 3", SOLO8 + "HH_SHOT_BUILD=charge.3.3.sweep,HH_SHOT_CAST=charge,HH_SHOT_CAST_EVERY=2.6,HH_SHOT_STAY=1.8"),
    "Y3": ("해룡참, 초충도 (35)", ("yi_sun_sin", "chochungdo"), "waves 6 3", SOLO8 + "HH_SHOT_BUILD=tap.3.3.sweep,HH_SHOT_CAST=tap,HH_SHOT_CAST_EVERY=2.2"),
    "D1": ("패 없이 내닫기로 피하고 베기", ("yi_sun_sin", "four_garrisons_1443"), "waves 7 2", "HH_SHOT_FOES=6,HH_SHOT_SOLO=1"),
})
CAST3 = "HH_SHOT_CAST_AT=0.8,HH_SHOT_CAST_EVERY=3,HH_SHOT_SOLO=1"
STILL_SHOTS = {
    # 한산 3~4물결은 갑판이 밝고 5~6은 까맘. 만주 5~6물결은 바닥이 보라
    "S1": ("한 손가락 / 칼바람", YI, "waves 12 4", "HH_SHOT_FOES=10,HH_SHOT_BUILD=charge.3.3.sweep,HH_SHOT_CAST=charge,HH_SHOT_STAY=1.8," + CAST3),
    "S2": ("실제 역사 / 구루시마 등장", YI2, "boss 6 0", "HH_SHOT_EVERY=3"),
    "S4": ("손맛 / 정복자의 일격", GW, "waves 12 3", "HH_SHOT_FOES=10,HH_SHOT_BUILD=counter.3.3.sweep,HH_SHOT_CAST=counter," + CAST3),
    "S5": ("우리 군사 / 학익진", YI, "waves 6 4", "HH_SHOT_EVERY=3,HH_SHOT_FOES=10,HH_SHOT_ALLY=0.5,HH_SHOT_SOLO=1"),
    "S6": ("우리말 / 변형 고르기", YI, "major 3 1", "HH_SHOT_EVERY=6"),
    "S7": ("그림 속 싸움 / 사임당 화폭", SA, "waves 12 5", "HH_SHOT_FOES=8,HH_SHOT_BUILD=charge.3.3.sweep,HH_SHOT_CAST=charge," + CAST3),
    "S8": ("함께 싸우기 / 신라 구원의 순신과 광개토", ("yi_sun_sin", "silla_relief_400"), "waves 7 3", "HH_SHOT_EVERY=3,HH_SHOT_FOES=10,HH_SHOT_SUMMON=0.6"),
    "S9": ("함께 싸우기 / 초충도의 세종과 사임당", ("sejong", "chochungdo"), "waves 7 3", "HH_SHOT_EVERY=3,HH_SHOT_FOES=10,HH_SHOT_SUMMON=0.6"),
}

# 새 광고 (12-29, 붓 = 칼): 글씨·숫자·단추 없이 1.5배 당겨 1440x2560 60칸/초. ★ = 37 그림이 바뀌면 다시 찍는 자리
CLEAN = "HH_SHOT_EVERY=1,HH_SHOT_FPS=60,HH_SHOT_MP4=1,HH_SHOT_CRF=16,HH_SHOT_NO_COMBO=1,HH_SHOT_NO_BARS=1,HH_SHOT_CLEAN=1,HH_SHOT_ZOOM=1.5"
SILLA = "silla_relief_400"
AD_SHOTS = {
    "N1": ("여는 한 획: 칼바람이 떼를 가름 ★", ("yi_sun_sin", SILLA), "waves 6 3", "HH_SHOT_FOES=14,HH_SHOT_NEAR=8,HH_SHOT_BUILD=charge.3.3.sweep,HH_SHOT_CAST=charge,HH_SHOT_CAST_AT=0.4,HH_SHOT_CAST_EVERY=2.8,HH_SHOT_SOLO=1,HH_SHOT_STAY=1.8"),
    "N2": ("끊지 않은 한 판: 떼 속으로, 피함, 막타 ★", ("yi_sun_sin", SILLA), "waves 15 2", "HH_SHOT_FOES=9,HH_SHOT_BUILD=charge.3.3.sweep-dash.3.3.sweep,HH_SHOT_CAST=charge,HH_SHOT_CAST_AT=9,HH_SHOT_STAY=1.8"),
    "N3": ("광개토 낙뢰", ("gwanggaeto", SILLA), "waves 6 3", SOLO8 + "HH_SHOT_BUILD=charge.3.3.focus,HH_SHOT_CAST=charge,HH_SHOT_CAST_EVERY=2.8"),
    "N4": ("광개토 정복자의 일격 ★", GW, "waves 6 2", SOLO8 + "HH_SHOT_BUILD=counter.3.3.sweep,HH_SHOT_CAST=counter,HH_SHOT_CAST_EVERY=2.8"),
    "N5": ("세종 정음진", SE, "waves 6 3", SOLO8 + "HH_SHOT_BUILD=tap.3.3.sweep,HH_SHOT_CAST=tap,HH_SHOT_CAST_EVERY=2.5"),
    "N6": ("사임당 화폭 ★", SA, "waves 8 4", SOLO8 + "HH_SHOT_BUILD=charge.3.3.sweep,HH_SHOT_CAST=charge,HH_SHOT_CAST_EVERY=3.5"),
    "N7": ("함께 싸우기: 신라의 순신에게 광개토가", ("yi_sun_sin", SILLA), "waves 8 4", "HH_SHOT_FOES=12,HH_SHOT_SOLO=1,HH_SHOT_SUMMON=0.8"),
    "N8": ("원정: 사임당이 4군에서", ("shin_saimdang", "four_garrisons_1443"), "waves 6 3", SOLO8 + "HH_SHOT_BUILD=charge.3.3.sweep,HH_SHOT_CAST=charge,HH_SHOT_CAST_EVERY=3"),
    "N13": ("원정: 순신이 초충도에서 ★", ("yi_sun_sin", "chochungdo"), "waves 8 3", "HH_SHOT_FOES=10,HH_SHOT_NEAR=5,HH_SHOT_BUILD=charge.3.3.sweep,HH_SHOT_CAST=charge,HH_SHOT_CAST_EVERY=3.4,HH_SHOT_STAY=1.8"),
    "N14": ("끝없는 싸움", ("yi_sun_sin", "survival_field"), "time 6 60", "HH_SHOT_FOES=16,HH_SHOT_NEAR=6,HH_SHOT_BUILD=charge.3.3.sweep-dash.3.3.sweep,HH_SHOT_CAST=charge,HH_SHOT_CAST_AT=1.2,HH_SHOT_CAST_EVERY=3.4"),
    "N9": ("구루시마: 예고를 피하고 되받아침", YI2, "boss 16 5", "HH_SHOT_BUILD=charge.3.3.sweep-counter.3.3.sweep"),
    "N11": ("구루시마 끝내기", YI2, "frenzy 8 1", "HH_SHOT_KILL=1,HH_SHOT_SOLO=1,HH_SHOT_BUILD=counter.3.3.sweep-charge.3.3.sweep,HH_SHOT_CAST=counter,HH_SHOT_CAST_AT=1.0,HH_SHOT_CAST_EVERY=1.5"),
}

# 59초 광고 (12-29 콘티_아스트라): 휴대폰 화면 그대로 (당김·글씨 끔 없음). 이름 뒤 .1 .2 .3 = 세 번 찍기 (R1·R2는 손놀림, 나머지는 씨앗)
PHONE = "HH_SHOT_EVERY=1,HH_SHOT_FPS=60,HH_SHOT_MP4=1,HH_SHOT_CRF=18"
CROWD = "HH_SHOT_FOES=16,HH_SHOT_NEAR=8,HH_SHOT_THICK=8,HH_SHOT_SOLO=1,HH_SHOT_CAST_AT=0.8,"
DUEL = "res://tools/shots/ad_duel.gd"
RAW_SHOTS = {
    "R1": ("사임당이 오이당의 혀를 피하고 반격", SA, "boss 9 14", "HH_DUEL=frog,HH_SHOT_BUILD=counter.3.3.sweep"),
    "R2": ("광개토가 얼음 거인의 발 구르기를 피하고 낙뢰", ("gwanggaeto", "yodong_402"), "frenzy 9 3", "HH_DUEL=ice,HH_SHOT_BUILD=charge.3.3.focus"),
    "R3": ("순신 해룡참이 빽빽한 떼를 뚫음", ("yi_sun_sin", SILLA), "waves 9 4", CROWD + "HH_AP_DIFFICULTY=hard,HH_SHOT_BUILD=tap.3.3.sweep,HH_SHOT_CAST=tap,HH_SHOT_CAST_EVERY=2.6"),
    "R4": ("세종 정음진 다음 성좌진", ("sejong", "four_garrisons_1443"), "waves 8 3", CROWD + "HH_SHOT_NEAR_R=380,HH_SHOT_REACH=420,HH_SHOT_BUILD=tap.3.3.sweep-charge.3.3.sweep,HH_SHOT_CAST=tap,HH_SHOT_THEN=charge,HH_SHOT_THEN_GAP=1.4"),
    "R5": ("사임당 화폭 다음 매화", SA, "waves 8 5", CROWD + "HH_SHOT_BUILD=charge.3.3.sweep-counter.3.3.sweep,HH_SHOT_CAST=charge,HH_SHOT_THEN=counter,HH_SHOT_THEN_GAP=1.6"),
    "R6": ("원정: 세종이 초충도에서 정음진", ("sejong", "chochungdo"), "waves 7 3", CROWD + "HH_SHOT_NEAR_R=380,HH_SHOT_REACH=420,HH_SHOT_BUILD=tap.3.3.sweep,HH_SHOT_CAST=tap,HH_SHOT_CAST_EVERY=2.6"),
}
BOSS = "res://tools/shots/ad_boss.gd"
_Y, _G, _S, _M = "yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"
RAW_SHOTS.update({
    # 대장마다 가장 다른 기술 하나. 배 위 대장 셋(와키·구루시마·시마즈)의 자리는 누각 앞 마루로 보이고 배·물이 안 들어온다 ('적장 사냥' 들판은 어둡고 대장이 작아져 안 씀)
    "R11": ("와키 부채바람", (_Y, "hansan_1592"), "boss 14 13", "HH_BOSS_FIELD=0"),
    "R12": ("구루시마 쇠사슬 갈고리", (_Y, "myeongnyang_1597"), "boss 14 13", "HH_BOSS_FIELD=0"),
    "R13": ("시마즈 불판자", (_Y, "noryang_1598"), "boss 14 13", "HH_BOSS_FIELD=0"),
    "R22": ("와키 부채바람, 적장 사냥의 경복궁 바닥 (한산 자리는 밧줄이 보여 배로 읽힘)", (_Y, "hansan_1592"), "boss 14 9", "HH_BOSS_FIELD=1,HH_BOSS_FLOOR=gyeongbokgung_1433"),
    "R24": ("갈로한 말 돌진, 적장 사냥의 만주 바닥", (_Y, "manchuria_395"), "boss 14 9", "HH_BOSS_FIELD=1,HH_BOSS_FLOOR=manchuria_395"),
    "R23": ("시마즈 불판자, 적장 사냥의 신라 바닥 (노량 자리는 너무 어두움)", (_Y, "noryang_1598"), "boss 14 9", "HH_BOSS_FIELD=1,HH_BOSS_FLOOR=" + SILLA),
    # 38 다시 찍기 (12-31): 밝은 바닥, 대장 몸 너머로 피해 온몸이 남게
    "R41": ("와키 부채바람, 밝은 신라 바닥", (_Y, "hansan_1592"), "boss 14 9", "HH_BOSS_FIELD=1,HH_BOSS_THROUGH=1,HH_BOSS_FLOOR=" + SILLA),
    "R42": ("시마즈 불판자, 밝은 신라 바닥", (_Y, "noryang_1598"), "boss 14 9", "HH_BOSS_FIELD=1,HH_BOSS_THROUGH=1,HH_BOSS_FLOOR=" + SILLA),
    "R43": ("이만주 사냥 도약, 밝은 4군 바닥", (_M, "four_garrisons_1443"), "boss 14 9", "HH_BOSS_FIELD=1,HH_BOSS_THROUGH=1,HH_BOSS_FLOOR=four_garrisons_1443"),
    "R44": ("죽림공 낫 두 번, 온몸", (_M, "chochungdo2_garden"), "boss 14 13", "HH_BOSS_FIELD=0,HH_BOSS_THROUGH=1"),
    # 바닥 안 바꿈 (12-31): 적장 사냥 보통의 벌판 그대로 / 본편 그대로
    "R51": ("와키, 적장 사냥 벌판", (_Y, "hansan_1592"), "boss 14 9", "HH_BOSS_FIELD=1,HH_BOSS_THROUGH=1"),
    "R52": ("시마즈, 적장 사냥 벌판", (_Y, "noryang_1598"), "boss 14 9", "HH_BOSS_FIELD=1,HH_BOSS_THROUGH=1"),
    "R53": ("이만주, 적장 사냥 벌판", (_M, "four_garrisons_1443"), "boss 14 9", "HH_BOSS_FIELD=1,HH_BOSS_THROUGH=1"),
    "R54": ("구루시마, 적장 사냥 벌판", (_Y, "myeongnyang_1597"), "boss 14 9", "HH_BOSS_FIELD=1,HH_BOSS_THROUGH=1"),
    "R55": ("오시와케, 적장 사냥 벌판", (_G, SILLA), "boss 14 9", "HH_BOSS_FIELD=1,HH_BOSS_THROUGH=1"),
    "R56": ("이만주, 본편", (_M, "four_garrisons_1443"), "boss 14 13", "HH_BOSS_FIELD=0,HH_BOSS_THROUGH=1"),
    "R57": ("구루시마, 본편", (_Y, "myeongnyang_1597"), "boss 14 13", "HH_BOSS_FIELD=0,HH_BOSS_THROUGH=1"),
    "R14": ("갈로한 도끼·올가미", (_Y, "manchuria_395"), "boss 14 13", "HH_BOSS_FIELD=0"),
    "R15": ("오시와케 징", (_G, SILLA), "boss 14 13", "HH_BOSS_FIELD=0"),
    "R16": ("소다 화약 항아리", (_S, "tsushima_1419"), "boss 14 13", "HH_BOSS_FIELD=0"),
    "R17": ("이만주 사냥 도약·덫", (_M, "four_garrisons_1443"), "boss 14 13", "HH_BOSS_FIELD=0"),
    "R18": ("갈다합 도끼", (_S, "gyeongbokgung_1433"), "boss 14 13", "HH_BOSS_FIELD=0"),
    "R19": ("죽림공 낫 두 번", (_M, "chochungdo2_garden"), "boss 14 13", "HH_BOSS_FIELD=0"),
    "R20": ("묵포공 도토리 벼락", (_M, "mukpodo_garden"), "boss 14 13", "HH_BOSS_FIELD=0"),
    "R21": ("광개토 낙뢰가 떼를 침", (_G, SILLA), "waves 9 3", CROWD + "HH_SHOT_BUILD=charge.3.3.focus,HH_SHOT_CAST=charge,HH_SHOT_CAST_EVERY=2.8"),
})
# 함께 싸우기 여섯 짝: 한 영웅이 상대의 전장(땅)에 가서 부른다. 부른 영웅이 치는 동안 제 기술도 나간다
PAIR = "HH_SHOT_FOES=14,HH_SHOT_NEAR=6,HH_SHOT_NEAR_R=380,HH_SHOT_SOLO=1,HH_SHOT_SUMMON=0.6,HH_SHOT_CAST_AT=1.7,HH_SHOT_CAST_EVERY=2.2,"
RAW_SHOTS.update({
    "R31": ("순신 + 사임당 (초충도)", (_Y, "chochungdo"), "waves 8 3", PAIR + "HH_SHOT_BUILD=dash.3.3.sweep,HH_SHOT_CAST=dash"),
    "R32": ("순신 + 광개토 (신라 구원)", (_Y, SILLA), "waves 8 3", PAIR + "HH_SHOT_BUILD=dash.3.3.sweep,HH_SHOT_CAST=dash"),
    "R33": ("세종 + 광개토 (만주)", (_S, "manchuria_395"), "waves 8 3", PAIR + "HH_SHOT_BUILD=tap.3.3.sweep,HH_SHOT_CAST=tap"),
    "R34": ("세종 + 사임당 (오죽헌)", (_S, "chochungdo2_garden"), "waves 8 3", PAIR + "HH_SHOT_BUILD=charge.3.3.sweep,HH_SHOT_CAST=charge"),
    "R35": ("광개토 + 사임당 (묵포도)", (_G, "mukpodo_garden"), "waves 8 3", PAIR + "HH_SHOT_BUILD=charge.3.3.focus,HH_SHOT_CAST=charge"),
    "R36": ("순신 + 세종 (4군)", (_Y, "four_garrisons_1443"), "waves 8 3", PAIR + "HH_SHOT_BUILD=tap.3.3.sweep,HH_SHOT_CAST=tap"),
})


def raw_command(key: str, sha: str, take: int) -> str:
    what, (hero, stage), args, extra = RAW_SHOTS[key]
    duel = "HH_DUEL=" in extra
    env = f"HH_AP_STAGE={stage},HH_AP_HERO={hero},HH_AP_SEEDS={11 if duel else (11, 23, 37)[take - 1]},HH_AP_MISS=0,HH_LANG=ko,{PHONE},{extra}"
    if duel:
        env += f",HH_DUEL_TAKE={take}"
    return (f"MSYS_NO_PATHCONV=1 gh workflow run capture.yml --ref ci/capture -f ref={sha} -f script={DUEL if duel else BOSS if "HH_BOSS_FIELD" in extra else AP} "
            f"-f args='{{OUT}} {args}' -f resolution=1080x1920 -f fixed_fps=60 -f timeout_min=38 -f hh_env={env}")


def command(key: str, sha: str, lang: str = "ko") -> str:
    if key == "M1":  # 원정 고르기: 단추를 차례로 누르는 메뉴 영상
        script, args, env, fps, size = "res://tools/shots/promo_menu.gd", "{OUT}", "HH_LANG=ko,HH_MENU_HERO=sejong", 60, "1080x1920"
    elif key == "S3":  # 영웅 고르기는 판이 아니라 메뉴
        script, args, env, fps, size = MENU, "{OUT} " + lang, "HH_LANG=" + lang, 30, "1440x2560"
    elif key in ("N10", "N12"):  # 구루시마 필살의 해법: 팽팽한 쇠사슬을 끊어 기세를 꺾음 (N12 = 못 끊고 맞음)
        script, args, env, fps, size = "res://tools/shots/kurushima_31_clip.gd", "{OUT} chain 0 13" if key == "N10" else "{OUT} fail 0 21", "HH_SHOT_CLEAN=1,HH_SHOT_ZOOM=1.3,HH_LANG=ko,HH_SHOT_PUSH=0", 60, "1440x2560"
    elif key in AD_SHOTS:
        what, (hero, stage), args, extra = AD_SHOTS[key]
        script, args, fps, size = AP, "{OUT} " + args, 60, "1440x2560"
        env = f"HH_AP_STAGE={stage},HH_AP_HERO={hero},HH_AP_SEEDS=11,HH_AP_MISS=0,HH_LANG={lang},{CLEAN},{extra}"
    else:
        film = key in FILM_SHOTS
        what, (hero, stage), args, extra = (FILM_SHOTS if film else STILL_SHOTS)[key]
        script, args = AP, "{OUT} " + args
        miss = "" if "HH_AP_MISS" in extra else "HH_AP_MISS=0,"
        env = f"HH_AP_STAGE={stage},HH_AP_HERO={hero},HH_AP_SEEDS=11,{miss}HH_LANG={lang}," + (FILM if film else STILL)
        if "HH_SHOT_EVERY=" in extra:
            env = env.replace("HH_SHOT_EVERY=1,", "")
        env += "," + extra if extra else ""
        if not film and "HH_SHOT_CAST=" in extra:  # 등장 카드·패 고르기·아군은 기술과 상관없이 모든 칸
            env += ",HH_SHOT_BEST=1"
        fps, size = 60, "1080x1920" if film else "1440x2560"
    return (f"MSYS_NO_PATHCONV=1 gh workflow run capture.yml --ref ci/capture -f ref={sha} -f script={script} "
            f"-f args='{args}' -f resolution={size} -f fixed_fps={fps} -f timeout_min=38 -f hh_env={env}")


def main() -> int:
    if len(sys.argv) < 3:  # M1 = 원정 고르기 메뉴
        for k, v in {**FILM_SHOTS, **STILL_SHOTS, **AD_SHOTS}.items():
            print(k, v[0], "·", v[1][0], v[1][1], "·", v[2])
        print("S3 우리 영웅 넷 / 영웅 고르기 · store_menu.gd")
        return 0
    key, sha = sys.argv[1:3]
    raw = re.fullmatch(r"(R\d+)\.([123])", key)
    if raw and raw[1] in RAW_SHOTS and re.fullmatch(r"[0-9a-f]{40}", sha):
        print(raw_command(raw[1], sha, int(raw[2])))
        return 0
    if not re.fullmatch(r"[0-9a-f]{40}", sha) or (key not in ("S3", "M1", "N10", "N12") and key not in AD_SHOTS and key not in FILM_SHOTS and key not in STILL_SHOTS):
        print("장면 이름과 40자 SHA가 필요합니다", file=sys.stderr)
        return 2
    print(command(key, sha, "en" if sys.argv[3:] == ["en"] else "ko"))
    return 0


if __name__ == "__main__":
    sys.exit(main())
