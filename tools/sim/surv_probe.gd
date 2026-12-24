extends Node
## 끝없는 싸움 시뮬 진단 (tools/sim/surv_sim.gd가 판마다 root에 붙임, 게임 코드 아님):
## 경지 오른 시각 (카드 간격), 기본 보상 패(바닥난 패) 수, 겨눔이 곁의 적을 놓친 몫, 가장 가까운 적까지 거리, 둘러싸인 몫.
## 겨눔 놓침 = 곁(NEAR px) 안에 적이 있는데 평타 겨눔(RangedAim.target)이 그 가장 가까운 적이 아닌 틱 / 곁에 적이 있는 틱.

const NEAR := 160.0

var level_at: PackedFloat32Array = []
var filler := 0
var near_ticks := 0
var aim_miss := 0
var dist_sum := 0.0
var dist_n := 0
var crowded := 0
var ticks := 0
## 화면 안에 보이는 적 수 (0.25초마다 한 번) — 가운데값 (메인 12-23: 9 이상).
var seen: PackedInt32Array = []
var _level := 1
## 묶음마다: [묶음, 시작 초, 끝 초, 쓰러뜨린 수, 잃은 체력, 화면 안 적 수 합, 잰 수, 한가한 틱 (화면 안 3 이하), 틱, 종류 {id: 본 적 있음}, 정예 최대, 경지]
var rows: Array = []
var immortal := false  # HH_SURV_IMMORTAL=1: 체력을 채워 끝까지 본다 (잃은 체력은 그대로 센다)
var _hp := -1
var _kills := 0
var _filler_ids := {}


func _ready() -> void:
	for c in FillerCards.get_default().cards:
		if c:
			_filler_ids[c.id] = true


func _physics_process(_delta: float) -> void:
	var m := get_tree().current_scene
	if m == null or not ("progress" in m) or m.progress == null or m.player == null or m.state == null:
		return
	var p: Player = m.player
	if p.is_dead():
		return
	ticks += 1
	var q := SurvivalSpawn.last
	var rk := q.at_round if q else 0
	if rows.is_empty() or rows[-1][0] != rk:
		rows.append([rk, m.state.elapsed, m.state.elapsed, 0, 0, 0, 0, 0, 0, {}, 0, 1, 0, 0, 0])
	var row: Array = rows[-1]
	row[2] = m.state.elapsed
	row[3] += (q.killed - _kills) if q else 0
	_kills = q.killed if q else 0
	row[4] += maxi(_hp - p.health.current, 0)
	if immortal:
		p.health.current = p.health.max
	_hp = p.health.current
	row[8] += 1
	row[11] = m.progress.level
	if m.progress.level > _level:
		for i in m.progress.level - _level:
			level_at.append(m.state.elapsed)
		_level = m.progress.level
		var f := 0
		for k in m.progress.stacks:
			f += int(m.progress.stacks[k]) if _filler_ids.has(k) else 0
		filler = f
	var list := get_tree().get_nodes_in_group(Enemy.GROUP)
	var nearest: Node2D = null
	var best := INF
	var close := 0
	var view := CameraView.settled_rect(get_viewport())
	var inside := 0
	for e in list:
		var en := e as Enemy
		if en == null or en.is_queued_for_deletion():
			continue
		var d := en.global_position.distance_to(p.global_position)
		if d < best:
			best = d
			nearest = en
		close += 1 if d < NEAR else 0
		inside += 1 if view.has_point(en.global_position) else 0
	if ticks % 15 == 0:
		seen.append(inside)
		row[5] += inside
		row[12] += list.size()
		row[13] = maxi(row[13], int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)))
		row[14] = maxi(row[14], inside)
		row[6] += 1
		var el := 0
		for e in list:
			var en2 := e as Enemy
			if en2 and en2.data:
				row[9][en2.data.id] = true
				el += 1 if en2.data.is_elite else 0
		row[10] = maxi(row[10], el)
	row[7] += 1 if inside <= 3 else 0
	if nearest == null:
		return
	dist_sum += best
	dist_n += 1
	crowded += 1 if close >= 3 else 0
	if best < NEAR:
		near_ticks += 1
		var aa := p.get_node_or_null("AutoAttack") as AutoAttack
		if aa and RangedAim.target(aa, list) != nearest:
			aim_miss += 1


func level_at_time(t: float) -> int:
	var n := 1
	for x in level_at:
		n += 1 if x <= t else 0
	return n


## 화면 안 적 수의 q 분위 (0.5 = 가운데값).
func seen_at(q: float) -> int:
	if seen.is_empty():
		return 0
	var a := Array(seen)
	a.sort()
	return a[clampi(int(a.size() * q), 0, a.size() - 1)]


## 묶음 표 한 줄씩: 묶음 · 시작~끝 초 · 쓰러뜨린 수 (분당) · 잃은 체력 · 화면 안 평균 · 한가한 몫 · 종류 수 · 정예 최대 · 경지.
func round_lines(tag: String) -> PackedStringArray:
	var out := PackedStringArray()
	for r: Array in rows:
		var secs := maxf(r[2] - r[1], 0.001)
		out.append("[vs-surv-round] %s round %d at %.0f secs %.0f kills %d per_min %.0f lost %d seen_avg %.1f idle %d%% kinds %d elites %d level %d alive_avg %.1f seen_max %d draws_max %d" % [tag, r[0] + 1, r[1],
			secs, r[3], 60.0 * r[3] / secs, r[4], float(r[5]) / maxi(r[6], 1), roundi(100.0 * r[7] / maxi(r[8], 1)), (r[9] as Dictionary).size(), r[10], r[11], float(r[12]) / maxi(r[6], 1), r[14], r[13]])
	return out
