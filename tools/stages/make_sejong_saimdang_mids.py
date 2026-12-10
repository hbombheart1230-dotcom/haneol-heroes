"""세종·사임당 2·3장 (대마도·4군 6진·초충도 다른 폭·묵포도도) 중간 우두머리 열둘 .tres 만들기: 한산 본(1장 한 수 들기 전, v05 뼈대 판)에서 id·이름만 바꾼 임시 판.

명량 make_myeongnyang_enemies.py와 같은 틀. 본은 git 기준점(기본 origin/feat/v05-all)의 한산 적이다 —
지금 가지의 한산 적에는 1장 한 수(뛰어들기·옆 옮기기)가 들어 있어 노량에 옮겨 오지 않게.
있는 파일은 덮지 않는다 (노량 한 수·그림을 손으로 얹으므로). --force 는 다시 덮는다.

쓰기: python tools/stages/make_sejong_saimdang_mids.py [--force] [--ref <git ref>]
"""
import io
import os
import re
import subprocess
import sys

# (새 id, 본, 화면 이름, 받은 모델 번호)
MIDS = [
    ("tsushima_ronin", "waegun_elite", "왜구 녹슨 낭인 · 아비루 마고지로", "90"),
    ("tsushima_crossbow", "waegun_gunner_captain", "왜구 쇠뇌수 · 니이 야타로", "u15"),
    ("tsushima_sand", "waegun_drummer", "왜구 모래바람 무사 · 소 사다모리", "87"),
    ("fg_rider", "waegun_elite", "여진 기마 · 다라치", "85"),
    ("fg_archer", "waegun_gunner_captain", "여진 털가죽 궁수 · 보을가", "82"),
    ("fg_driver", "waegun_drummer", "여진 몰이꾼 · 후란두", "u16"),
    ("cc2_mantis", "cc_mantis", "갑옷 버마재비 · 철갑동", "75"),
    ("cc2_frog", "cc_hopper_captain", "창 머구리 · 뾰족이", "91"),
    ("cc2_toad", "cc_beetle_drummer", "큰 두텁 · 덕바위", "u21~24"),
    ("mk_beast", "cc_mantis", "먹 사자 · 흑산이", "u32"),
    ("mk_frog", "cc_hopper_captain", "비 머구리 · 빗방울", "92"),
    ("mk_squirrel", "cc_beetle_drummer", "도적 다라미 · 알밤이", "빈 자리"),
]


def make(ref, new, base, name, model):
    text = subprocess.run(["git", "show", "%s:data/enemies/%s.tres" % (ref, base)], capture_output=True, check=True).stdout.decode("utf-8")
    text = re.sub(r'(\[gd_resource[^\]]*?) uid="uid://\w+"', r"\1", text)
    old_id = 'id = &"%s"' % base
    assert old_id in text, base
    text = text.replace(old_id, 'id = &"%s"' % new, 1)
    note = "; 세종·사임당 2·3장 임시: 수치·동작·그림은 %s 그대로 (모델 %s, 굽기 전). tools/stages/make_sejong_saimdang_mids.py\n" % (base, model)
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
