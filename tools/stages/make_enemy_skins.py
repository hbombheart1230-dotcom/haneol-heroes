"""읽힘 점검 12-04 뒤 전장 자료 값 넣기: 요동·4군6진 졸병 그 나라 그림(EnemySkin), 대마도·묵포도 예고 배율.

쓰기: python tools/stages/make_enemy_skins.py   (이미 들어간 전장은 건너뛴다)
"""
import io
import re

# (바꿀 왜군 id, 그림 빌려 올 적, 화면 이름)
SKINS = {
    "yodong_402": [
        ("waegun_soldier", "chaser", "후연 망령 졸병"),
        ("waegun_gunner", "archer", "후연 망령 궁수"),
        ("waegun_heavy", "heavy", "후연 망령 중장"),
        ("waegun_elite", "elite_warrior", "후연 망령 백인장"),
        ("waegun_captain", "elite_warrior_captain", "후연 망령 정예병"),
        ("waegun_drummer", "khitan_shaman", "후연 망령 북잡이"),
        ("waegun_gunner_captain", "khitan_bow_captain", "후연 망령 명궁"),
    ],
    "four_garrisons_1443": [
        ("waegun_soldier", "jurchen_soldier", "여진 망령 졸병"),
        ("waegun_gunner", "jurchen_archer", "여진 망령 궁수"),
        ("waegun_heavy", "jurchen_heavy", "여진 망령 중장"),
        ("waegun_elite", "jurchen_elite", "여진 망령 백인장"),
        ("waegun_captain", "jurchen_elite_captain", "여진 망령 정예병"),
        ("waegun_drummer", "jurchen_horn", "여진 망령 북잡이"),
        ("waegun_gunner_captain", "jurchen_bow_captain", "여진 망령 명궁"),
    ],
}
TELEGRAPH = {"tsushima_1419": "telegraph_fill_mult = 1.6", "mukpodo_garden": "telegraph_line_mult = 1.9"}


def read(path):
    return io.open(path, encoding="utf-8", newline="").read()


def write(path, text):
    io.open(path, "w", encoding="utf-8", newline="").write(text)


def after_last(text, pattern, add):
    last = list(re.finditer(pattern, text, re.M))[-1]
    return text[:last.end()] + add + text[last.end():]


def skins(stage, rows):
    path = "data/stages/%s.tres" % stage
    text = read(path)
    if "enemy_skins" in text:
        return
    ext = '\n[ext_resource type="Script" path="res://scripts/data/enemy_skin.gd" id="skin_script"]'
    subs, names = "", []
    for old, donor, name in rows:
        ext += '\n[ext_resource type="Resource" path="res://data/enemies/%s.tres" id="don_%s"]' % (donor, donor)
        sid = "Skin_%s" % old
        subs += ('[sub_resource type="Resource" id="%s"]\nscript = ExtResource("skin_script")\nfor_id = &"%s"\n'
                 'donor = ExtResource("don_%s")\ndisplay_name = "%s"\n\n') % (sid, old, donor, name)
        names.append('SubResource("%s")' % sid)
    text = after_last(text, r"^\[ext_resource .*\]$", ext)
    text = text.replace("\n[resource]\n", "\n%s[resource]\n" % subs, 1)
    text = after_last(text, r"^spawn_table = .*$", '\nenemy_skins = Array[ExtResource("skin_script")]([%s])' % ", ".join(names))
    steps = re.search(r"load_steps=(\d+)", text)
    if steps:
        text = text.replace(steps.group(0), "load_steps=%d" % (int(steps.group(1)) + 1 + 2 * len(rows)), 1)
    text = text.replace('call_label = "철포대, 쏴라!"', 'call_label = "궁수대, 쏴라!"')
    write(path, text)
    print(path, "skins", len(rows))


def main():
    for stage, rows in SKINS.items():
        skins(stage, rows)
    for stage, line in TELEGRAPH.items():
        path = "data/stages/%s.tres" % stage
        text = read(path)
        if line.split(" ")[0] in text:
            continue
        write(path, after_last(text, r"^id = &.*$", "\n" + line))
        print(path, line)


if __name__ == "__main__":
    main()
