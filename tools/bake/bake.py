"""적 시트 굽기 한 벌: 가져오기 → 굽기(bake_sprites.gd) → 빽빽 담기(tools/art/pack_sheets.gd) → 가져오기.

쓰기:
  python tools/bake/bake.py <작업 이름>...            굽고 바로 담기
  python tools/bake/bake.py --no-pack <작업 이름>...  굽기만 (이어서 PNG를 고치는 도구 — widen_cells.py·merge_sheet_anim.py — 를 돌릴 때)
  python tools/bake/bake.py --pack <시트 이름>...     담기만 (고치는 도구를 다 돌린 뒤)
순서: 굽기 → PNG 고치는 도구 → 담기. 담은 시트에는 칸을 덧붙이거나 오릴 수 없다(전체를 다시 굽는다).
담기는 그 시트를 쓰는 적 자료가 있어야 한다(테두리 여유를 거기서 잰다): 새 시트는 자료를 이은 뒤 --pack.
Godot 실행 파일은 환경 변수 GODOT_BIN (없으면 PATH의 godot).
"""
import os
import subprocess
import sys

GODOT = os.environ.get("GODOT_BIN", "godot")


def godot(*args):
    subprocess.check_call([GODOT, "--path", ".", *args])


def import_all():
    godot("--headless", "--import")


def sheet_path(name):
    return "res://assets/sprites/%s/%s.tres" % (name, name)


def pack(names):
    godot("--headless", "-s", "res://tools/art/pack_sheets.gd", "--", *[sheet_path(n) for n in names])
    import_all()


def main(argv):
    flags = [a for a in argv if a.startswith("--")]
    names = [a for a in argv if not a.startswith("--")]
    if not names or any(f not in ("--no-pack", "--pack") for f in flags) or len(flags) > 1:
        sys.exit(__doc__)
    import_all()
    if "--pack" not in flags:
        for name in names:
            godot("-s", "res://tools/bake/bake_sprites.gd", "--", "--only=" + name)  # 그리기가 필요해 --headless 없이
        import_all()
    if "--no-pack" not in flags:
        pack(names)


if __name__ == "__main__":
    main(sys.argv[1:])
