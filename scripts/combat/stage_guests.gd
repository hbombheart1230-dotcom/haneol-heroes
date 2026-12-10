class_name StageGuests
extends RefCounted
## 떠도는 적장 (StageGuestData): 판의 첫 물결 전에 난이도별 확률로 한 번 굴리고 (전장 난수 sp.rng, 시뮬 씨앗 그대로),
## 나온 객귀 중간은 그 물결 중간 셋의 replace_id 자리를 바꿔 끼우고 (SpawnWaves가 group()을 부름),
## 객귀 정예는 wave번째 물결이 돌 때 한 번 솟아오른다 (tick). 자료(WaveData)는 고치지 않는다 — 판마다 같은 표에서 새로 굴림.

## 전장(EnemySpawner) meta: 이번 판에 나온 줄 [StageGuestRow], 이미 낸 객귀 정예 줄.
const ROLLED := &"stage_guests_rolled"
const SPAWNED := &"stage_guests_spawned"
## 객귀으로 나온 적 표시 (우두머리 소개 카드가 boss_feel 없는 객귀 정예에도 카드를 띄움, feat/boss-intro).
const GUEST := &"stage_guest"
## 화면 칭호 앞머리 (사용자 12-08: '객귀' 대신 객귀 — 객지에서 죽어 떠도는 귀신).
const TAG := "객귀"


static func data(sp: EnemySpawner) -> StageGuestData:
	return sp.waves.data.guests if sp and sp.waves and sp.waves.data else null


## 이번 판에 나온 객귀 줄 (처음 부를 때 굴림). 보통·확률 0이면 빈 배열.
static func rolled(sp: EnemySpawner) -> Array:
	if sp.has_meta(ROLLED):
		return sp.get_meta(ROLLED)
	var out: Array = []
	var g := data(sp)
	if g:
		for r: StageGuestRow in g.rows:
			if r == null or r.enemy == null or out.size() >= g.max_guests:
				continue
			var c := r.chance_for(sp.difficulty_mode)
			if c > 0.0 and sp.rng.randf() < c:  # 확률 0(보통)이면 난수를 쓰지 않는다 — 보통 판의 등장 순서가 그대로
				out.append(r)
	sp.set_meta(ROLLED, out)
	return out


## 판을 새로 시작할 때 (EnemySpawner._ready — 판마다 새 장면): 다음 판은 다시 굴린다.
static func reset(sp: EnemySpawner) -> void:
	sp.remove_meta(ROLLED)
	sp.remove_meta(SPAWNED)


## 중간 셋: 이번 판 객귀 중간이 바꿀 자리가 있으면 바꿔 끼운 새 배열 (원래 배열은 그대로).
static func group(sp: EnemySpawner, list: Array) -> Array:
	var out := list.duplicate()
	for r: StageGuestRow in rolled(sp):
		if r.slot != StageGuestRow.Slot.MID:
			continue
		for i in out.size():
			var d := out[i] as EnemyData
			if d and d.id == r.replace_id:
				out[i] = r.shown_enemy()
				break
	return out


## 매 틀 (SpawnWaves.tick): 객귀 정예의 물결이 돌고 있으면 한 번 솟아오르게 하고 소개 한 줄.
static func tick(sp: EnemySpawner) -> void:
	if data(sp) == null or sp.waves.phase != WaveRunner.Phase.RUN:
		return
	var done: Array = sp.get_meta(SPAWNED, [])
	for r: StageGuestRow in rolled(sp):
		if r.slot != StageGuestRow.Slot.ELITE or done.has(r) or sp.waves.index + 1 < r.wave:
			continue
		var at := sp.near_point(sp.target.global_position, sp.waves.data.spawn_min, sp.waves.data.spawn_max)
		var d: EnemyData = r.shown_enemy()  # 정예 길 그대로: 정예 배율(elite_scaler)·성질·접사·boss_feel 연출 (통합 18.8 Codex medium)
		if sp.elite_scaler.is_valid():
			d = sp.elite_scaler.call(d)
		elif sp.data_scaler.is_valid():
			d = sp.data_scaler.call(d)
		var e := sp.spawn_elite(at, d, func(x: Enemy) -> void: x.set_meta(GUEST, true))
		if e == null:  # 못 냄 (장면·영웅 없음 등, 정예 길은 살아 있는 수 상한을 안 봄): 다음 틀에 다시 (독립 검토)
			continue
		done.append(r)
		sp.set_meta(SPAWNED, done)
		if Feedback.instance and Feedback.instance.fx:  # 소개 컷 칭호 틀 '객귀 · 이름' (사용자 12-08, 한 줄 대사는 소개 카드에서)
			var tag := label(r.shown_enemy().display_name)
			Feedback.instance.fx.add_label(at + Vector2(0, -e.body_radius * e.size_mult * 2.4), tag, Ink.INK)


## 객귀 소개 띠 글: 이름이 이미 "객귀 …"면 그대로, 아니면 앞에 "객귀 " (예 "객귀 여진 족장 · 아다랑가").
## 예전 "객귀 · 객귀 거란 무당"처럼 두 번 찍히지 않게 (이름 세션 12-10).
static func label(display: String) -> String:
	if display.begins_with(TAG):
		return Loc.t(display)
	return "%s %s" % [Loc.t(TAG), Loc.t(display)]


## 이 전장에 객귀으로 나올 수 있는 적 (3D 미리 읽기, StageApply).
static func candidates(ws: WaveSetData) -> Array:
	var out: Array = []
	if ws and ws.guests:
		for r: StageGuestRow in ws.guests.rows:
			if r and r.enemy:
				out.append(r.enemy)
	return out
