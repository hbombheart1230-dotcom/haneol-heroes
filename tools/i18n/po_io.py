"""data/i18n/en/*.po 읽기·쓰기 (번역 도구들이 같이 쓴다). 표준 라이브러리만.
이 저장소의 PO 꼴: 머리(빈 msgid) 다음에 항목마다 '#: 출처' 줄, 한 줄 msgid, 한 줄 msgstr, 빈 줄."""
import re

BS = chr(92)
CATS = ('enemies', 'guide', 'heroes', 'stages', 'story', 'ui', 'upgrades')


def esc(s):
    return s.replace(BS, BS + BS).replace('"', BS + '"').replace('\n', BS + 'n').replace('\t', BS + 't')


def unesc(s):
    out = []; i = 0
    while i < len(s):
        c = s[i]
        if c == BS and i + 1 < len(s):
            n = s[i + 1]
            out.append({'n': '\n', 't': '\t', '"': '"', BS: BS}.get(n, BS + n)); i += 2
        else:
            out.append(c); i += 1
    return ''.join(out)


def read(path):
    """-> (머리 글, [ {ref, id, str} ]). id·str은 화면 글(풀린 꼴)."""
    text = open(path, encoding='utf-8').read()
    blocks = re.split(r'\n\s*\n', text.strip('\n'))
    head = blocks[0]
    entries = []
    for b in blocks[1:]:
        ref = ''; mid = None; mstr = None
        for line in b.split('\n'):
            if line.startswith('#:'):
                ref = line[2:].strip()
            elif line.startswith('msgid "'):
                mid = unesc(line[7:-1])
            elif line.startswith('msgstr "'):
                mstr = unesc(line[8:-1])
        if mid is not None:
            entries.append({'ref': ref, 'id': mid, 'str': mstr or ''})
    return head, entries


def write(path, head, entries):
    parts = [head]
    for e in entries:
        lines = []
        if e.get('ref'):
            lines.append('#: ' + e['ref'])
        lines.append('msgid "%s"' % esc(e['id']))
        lines.append('msgstr "%s"' % esc(e['str']))
        parts.append('\n'.join(lines))
    open(path, 'w', encoding='utf-8', newline='\n').write('\n\n'.join(parts) + '\n')


def path_of(cat):
    return 'data/i18n/en/%s.po' % cat
