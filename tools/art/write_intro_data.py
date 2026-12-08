"""우두머리 소개 자료 쓰기: 표 (모듈 ROWS = {적 파일: (칭호, 대사)}) → data/enemies/intro/<파일>.tres + 적 .tres에 intro 한 줄.

  python tools/art/write_intro_data.py <표 .py>

원화 assets/ui/boss_intro/<파일>.png가 있으면 art로 잇는다 (없으면 글만, 원화를 구운 뒤 다시 돌린다). 여러 번 돌려도 같은 결과.
"""
import importlib.util
import os
import re
import sys


def q(s):
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'


def write_intro(f, title, line):
    art = "assets/ui/boss_intro/%s.png" % f
    ext = ['[ext_resource type="Script" path="res://scripts/data/boss_intro_data.gd" id="1_intro"]']
    body = ['script = ExtResource("1_intro")']
    if os.path.exists(art):
        ext.append('[ext_resource type="Texture2D" path="res://%s" id="2_art"]' % art)
        body.append('art = ExtResource("2_art")')
    body += ["title = " + q(title), "line = " + q(line)]
    text = '[gd_resource type="Resource" script_class="BossIntroData" format=3]\n\n' + "\n".join(ext) + "\n\n[resource]\n" + "\n".join(body) + "\n"
    with open("data/enemies/intro/%s.tres" % f, "w", encoding="utf-8", newline="\n") as fh:
        fh.write(text)


def link_enemy(f):
    p = "data/enemies/%s.tres" % f
    s = open(p, encoding="utf-8").read()
    path = "res://data/enemies/intro/%s.tres" % f
    if path not in s:
        first = s.index("\n[", s.index("\n") + 1) if "\n[ext_resource" not in s else s.index("\n[ext_resource")
        s = s[:first] + '\n[ext_resource type="Resource" path="%s" id="intro_card"]' % path + s[first:]
    s = re.sub(r"\nintro = ExtResource\(\"intro_card\"\)", "", s)
    i = s.index("\n[resource]\n") + len("\n[resource]\n")
    j = s.index("\n", s.index("script = ", i))
    s = s[: j + 1] + 'intro = ExtResource("intro_card")\n' + s[j + 1 :]
    with open(p, "w", encoding="utf-8", newline="\n") as fh:
        fh.write(s)


def main(argv):
    if len(argv) != 1:
        sys.exit(__doc__)
    spec = importlib.util.spec_from_file_location("rows", argv[0])
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    for f, (title, line) in mod.ROWS.items():
        write_intro(f, title, line)
        link_enemy(f)
    print("intro rows", len(mod.ROWS))


if __name__ == "__main__":
    main(sys.argv[1:])
