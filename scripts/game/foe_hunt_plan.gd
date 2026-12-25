class_name FoeHuntPlan
extends RefCounted
## 적장 사냥의 칸 짜기 (순수 로직): 칸 하나 = 판 하나. 주인 전장 (칸의 첫 대장의 전장, 중장만 오는 칸은 첫 중장의 전장)을
## 그 칸의 적장만 남긴 사본으로 만든다. 원본 자료는 그대로.
## 중장과 대장만 나온다 (사용자 12-24 "적장전에는 중장·대장만 … 다른 전장들이랑 전부 섞어"): 정예·졸병·떠도는 객귀 없음.
##  - 중장만 오는 칸: 물결 하나 = 그 칸의 중장 무리 (여러 전장에서), 대장 없음 (FoeHuntRun이 대장 자리를 비운다).
##  - 대장이 있는 칸: 빈 물결 하나 (건너뜀) + 주인 전장의 대장. 같이 오는 대장·중장은 FoeHuntRun이 대장이 나타날 때 세운다.
## 지도는 공통 벌판 하나 (FoeHuntData.field): 바닥·테두리·소품은 벌판 것, 음악·적 성질은 주인 전장 것. 구역 넘기 없이 한 자리에서.
## 적 성질은 물결 번호로 켜지므로 사본 물결에 원래 번호를 적는다 (WaveData.number, WaveSetData.boss_number).

const STEPS := 1
## 벌판에서 가져오는 것 (지도): 그 밖의 것 (적·대장·물결·음악·적 또렷함·원소·카메라)은 제 전장 것 그대로.
const MAP_KEYS: Array[StringName] = [&"background_path", &"background_rect", &"floor_tile", &"floor_tile_px", &"prop_inset", &"map_blockers",
	&"walk_area", &"solid_props", &"occluder", &"edge_bank", &"breakable", &"hazards", &"floor_base", &"floor_stain", &"floor_value",
	&"floor_saturation", &"vignette", &"vignette_bleed", &"vignette_reach", &"prop_shadow", &"look", &"zones", &"grass_per_mpx", &"rock_per_mpx",
	&"grass_color", &"rock_color", &"prop_textures", &"picture_props_per_mpx", &"prop_scale_min", &"prop_scale_max", &"clear_radius", &"seed",
	&"step_fx"]


static func theme(id: StringName) -> StageTheme:
	var p := "res://data/stages/%s.tres" % id
	return load(p) as StageTheme if id != &"" and ResourceLoader.exists(p) else null


## 사냥에 쓸 수 있는 전장인가 (대장과 물결이 있다).
static func usable(st: StageTheme) -> bool:
	return st != null and st.boss != null and st.waves != null and not st.waves.waves.is_empty()


## 이 전장의 중장들 (중장 물결의 무리에서, 대장 같은 박자를 가진 것만).
static func mids_of(st: StageTheme) -> Array[EnemyData]:
	var out: Array[EnemyData] = []
	if not usable(st):
		return out
	var mi := mid_wave(st.waves)
	var group: Array = st.waves.waves[mi].elite_group.duplicate() if mi >= 0 else []
	if group.is_empty() and st.elite:
		group.append(st.elite)
	for e: EnemyData in group:
		if e and e.boss_feel != null and not e.is_boss and not out.has(e):
			out.append(e)
	return out


## 칸의 전장 사본. rung = {"bosses": 대장을 낼 전장 id들 (첫째가 주인), "mids": 중장 자료나 그 경로들}. 못 쓰는 전장이면 null.
static func stage(st: StageTheme, rung: Dictionary, d: FoeHuntData, step: int = 0) -> StageTheme:
	if not usable(st):
		return null
	var bosses: Array = rung.get("bosses", [])
	var captains := mids(rung)
	var last := st.waves.waves.size() - 1
	var out := on_field(st, load(d.field) as StageTheme if d.field != "" else null, d.look_keys)
	var ws := st.waves.duplicate() as WaveSetData
	var w: WaveData
	if bosses.is_empty():
		var mi := maxi(mid_wave(st.waves), 0)
		w = bare(st.waves.waves[mi], mi + 1)
		var group: Array[EnemyData] = []
		group.assign(captains)
		w.elite_group = group
		w.elite_last = true
		w.elite_when_left = -1
		w.first_count = 1
		w.max_alive = maxi(w.max_alive, group.size())
	else:
		w = bare(st.waves.waves[last], last + 1)  # 비어 있다: FoeHuntRun이 바로 대장으로 건너뛴다
	w.title = Loc.t(d.step_names[0 if bosses.is_empty() else 1])
	w.note = Loc.t(d.first_format) % FoeHuntData.nth(step)
	var list: Array[WaveData] = [w]
	ws.waves = list
	ws.refill_each = false
	ws.next_when_left = 0
	ws.boss_number = last + 1
	ws.wave_clear_heal = 0.0  # 칸 끝에 한 번 채운다 (FoeHuntRun.boss_down)
	ws.elite_clear_heal = 0.0
	ws.xp_mult = st.waves.xp_mult * d.xp_of(step)
	ws.boss_xp_mult = st.waves.xp_mult  # 대장 싸움은 줄지 않았으니 전장 것 그대로
	ws.call_formation = null  # 대장이 체력 문턱에서 부르는 대형 (졸병)
	ws.guests = null  # 떠도는 객귀 정예도 없다 (중장·대장만)
	out.waves = ws
	out.title = title(rung, d)  # 이름 띠: 작은 줄에 "왜 수군 대장", 큰 줄에 적장 이름 (벌판이라 전장 이름·연도 대신, 메인 12-24)
	out.year_label = rank(st) if not bosses.is_empty() else ""
	out.subtitle = ""  # 제 전장을 말하는 한 줄은 벌판에 안 맞는다
	var none: Array[ZoneData] = []
	out.zones = none
	out.also_warm = guests(rung)
	return out


## 칸의 중장 자료들 (칸에는 경로로 적혀 있다: 쓸 때만 읽는다. 시험·촬영이 자료를 바로 넣어도 된다).
static func mids(rung: Dictionary) -> Array[EnemyData]:
	var out: Array[EnemyData] = []
	for m: Variant in rung.get("mids", []):
		var e := (load(m) if m is String else m) as EnemyData
		if e:
			out.append(e)
	return out


## 그 전장의 대장 자료 (전장을 통째로 읽지 않는다).
static func boss(stage_id: StringName) -> EnemyData:
	var p := FoeHuntIndex.get_default().boss_path(stage_id)
	return load(p) as EnemyData if p != "" else null


## 칸을 열 때 읽을 것: 주인 전장 + 같이 오는 대장 + 중장 (뒤에서 미리 읽기, FoeHuntAhead).
static func files(rung: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	if rung.is_empty():
		return out
	out.append("res://data/stages/%s.tres" % rung["host"])
	for id: StringName in rung.get("bosses", []):
		out.append(FoeHuntIndex.get_default().boss_path(id))
	for m: Variant in rung.get("mids", []):
		out.append(m if m is String else (m as EnemyData).resource_path)
	return out


## 주인 전장 밖에서 같이 오는 적장 (둘째 대장 + 대장 칸의 중장): 판 시작에 주인 것과 같이 미리 읽는다 (StageTheme.also_warm).
## 칸이 바뀌면 SheetPreload가 지난 칸 것을 놓는다 = 한꺼번에 쥐는 것은 이 칸의 적장뿐.
static func guests(rung: Dictionary) -> Array[EnemyData]:
	var out: Array[EnemyData] = []
	var ids: Array = rung.get("bosses", [])
	for k in range(1, ids.size()):
		var b := boss(ids[k])
		if b:
			out.append(b)
	if not ids.is_empty():
		out.append_array(mids(rung))
	return out


## 지도만 벌판 것으로 바꾼 사본 (벌판이 없으면 제 전장 지도 그대로). 끝없는 싸움의 물결 규칙(survival)은 뺀다.
## own: 벌판 것 대신 제 전장 것을 두는 칸 (바닥 빛·소품 그림 — 칸마다 바닥이 달라 보인다).
static func on_field(st: StageTheme, field: StageTheme, own: PackedStringArray = PackedStringArray()) -> StageTheme:
	var out := st.duplicate() as StageTheme
	if field:
		for k in MAP_KEYS:
			if not own.has(String(k)):
				out.set(k, field.get(k))
	out.survival = null
	return out


## 칸의 적장 이름들 (대장 먼저): "와키자카 야스하루", "사발로" …
static func names(rung: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for id: StringName in rung.get("bosses", []):
		out.append(tail(FoeHuntIndex.get_default().boss_name(id)))
	for m: Variant in rung.get("mids", []):
		out.append(tail(FoeHuntIndex.get_default().mid_name(m) if m is String else (m as EnemyData).display_name))
	return out


## 칸 이름: 적장 하나면 그 이름, 여럿이면 "앞장선 이름 외 n".
static func title(rung: Dictionary, d: FoeHuntData) -> String:
	var who := names(rung)
	if who.is_empty():
		return ""
	return who[0] if who.size() == 1 else Loc.t(d.more_format) % [who[0], who.size() - 1]


## "거란 백인장 · 사발로" → "사발로".
static func tail(display_name: String) -> String:
	var parts := Loc.t(display_name).split(" · ")
	return parts[parts.size() - 1]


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
	w.partner = null
	return w


## 중장(중간 우두머리 무리) 물결 번호 (0부터, 없으면 -1).
static func mid_wave(ws: WaveSetData) -> int:
	for i in ws.waves.size():
		if ws.waves[i] and (ws.waves[i].elite_last or not ws.waves[i].elite_group.is_empty()):
			return i
	return -1
