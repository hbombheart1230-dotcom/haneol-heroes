"""translate_batch.py 결과(new.json·review.json)를 data/i18n/en/*.po에 얹는다 (로컬, 키 없이).
python tools/i18n/apply_translations.py <결과 폴더> [--skip-review 한국어열쇠 ...]
새 글은 그 갈래 .po 끝에, 고침은 그 자리의 msgstr만 바꾼다. 자리 글자·줄 바꿈·한글 남음을 검사해 어긋난 것은 건너뛰고 알린다."""
import argparse
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import po_io  # noqa: E402

PH = re.compile(r'%[-0-9.]*[dsf%]|\{[a-z_]+\}')
HANGUL = re.compile(r'[가-힣]')


def problem(ko, en):
    if not en.strip():
        return 'empty'
    if HANGUL.search(en):
        return 'hangul left'
    if [x for x in PH.findall(ko) if x[0] == '%'] != [x for x in PH.findall(en) if x[0] == '%']:
        return 'printf placeholders'
    if sorted(x for x in PH.findall(ko) if x[0] == '{') != sorted(x for x in PH.findall(en) if x[0] == '{'):
        return 'named placeholders'
    if ko.count('\n') != en.count('\n'):
        return 'line breaks'
    return ''


def main():
    sys.stdout = open(sys.stdout.fileno(), 'w', encoding='utf-8', closefd=False)
    ap = argparse.ArgumentParser()
    ap.add_argument('dir')
    ap.add_argument('--skip-review', nargs='*', default=[])
    a = ap.parse_args()
    new = json.load(open(os.path.join(a.dir, 'new.json'), encoding='utf-8'))
    rev = json.load(open(os.path.join(a.dir, 'review.json'), encoding='utf-8'))
    po = {c: po_io.read(po_io.path_of(c)) for c in po_io.CATS}
    have = {e['id']: e for c in po_io.CATS for e in po[c][1]}
    added = changed = skipped = 0
    for n in new:
        why = problem(n['ko'], n['en']) or ('already there' if n['ko'] in have else '')
        if why:
            print('skip new: %s -> %s (%s)' % (n['ko'], n['en'], why)); skipped += 1; continue
        e = {'ref': ' '.join(s.split(' ')[0] for s in n['src']), 'id': n['ko'], 'str': n['en']}
        po[n['cat']][1].append(e); have[n['ko']] = e; added += 1
    for r in rev:
        e = have.get(r['ko'])
        why = 'skipped by hand' if r['ko'] in a.skip_review else ('not found' if e is None else problem(r['ko'], r['en']))
        if why:
            print('skip review: %s -> %s (%s)' % (r['ko'], r['en'], why)); skipped += 1; continue
        e['str'] = r['en']; changed += 1
    for c in po_io.CATS:
        po_io.write(po_io.path_of(c), *po[c])
    print('added %d, changed %d, skipped %d' % (added, changed, skipped))


if __name__ == '__main__':
    main()
