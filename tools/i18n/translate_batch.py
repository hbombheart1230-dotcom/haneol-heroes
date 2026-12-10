"""영문 번역 한 번에 (Claude API). translate.yml(workflow_dispatch)이 부른다 — 키는 GitHub 비밀값으로만, 로컬에 두지 않는다.
python tools/i18n/translate_batch.py --out <폴더> --spent <장부의 translate 누계 USD> [--cap 10] [--mode both|missing|review] [--dry-run]

1) missing: 화면 글 중 data/i18n/en/*.po에 없는 것 (extract_strings.py 목록 + pending_strings.json)을 새로 옮긴다.
2) review: 있는 번역 전부를 용어 표·일관성·길이로 다시 보고, 고칠 것만 돌려받는다 (좋은 번역은 그대로).
고정 앞부분(지시 + 용어 표 + 지금 영문 전부)을 시스템 글로 두고 prompt caching으로 매 호출 재사용한다.
돈 지키기: 호출마다 최악 비용을 미리 더해 --cap(누계 포함, 기본 10달러)을 넘으면 멈춘다. 비용은 응답 usage로 센다.
출력: <out>/new.json, <out>/review.json, <out>/cost.txt ("usd 항목수"), <out>/log.md. 적용은 apply_translations.py가 로컬에서."""
import argparse
import json
import os
import re
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import po_io  # noqa: E402

MODEL = 'claude-opus-5-5'
MAX_TOKENS = 16000
# USD / 1M tokens: 입력, 출력, 캐시 쓰기(5분), 캐시 읽기. 모르는 모델(대신 답한 모델)은 비싸게 셈.
PRICE = {'claude-opus-5-5': (4.0, 20.0, 5.0, 0.2)}
PRICE_UNKNOWN = (10.0, 50.0, 12.5, 1.0)
MISSING_CHUNK = 45
REVIEW_CHUNK = 110
HANGUL = re.compile(r'[가-힣]')
SHORT_FIELDS = {'title', 'label', 'draw_name', 'display_name', 'name_override', 'first_label', 'name'}

SCHEMA = {
    'type': 'object', 'additionalProperties': False, 'required': ['items'],
    'properties': {'items': {'type': 'array', 'items': {
        'type': 'object', 'additionalProperties': False, 'required': ['key', 'en', 'note'],
        'properties': {'key': {'type': 'string'}, 'en': {'type': 'string'},
                       'note': {'type': 'string', 'description': 'why (review) or a short context note, plain English, one line'}}}}},
}

RULES = """You are the English localizer of "Haneol: Heroes" (한얼: 영웅들), a Korean mobile brush-ink (sumi-e) hack-and-slash game.
The spirits of Korean historical heroes (Yi Sun-sin, Gwanggaeto, Sejong, Shin Saimdang) fight ghosts that rose because posterity forgot them.
Players include Japanese and international testers: English must read naturally, like a polished premium mobile game, never like machine translation.

Hard rules:
- Use the GLOSSARY exactly for game terms and names. Korean on-screen text avoids loanwords; English does NOT need to — write natural game English.
- Hero names on screen are short: Yi Sun-sin, Gwanggaeto, Sejong, Shin Saimdang (story text may use full titles already present).
- 왜 (倭): Joseon-era stages (Hansan, Myeongnyang, Noryang, Tsushima 1419, Sejong's and Yi Sun-sin's foes) use "Wae" (왜군 = Wae Army, 왜 수군 = Wae Navy); Gwanggaeto's era (c. 400, Silla relief, files with silla_/gwanggaeto3/wa_) uses "Wa" as in scholarship on the Gwanggaeto Stele. Never "Japanese".
- Real historical commanders keep their real romanized names exactly as in the glossary/reference. Do not invent deeds.
- 객귀 (a commander from another era appearing as a guest) = "Wandering Wraith" as a title prefix ("객귀 · X" -> "Wandering Wraith · X"); inside a unit name it is the adjective "Wandering" ("객귀 거란 백인장" -> "Wandering Khitan Centurion").
- Names shaped "칭호 · 이름" keep the " · " separator: "Title · Name".
- Keep every placeholder (%d %s %% {hero} {stage} ...) — %d/%s in the same order — and the exact number of line breaks (\\n).
- Never leave Hangul in the English text.
- Length: the English font is a large brush font in fixed boxes. Names, titles, banners, shouts, skill names: as short as possible (aim <= 24 characters, hard max 30). Battle shouts: 1-4 words ending with '!'. Longer help text: about the same visual length as the Korean, never padded.
- UI labels use Title Case; sentences use sentence case.
- Do not translate URLs, file names, license names, or proper names of institutions differently from the reference.
Output only through the JSON schema."""

REVIEW_TASK = """Review these existing translations (key, file, Korean, current English). Return ONLY entries that need a change, with the full new English and a one-line reason.
Change an entry only if: the meaning is wrong or missing; it breaks the glossary or is inconsistent with the same term elsewhere in the reference; it reads unnatural or machine-like; a placeholder/line break is wrong; or a name/label/banner is too long for its box. Good translations stay as they are — returning nothing is fine.
Entries:"""

MISSING_TASK = """Translate these new on-screen strings. Each item gives the Korean, where it is used (file:field), and nearby strings from the same data file with their current English for context.
Field hints: display_name/name_override = unit name; title = short epithet on an enemy intro card; line = one spoken line on that card; label = a battle shout shown in a banner when a boss uses a move; draw_name = the move's name shown on screen; first_label = a short popup word.
Return one item per key, all keys.
Items:"""


def cost_of(model, usage):
    p = PRICE.get(model, PRICE_UNKNOWN)
    cw = getattr(usage, 'cache_creation_input_tokens', 0) or 0
    cr = getattr(usage, 'cache_read_input_tokens', 0) or 0
    return (usage.input_tokens * p[0] + usage.output_tokens * p[1] + cw * p[2] + cr * p[3]) / 1e6


def est_tokens(s):
    h = len(HANGUL.findall(s))
    return int(h * 1.1 + (len(s) - h) / 3.2) + 50


def load_reference():
    ref = []
    for cat in po_io.CATS:
        _, es = po_io.read(po_io.path_of(cat))
        for e in es:
            ref.append({'key': 'c%d' % len(ref), 'cat': cat, 'ref': e['ref'], 'ko': e['id'], 'en': e['str']})
    return ref


def load_missing(ref):
    inv_path = Path('build/i18n_inventory.json')
    inv_path.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run([sys.executable, 'tools/i18n/extract_strings.py', str(inv_path)], check=True,
                   stdout=subprocess.DEVNULL, env=dict(os.environ, PYTHONIOENCODING='utf-8'))
    inv = json.load(open(inv_path, encoding='utf-8'))
    pend = Path('tools/i18n/pending_strings.json')
    if pend.exists():
        for p in json.load(open(pend, encoding='utf-8'))['strings']:
            inv.setdefault(p['cat'], {}).setdefault(p['ko'], []).append(p['src'])
    have = {r['ko']: r['en'] for r in ref}
    by_file = {}
    for cat, items in inv.items():
        for ko, srcs in items.items():
            for s in srcs:
                by_file.setdefault(s.rsplit(':', 1)[0], []).append(ko)
    miss = []
    for cat, items in inv.items():
        for ko, srcs in items.items():
            if ko in have or any(m['ko'] == ko for m in miss):
                continue
            files = [s.rsplit(':', 1)[0] for s in srcs]
            for f in list(files):  # 소개 카드는 그 적의 자료 파일도 곁 글로
                if '/intro/' in f:
                    files.append(f.replace('/intro/', '/'))
            near = []
            for f in files:
                for k in by_file.get(f, []):
                    if k != ko and k in have and len(near) < 8 and [k, have[k]] not in near:
                        near.append([k, have[k]])
            field = srcs[0].rsplit(':', 1)[1]
            miss.append({'key': 'm%d' % len(miss), 'cat': cat, 'ko': ko, 'src': srcs[:3], 'near': near,
                         'short': field in SHORT_FIELDS})
    return miss


def system_blocks(ref):
    glossary = open('data/ui/wording_en.json', encoding='utf-8').read()
    corpus = '\n'.join(json.dumps({'k': r['key'], 'f': r['cat'], 'ko': r['ko'], 'en': r['en']}, ensure_ascii=False) for r in ref)
    text = (RULES + '\n\nGLOSSARY (data/ui/wording_en.json):\n' + glossary +
            '\n\nREFERENCE — every current Korean→English pair in the game (one JSON per line, k = key):\n' + corpus)
    return [{'type': 'text', 'text': text, 'cache_control': {'type': 'ephemeral'}}], est_tokens(text)


def call(client, system, task, payload):
    body = task + '\n' + '\n'.join(json.dumps(p, ensure_ascii=False) for p in payload)
    r = client.beta.messages.create(
        model=MODEL, max_tokens=MAX_TOKENS, system=system,
        betas=['server-side-fallback-2026-07-01'], fallbacks='default',
        output_config={'effort': 'high', 'format': {'type': 'json_schema', 'schema': SCHEMA}},
        messages=[{'role': 'user', 'content': body}])
    if r.stop_reason not in ('end_turn', 'stop_sequence'):
        raise RuntimeError('stop_reason=%s' % r.stop_reason)
    text = next(b.text for b in r.content if b.type == 'text')
    return json.loads(text)['items'], r


def main():
    sys.stdout = open(sys.stdout.fileno(), 'w', encoding='utf-8', closefd=False)
    ap = argparse.ArgumentParser()
    ap.add_argument('--out', required=True)
    ap.add_argument('--spent', type=float, required=True, help='장부의 translate 누계 USD')
    ap.add_argument('--cap', type=float, default=10.0, help='translate 전체 상한 (누계 포함)')
    ap.add_argument('--mode', default='both', choices=['both', 'missing', 'review'])
    ap.add_argument('--dry-run', action='store_true')
    a = ap.parse_args()
    out = Path(a.out); out.mkdir(parents=True, exist_ok=True)
    ref = load_reference()
    miss = load_missing(ref)
    system, prefix_tok = system_blocks(ref)
    jobs = []
    if a.mode in ('both', 'missing'):
        jobs += [('missing', MISSING_TASK, [{k: m[k] for k in ('key', 'cat', 'ko', 'src', 'near', 'short')}
                                           for m in miss[i:i + MISSING_CHUNK]]) for i in range(0, len(miss), MISSING_CHUNK)]
    if a.mode in ('both', 'review'):
        jobs += [('review', REVIEW_TASK, [{'key': r['key'], 'f': r['cat'], 'ko': r['ko'], 'en': r['en']}
                                         for r in ref[i:i + REVIEW_CHUNK]]) for i in range(0, len(ref), REVIEW_CHUNK)]
    log = ['# translate run', '', 'reference %d, missing %d, prefix ~%d tokens, calls %d, spent before $%.4f, cap $%.2f'
           % (len(ref), len(miss), prefix_tok, len(jobs), a.spent, a.cap), '']
    print(log[2])
    client = None
    if not a.dry_run and jobs:
        import anthropic
        client = anthropic.Anthropic(api_key=os.environ.get('ANTHROPIC_API_KEY', '').strip(), max_retries=2)
    p = PRICE[MODEL]
    spent = 0.0; results = {'missing': [], 'review': []}; first = True
    for kind, task, payload in jobs:
        body_tok = est_tokens(json.dumps(payload, ensure_ascii=False)) + 400
        worst = (prefix_tok * (p[2] if first else p[3]) + body_tok * p[0] + MAX_TOKENS * p[1]) / 1e6
        if a.spent + spent + worst > a.cap:
            log.append('- STOP before %s %s: worst $%.3f would pass cap' % (kind, payload[0]['key'], worst)); break
        if a.dry_run:
            log.append('- dry %s %s..%s (%d) worst $%.3f' % (kind, payload[0]['key'], payload[-1]['key'], len(payload), worst))
            spent += worst; first = False; continue
        try:
            items, r = call(client, system, task, payload)
        except Exception as e:  # noqa: BLE001 — 한 조각 실패는 적고 다음으로
            log.append('- FAIL %s %s: %s' % (kind, payload[0]['key'], str(e)[:300])); first = False; continue
        c = cost_of(r.model, r.usage); spent += c; first = False
        u = r.usage
        log.append('- %s %s..%s: %d back, $%.4f (in %d, out %d, cache write %d, read %d, model %s)' % (
            kind, payload[0]['key'], payload[-1]['key'], len(items), c, u.input_tokens, u.output_tokens,
            u.cache_creation_input_tokens or 0, u.cache_read_input_tokens or 0, r.model))
        print(log[-1])
        results[kind] += items
    idx_m = {m['key']: m for m in miss}; idx_r = {r['key']: r for r in ref}
    new = [dict(cat=idx_m[i['key']]['cat'], ko=idx_m[i['key']]['ko'], src=idx_m[i['key']]['src'], en=i['en'], note=i['note'])
           for i in results['missing'] if i['key'] in idx_m]
    rev = [dict(cat=idx_r[i['key']]['cat'], ko=idx_r[i['key']]['ko'], old=idx_r[i['key']]['en'], en=i['en'], why=i['note'])
           for i in results['review'] if i['key'] in idx_r and i['en'] != idx_r[i['key']]['en']]
    json.dump(new, open(out / 'new.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
    json.dump(rev, open(out / 'review.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
    log += ['', 'new %d / missing %d, review changes %d, run cost $%.4f%s' % (
        len(new), len(miss), len(rev), spent, ' (dry: worst case)' if a.dry_run else '')]
    open(out / 'log.md', 'w', encoding='utf-8').write('\n'.join(log) + '\n')
    open(out / 'cost.txt', 'w').write('%.6f %d\n' % (0.0 if a.dry_run else spent, len(new) + len(rev)))
    print(log[-1])
    return 0


if __name__ == '__main__':
    sys.exit(main())
