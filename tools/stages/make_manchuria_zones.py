"""만주 구역 넘기 데이터 (0.4.3): data/stages/manchuria_395.tres에 6물결(2+2+2)·구역 셋을 넣는다.

  python tools/stages/make_manchuria_zones.py

구역 1 벌판(manchuria_395, 지금 무대 그림) → 2 목책 방어선(manchuria_palisade) → 3 적 본진(manchuria_camp, 우두머리).
걸을 곳·내리는 자리·넘어가는 자리·우두머리 자리는 tools/art/zone_maps_layout.py(원본 1024×1536 픽셀 초안)를 무대 그림 자리
(background_rect)로 옮긴 것. 물결 5·6은 한산 5·6과 같은 모양 (근접 30 + 중갑 4 / 근접 30 + 중갑 2 + 대장 1, 대형 없음).
여러 번 돌려도 같은 결과 (이미 구역이 있으면 그 부분을 새로 쓴다).
"""
import re, sys

STAGE = "data/stages/manchuria_395.tres"
HANSAN = "data/stages/hansan_1592.tres"
RECT = (-1068, -1711, 2124, 3186)  # 무대 그림 자리 (StageTheme.background_rect): 지도 1024×1536을 여기에 놓는다
SIZE = (1024, 1536)

# 원본 1024×1536 픽셀 초안 (tools/art/zone_maps_layout.py WALK / LAND / BOSS / CROSS)
WALK = {
    "palisade": [(300, 275), (760, 275), (800, 420), (835, 575), (830, 760), (830, 900), (870, 1060), (790, 1180),
                 (760, 1300), (720, 1500), (230, 1500), (210, 1260), (290, 1230), (290, 1120), (200, 960), (160, 830),
                 (160, 640), (270, 590), (275, 430)],
    "camp": [(330, 320), (700, 320), (740, 430), (760, 460), (760, 720), (880, 770), (900, 960), (830, 970),
             (830, 1100), (840, 1210), (640, 1240), (620, 1520), (370, 1520), (350, 1240), (250, 1210),
             (250, 820), (160, 760), (140, 700), (190, 630), (190, 520), (240, 470), (300, 400)],
}
LAND = {"palisade": (512, 1430), "camp": (495, 1440)}
GATE = (533, 275)  # 목책 문 (걸을 곳 맨 위 변 위)
BOSS = (512, 340)  # 큰 천막 계단 앞 (걸을 곳 맨 위 변 아래)
FIELD_EXIT = (512, 160)  # 구역 1 위 가장자리 가운데
FIELD_ENTRY = (0, 900)


def world(p):
    x, y, w, h = RECT
    return (round(x + p[0] * w / SIZE[0]), round(y + p[1] * h / SIZE[1]))


def vec(p):
    return "Vector2(%d, %d)" % p


def packed(points):
    return "PackedVector2Array(%s)" % ", ".join("%d, %d" % world(p) for p in points)


def inside(poly, pt):
    n, c, (x, y) = len(poly), False, pt
    for i in range(n):
        x1, y1 = poly[i]
        x2, y2 = poly[(i + 1) % n]
        if (y1 > y) != (y2 > y) and x < (x2 - x1) * (y - y1) / (y2 - y1) + x1:
            c = not c
    return c


def main():
    for name in ("palisade", "camp"):
        assert inside(WALK[name], LAND[name]), "내리는 자리가 걸을 곳 밖: " + name
    assert inside(WALK["camp"], BOSS), "우두머리 자리가 걸을 곳 밖"
    h = open(HANSAN, encoding="utf-8", newline="").read().replace("\r\n", "\n")
    m = open(STAGE, encoding="utf-8", newline="").read().replace("\r\n", "\n")

    # 이미 들어 있으면 지운다 (구역·새 물결·구역 목록)
    m = re.sub(r'\[sub_resource type="Resource" id="Zone_\w+"\]\n(?:.*\n)*?\n', "", m)
    m = re.sub(r'\[sub_resource type="Resource" id="Wave_[56]"\]\n(?:.*\n)*?\n', "", m)
    m = re.sub(r'^zones = .*\n', "", m, flags=re.M)
    for key in ("z_script", "look_palisade", "look_camp"):
        m = re.sub(r'\[ext_resource [^\n]*id="%s"\]\n' % key, "", m)

    # 물결 5·6: 한산 5·6의 같은 모양 (근접→chaser, 중갑→heavy, 대장→elite_warrior_captain)
    def hansan_wave(n):
        mm = re.search(r'(\[sub_resource type="Resource" id="Wave_%d"\]\n(?:.*\n)*?)\n' % n, h)
        t = mm.group(1)
        return (t.replace("e_waegun_soldier", "e_chaser").replace("e_waegun_heavy", "e_heavy")
                .replace("e_waegun_captain", "e_elite_warrior_captain"))
    waves56 = hansan_wave(5) + "\n" + hansan_wave(6) + "\n"
    m = m.replace('[sub_resource type="Resource" id="Waves"]', waves56 + '[sub_resource type="Resource" id="Waves"]')
    m = m.replace('waves = Array[ExtResource("w_wave")]([SubResource("Wave_1"), SubResource("Wave_2"), SubResource("Wave_3"), SubResource("Wave_4")])',
                  'waves = Array[ExtResource("w_wave")]([SubResource("Wave_1"), SubResource("Wave_2"), SubResource("Wave_3"), SubResource("Wave_4"), SubResource("Wave_5"), SubResource("Wave_6")])')
    m = re.sub(r"xp_mult = [\d.]+", "xp_mult = 1.3", m, count=1)  # 한산 물결 6 (경지 빠르기를 판 전체로 맞춤)

    zones = (
        '[sub_resource type="Resource" id="Zone_field"]\nscript = ExtResource("z_script")\ntitle = "만주 벌판"\nwaves = 2\n'
        'entry = %s\nprompt = "목책으로 내닫기"\nexits = PackedVector2Array(%d, %d)\n\n' % (vec(FIELD_ENTRY), world(FIELD_EXIT)[0], -1330)
        + '[sub_resource type="Resource" id="Zone_palisade"]\nscript = ExtResource("z_script")\ntitle = "목책 방어선"\nwaves = 2\n'
        'walk_area = %s\nentry = %s\nprompt = "적 본진으로 내닫기"\nbackground_path = "res://assets/backgrounds/manchuria_palisade.png"\n'
        'props = false\nexits = PackedVector2Array(%d, %d)\nlook = ExtResource("look_palisade")\n\n'
        % (packed(WALK["palisade"]), vec(world(LAND["palisade"])), world(GATE)[0], world(GATE)[1] - 10)
        + '[sub_resource type="Resource" id="Zone_camp"]\nscript = ExtResource("z_script")\ntitle = "적 본진"\nwaves = 2\n'
        'walk_area = %s\nentry = %s\nbackground_path = "res://assets/backgrounds/manchuria_camp.png"\n'
        'props = false\nhas_boss_at = true\nboss_at = %s\nlook = ExtResource("look_camp")\n\n'
        % (packed(WALK["camp"]), vec(world(LAND["camp"])), vec(world(BOSS)))
    )
    m = m.replace("[resource]\n", zones + "[resource]\n", 1)
    m = m.replace('waves = SubResource("Waves")\n', 'waves = SubResource("Waves")\nzones = Array[ExtResource("z_script")]([SubResource("Zone_field"), SubResource("Zone_palisade"), SubResource("Zone_camp")])\n', 1)
    exts = ('[ext_resource type="Script" path="res://scripts/data/zone_data.gd" id="z_script"]\n'
            '[ext_resource type="Resource" path="res://data/stages/looks/manchuria_palisade.tres" id="look_palisade"]\n'
            '[ext_resource type="Resource" path="res://data/stages/looks/manchuria_camp.tres" id="look_camp"]\n')
    m = m.replace('[ext_resource type="Script" path="res://scripts/data/wave_data.gd" id="w_wave"]\n', exts + '[ext_resource type="Script" path="res://scripts/data/wave_data.gd" id="w_wave"]\n', 1)
    open(STAGE, "w", encoding="utf-8", newline="").write(m)
    print("zones:", [world(p) for p in (LAND["palisade"], LAND["camp"], BOSS, GATE)])


if __name__ == "__main__":
    main()
