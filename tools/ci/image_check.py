"""찍힌 그림을 Claude가 검사한다 (사용자에게 가기 전에 나쁜 그림 거르기). capture.yml의 check 작업이 부른다.
python tools/ci/image_check.py <그림/폴더 ...> --out <폴더> --spent-month <달 누계 USD> [--compare] [--note 설명] [--dry-run]

돈 지키기 (키에 콘솔 한도를 걸 수 없어 여기서 막는다):
- 한 run 상한 --max-run-usd (0.5): 다음 호출의 최악 비용까지 더해 넘으면 멈춘다.
- 달 상한 --max-month-usd (15): 장부의 이번 달 누계 + 이번 run 최악 비용이 넘으면 검사를 건너뛴다.
- 비용은 응답 usage로 계산한다. 키는 환경 변수로만 읽고 어디에도 적지 않는다.
출력: <out>/image_check.json, <out>/image_check.md (job 요약), <out>/cost.txt (이번 run USD). 종료 코드는 늘 0 (검사는 알림).
"""
import argparse
import base64
import io
import json
import os
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageSequence

MODEL = "claude-sonnet-5-5"
USD_IN, USD_OUT = 2.0 / 1e6, 10.0 / 1e6  # Sonnet 5.5 (2026-11 가격)
MAX_EDGE = 1024
MAX_IMAGES = 12
MAX_TOKENS = 4000
EXT = {".png", ".jpg", ".jpeg", ".gif", ".webp"}

ITEMS = {
    "blank": "빈 칸, 검은(또는 단색) 화면, 잘린 그림, 대부분 비어 있는 시트",
    "no_scene": "게임 장면(전장 바닥, 영웅, 적) 없이 빈 단색 바닥에 효과만 정지해 늘어놓여, 받는 사람이 게임에서 어떻게 보일지 알 수 없음",
    "no_diff": "전후 비교 그림인데 눈에 보이는 차이가 없음 (비교가 아니면 해당 없음)",
    "primitive": "효과가 붓 그림이 아니라 기본 도형(네모, 원, 곧은 선, 매끈한 고리)으로 보임. 화면 막대·글 칸 같은 UI 틀은 제외",
    "red": "빨강이 적 공격 예고가 아닌 곳(영웅 효과, 보상, UI 장식)에 쓰임. 적 몸·깃발의 본래 색과 체력 막대는 제외",
    "telegraph": "적 공격 예고가 배경에 묻혀 안 읽힘 (예고가 없으면 해당 없음)",
    "foreign": "화면 글에 외래어나 영어 (한자·한글·숫자는 괜찮음). 검사 도구가 붙인 설명 글은 제외",
}

SCHEMA = {
    "type": "object", "additionalProperties": False, "required": ["findings", "summary", "send"],
    "properties": {
        "send": {"type": "boolean", "description": "사용자에게 지금 이대로 보내도 되면 true. 애매하면 false"},
        "summary": {"type": "string", "description": "이 그림을 사용자에게 보내도 되는지 쉬운 한국어 한 줄"},
        "findings": {"type": "array", "items": {
            "type": "object", "additionalProperties": False, "required": ["item", "problem", "line"],
            "properties": {"item": {"type": "string", "enum": list(ITEMS)},
                           "problem": {"type": "boolean"},
                           "line": {"type": "string", "description": "쉬운 한국어 한 줄. 무엇이 어디에"}}}},
    },
}


def prompt(name: str, compare: bool, note: str) -> str:
    lines = ["너는 붓 그림(수묵) 모바일 액션 게임의 화면 그림을 사용자에게 보내기 전에 걸러내는 검사원이다.",
             "아래 항목을 모두 보고 항목마다 findings 한 줄을 내라. problem=true는 분명히 보일 때만.",
             *[f"- {k}: {v}" for k, v in ITEMS.items()],
             "사람이 '장난치나' 할 그림(빈 바닥에 멈춘 고리, 차이 안 보이는 비교, 반이 빈 시트)은 꼭 걸러라.",
             f"파일 이름: {name}"]
    if compare:
        lines.append("이 그림은 전후 비교다. 두 쪽의 차이가 눈에 보이는지 no_diff로 판정하라.")
    if note:
        lines.append(f"만든 쪽 설명: {note}")
    return "\n".join(lines)


def collect(paths):
    out = []
    for p in map(Path, paths):
        if p.is_dir():
            out += sorted(f for f in p.rglob("*") if f.suffix.lower() in EXT)
        elif p.suffix.lower() in EXT and p.exists():
            out.append(p)
    return out


def prepare(path: Path) -> Image.Image:
    """긴 변 MAX_EDGE 이하 RGB. gif는 고른 네 프레임을 한 장으로."""
    im = Image.open(path)
    if getattr(im, "n_frames", 1) > 1:
        frames = [f.convert("RGB") for f in ImageSequence.Iterator(im)]
        pick = [frames[round(i * (len(frames) - 1) / 3)] for i in range(4)]
        w, h = pick[0].size
        sheet = Image.new("RGB", (w * 4 + 18, h), "white")
        for i, f in enumerate(pick):
            sheet.paste(f, (i * (w + 6), 0))
            ImageDraw.Draw(sheet).text((i * (w + 6) + 4, 4), str(i + 1), fill=(255, 255, 255))
        im = sheet
    im = im.convert("RGB")
    im.thumbnail((MAX_EDGE, MAX_EDGE))
    return im


def worst_cost(im: Image.Image) -> float:
    tokens_in = im.width * im.height / 750 + 1200
    return tokens_in * USD_IN + MAX_TOKENS * USD_OUT


def ask(client, im, name, compare, note):
    buf = io.BytesIO()
    im.save(buf, "PNG")
    return client.beta.messages.create(
        model=MODEL, max_tokens=MAX_TOKENS,
        betas=["server-side-fallback-2026-07-01"], fallbacks="default",
        output_config={"effort": "low", "format": {"type": "json_schema", "schema": SCHEMA}},
        messages=[{"role": "user", "content": [
            {"type": "image", "source": {"type": "base64", "media_type": "image/png",
                                         "data": base64.standard_b64encode(buf.getvalue()).decode()}},
            {"type": "text", "text": prompt(name, compare, note)}]}])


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
    ap.add_argument("--max-month-usd", type=float, default=15.0)
    ap.add_argument("--compare", action="store_true")
    ap.add_argument("--note", default="")
    ap.add_argument("--dry-run", action="store_true")
    a = ap.parse_args()
    out = Path(a.out)
    out.mkdir(parents=True, exist_ok=True)
    files = collect(a.paths)
    results, spent, skipped = [], 0.0, []
    client = None
    if not a.dry_run and files:
        import anthropic
        key = os.environ.get("ANTHROPIC_API_KEY", "")
        # 키 값은 적지 않고 모양만 (붙여넣기 실수 찾기)
        print(f"키 모양: 있음={bool(key)} 앞뒤공백={key != key.strip()} sk-ant-api로 시작={key.strip().startswith('sk-ant-api')} 길이충분={len(key.strip()) > 60}")
        client = anthropic.Anthropic(api_key=key.strip(), max_retries=1)
    for i, f in enumerate(files):
        if i >= MAX_IMAGES:
            skipped.append((f.name, f"한 번에 {MAX_IMAGES}장까지"))
            continue
        im = prepare(f)
        need = worst_cost(im)
        if spent + need > a.max_run_usd:
            skipped.append((f.name, f"run 상한 ${a.max_run_usd}"))
            continue
        if a.spent_month + spent + need > a.max_month_usd:
            skipped.append((f.name, f"이번 달 상한 ${a.max_month_usd} (누계 ${a.spent_month:.2f})"))
            continue
        if a.dry_run:
            results.append({"file": f.name, "size": im.size, "worst_usd": round(need, 4), "dry_run": True})
            continue
        try:
            r = ask(client, im, f.name, a.compare, a.note)
        except Exception as e:
            status = getattr(e, "status_code", None)
            if status not in (400, 401, 403, 404, 413, 429):  # 거절된 요청은 요금이 없다. 그 밖(끊김 등)은 적게 세지 않게 최악 비용
                spent += need
            why = "키가 거절됨 (Secrets의 ANTHROPIC_API_KEY 확인)" if status == 401 else type(e).__name__
            results.append({"file": f.name, "error": why, "status": status})
            break
        spent += cost_of(r.usage)
        if r.stop_reason in ("refusal", "max_tokens"):
            results.append({"file": f.name, "error": r.stop_reason})
            continue
        text = next((b.text for b in r.content if b.type == "text"), "")
        try:
            results.append({"file": f.name, **json.loads(text)})
        except json.JSONDecodeError:
            results.append({"file": f.name, "error": "bad_json"})
    (out / "image_check.json").write_text(json.dumps(
        {"model": MODEL, "usd": round(spent, 5), "results": results, "skipped": skipped}, ensure_ascii=False, indent=1), encoding="utf-8")
    md = [f"### 그림 검사 ({MODEL}) — 이번 run ${spent:.4f}, 이번 달 누계 ${a.spent_month + spent:.2f} / ${a.max_month_usd}"]
    for r in results:
        bad = [x for x in r.get("findings", []) if x["problem"]]
        held = bool(bad) or r.get("send") is False
        mark = "⚠ 확인 못 함" if "error" in r else ("— 연습" if r.get("dry_run") else ("✋ 걸림" if held else "✅ 통과"))
        md.append(f"- **{r['file']}** {mark} {r.get('summary', r.get('error', ''))}")
        md += [f"  - {x['item']}: {x['line']}" for x in bad]
    md += [f"- {n}: 건너뜀 ({why})" for n, why in skipped]
    if any("이번 달" in why for _, why in skipped):
        md.insert(1, f"**이번 달 검사 한도 다 씀** (누계 ${a.spent_month + spent:.2f} / ${a.max_month_usd}): 건너뛴 그림은 검사하지 않았습니다. 통과가 아니니 보내기 전에 직접 보세요.")
    if not files:
        md.append("- 검사할 그림 없음")
    (out / "image_check.md").write_text("\n".join(md) + "\n", encoding="utf-8")
    billed = len([r for r in results if not r.get("dry_run")]) if spent > 0 else 0
    (out / "cost.txt").write_text(f"{spent:.6f} {billed}\n", encoding="utf-8")
    print("\n".join(md))
    return 0


if __name__ == "__main__":
    sys.exit(main())
