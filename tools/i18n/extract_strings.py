"""On-screen Korean strings (runtime form) from .gd/.tres/.tscn/.json.
usage: python tools/i18n/extract_strings.py <inventory.json>   -> {category: {msgid: [sources]}}
       python tools/i18n/extract_strings.py --check            -> list strings missing from data/i18n/en/*.po (exit 1 if any)
Run from the repo root."""
import os, re, sys, json, collections
if hasattr(sys.stdout, 'reconfigure'): sys.stdout.reconfigure(encoding='utf-8')
H = re.compile(r'[가-힣]')
STR = re.compile(r'"((?:[^"\\]|\\.)*)"', re.S)
NOTE = re.compile(r'("(?:[^"\\]|\\.)*")|;[^\n]*', re.S)
BS = chr(92)
SKIP_DIRS = {'addons', 'tests', 'tools', 'docs', 'build', 'i18n'}
SKIP_FILES = {
    'scripts/store/release_gate.gd',  # 출시 관문 글 (빌드 도구만 읽음, 화면 아님)
    'scripts/game/perf_stats.gd', 'scripts/input/touch_controller.gd', 'scripts/input/touch_move_input.gd',
    'scripts/input/touch_log.gd',  # 손가락 기록 파일의 상태 글 (시험판만, 화면 아님)
    'scripts/game/frame_log.gd', 'scripts/game/hit_record_log.gd', 'scripts/game/hit_record.gd',
    'scripts/game/test_toggles.gd', 'scripts/ui/test_settings_screen.gd', 'data/ui/wording_rules.json', 'data/ui/wording_en.json',
    'scripts/ui/josa.gd', 'scripts/game/loc.gd', 'scripts/ui/language_pick.gd', 'export_presets.cfg',
}
SKIP_FIELDS = {'resource_name', 'zodiac', 'glyphs', 'ranged_glyphs', 'glyph_set', 'top_plus_text',
               'weakness'}  # 대장 호위 자료의 개발 메모 (BossEscortData.weakness, 화면에 안 나옴)
SKIP_LITERALS = {'한국어', '을', '를'}  # 언어 이름, 영어에선 안 쓰는 조사
DEBUG = re.compile(r'\b(print|prints|push_warning|push_error|assert|printerr|print_debug)\(')


def unescape(s):
    out = []; i = 0
    while i < len(s):
        c = s[i]
        if c == BS and i + 1 < len(s):
            n = s[i + 1]
            out.append({'n': '\n', 't': '\t', '"': '"', BS: BS}.get(n, BS + n)); i += 2
        else:
            out.append(c); i += 1
    return ''.join(out)


def category(p):
    if p.startswith('data/enemies'): return 'enemies'
    if p.startswith('data/upgrades'): return 'upgrades'
    if p.startswith('data/stages') or p.startswith('data/campaigns'): return 'stages'
    if p.startswith('data/heroes'): return 'heroes'
    if p.startswith('data/intro'): return 'story'
    if p.startswith(('data/coach', 'data/tutorial', 'data/tips')): return 'guide'
    return 'ui'


def strip_gd_comment(line):
    out = ''; q = None; prev = ''
    for ch in line:
        if q:
            if ch == q and prev != BS: q = None
        elif ch in ('"', "'"): q = ch
        elif ch == '#': break
        out += ch; prev = ch
    return out


inv = collections.defaultdict(lambda: collections.defaultdict(list))
for dp, dn, fn in os.walk('.'):
    dn[:] = [d for d in dn if d not in SKIP_DIRS and not d.startswith('.')]
    for f in fn:
        if not f.endswith(('.gd', '.tscn', '.tres', '.json')): continue
        p = os.path.relpath(os.path.join(dp, f)).replace(os.sep, '/')
        if p in SKIP_FILES or '/feel/' in p: continue
        text = open(p, encoding='utf-8').read()
        if p.endswith('.gd'):
            for i, line in enumerate(text.split('\n')):
                if re.match(r'\s*(#|@export_(group|subgroup|category|enum))', line): continue
                code = strip_gd_comment(line)
                for m in STR.finditer(code):
                    s = unescape(m.group(1))
                    if not H.search(s) or s in SKIP_LITERALS: continue
                    if DEBUG.search(code[:m.start()]): continue
                    inv[category(p)][s].append('%s:%d' % (p, i + 1))
        else:
            if not p.endswith('.json'):  # ; 메모 줄 (따옴표 안의 ;는 글이라 둔다): 화면에 안 나온다
                text = NOTE.sub(lambda m: m.group(1) or '', text)
            for m in STR.finditer(text):
                s = unescape(m.group(1))
                if not H.search(s) or s in SKIP_LITERALS: continue
                ls = text.rfind('\n', 0, m.start()) + 1
                head = text[ls:m.start()]
                fm = re.match(r'\s*([A-Za-z_]+)\s*=', head)
                field = fm.group(1) if fm else ''
                if field in SKIP_FIELDS: continue
                inv[category(p)][s].append('%s:%s' % (p, field))
if sys.argv[1:] == ['--check']:
    import glob
    def esc(s):
        return s.replace(BS, BS + BS).replace('"', BS + '"').replace(chr(10), BS + 'n').replace(chr(9), BS + 't')
    have = set()
    for p in glob.glob('data/i18n/en/*.po'):
        have |= set(k for ctx, k in re.findall(r'^(msgctxt .*\n)?msgid "(.*)"$', open(p, encoding='utf-8').read(), re.M) if not ctx)
    # 개발 메모·시험 글·내부 표식은 영어가 필요 없다: 목록(tools/i18n/allow_ko.txt, 한 줄에 JSON 문자열 하나)에 있는 것만 건너뛴다
    allow = set(json.loads(l) for l in open('tools/i18n/allow_ko.txt', encoding='utf-8') if l.strip()) if os.path.exists('tools/i18n/allow_ko.txt') else set()
    miss = [(k, src[0]) for items in inv.values() for k, src in items.items() if esc(k) not in have and k not in allow]
    for k, src in miss:
        print('missing: %r  (%s)' % (k, src))
    print('missing', len(miss))
    sys.exit(1 if miss else 0)
total = 0
for k, v in inv.items():
    print(k, len(v)); total += len(v)
print('total', total)
json.dump(inv, open(sys.argv[1], 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
