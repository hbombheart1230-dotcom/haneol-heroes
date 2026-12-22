"""조각 가지를 Claude가 독립 검토한다. review.yml이 부른다. 쓰는 법: build/plan/auto_review.md
python tools/ci/review.py --repo <검토할 저장소 폴더> --sha <SHA> --base <SHA> --out <폴더> --spent-month <달 누계 USD> [--dry-run]

돈 지키기 (image_check.py와 같은 방식, 장부는 who가 review로 시작하는 줄만 따로 센다):
- 한 run 상한 --max-run-usd (1.0): 보내기 전에 토큰을 세어(무료) 최악 비용이 넘으면 보내지 않는다.
- 달 상한 --max-month-usd (50): 이번 달 검토 누계 + 최악 비용이 넘으면 건너뛴다.
- 비용은 응답 usage로 계산한다 (캐시 쓰기·읽기 값을 따로). 키는 환경 변수로만 읽고 어디에도 적지 않는다.
고정 앞부분(CLAUDE.md + review_prompt.md)은 system에 넣고 cache_control로 1시간 캐시한다. diff는 user 글이라 캐시에 안 닿는다.
출력: <out>/review.md, review.json, cost.txt ("USD 호출수"). 종료 코드는 늘 0 (검토는 알림).
"""
import argparse
import io
import json
import os
import re
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import sweep  # noqa: E402  파일 묶음 훑기 (--paths)

MODEL = "claude-sonnet-5-5"
# USD / 토큰: (입력, 출력, 캐시 읽기). 캐시 쓰기는 입력의 1.25배(5분)·2배(1시간).
PRICES = {"claude-sonnet-5-5": (2.0, 10.0, 0.10), "claude-opus-5-6": (4.0, 20.0, 0.20), "claude-sonnet-5": (2.0, 10.0, 0.20)}
PRICE_UNKNOWN = (5.0, 25.0, 0.50)  # 대체 모델이 표에 없으면 적게 세지 않게 Opus 값
MAX_TOKENS = 16000
SCHEMA_SLACK = 2500  # 출력 틀·대체 설정이 더하는 입력 토큰 어림
MAX_LINES = 400
WARN_LINES = 300
FULL_FILE_BYTES = 24_000  # 이보다 작은 바뀐 글 파일은 전체를 같이 보낸다
MAX_USER_CHARS = 420_000
TEXT_EXT = {".gd", ".tscn", ".tres", ".gdshader", ".py", ".yml", ".yaml", ".md", ".cfg", ".godot", ".json", ".txt", ".csv", ".sh"}
SEVERITY = ["blocker", "major", "minor", "nit"]
HINTS = {
    "기본 도형": r"\b(draw_circle|draw_rect|draw_line|draw_arc|draw_polygon|draw_polyline|ColorRect)\b",
    "빨강": r"Color\.(RED|CRIMSON|DARK_RED|FIREBRICK|ORANGE_RED|TOMATO)\b|Color\(\s*(1(\.0+)?|0\.[89]\d*)\s*,\s*0(\.[0-3]\d*)?\s*,\s*0(\.[0-3]\d*)?",
    "금색": r"Color\.(GOLD|GOLDENROD|DARK_GOLDENROD)\b|(?i:\bgold(en)?\b)|금색|금빛",
}

SCHEMA = {
    "type": "object", "additionalProperties": False, "required": ["verdict", "summary", "findings"],
    "properties": {
        "verdict": {"type": "string", "enum": ["PASS", "FIX"]},
        "summary": {"type": "string", "description": "쉬운 한국어 한 줄"},
        "findings": {"type": "array", "items": {
            "type": "object", "additionalProperties": False,
            "required": ["severity", "rule", "file", "line", "problem", "fix"],
            "properties": {
                "severity": {"type": "string", "enum": SEVERITY},
                "rule": {"type": "string", "enum": ["동작", "400줄", "uid", "수치는 데이터", "빨강", "금색", "기본 도형", "우리말", "구조", "범위", "시험", "기타"]},
                "file": {"type": "string"}, "line": {"type": "integer"},
                "problem": {"type": "string"}, "fix": {"type": "string"}}}},
    },
}


def git(repo, *args, check=True) -> str:
    r = subprocess.run(["git", "-C", str(repo), *args], capture_output=True)
    if check and r.returncode != 0:
        sys.exit(f"git {' '.join(args[:3])} 실패: {r.stderr.decode('utf-8', 'replace')[:400]}")
    return r.stdout.decode("utf-8", "replace")


def changed_files(repo, base, sha):
    """[(상태, 경로)] — 이름 바꿈은 새 경로를 A로 센다."""
    out = []
    for line in git(repo, "diff", "--name-status", "--no-renames", base, sha).splitlines():
        st, _, path = line.partition("\t")
        if path:
            out.append((st[:1], path))
    return out


def is_text(path: str) -> bool:
    return Path(path).suffix.lower() in TEXT_EXT and not path.startswith("addons/")


def show(repo, sha, path):
    r = subprocess.run(["git", "-C", str(repo), "show", f"{sha}:{path}"], capture_output=True)
    return r.stdout if r.returncode == 0 else None


def mechanical(repo, base, sha, files):
    """모델 없이 확실히 알 수 있는 규칙. (실패 목록, 참고 목록, 힌트 목록)"""
    fails, notes, hints = [], [], []
    tree = set(git(repo, "ls-tree", "-r", "--name-only", sha).splitlines())
    for st, path in files:
        if st == "D" or path.startswith("addons/"):
            continue
        ext = Path(path).suffix.lower()
        if ext in (".gd", ".tscn"):
            blob = show(repo, sha, path)
            n = blob.count(b"\n") + (1 if blob and not blob.endswith(b"\n") else 0) if blob is not None else 0
            if n > MAX_LINES:
                old = show(repo, base, path)
                was = f" (전에는 {old.count(10)}줄)" if old is not None else " (새 파일)"
                fails.append({"rule": "400줄", "file": path, "line": 0, "problem": f"{n}줄로 {MAX_LINES}줄을 넘음{was}", "fix": "책임별로 파일을 나눈다"})
            elif n > WARN_LINES:
                notes.append(f"{path}: {n}줄 (300줄 넘음, 나눌 자리 검토)")
        if ext == ".gd" and st == "A" and path + ".uid" not in tree:
            fails.append({"rule": "uid", "file": path, "line": 0, "problem": "새 .gd인데 .gd.uid가 커밋에 없음", "fix": f"git add {path}.uid"})
    # 더해진 줄에서 색·도형 낱말 찾기 (판정은 모델이, 여기선 볼 자리만 알려 준다)
    cur, ln = "", 0
    for line in git(repo, "diff", "-U0", "--no-renames", base, sha, "--", "*.gd", "*.tscn", "*.tres", "*.gdshader").splitlines():
        if line.startswith("+++ b/"):
            cur = line[6:]
        elif line.startswith("@@"):
            m = re.search(r"\+(\d+)", line)
            ln = int(m.group(1)) - 1 if m else 0
        elif line.startswith("+") and not line.startswith("+++"):
            ln += 1
            if cur.startswith(("addons/", "tests/")):
                continue
            for name, pat in HINTS.items():
                if re.search(pat, line[1:]) and len(hints) < 60:
                    hints.append(f"{cur}:{ln} [{name}] {line[1:].strip()[:140]}")
    return fails, notes, hints


def build_user(repo, base, sha, ref_name, files, fails, notes, hints):
    """user 글과 잘린 것 목록. 큰 것은 통째로 빼고 무엇을 뺐는지 적는다 (조용히 자르지 않는다)."""
    cut = []
    text_paths = [p for st, p in files if st != "D" and is_text(p)]
    other = [f"{st} {p}" for st, p in files if not is_text(p)]
    head = [f"검토 대상: {ref_name} @ {sha}", f"비교 기준: {base}",
            "커밋:", git(repo, "log", "--format=- %s", f"{base}..{sha}").strip()[:3000],
            "", "## 기계 검사 결과",
            *([f"- 실패 [{f['rule']}] {f['file']}: {f['problem']}" for f in fails] or ["- 실패 없음 (400줄, .gd.uid)"]),
            *[f"- 참고 {n}" for n in notes],
            "", "## 색·도형 낱말이 더해진 자리 (규칙에 맞는지 판정할 것)", *(hints or ["- 없음"]),
            "", "## 글이 아닌 변경 (내용은 보내지 않음)", *(other[:80] or ["- 없음"])]
    if len(other) > 80:
        head.append(f"- … 외 {len(other) - 80}개")
    parts, used = ["\n".join(head)], len("\n".join(head))
    diffs = []
    for p in text_paths + [p for st, p in files if st == "D" and is_text(p)]:
        d = git(repo, "diff", "-U6", "--no-renames", base, sha, "--", p)
        diffs.append((p, d))
    parts.append("\n## diff")
    for p, d in sorted(diffs, key=lambda x: len(x[1])):
        if used + len(d) > MAX_USER_CHARS:
            cut.append(f"{p} (diff {len(d)}자)")
            continue
        parts.append(d)
        used += len(d)
    parts.append("\n## 바뀐 파일 전체 (작은 것만, 줄 번호 붙임)")
    for p in text_paths:
        blob = show(repo, sha, p)
        if blob is None or len(blob) > FULL_FILE_BYTES or Path(p).suffix.lower() in (".md", ".csv", ".txt", ".json"):
            continue
        body = "\n".join(f"{i + 1:4d}| {l}" for i, l in enumerate(blob.decode("utf-8", "replace").splitlines()))
        if used + len(body) > MAX_USER_CHARS:
            cut.append(f"{p} (전체 내용만 뺌, diff는 봄)")
            continue
        parts.append(f"<file path=\"{p}\">\n{body}\n</file>")
        used += len(body)
    if cut:
        parts.insert(1, "\n## 잘림 — 너무 커서 보내지 않은 것\n" + "\n".join(f"- {c}" for c in cut))
    return "\n".join(parts), cut


def system_blocks(ci_root: Path):
    """고정 앞부분. 바이트가 같아야 캐시가 맞으므로 날짜·가지 이름 같은 것을 넣지 않는다."""
    rules = (ci_root / "CLAUDE.md").read_text(encoding="utf-8")
    prompt = (ci_root / "tools/ci/review_prompt.md").read_text(encoding="utf-8")
    return [{"type": "text", "text": f"# 저장소 CLAUDE.md\n\n{rules}\n\n{prompt}",
             "cache_control": {"type": "ephemeral", "ttl": "1h"}}]


def cost_of(usage, model: str) -> float:
    p_in, p_out, p_read = PRICES.get(model, PRICE_UNKNOWN)
    read = getattr(usage, "cache_read_input_tokens", 0) or 0
    write = getattr(usage, "cache_creation_input_tokens", 0) or 0
    split = getattr(usage, "cache_creation", None)
    w1h = (getattr(split, "ephemeral_1h_input_tokens", 0) or 0) if split else write  # 나눠 주지 않으면 비싼 쪽(1시간)으로
    w5m = write - w1h
    return (usage.input_tokens * p_in + w5m * p_in * 1.25 + w1h * p_in * 2.0 + read * p_read + usage.output_tokens * p_out) / 1e6


def render(a, verdict, summary, findings, usage_line, spent, cut, error=""):
    order = {s: i for i, s in enumerate(SEVERITY)}
    findings = sorted(findings, key=lambda f: order.get(f["severity"], 9))
    md = [f"### 가지 검토 — **{verdict}**: {summary}",
          f"`{a.ref_name}` @ `{a.sha}` ← 기준 `{a.base}` · {a.model} · 이번 run ${spent:.4f} · 이번 달 검토 누계 ${a.spent_month + spent:.2f} / ${a.max_month_usd:g}"]
    if error:
        md.append(f"**⚠ 모델 검토를 못 함: {error}** — 아래는 기계 검사뿐입니다. 통과가 아닙니다.")
    if cut:
        md.append("**⚠ 잘림 (못 본 것):** " + "; ".join(cut))
    if findings:
        md += ["", "| | 규칙 | 자리 | 문제 | 고칠 방향 |", "|---|---|---|---|---|"]
        esc = lambda s: str(s).replace("|", "\\|").replace("\n", " ")
        for f in findings:
            where = f"`{f['file']}`" + (f":{f['line']}" if f.get("line") else "")
            md.append(f"| {f['severity']} | {esc(f['rule'])} | {where} | {esc(f['problem'])} | {esc(f['fix'])} |")
    else:
        md.append("\n지적 없음.")
    if usage_line:
        md.append(f"\n<sub>{usage_line}</sub>")
    return "\n".join(md) + "\n", findings


def main() -> int:
    sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding="utf-8")
    ap = argparse.ArgumentParser()
    ap.add_argument("--repo", required=True)
    ap.add_argument("--sha", required=True)
    ap.add_argument("--base", required=True)
    ap.add_argument("--paths", default="", help="파일·폴더 묶음 (공백 구분). 주면 차이 대신 지금 코드를 훑는다")
    ap.add_argument("--ref-name", default="")
    ap.add_argument("--out", required=True)
    ap.add_argument("--spent-month", type=float, required=True)
    ap.add_argument("--max-run-usd", type=float, default=1.0)
    ap.add_argument("--max-month-usd", type=float, default=50.0)
    ap.add_argument("--effort", default="medium", choices=["low", "medium", "high"])
    ap.add_argument("--dry-run", action="store_true")
    ap.add_argument("--model", default=MODEL, choices=[MODEL, "claude-opus-5-6"])
    ap.add_argument("--max-tokens", type=int, default=MAX_TOKENS)
    ap.add_argument("--flow", default="", choices=["", "purchase"], help="--paths와 함께: 흐름 따라가기 질문")
    a = ap.parse_args()
    a.ref_name = a.ref_name or a.sha[:10]
    out = Path(a.out)
    out.mkdir(parents=True, exist_ok=True)
    ci_root = Path(__file__).resolve().parents[2]

    if a.paths.split():
        user, cut, seen_files = sweep.build(a.repo, a.sha, a.ref_name, a.paths.split(), a.flow)
        files, fails, notes, hints, a.base = [("M", p) for p in seen_files], [], [], [], "(묶음 훑기)"
    else:
        files = changed_files(a.repo, a.base, a.sha)
        fails, notes, hints = mechanical(a.repo, a.base, a.sha, files)
        user, cut = build_user(a.repo, a.base, a.sha, a.ref_name, files, fails, notes, hints)
    system = system_blocks(ci_root)
    mech = [{"severity": "blocker", **f} for f in fails]
    spent, calls, usage_line, error, verdict, summary, model_findings = 0.0, 0, "", "", "", "", []
    stats = {"files": len(files), "user_chars": len(user), "system_chars": len(system[0]["text"]), "hints": len(hints)}

    if not files:
        verdict, summary = "PASS", "기준과 차이가 없습니다 (검토할 변경 없음)."
    elif a.dry_run:
        verdict = "FIX" if mech else "연습"
        summary = f"연습 run (API 호출 없음): 파일 {len(files)}개, user 글 {len(user)}자, 고정 앞부분 {stats['system_chars']}자, 기계 검사 실패 {len(mech)}건."
    else:
        import anthropic
        key = os.environ.get("ANTHROPIC_API_KEY", "").strip()
        print(f"키 모양: 있음={bool(key)} sk-ant-api로 시작={key.startswith('sk-ant-api')} 길이충분={len(key) > 60}")
        client = anthropic.Anthropic(api_key=key, max_retries=1)
        messages = [{"role": "user", "content": user}]
        p_in, p_out, _ = PRICES[a.model]
        try:
            n_in = client.messages.count_tokens(model=a.model, system=system, messages=messages).input_tokens + SCHEMA_SLACK
        except Exception as e:  # 세지 못하면 글자 수로 넉넉히 (한글 1자 ≈ 1토큰)
            print(f"토큰 세기 실패 ({type(e).__name__}), 글자 수로 어림")
            n_in = len(user) + stats["system_chars"] + SCHEMA_SLACK
        need = (n_in * p_in * 2.0 + a.max_tokens * p_out) / 1e6  # 전부 1시간 캐시 쓰기 값으로 쳐도
        stats["input_tokens_counted"], stats["worst_usd"] = n_in, round(need, 4)
        if need > a.max_run_usd:
            error = f"run 상한 ${a.max_run_usd:g} 넘음 (입력 {n_in} 토큰, 최악 ${need:.2f}). base를 좁히거나 가지를 나눠 주세요"
        elif a.spent_month + need > a.max_month_usd:
            error = f"이번 달 검토 상한 ${a.max_month_usd:g} 다 씀 (누계 ${a.spent_month:.2f})"
        else:
            try:
                with client.beta.messages.stream(
                    model=a.model, max_tokens=a.max_tokens,
                    betas=["server-side-fallback-2026-07-01"], fallbacks="default",
                    output_config={"effort": a.effort, "format": {"type": "json_schema", "schema": SCHEMA}},
                    system=system, messages=messages) as stream:
                    r = stream.get_final_message()
                calls = 1
                spent = cost_of(r.usage, r.model)
                u = r.usage
                stats["usage"] = {"model": r.model, "input": u.input_tokens, "output": u.output_tokens,
                                  "cache_write": getattr(u, "cache_creation_input_tokens", 0) or 0,
                                  "cache_read": getattr(u, "cache_read_input_tokens", 0) or 0}
                usage_line = "토큰: 입력 {input} · 캐시 쓰기 {cache_write} · 캐시 읽기 {cache_read} · 출력 {output} ({model})".format(**stats["usage"])
                if r.stop_reason in ("refusal", "max_tokens"):
                    error = f"응답이 {r.stop_reason}로 끝남"
                else:
                    data = json.loads(next((b.text for b in r.content if b.type == "text"), ""))
                    verdict, summary, model_findings = data["verdict"], data["summary"], data["findings"]
            except json.JSONDecodeError:
                error = "응답 JSON을 읽지 못함"
            except Exception as e:
                status = getattr(e, "status_code", None)
                if status not in (400, 401, 403, 404, 413, 429):  # 거절된 요청은 요금이 없다. 그 밖은 최악 비용으로
                    spent, calls = need, 1
                error = "키가 거절됨 (Secrets의 ANTHROPIC_API_KEY 확인)" if status == 401 else f"{type(e).__name__} (status {status})"
    if error:
        verdict, summary = ("FIX" if mech else "확인 못 함"), (summary or error)
    # 기계 검사와 겹치는 모델 지적은 뺀다. 기계 실패가 있으면 판정은 FIX.
    seen = {(f["rule"], f["file"]) for f in mech}
    findings = mech + [f for f in model_findings if (f["rule"], f["file"]) not in seen]
    if mech or any(f["severity"] in ("blocker", "major") for f in findings):
        verdict = "FIX" if verdict in ("PASS", "FIX") else verdict
    md, findings = render(a, verdict, summary, findings, usage_line, spent, cut, error)
    (out / "review.md").write_text(md, encoding="utf-8")
    (out / "review.json").write_text(json.dumps(
        {"ref": a.ref_name, "sha": a.sha, "base": a.base, "verdict": verdict, "summary": summary, "usd": round(spent, 6),
         "error": error, "cut": cut, "notes": notes, "stats": stats, "findings": findings}, ensure_ascii=False, indent=1), encoding="utf-8")
    (out / "cost.txt").write_text(f"{spent:.6f} {calls}\n", encoding="utf-8")
    if a.dry_run:
        (out / "prompt_user.txt").write_text(user, encoding="utf-8")
    print(md)
    print(f"VERDICT {verdict} usd={spent:.6f} {json.dumps(stats.get('usage', {}))}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
