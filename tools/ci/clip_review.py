"""움직이는 장면(영상)을 Claude가 사람 눈으로 평가한다 (Codex 옆 두 번째 검토자, 12-17 메인). capture.yml check_review가 부른다.
python tools/ci/clip_review.py <영상 폴더 ...> --out <폴더> --spent-month <달 누계 USD> [--note 설명] [--dry-run]

영상 폴더 하나 = 영상 하나: 그 안의 그림(6~8장)을 이름 순서로 한 번에 보낸다. 파일 이름에 시각을 넣는다 (예: t06.5.png → 6.5초).
다섯 물음 (12-17 사용자 "사람이 직관적으로 봤을때 어떻겠냐 안보여도 추측이 되냐 입체적이냐 자연스럽냐 다른 게임은?") +
note에 적은 첫 판 물음 (예: "사슬을 치면 기꺾, 내닫아 나가면 산다를 처음 하는 사람이 알까?").
돈 지키기는 image_check.py와 같다: run 상한 --max-run-usd (0.5), 달 상한 --max-month-usd (40), 비용은 usage로, 키는 환경 변수로만.
출력: <out>/image_check.md (job 요약), <out>/clip_review.json, <out>/cost.txt. 종료 코드는 늘 0.
"""
import argparse
import base64
import io
import json
import os
import re
import sys
from pathlib import Path

from PIL import Image

MODEL = "claude-sonnet-5-5"
USD_IN, USD_OUT = 2.0 / 1e6, 10.0 / 1e6  # Sonnet 5.5 (2026-11 가격)
MAX_EDGE = 720
MAX_FRAMES = 8
MAX_CLIPS = 4
MAX_TOKENS = 3000
EXT = {".png", ".jpg", ".jpeg", ".webp"}

QUESTIONS = [
    ("intuitive", "처음 보는 사람이 한눈에 무엇을 해야 하는지 알까"),
    ("covered", "효과·화면 글·다른 적에 일부 가려져도 추측이 되나"),
    ("depth", "입체감 (그림자, 앞뒤 겹침, 땅에 닿음)"),
    ("natural", "이 세계(수묵 붓 그림 전장)에 자연스러운가"),
    ("other_games", "다른 게임은 비슷한 순간을 어떻게 하나 (2~3개 이름과 빌릴 점)"),
]

SCHEMA = {
    "type": "object", "additionalProperties": False, "required": ["points", "first_timer", "top_fixes", "summary"],
    "properties": {
        "summary": {"type": "string", "description": "쉬운 한국어 한 줄 총평"},
        "first_timer": {"type": "string", "description": "만든 쪽 물음(note)에 대한 답: 처음 하는 사람이 알까, 왜 (쉬운 한국어 두 줄 이하)"},
        "points": {"type": "array", "items": {
            "type": "object", "additionalProperties": False, "required": ["item", "score", "why", "fix"],
            "properties": {"item": {"type": "string", "enum": [k for k, _ in QUESTIONS]},
                           "score": {"type": "integer", "description": "1~5"},
                           "why": {"type": "string", "description": "쉬운 한국어 한 줄"},
                           "fix": {"type": "string", "description": "구체적인 고침 한 줄"}}}},
        "top_fixes": {"type": "array", "items": {"type": "string"}, "description": "가장 중요한 고침 셋"},
    },
}


def stamp(name: str) -> str:
    m = re.search(r"t(\d+(?:\.\d+)?)", name)
    return f"{float(m.group(1)):.1f}초" if m else name


def clips(paths):
    out = []
    for p in map(Path, paths):
        if p.is_dir():
            frames = sorted(f for f in p.iterdir() if f.suffix.lower() in EXT)
            if frames:
                out.append((p.name, frames[:MAX_FRAMES]))
    return out


def encode(path: Path):
    im = Image.open(path).convert("RGB")
    im.thumbnail((MAX_EDGE, MAX_EDGE))
    buf = io.BytesIO()
    im.save(buf, "PNG")
    return im.size, base64.standard_b64encode(buf.getvalue()).decode()


def prompt(name: str, note: str) -> str:
    return "\n".join([
        "너는 붓 그림(수묵) 세로 화면 모바일 액션 게임의 장면을 처음 보는 사람의 눈으로 평가하는 검토자다.",
        f"위 그림들은 영상 '{name}'에서 시간 순서로 뽑은 장면이다 (각 그림 앞에 시각).",
        "다섯 항목을 1~5점과 까닭·구체적인 고침 한 줄씩으로 평가하라:",
        *[f"- {k}: {v}" for k, v in QUESTIONS],
        "색 규칙: 빨강은 적 공격 예고에만, 금색은 기세를 꺾는 순간에만, 보라 없음. 어기면 고침에 적어라.",
        f"만든 쪽 설명과 물음: {note}" if note else "",
    ])


def ask(client, name, frames, note):
    content = []
    for f in frames:
        _, data = encode(f)
        content += [{"type": "text", "text": f"[{stamp(f.name)}]"},
                    {"type": "image", "source": {"type": "base64", "media_type": "image/png", "data": data}}]
    content.append({"type": "text", "text": prompt(name, note)})
    return client.beta.messages.create(
        model=MODEL, max_tokens=MAX_TOKENS,
        betas=["server-side-fallback-2026-07-01"], fallbacks="default",
        output_config={"effort": "medium", "format": {"type": "json_schema", "schema": SCHEMA}},
        messages=[{"role": "user", "content": content}])


def worst_cost(frames) -> float:
    tokens = 1500 + sum(encode(f)[0][0] * encode(f)[0][1] / 750 + 20 for f in frames)
    return tokens * USD_IN + MAX_TOKENS * USD_OUT


def cost_of(usage) -> float:
    cache = (getattr(usage, "cache_creation_input_tokens", 0) or 0) + (getattr(usage, "cache_read_input_tokens", 0) or 0)
    return (usage.input_tokens + cache) * USD_IN + usage.output_tokens * USD_OUT


def main() -> int:
    sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding="utf-8")
    ap = argparse.ArgumentParser()
    ap.add_argument("paths", nargs="+")
    ap.add_argument("--out", required=True)
    ap.add_argument("--spent-month", type=float, required=True)
    ap.add_argument("--max-run-usd", type=float, default=0.5)
    ap.add_argument("--max-month-usd", type=float, default=40.0)
    ap.add_argument("--note", default="")
    ap.add_argument("--dry-run", action="store_true")
    a = ap.parse_args()
    out = Path(a.out)
    out.mkdir(parents=True, exist_ok=True)
    found = clips(a.paths)
    results, spent, skipped = [], 0.0, []
    client = None
    if not a.dry_run and found:
        import anthropic
        client = anthropic.Anthropic(api_key=os.environ.get("ANTHROPIC_API_KEY", "").strip(), max_retries=1)
    for i, (name, frames) in enumerate(found):
        if i >= MAX_CLIPS:
            skipped.append((name, f"한 번에 영상 {MAX_CLIPS}개까지"))
            continue
        need = worst_cost(frames)
        if spent + need > a.max_run_usd:
            skipped.append((name, f"run 상한 ${a.max_run_usd}"))
            continue
        if a.spent_month + spent + need > a.max_month_usd:
            skipped.append((name, f"이번 달 상한 ${a.max_month_usd} (누계 ${a.spent_month:.2f})"))
            continue
        if a.dry_run:
            results.append({"clip": name, "frames": len(frames), "worst_usd": round(need, 4), "dry_run": True})
            continue
        try:
            r = ask(client, name, frames, a.note)
        except Exception as e:
            status = getattr(e, "status_code", None)
            if status not in (400, 401, 403, 404, 413, 429):
                spent += need
            results.append({"clip": name, "error": type(e).__name__, "status": status})
            break
        spent += cost_of(r.usage)
        text = next((b.text for b in r.content if b.type == "text"), "")
        try:
            results.append({"clip": name, **json.loads(text)})
        except json.JSONDecodeError:
            results.append({"clip": name, "error": r.stop_reason or "bad_json"})
    (out / "clip_review.json").write_text(json.dumps(
        {"model": MODEL, "usd": round(spent, 5), "results": results, "skipped": skipped}, ensure_ascii=False, indent=1), encoding="utf-8")
    md = [f"### 영상 검토 ({MODEL}) — 이번 run ${spent:.4f}, 이번 달 누계 ${a.spent_month + spent:.2f} / ${a.max_month_usd}"]
    for r in results:
        if "error" in r or r.get("dry_run"):
            md.append(f"- **{r['clip']}** {'— 연습 ' + str(r.get('worst_usd')) if r.get('dry_run') else '⚠ 확인 못 함 ' + str(r.get('error'))}")
            continue
        md.append(f"- **{r['clip']}** {r['summary']}")
        md.append(f"  - 처음 하는 사람: {r['first_timer']}")
        md += [f"  - {p['item']} {p['score']}/5: {p['why']} → {p['fix']}" for p in r["points"]]
        md += [f"  - 고침: {x}" for x in r["top_fixes"]]
    md += [f"- {n}: 건너뜀 ({why})" for n, why in skipped]
    if not found:
        md.append("- 검토할 영상 폴더 없음 (폴더 하나 = 영상 하나, 안에 장면 그림)")
    (out / "image_check.md").write_text("\n".join(md) + "\n", encoding="utf-8")
    billed = len([r for r in results if not r.get("dry_run")]) if spent > 0 else 0
    (out / "cost.txt").write_text(f"{spent:.6f} {billed}\n", encoding="utf-8")
    print("\n".join(md))
    return 0


if __name__ == "__main__":
    sys.exit(main())
