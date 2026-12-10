#!/usr/bin/env python3
"""SpriteSheetSet .tres: textures(ExtResource 그림) -> texture_paths(경로).
그림을 처음 쓸 때 읽게 (SpriteSheetSet.texture). 이미 바꾼 파일은 건너뛴다. 끊김 12-04.
  python tools/art/sheets_to_paths.py [--check]   (--check: 바꿀 것이 남았으면 1로 끝남)
"""
import re, sys, pathlib

ROOT = pathlib.Path(__file__).resolve().parents[2]


def convert(p):
    text = p.read_text(encoding="utf-8")
    if 'script_class="SpriteSheetSet"' not in text or "texture_paths" in text:
        return False
    nl = "\r\n" if "\r\n" in text else "\n"
    ext = {}
    for m in re.finditer(r'^\[ext_resource type="Texture2D"[^\n]*?path="(res://[^"]+)" id="([^"]+)"\][^\n]*$', text, re.M):
        ext[m.group(2)] = m.group(1)
    m = re.search(r'^textures = Array\[Texture2D\]\(\[(.*)\]\)\s*$', text, re.M)
    if not m:
        return False
    ids = re.findall(r'ExtResource\("([^"]+)"\)', m.group(1))
    paths = [ext[i] for i in ids]
    line = "texture_paths = PackedStringArray(%s)" % ", ".join('"%s"' % x for x in paths)
    text = text[:m.start()] + line + text[m.end():]
    for i in ids:
        text = re.sub(r'^\[ext_resource type="Texture2D"[^\n]*? id="%s"\][^\n]*(\r?\n)' % re.escape(i), "", text, flags=re.M)
    p.write_text(text, encoding="utf-8", newline="")
    return True


def main():
    files = [p for p in (ROOT / "assets").rglob("*.tres")]
    todo = [p for p in files if 'script_class="SpriteSheetSet"' in p.read_text(encoding="utf-8", errors="ignore")
            and "texture_paths" not in p.read_text(encoding="utf-8", errors="ignore")]
    if "--check" in sys.argv:
        for p in todo:
            print("not converted:", p.relative_to(ROOT))
        sys.exit(1 if todo else 0)
    n = sum(convert(p) for p in todo)
    print("converted", n)


main()
