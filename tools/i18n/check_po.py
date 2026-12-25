"""Check PO files: every msgstr filled, placeholders (%d %s %% {x}) and line-break counts match msgid.
usage: python checkpo.py data/i18n/en/enemies.po [...]"""
import re, sys
BS = chr(92)


def parse(path):
    entries = []; cur = None; key = None; ctx = ''
    for line in open(path, encoding='utf-8').read().split('\n'):
        if line.startswith('msgctxt '):
            ctx = line[9:-1]; cur = None
        elif line.startswith('msgid '):
            cur = {'id': line[7:-1], 'str': '', 'ctx': ctx}; ctx = ''; key = 'id'; entries.append(cur)
        elif line.startswith('msgstr '):
            cur['str'] = line[8:-1]; key = 'str'
        elif line.startswith('"') and cur is not None:
            cur[key] += line[1:-1]
    return [e for e in entries if e['id'] != '']


PH = re.compile(r'%[-0-9.]*[dsf%]|\{[a-z_]+\}')
bad = 0
seen = {}  # (msgctxt, msgid) -> (file, msgstr): the same Korean key must not appear twice (which file wins is not defined)
for p in sys.argv[1:]:
    es = parse(p)
    for e in es:
        k = (e['ctx'], e['id'])
        if k in seen:
            bad += 1
            print('%s: duplicate of %s: %s -> %s / %s' % (p, seen[k][0], e['id'], seen[k][1], e['str']))
        else:
            seen[k] = (p, e['str'])
    for e in es:
        i, s = e['id'], e['str']
        prob = []
        if s == '':
            prob.append('empty')
        else:
            pi = [x for x in PH.findall(i) if not x.startswith('{')]
            ps = [x for x in PH.findall(s) if not x.startswith('{')]
            if pi != ps:
                prob.append('printf %s vs %s' % (pi, ps))
            if sorted(x for x in PH.findall(i) if x.startswith('{')) != sorted(x for x in PH.findall(s) if x.startswith('{')):
                prob.append('named placeholders differ')
            if i.count(BS + 'n') != s.count(BS + 'n'):
                prob.append('line breaks %d vs %d' % (i.count(BS + 'n'), s.count(BS + 'n')))
            if re.search(r'[가-힣]', s):
                prob.append('hangul left in msgstr')
        if prob:
            bad += 1
            print('%s: %s -> %s : %s' % (p, i, s, '; '.join(prob)))
    print(p, len(es), 'entries')
print('problems', bad)
sys.exit(1 if bad else 0)
