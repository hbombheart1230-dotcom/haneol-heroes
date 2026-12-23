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
