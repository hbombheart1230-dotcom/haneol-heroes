class_name FoeHuntPlan
extends RefCounted
## 적장 사냥의 칸 짜기 (순수 로직): 전장 하나를 정예 → 중장 → 대장 세 칸으로 줄인 사본을 만든다. 원본 자료는 그대로.
## 칸 하나 = 구역 하나 (첫 구역 정예, 둘째 구역 중장, 마지막 구역 대장): 넘기·숨 고르기·패·대장 자리는 지금 길을 그대로 쓴다.
## 적 성질·무대 장치는 물결 번호로 켜지므로 사본 물결에 원래 번호를 적는다 (WaveData.number, WaveSetData.boss_number).

const STEPS := 3


## 전장 사본. 물결이 없거나 중장 물결을 못 찾으면 null (그 전장은 사냥에 못 쓴다).
static func stage(st: StageTheme, d: FoeHuntData, stage_index: int = 0, per_round: int = 3) -> StageTheme:
	if st == null or st.waves == null:
		return null
	var mid := mid_wave(st.waves)
	var last := st.waves.waves.size() - 1
	if mid < 0 or last < 0:
		return null
	var out := st.duplicate() as StageTheme
	var ws := st.waves.duplicate() as WaveSetData
	var first := elite_wave(st.waves, d)
	var second := st.waves.waves[mid].duplicate() as WaveData
	second.number = mid + 1
	var list: Array[WaveData] = [first, second]
	for k in list.size():
		list[k].title = Loc.t(d.step_names[k])
		list[k].note = Loc.t(d.note_format) % [FoeHuntData.nth(stage_index / per_round), FoeHuntData.nth((stage_index % per_round) * STEPS + k)]
	ws.waves = list
	ws.boss_number = last + 1
	ws.wave_clear_heal = d.heal
	ws.elite_clear_heal = 0.0
	ws.xp_mult = st.waves.xp_mult * d.xp_of(stage_index)
	ws.boss_xp_mult = st.waves.xp_mult  # 대장 싸움은 줄지 않았으니 전장 것 그대로
	ws.guests = guests(st.waves.guests)
	out.waves = ws
	out.zones = zones(st.zones, d)
	return out


## 정예 칸: 마지막 물결의 졸병 몇에, 그 전장 물결에 나오는 정예들 (나오는 차례대로).
static func elite_wave(ws: WaveSetData, d: FoeHuntData) -> WaveData:
	var last: WaveData = ws.waves[ws.waves.size() - 1]
	var w := last.duplicate() as WaveData
	w.number = ws.waves.size()
	var grunts: Array[EnemyData] = []
	for e in last.enemies:
		if e and not e.is_elite and grunts.size() < d.grunts:
			grunts.append(e)
	var elites := elites_of(ws, d)
	var list: Array[EnemyData] = []
	var head := grunts.size() / 2
	list.append_array(grunts.slice(0, head))
	list.append_array(elites)
	list.append_array(grunts.slice(head))
	w.enemies = list
	w.swarm = false  # 수를 정해 뒀으니 배율로 늘리지 않는다
	w.formation_after = _clamped(last.formation_after, list.size())
	w.smarts_formation_after = _clamped(last.smarts_formation_after, list.size())
	return w


static func elites_of(ws: WaveSetData, d: FoeHuntData) -> Array[EnemyData]:
	var seen: Array[EnemyData] = []
	for w in ws.waves:
		for e in w.enemies:
			if e and e.is_elite and not seen.has(e):
				seen.append(e)
	var out: Array[EnemyData] = seen.slice(maxi(seen.size() - d.elites_max, 0))  # 뒤에 나오는 쪽이 세다
	var i := 0
	while not seen.is_empty() and out.size() < d.elites_min:
		out.append(seen[i % seen.size()])
		i += 1
	return out


## 중장(중간 우두머리 무리) 물결 번호 (0부터, 없으면 -1).
static func mid_wave(ws: WaveSetData) -> int:
	for i in ws.waves.size():
		if ws.waves[i] and (ws.waves[i].elite_last or not ws.waves[i].elite_group.is_empty()):
			return i
	return -1


## 구역마다 칸 하나: 앞 두 구역은 물결 하나씩, 마지막 구역은 대장만. 구역이 셋이 아니면 한 자리에서 치른다.
static func zones(src: Array[ZoneData], d: FoeHuntData) -> Array[ZoneData]:
	var out: Array[ZoneData] = []
	if src.size() < STEPS:
		return out
	for k in STEPS:
		var z := src[k if k < STEPS - 1 else src.size() - 1].duplicate() as ZoneData
		z.waves = 1 if k < STEPS - 1 else 0
		z.prompt = Loc.t(d.next_format) % Loc.t(d.step_names[k + 1]) if k < STEPS - 1 else ""
		out.append(z)
	return out


## 떠도는 정예는 넷째 물결부터라 물결이 둘인 사냥에서는 첫 칸에 나오게.
static func guests(g: StageGuestData) -> StageGuestData:
	if g == null:
		return null
	var out := g.duplicate() as StageGuestData
	var rows := out.rows.duplicate()
	for i in rows.size():
		if rows[i] and rows[i].slot == StageGuestRow.Slot.ELITE:
			rows[i] = rows[i].duplicate()
			rows[i].wave = 1
	out.rows = rows
	return out


static func _clamped(a: PackedInt32Array, n: int) -> PackedInt32Array:
	var out := a.duplicate()
	for i in out.size():
		out[i] = clampi(out[i], 0, n)
	return out
