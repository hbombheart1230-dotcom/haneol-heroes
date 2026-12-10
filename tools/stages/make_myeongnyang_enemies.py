"""명량 중간 우두머리·졸개 적 .tres 만들기: 한산 적을 본으로 id·이름·그림만 바꾼 판.

다시 돌려도 된다: 바탕 가지가 바뀌어 한산 적 수치·성질이 달라지면 이 도구로 다시 만든다.
구운 그림(assets/sprites/<id>, tools/bake/jobs/<id>.json)이 있으면 그 그림을 쓴다.
우두머리(data/enemies/myeongnyang_kurushima.tres)는 만들지 않는다.

쓰기: python tools/stages/make_myeongnyang_enemies.py [--force] [<id> ...]   (id를 적으면 그것만)
  --force 는 있는 파일을 본에서 다시 덮는다: 그 파일에 따로 얹은 공격·행동은 사라진다.
"""
import io
import os
import re
import sys

# (새 id, 본, 화면 이름, 받은 모델 번호)
ENEMIES = [
    ("myeong_ashigaru", "waegun_soldier", "왜군 창병", "56"),
    ("myeong_skull_ninja", "waegun_soldier", "왜군 해골 자객", "38"),
    ("myeong_dark_ninja", "waegun_soldier", "왜군 검은 자객", "39"),
    ("myeong_inferno", "waegun_elite", "왜 수군 대장 · 도도 다카토라", "5"),
    ("myeong_shadow", "waegun_gunner_captain", "왜군 쌍칼 검객 · 모리 다카마사", "6"),
    ("myeong_ronin", "waegun_drummer", "왜군 삿갓 낭인 · 니시무라 한베에", "41"),
]
# 구운 그림이 검게 뭉치는 적은 몸을 밝힌다 (게임 화면 확인 2026-12-04)
BODY_LIFT = {"myeong_inferno": "0.14", "myeong_skull_ninja": "0.14"}
BODY_CONTRAST = "1.4"  # 밝히기만 하면 뿌옇게 떠서 대비를 함께 올린다
STAGE_NAME = "명량"  # 다른 전장 도구가 바꿔 쓴다 (make_noryang_enemies.py)
TOOL = "tools/stages/make_myeongnyang_enemies.py"
SHEET_LINE = r'(\[ext_resource type="Resource")(?: uid="uid://\w+")? path="res://assets/sprites/\w+/\w+\.tres" id="3_sheet"'


def make(new, base, name, model):
    text = io.open("data/enemies/%s.tres" % base, encoding="utf-8").read()
    text = re.sub(r'(\[gd_resource[^\]]*?) uid="uid://\w+"', r"\1", text)
    old_id = 'id = &"%s"' % base
    assert old_id in text, base
    text = text.replace(old_id, 'id = &"%s"' % new, 1)
    look = "그림은 %s 임시 (받은 모델 %s을 굽기 전)" % (base, model)
    if os.path.exists("assets/sprites/%s/%s.tres" % (new, new)):
        sheet = 'path="res://assets/sprites/%s/%s.tres" id="3_sheet"' % (new, new)
        text, n = re.subn(SHEET_LINE, lambda m: "%s %s" % (m.group(1), sheet), text)
        assert n == 1, base
        look = "그림은 받은 모델 %s을 구운 것 (tools/bake/jobs)" % model
    note = "; %s: 수치·동작은 %s 그대로, %s. %s\n" % (STAGE_NAME, base, look, TOOL)
    text, n = re.subn(r'^display_name = ".*"$', lambda _m: note + 'display_name = "%s"' % name, text, flags=re.M)
    assert n == 1, base
    if new in BODY_LIFT:
        text, n = re.subn(r"^body_lift = .*$", "body_lift = " + BODY_LIFT[new], text, flags=re.M)
        assert n == 1, new
        text, n = re.subn(r"^body_contrast = .*$", "body_contrast = " + BODY_CONTRAST, text, flags=re.M)
        assert n == 1, new
    io.open("data/enemies/%s.tres" % new, "w", encoding="utf-8", newline="\n").write(text)


def main():
    force = "--force" in sys.argv[1:]
    only = [a for a in sys.argv[1:] if not a.startswith("--")]
    unknown = set(only) - {row[0] for row in ENEMIES}
    assert not unknown, "모르는 id: %s" % ", ".join(sorted(unknown))
    made = 0
    for row in ENEMIES:
        if only and row[0] not in only:
            continue
        # 이미 있는 파일은 손으로 얹은 것(중간 우두머리의 공격·행동)이 있을 수 있어 덮지 않는다
        if os.path.exists("data/enemies/%s.tres" % row[0]) and not force:
            print("건너뜀 (이미 있음, 덮으려면 --force):", row[0])
            continue
        make(*row)
        made += 1
    print("ok", made)


if __name__ == "__main__":
    main()
