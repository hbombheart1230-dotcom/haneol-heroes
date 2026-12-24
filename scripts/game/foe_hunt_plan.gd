class_name FoeHuntPlan
extends RefCounted
## 적장 사냥의 칸 짜기 (순수 로직): 전장 하나를 정예 → 중장 → 대장 세 칸으로 줄인 사본을 만든다. 원본 자료는 그대로.
## 졸병은 없다 (사용자 12-24): 정예 칸 = 정예 무리, 중장 칸 = 중장 무리, 대장 칸 = 대장. 바퀴가 돌수록 정예·중장이 하나씩 겹쳐 나온다.
## 지도는 공통 벌판 하나 (FoeHuntData.field): 바닥·테두리·소품은 벌판 것, 적·대장·음악·적 성질은 제 전장 것. 구역 넘기 없이 한 자리에서.
## 적 성질은 물결 번호로 켜지므로 사본 물결에 원래 번호를 적는다 (WaveData.number, WaveSetData.boss_number).

const STEPS := 3
## 벌판에서 가져오는 것 (지도): 그 밖의 것 (적·대장·물결·음악·적 또렷함·원소·카메라)은 제 전장 것 그대로.
const MAP_KEYS: Array[StringName] = [&"background_path", &"background_rect", &"floor_tile", &"floor_tile_px", &"prop_inset", &"map_blockers",
	&"walk_area", &"solid_props", &"occluder", &"edge_bank", &"breakable", &"hazards", &"floor_base", &"floor_stain", &"floor_value",
	&"floor_saturation", &"vignette", &"vignette_bleed", &"vignette_reach", &"prop_shadow", &"look", &"zones", &"grass_per_mpx", &"rock_per_mpx",
	&"grass_color", &"rock_color", &"prop_textures", &"picture_props_per_mpx", &"prop_scale_min", &"prop_scale_max", &"clear_radius", &"seed",
	&"step_fx"]


## 전장 사본. 물결이 없거나 중장 물결을 못 찾으면 null (그 전장은 사냥에 못 쓴다).
static func stage(st: StageTheme, d: FoeHuntData, stage_index: int = 0, per_round: int = 3) -> StageTheme:
	if st == null or st.waves == null:
		return null
	var mid := mid_wave(st.waves)
	var last := st.waves.waves.size() - 1
	if mid < 0 or last < 0:
		return null
	var r := stage_index / maxi(per_round, 1)
	var out := on_field(st, load(d.field) as StageTheme if d.field != "" else null)
	var ws := st.waves.duplicate() as WaveSetData
	var list: Array[WaveData] = [elite_wave(st.waves, d, r, stage_index == 0), mid_step(st, mid, d, r)]
	for k in list.size():
		list[k].title = Loc.t(d.step_names[k])
		var nth := FoeHuntData.nth(stage_index * STEPS + k)
		list[k].note = Loc.t(d.first_format) % nth if r == 0 else Loc.t(d.note_format) % [FoeHuntData.nth(r), nth]
	ws.waves = list
	ws.refill_each = false  # 무리째 (first_count씩)
	ws.next_when_left = 0 if list[0].lead_count > 0 else d.next_left  # 맨 첫 판: 혼자 온 정예를 쓰러뜨려야 다음 무리 (하나 남으면 바로 오는 규칙이면 혼자가 아니게 된다)
	ws.boss_number = last + 1
	ws.wave_clear_heal = d.heal
	ws.elite_clear_heal = 0.0
	ws.xp_mult = st.waves.xp_mult * d.xp_of(stage_index)
	ws.boss_xp_mult = st.waves.xp_mult  # 대장 싸움은 줄지 않았으니 전장 것 그대로
	ws.call_formation = null  # 대장이 체력 문턱에서 부르는 대형 (졸병)
	ws.guests = guests(st.waves.guests)
	out.waves = ws
	out.title = leader(st)  # 이름 띠: 작은 줄에 "왜 수군 대장", 큰 줄에 대장 이름 (벌판이라 전장 이름·연도 대신, 메인 12-24)
	out.year_label = rank(st)
	out.subtitle = ""  # 제 전장을 말하는 한 줄은 벌판에 안 맞는다
	out.zones = zones(out.zones, d)
	return out


## 지도만 벌판 것으로 바꾼 사본 (벌판이 없으면 제 전장 지도 그대로). 끝없는 싸움의 물결 규칙(survival)은 뺀다.
static func on_field(st: StageTheme, field: StageTheme) -> StageTheme:
	var out := st.duplicate() as StageTheme
	if field:
		for k in MAP_KEYS:
			out.set(k, field.get(k))
	out.survival = null
	return out


## 정예 칸: 그 전장 물결에 나오는 정예들 (+ 바퀴마다 하나 더) — 이 무리가 groups번. 졸병·대형 없음.
static func elite_wave(ws: WaveSetData, d: FoeHuntData, round_i: int = 0, lead_alone: bool = false) -> WaveData:
	var last: WaveData = ws.waves[ws.waves.size() - 1]
	var w := bare(last, ws.waves.size())
	var one := elites_of(ws, d)
	var more: Array[EnemyData] = one.filter(func(e: EnemyData) -> bool: return e and not helper(e))  # 겹칠 것은 혼자 싸울 줄 아는 쪽 먼저 (짝이 되어 협공)
	if more.is_empty():
		more = one.duplicate()
	for k in mini(maxi(round_i, 0), d.elite_more) if not more.is_empty() else 0:
		one.append(more[k % more.size()])
	var list: Array[EnemyData] = []
	for i in maxi(d.groups, 1):
		list.append_array(one)
	var first := lead(one) if lead_alone and d.groups > 1 else null
	if first:  # 맨 첫 무리는 혼자 싸울 줄 아는 정예 하나 (경지 1에 둘이 바로 붙으면 배우기 전에 끝난다), 둘째 무리부터 그대로
		list = [first] as Array[EnemyData]
		for i in d.groups - 1:
			list.append_array(one)
		w.lead_count = 1
	w.enemies = list
	w.first_count = maxi(one.size(), 1)
	w.max_alive = maxi(w.max_alive, one.size() + d.next_left)
	return w


## 혼자서도 싸움이 되는 정예 (없으면 null): 뒤에서 북·깃발로 돕는 정예 (몸빛 aura를 두르고 거리를 두는 것)는 빼고, 뒤쪽 (센 쪽)부터.
static func lead(one: Array[EnemyData]) -> EnemyData:
	for i in range(one.size() - 1, -1, -1):
		if one[i] and not helper(one[i]):
			return one[i]
	return null


static func helper(e: EnemyData) -> bool:
	return e.aura != null and e.contact_damage <= 0


## 띠·칸 이름에 쓰는 적장 이름 ("왜 수군 대장 · 와키자카 야스하루" → "와키자카 야스하루"): 벌판이라 전장 이름 대신 (메인 12-24).
static func leader(st: StageTheme) -> String:
	if st == null or st.boss == null:
		return Loc.t(st.title) if st else ""
	var parts := Loc.t(st.boss.display_name).split(" · ")
	return parts[parts.size() - 1]


## 대장 이름 앞의 군대·자리 ("왜 수군 대장"). 없으면 빈 글.
static func rank(st: StageTheme) -> String:
	var parts := Loc.t(st.boss.display_name).split(" · ") if st and st.boss else PackedStringArray()
	return parts[0] if parts.size() > 1 else ""


## 중장 칸: 그 전장의 중장 무리만 (+ 바퀴마다 하나 더), 한꺼번에. 졸병·대형 없음.
static func mid_step(st: StageTheme, mid: int, d: FoeHuntData, round_i: int = 0) -> WaveData:
	var src: WaveData = st.waves.waves[mid]
	var w := bare(src, mid + 1)
	var group: Array[EnemyData] = src.elite_group.duplicate()
	if group.is_empty() and st.elite:
		group.append(st.elite)
	var mids := group.filter(func(e: EnemyData) -> bool: return e and e.boss_feel != null)  # 겹칠 것은 진짜 중장 먼저
	if mids.is_empty():
		mids = group.duplicate()
	for k in mini(maxi(round_i, 0), d.mid_more) if not mids.is_empty() else 0:
		group.append(mids[k % mids.size()])
	w.elite_group = group
	w.elite_last = true
	w.elite_when_left = -1
	w.first_count = 1
	w.max_alive = maxi(w.max_alive, group.size())
	return w


## 졸병·대형을 비운 물결 사본 (원래 번호를 적어 둔다).
static func bare(src: WaveData, number: int) -> WaveData:
	var w := src.duplicate() as WaveData
	w.number = number
	var none: Array[EnemyData] = []
	var no_forms: Array[FormationData] = []
	w.enemies = none
	w.formations = no_forms
	w.formation_after = PackedInt32Array()
	w.smarts_formations = no_forms.duplicate()
	w.smarts_formation_after = PackedInt32Array()
	w.smarts_formation_from = PackedInt32Array()
	w.swarm = false  # 수를 정해 뒀으니 배율로 늘리지 않는다
	w.elite_last = false
	w.elite_group = none.duplicate()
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
