"""재주 적 비율 올리기 + 물결마다 하나 이상 보장 (12-09, 사용자: 재주가 드물다).
물결 목록에서 평범한 졸병 자리를 재주 적으로 바꾼다 (물결 크기 그대로). 첫 무리(first_count) 안에도 하나.
python tools/stages/trait_share.py [--dry]  → 표를 찍고 (dry가 아니면) data/stages/*.tres를 고친다."""
import re, sys

# 전장: [(재주 ext id, 큰 물결 최소, 작은 물결(우두머리급 물결 3) 최소)], 바꿀 평범한 졸병 ext id
PLAN = {
    'myeongnyang_1597': ([('e_dark', 3, 1), ('e_skull', 3, 1)], ['e_ashigaru', 'e_waegun_soldier']),
    'noryang_1598': ([('e_assassin', 3, 1), ('e_myeong_dark_ninja', 3, 1)], ['e_ashigaru', 'e_myeong_ashigaru', 'e_waegun_soldier']),
    'yodong_402': ([('e_yd_sapper', 2, 1)], ['e_yd_soldier']),
    'silla_relief_400': ([('e_silla_jumper', 3, 1)], ['e_chaser']),
    'tsushima_1419': ([('e_wako_b', 3, 1), ('e_wako_a', 3, 1)], ['e_wako_c']),
}


def fix(ids, first, traits, plain):
    ids = list(ids)
    small = len(ids) <= 8
    for t, big_min, small_min in traits:
        need = small_min if small else big_min
        while ids.count(t) < need:
            slots = [i for i, x in enumerate(ids) if x in plain]
            if not slots:  # 평범한 졸병이 없으면 남는 다른 재주 적 자리 (노량 물결 3)
                spare = {t2 for t2, b2, s2 in traits if t2 != t and ids.count(t2) > (s2 if small else b2) + 1}
                slots = [i for i, x in enumerate(ids) if x in spare]
            if not slots:
                break
            have = [i for i, x in enumerate(ids) if x == t]
            # 이미 있는 자리에서 가장 먼 평범한 자리 (고르게 퍼지게)
            pick = max(slots, key=lambda i: min([abs(i - h) for h in have] or [len(ids)]) + (0.5 if i < first else 0))
            ids[pick] = t
        if t in ids and t not in ids[:first]:  # 첫 무리 안에 하나
            slots = [i for i in range(min(first, len(ids))) if ids[i] in plain]
            later = [i for i, x in enumerate(ids) if x == t]
            if slots:
                a, b = slots[-1], later[0]
                ids[a], ids[b] = ids[b], ids[a]
    return ids


def main():
    dry = '--dry' in sys.argv
    for stage, (traits, plain) in PLAN.items():
        p = 'data/stages/%s.tres' % stage
        s = open(p, encoding='utf-8').read()
        out = []
        def one(m, block):
            em = re.search(r'enemies = Array\[ExtResource\("3_enemy"\)\]\(\[(.*?)\]\)', block)
            fc = re.search(r'first_count = (\d+)', block)
            ids = re.findall(r'ExtResource\("([^"]+)"\)', em.group(1))
            first = int(fc.group(1)) if fc else 8
            new = fix(ids, first, traits, plain)
            out.append((m.group(1), len(ids), [(t, ids.count(t), new.count(t), t in new[:first]) for t, _, _ in traits]))
            body = ', '.join('ExtResource("%s")' % x for x in new)
            return block.replace(em.group(1), body)
        parts = re.split(r'(?m)^(?=\[)', s)
        for k, part in enumerate(parts):
            m = re.match(r'\[sub_resource type="Resource" id="(Wave_\d+)"\]', part)
            if m and 'enemies = ' in part:
                parts[k] = one(m, part)
        s2 = ''.join(parts)
        print('==', stage)
        for w, n, rows in out:
            print('  %s (%d): ' % (w, n) + '  '.join('%s %d→%d%s' % (t, a, b, '' if f else ' (첫 무리 없음)') for t, a, b, f in rows))
        if not dry and s2 != s:
            open(p, 'w', encoding='utf-8', newline='\n').write(s2)


main()
