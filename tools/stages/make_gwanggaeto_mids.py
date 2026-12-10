"""광개토 2·3장 (요동·신라 구원) 중간 우두머리 여섯 .tres 만들기: 한산 본(1장 한 수 들기 전, v05 뼈대 판)에서 id·이름만 바꾼 임시 판.

명량 make_myeongnyang_enemies.py와 같은 틀. 본은 git 기준점(기본 origin/feat/v05-all)의 한산 적이다 —
지금 가지의 한산 적에는 1장 한 수(뛰어들기·옆 옮기기)가 들어 있어 노량에 옮겨 오지 않게.
있는 파일은 덮지 않는다 (노량 한 수·그림을 손으로 얹으므로). --force 는 다시 덮는다.

쓰기: python tools/stages/make_gwanggaeto_mids.py [--force] [--ref <git ref>]
"""
import io
import os
import re
import subprocess
import sys

# (새 id, 본, 화면 이름, 받은 모델 번호)
MIDS = [
    ("yodong_rider", "waegun_elite", "후연 돌격 기병 · 단구진", "v3 F"),
    ("yodong_archer", "waegun_gunner_captain", "후연 성벽 명궁 · 모용귀", "59"),
    ("yodong_horn", "waegun_drummer", "후연 뿔나팔수 · 흘간사", "빈 자리"),
    ("silla_spear", "waegun_elite", "왜 창대장 · 사키노 스쿠네", "빈 자리"),
    ("silla_archer", "waegun_gunner_captain", "왜 궁대장 · 사쓰오", "빈 자리"),
    ("silla_shaman", "waegun_drummer", "왜 무당 · 가무나기", "빈 자리"),
]


def make(ref, new, base, name, model):
    text = subprocess.run(["git", "show", "%s:data/enemies/%s.tres" % (ref, base)], capture_output=True, check=True).stdout.decode("utf-8")
    text = re.sub(r'(\[gd_resource[^\]]*?) uid="uid://\w+"', r"\1", text)
    old_id = 'id = &"%s"' % base
    assert old_id in text, base
    text = text.replace(old_id, 'id = &"%s"' % new, 1)
    note = "; 광개토 2·3장 임시: 수치·동작·그림은 %s 그대로 (모델 %s, 굽기 전). tools/stages/make_gwanggaeto_mids.py\n" % (base, model)
    text, n = re.subn(r'^display_name = ".*"$', lambda _m: note + 'display_name = "%s"' % name, text, flags=re.M)
    assert n == 1, base
    io.open("data/enemies/%s.tres" % new, "w", encoding="utf-8", newline="\n").write(text)


if __name__ == "__main__":
    args = sys.argv[1:]
    force = "--force" in args
    ref = args[args.index("--ref") + 1] if "--ref" in args else "origin/feat/v05-all"
    made = 0
    for row in MIDS:
        if os.path.exists("data/enemies/%s.tres" % row[0]) and not force:
            print("건너뜀 (이미 있음, 덮으려면 --force):", row[0])
            continue
        make(ref, *row)
        made += 1
    print("ok", made)
