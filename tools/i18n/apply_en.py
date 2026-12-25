"""영어 글 고치기: TSV(한국어 열쇠 TAB 영어)를 data/i18n/en/*.po의 msgstr에 넣는다. 가지를 합친 뒤 다시 돌려도 같다.
usage: python tools/i18n/apply_en.py <a.tsv> [...]   (PO에 없는 열쇠는 알려만 준다)
msgctxt가 있는 글의 열쇠는 '자리|한국어' (예: card|한 번 더). 열쇠 앞뒤 빈칸도 뜻이 있다. 줄바꿈은 \\n 두 글자 그대로. 넣은 뒤 check_po.py로 자리 글자·줄 수를 본다."""
import glob, sys

want = {}
for p in sys.argv[1:]:
    for line in open(p, encoding='utf-8').read().split('\n'):
        if '\t' in line and not line.startswith('#'):
            k, v = line.split('\t', 1)
            want[k] = v
left = set(want)
n = 0
for path in sorted(glob.glob('data/i18n/en/*.po')):
    src = open(path, encoding='utf-8', newline='').read()
    eol = '\r\n' if '\r\n' in src else '\n'
    lines = src.replace('\r\n', '\n').split('\n')
    out = []
    i = 0
    while i < len(lines):
        if not lines[i].startswith('msgid '):
            out.append(lines[i]); i += 1
            continue
        block = [lines[i]]; key = lines[i][7:-1]; i += 1
        ctx = out[-1][9:-1] + '|' if out and out[-1].startswith('msgctxt ') else ''
        while lines[i].startswith('"'):
            key += lines[i][1:-1]; block.append(lines[i]); i += 1
        old = [lines[i]]; val = lines[i][8:-1]; i += 1
        while i < len(lines) and lines[i].startswith('"'):
            val += lines[i][1:-1]; old.append(lines[i]); i += 1
        key = ctx + key
        if key in want:
            left.discard(key)
            if want[key] != val:
                old = ['msgstr "%s"' % want[key]]; n += 1
        out += block + old
    open(path, 'w', encoding='utf-8', newline='').write(eol.join(out))
print('changed', n)
for k in sorted(left):
    print('no such key:', k)
