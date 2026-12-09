"""밝은 굽기 (12-09 사용자: 1장보다 칙칙한 적을 다시 굽기 — 조사 tools/shots/enemy_color_survey.gd).
원래 텍스처 색 그대로, 굽기 빛만 밝게(주광 1.7·주변 1.1), 먹 번짐은 영웅 순신과 같게(0.25), 256px 칸·저장 품질 0.75.
make_myeong_jobs.main이 이 목록의 시트에 LOOK을 덮어 쓴다 (어느 생성기로 다시 만들어도 같은 값).

칸이 160→256px이 되면 같은 ortho에서 그림이 1.6배 크게 구워지므로, 그 시트를 쓰는 적 자료의
sprite_scale은 ×160/256, 테두리 폭(텍스처 화소 단위: rim_width·ink_px_override)은 ×256/160.
  python tools/bake/bright_look.py --scale   (굽기 전에 한 번; 이미 256px인 시트를 쓰는 적은 건너뜀)
"""
import io
import os
import re
import sys

FRAME = 256
OLD_FRAME = 160
LIGHT = {"key": 1.7, "ambient": 1.1}
INK = {"inner_line": 0.0, "line_px": 1.6, "wash_amount": 0.25, "grain": 0.0}  # 영웅 순신 작업과 같음

## 다시 굽는 시트 (조사에서 1장 띠보다 어둡고 탁했고 원인이 굽기 빛·번짐인 것 — 12-09 B 묶음)
SHEETS = {"fg_driver", "tsushima_wako_a", "tsushima_ronin", "tsushima_wako_c", "myeong_skull_ninja",
          "myeong_inferno", "myeong_shadow", "myeong_ronin", "myeong_ashigaru"}

## 먹 테두리 기본 폭 (data/feel/boss_ink.tres: 졸병·정예 1.5, 중간 우두머리 2.0) — ink_px_override가 없을 때 키울 바탕
GRUNT_INK = 1.5
MID_INK = 2.0


## 칙칙함 고치기 (12-09 Codex 검토 1·3번, 사용자 '진행해, 검토 받고'): ink_post.gdshader의 tone·고른 먹선 값.
## Codex 2차(시료 전후 그림): 1차(올림 0.15·채도 28%·3단 전부)는 창백·파스텔 → 올림 0.09·채도 17%·3단 60%·번짐 24% 줄임.
## 번짐(wash)은 24% 줄이고, 안쪽 먹선은 24% 옅게, 바깥 먹선은 #16131A 85% 고른 굵기.
TONE = {"tone": 0.6, "mid_lift": 0.09, "sat_boost": 0.17, "shadow_hue": 0.35,
        "line_uniform": 1.0, "line_alpha": 0.85, "ink": [0.086, 0.075, 0.102, 1.0]}
WASH_CUT = 0.76
## 먼저 고치는 시료 (Codex가 가장 칙칙하다고 꼽은 여섯) — 사용자 확인 뒤 전부로
TONE_SHEETS = {"tsushima_wako_a", "tsushima_ronin", "myeong_skull_ninja", "my_gun_leader", "yodong_archer", "yodong_horn"}


## 1장 시트는 기준이라 고치지 않는다 (사용자 12-09 '한산 애들은 좋은 것 같은데'): 왜군·비려·여진·초충도 1장.
KEEP_PREFIXES = ("waegun_", "biryeo_", "jurchen_", "cc_")


def tone_ink(ink):
    """작업의 ink 값에 칙칙함 고치기를 얹는다 (이미 얹었으면 그대로)."""
    out = dict(ink or {})
    if out.get("tone"):  # 이미 얹음: 번짐·안쪽 먹선을 원래 값으로 되돌린 뒤 다시
        k = float(out.get("wash_cut", WASH_CUT))
        out["wash_amount"] = round(float(out["wash_amount"]) / k, 3)
        out["inner_line"] = round(float(out["inner_line"]) / k, 3)
    out["wash_amount"] = round(float(out.get("wash_amount", 1.0)) * WASH_CUT, 3)
    out["inner_line"] = round(float(out.get("inner_line", 0.9)) * WASH_CUT, 3)
    out.update(TONE)
    out["wash_cut"] = WASH_CUT  # 다시 얹을 때 되돌릴 값 (셰이더에는 없는 값이라 무시된다)
    return out


def tone_jobs(names, root="."):
    import json
    for n in sorted(names):
        if n.startswith(KEEP_PREFIXES):
            print("keep (1장 기준)", n)
            continue
        p = os.path.join(root, "tools/bake/jobs/%s.json" % n)
        j = json.load(io.open(p, encoding="utf-8"))
        if j.get("ink_note"):  # 시트 하나만 따로 맞춘 값 (Codex 한 번 더): 덮어쓰지 않는다
            print("keep (ink_note)", n)
            continue
        j["ink"] = tone_ink(j.get("ink"))
        io.open(p, "w", encoding="utf-8", newline="\n").write(json.dumps(j, ensure_ascii=False, indent=2) + "\n")
        print("tone", n)


def look(job=None):
    ink = dict((job or {}).get("ink") or {})
    ink.update(INK)
    return {"light": dict(LIGHT), "ink": ink, "frame": FRAME, "lossy_quality": 0.75}


def rescale_users(sheets, root="."):
    """sheets를 쓰는 적 자료의 배율·테두리 폭을 칸 크기에 맞춘다 (시트가 아직 OLD_FRAME일 때만)."""
    k = OLD_FRAME / FRAME
    for s in sorted(sheets):
        sheet = io.open(os.path.join(root, "assets/sprites/%s/%s.tres" % (s, s)), encoding="utf-8").read()
        if "frame_size = %d" % OLD_FRAME not in sheet:
            print("skip (already %s)" % s)
            continue
        for f in sorted(os.listdir(os.path.join(root, "data/enemies"))):
            p = os.path.join(root, "data/enemies", f)
            if not f.endswith(".tres"):
                continue
            t = io.open(p, encoding="utf-8").read()
            if 'path="res://assets/sprites/%s/%s.tres"' % (s, s) not in t:
                continue
            t = _mul(t, "sprite_scale", k, 1.0)
            t = _mul(t, "rim_width", 1 / k, 3.0)
            if re.search(r"^ink_px_override = ", t, re.M):
                t = _mul(t, "ink_px_override", 1 / k, 0.0)
            else:
                base = MID_INK if re.search(r"^boss_feel = ", t, re.M) else GRUNT_INK
                t = re.sub(r"^(rim_width = .*)$", r"\1\nink_px_override = %s" % round(base / k, 2), t, count=1, flags=re.M)
            io.open(p, "w", encoding="utf-8", newline="\n").write(t)
            print(f[:-5], "<-", s)


def _mul(t, key, k, default):
    m = re.search(r"^%s = ([0-9.\-]+)$" % key, t, re.M)
    if m:
        return t.replace(m.group(0), "%s = %s" % (key, round(float(m.group(1)) * k, 4)))
    # 기본값이면 [resource]의 script 줄 바로 아래에 새로 넣는다 (script보다 먼저 오면 Godot이 버린다)
    s = re.search(r"^\[resource\]\nscript = .*$", t, re.M)
    if not default or s is None:
        return t
    return t[:s.end()] + "\n%s = %s" % (key, round(default * k, 4)) + t[s.end():]


if __name__ == "__main__":
    if "--scale" in sys.argv:
        rescale_users(SHEETS)
    if "--tone" in sys.argv:
        tone_jobs(TONE_SHEETS)
