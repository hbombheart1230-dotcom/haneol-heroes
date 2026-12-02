extends SceneTree
## 똑똑함 단계마다 실제로 켜지는 것 표 (사용자 2026-12-02 "똑똑해진다가 추상적이다"): 데이터에서 뽑아 마크다운을 찍는다.
## 돌리기: godot --headless -s res://tools/probe/smarts_table.gd → "MD|"로 시작하는 줄을 모아 build/plan/smarts_what_turns_on.md.
## 읽는 데이터: SmartsLadder(지도 칸·원정·난이도 덤), EnemyData.active_traits(졸병 성질), WaveData.smarts_formations(물결 대형),
## MidBossTraitPool.count_at(중간 우두머리 성질 수), BossDrawPool·BossFeelData(우두머리 뽑기·이어치기·지옥 단계),
## BigHitData(큰 한 방), TellShowData(예고 보이기). 데이터가 바뀌면 다시 돌리면 표가 맞는다.

const STAGES := ["hansan_1592", "gyeongbokgung_1433", "chochungdo", "manchuria_395"]
const HEROES := ["yi_sun_sin", "sejong", "shin_saimdang", "gwanggaeto"]
const TELL := ["바닥 예고 내내", "바닥 예고 없음 (몸짓·떨림·소리만)", "예고가 짧아짐", "바닥 예고는 맞기 직전에만"]
const SHAPE := ["한 줄", "반달", "둥근 진", "흩어진"]


func _initialize() -> void:
	var ladder := SmartsLadder.get_default()
	var heroes: Array = []
	for h in HEROES:
		heroes.append(load("res://data/heroes/%s.tres" % h))
	_md("# 난이도마다 켜지는 것 (자동 표 — tools/probe/smarts_table.gd)")
	_md("")
	_md("똑똑함 단계 s = 지도 칸 + 원정 덤(보통에서만 +%d) + 난이도 덤(어려움 +%d, 지옥 +%d). 수치(체력·피해)는 난이도로 안 오른다." % [
		ladder.expedition_smarts, ladder.difficulty_bonus(1), ladder.difficulty_bonus(2)])
	_md("지금 전장 넷은 모두 지도 1칸이라 보통 = s0, 원정 보통 = s1, 어려움 = s2, 지옥 = s3. (2칸 보통은 원정 보통과, 3칸 보통은 어려움과 같은 s.)")
	_md("")
	for id in STAGES:
		var st := load("res://data/stages/%s.tres" % id) as StageTheme
		var step := RunPick.step_of(heroes, st.id)
		_md("## %s (%s)" % [st.title if st.title != "" else id, id])
		_md("")
		_md("| 난이도 | s | 켜지는 것 |")
		_md("|---|---|---|")
		for row in [["보통", 0, false], ["원정 보통", 0, true], ["어려움", 1, false], ["지옥", 2, false]]:
			var s := ladder.smarts(row[1], step, row[2])
			_md("| %s | %d | %s |" % [row[0], s, " · ".join(_what(st, s, row[1]))])
		_md("")
	quit()


func _what(st: StageTheme, s: int, mode: int) -> PackedStringArray:
	var out: PackedStringArray = []
	out.append_array(_traits(st, s, mode))
	var forms := _formations(st, s)
	if forms != "":
		out.append(forms)
	var pool := load(MidBossTraits.POOL_PATH) as MidBossTraitPool
	var n_mid := pool.count_at(s) if pool else 0
	if n_mid > 0:
		out.append("중간 우두머리 버릇 %d개" % n_mid)
	var boss := st.boss
	if boss and boss.boss_feel:
		var f := boss.boss_feel
		var draws := BossDraw.draws_for(f.draw_pool, s)
		if draws > 0:
			out.append("%s 기술 %d개 뽑기" % [boss.display_name, draws])
		if f.smarts_follow and s >= f.smarts_follow_from:
			out.append("우두머리 이어치기 한 번 더")
		if f.extra_phase and mode >= f.extra_phase_from:
			out.append("우두머리 단계 하나 더")
	var bh := load("res://data/combat/big_hit.tres") as BigHitData
	if bh and mode < bh.frac_low_by_level.size():
		out.append("큰 한 방 체력의 %d~%d%%" % [roundi(bh.frac_low_by_level[mode] * 100.0), roundi(bh.frac_high_by_level[mode] * 100.0)])
	var ts := load("res://data/ui/tell_show.tres") as TellShowData
	var tm := ts.mode_by_level[mode] if ts and mode < ts.mode_by_level.size() else 0
	out.append(TELL[clampi(tm, 0, TELL.size() - 1)])
	return out


## 졸병·중갑 성질: 이 s·난이도에서 켜진 것. 보통 물결 성질은 "물결 N부터".
func _traits(st: StageTheme, s: int, mode: int) -> PackedStringArray:
	var out: PackedStringArray = []
	var seen := {}
	for e: EnemyData in _enemies(st):
		if seen.has(e.id):
			continue
		seen[e.id] = true
		var all := e.active_traits(s, 99, mode)
		for t in all:
			var from_wave := 0
			if t.min_level > s:  # 보통 물결 성질로만 켜짐
				from_wave = t.normal_from_wave
			var what := "%s %s" % [e.display_name, _trait_text(t)]
			if from_wave > 0:
				what += " (물결 %d부터)" % from_wave
			if t.hell_only:
				what += " [지옥 성질]"
			out.append(what)
	return out


func _trait_text(t: EnemyTraitData) -> String:
	match t.kind:
		EnemyTraitData.Kind.SCATTER:
			return "%s: 마무리 고리가 뜨면 갈라져 물러난다" % t.label
		EnemyTraitData.Kind.SHIELD_FRONT:
			return "%s: 겨누는 %s 앞을 막아선다" % [t.label, _names(t.ally_ids)]
		EnemyTraitData.Kind.FLANK:
			return "%s: 옆으로 비껴 에워싸며 다가온다" % t.label
	return t.label


func _names(ids: PackedStringArray) -> String:
	var n: PackedStringArray = []
	for id in ids:
		var e := load("res://data/enemies/%s.tres" % id) as EnemyData
		n.append(e.display_name if e and e.display_name != "" else id)
	return "·".join(n)


func _enemies(st: StageTheme) -> Array:
	var list: Array = []
	for w: WaveData in st.waves.waves:
		list.append_array(w.enemies)
		list.append_array(w.elite_group)
		for f: FormationData in w.formations + w.smarts_formations:
			list.append(f.member)
	return list


## 물결 똑똑함 대형 (smarts_formation_from ≤ s).
func _formations(st: StageTheme, s: int) -> String:
	var parts: PackedStringArray = []
	for i in st.waves.waves.size():
		var w: WaveData = st.waves.waves[i]
		for k in w.smarts_formations.size():
			var from := w.smarts_formation_from[k] if k < w.smarts_formation_from.size() else 0
			if s >= from:
				var f: FormationData = w.smarts_formations[k]
				parts.append("물결 %d %s %s %d" % [i + 1, f.member.display_name if f.member else "?", SHAPE[f.shape], f.count])
	return ("대형 더: " + ", ".join(parts)) if not parts.is_empty() else ""


func _md(line: String) -> void:
	print("MD|" + line)
