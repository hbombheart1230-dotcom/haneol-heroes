class_name BossBreakout
extends RefCounted
## 우두머리 빠져나오기 (A, BossFeelData.breakout — 메인 12-08 사용자 승인: "광개토 반격·세종 정음진이 우두머리를 가둬 두고
## 두들겨 패서 너무 쉽다 … 우두머리가 영웅 기술을 풀고 나올 수 있어야"). 기절·느려짐(slow_below 아래)·정음진 고리 안을
## 묶인 시간으로 세어 need초가 쌓이면: 붉은 고리 예고(windup) → 기절·느려짐을 풀고, 자기를 감싼 고리를 깨고,
## 고리 안 영웅을 밀고(영웅 제어 길 그대로 — 버팀 중이면 안 밀림), 영웅 반대쪽으로 튀어 나간다. 피해 없음.
## 빠질 때 대형 하나 (D, call_chance_by_mode). 상태는 우두머리 meta에 (판마다 새 적).

const HELD := &"breakout_held"
const READY_AT := &"breakout_ready_at"
const CALLS := &"breakout_calls"


## 매 물리 틱 (BossStaging).
static func tick(e: Enemy, delta: float) -> void:
	var d: BossBreakoutData = e.data.boss_feel.breakout if e.data and e.data.boss_feel else null
	if d == null or e.health.is_dead():
		return
	var mode := e.difficulty_mode
	var need := BossBreakoutData.at(d.need_by_mode, mode)
	if need <= 0.0:
		return
	var held := float(e.get_meta(HELD, 0.0))
	held = held + delta if held_now(e, d) else maxf(held - delta * need / maxf(d.window, 0.1), 0.0)
	e.set_meta(HELD, held)
	if held < need or BossLeap.busy_of(e) or e.phase_invuln > 0.0 or BossFrenzyRoar.roaring(e):
		return
	var now := EnemyAttack.now_sec()
	if now < float(e.get_meta(READY_AT, -INF)):
		return
	var p := MetaRef.valid(e.target) as Player
	if p == null or p.is_dead():
		return
	var away := e.global_position - p.global_position
	var dir := away.normalized() if away.length_squared() > 1.0 else Vector2.UP
	var lp := BossLeap.of(e)
	lp.ring_radius = e.body_radius * e.size_mult * d.ring_mult
	if lp.start(dir, d.leap_px, d.windup, d.leap_speed, BossLeap.Look.RING, _go.bind(e, d)):
		e.set_meta(HELD, 0.0)
		e.set_meta(READY_AT, now + BossBreakoutData.at(d.cooldown_by_mode, mode))


## 지금 묶여 있나: 기절·많이 느려짐·영웅 글자 고리 안.
static func held_now(e: Enemy, d: BossBreakoutData) -> bool:
	if e.is_stunned() or (e._slow_left > 0.0 and e._slow_factor < d.slow_below):
		return true
	for n in e.get_tree().get_nodes_in_group(OrbitGlyphs.GROUP):
		var o := n as OrbitGlyphs
		if o and is_instance_valid(o) and (o.follow == e or o.global_position.distance_to(e.global_position) <= o.radius):
			return true
	return false


## 예고 끝: 풀고·깨고·밀고 (튀어 나가는 움직임은 BossLeap).
static func _go(e: Enemy, d: BossBreakoutData) -> void:
	if not is_instance_valid(e):
		return
	e._stun_left = 0.0
	e._slow_left = 0.0
	e._update_damage_mult()
	for n in e.get_tree().get_nodes_in_group(OrbitGlyphs.GROUP):
		var o := n as OrbitGlyphs
		if o and is_instance_valid(o) and (o.follow == e or o.global_position.distance_to(e.global_position) <= o.radius):
			o.queue_free()
	var p := MetaRef.valid(e.target) as Player
	var r := e.body_radius * e.size_mult * d.ring_mult
	if p and not p.is_dead() and p.global_position.distance_to(e.global_position) <= r + p.body_radius:
		var off := p.global_position - e.global_position
		p.apply_control(e, (off.normalized() if off.length_squared() > 1.0 else Vector2.DOWN) * d.push_px, d.push_time)
	call_one(e, BossBreakoutData.at(d.call_chance_by_mode, e.difficulty_mode), d.call_max)


## 빠지며 부르기 (D): 그 전장의 대형 하나 (BossCalls 길, 6초 부르기와 따로 셈). 한 판 max번까지.
static func call_one(e: Enemy, chance: float, max_n: int) -> void:
	if chance <= 0.0 or int(e.get_meta(CALLS, 0)) >= max_n or randf() >= chance:
		return
	var sp := e.get_parent() as EnemySpawner
	var ws := BossCalls._waves_of(sp)
	if ws == null or ws.call_formation == null:
		return
	e.set_meta(CALLS, int(e.get_meta(CALLS, 0)) + 1)
	BossCalls.call_out(sp, ws, 1, func() -> Enemy: return e if is_instance_valid(e) and not e.health.is_dead() else null, "boss")
