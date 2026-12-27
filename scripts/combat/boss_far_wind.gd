class_name BossFarWind
extends RefCounted
## 끌어당기는 바람 진행 (BossFarWindData, BossFeelData.far_wind). BossStaging이 매 틱 tick.
##   WAIT: 영웅이 far_px 밖에 far_time초 있고, 대장이 쉬는 틈이면 → TELL (치켜들고 들이켬, 바람이 대장 쪽으로 모임) → BLOW (끌림) → WAIT.
## 필살·광폭 외침·광폭 새 기술·디버프·갈고리와 겹치지 않는다: 돌거나 곧 열릴 것이 있으면 시작하지 않고, 도는 동안은 blowing()을 보고 그쪽이 기다린다.
## 끌림은 HeroHinder.hold (걷기에 더하는 밀림, 내닫기 중엔 없음, 안 걸면 저절로 풀림).

enum State { WAIT, TELL, BLOW }

const META := &"far_wind_run"
## 기록 (재기 도구 FarIdleTally): 지금 도는 중 · 분 수 · 마지막에 끌어온 px.
const NOW := &"far_wind_now"
const COUNT := &"far_wind_count"
const MOVED := &"far_wind_moved"
const HOLD := 0.06
const WAIT_HOLD := 0.1  # 도는 동안 대장의 공격을 매 틱 이만큼만 멈춘다 (LandingRead와 같음): 어떻게 끊겨도 긴 멈춤이 남지 않는다

var state: State = State.WAIT
var far := 0.0
var cool := 0.0
var left := 0.0
var from := Vector2.ZERO  # 길: 예고가 시작될 때의 영웅 자리에서
var dir := Vector2.UP  # 대장 쪽으로
var _hook_ago := INF  # 마지막 갈고리(끌기)를 친 뒤. 이어치기(찌르기)가 last_struck을 덮어도 센다
var _dist := 0.0
var _view: WeakRef


static func data_of(e: Enemy) -> BossFarWindData:
	return e.data.boss_feel.far_wind if e and is_instance_valid(e) and e.data and e.data.boss_feel else null


## 예고부터 그칠 때까지 (필살·부르기·광폭 기술이 기다린다).
static func blowing(e: Enemy) -> bool:
	return e != null and is_instance_valid(e) and e.has_meta(NOW)


static func tick(e: Enemy, delta: float) -> void:
	var d := data_of(e)
	if d == null or e.attack == null:
		return
	var w := e.get_meta(META) as BossFarWind if e.has_meta(META) else null
	if w == null:
		w = BossFarWind.new()
		e.set_meta(META, w)
	w._tick(e, d, MetaRef.valid(e.target) as Player, delta)


func _tick(e: Enemy, d: BossFarWindData, p: Player, delta: float) -> void:
	if p == null or p.is_dead() or e.health == null or e.health.is_dead():
		if state != State.WAIT and e.health and not e.health.is_dead():
			_let_act(e, d)
		_stop(e, p)
		return
	_hook_ago += delta
	if e.attack.last_struck and e.attack.last_struck.kind == EnemyAttackData.Kind.PULL:
		_hook_ago = minf(_hook_ago, e.attack.since_strike())
	if state == State.WAIT:
		cool = maxf(cool - delta, 0.0)
		far = far + delta if p.global_position.distance_to(e.global_position) >= d.far_px else 0.0
		if cool <= 0.0 and far >= BossFarWindData.at(d.far_time, e.difficulty_mode) and _hook_ago >= d.after_hook and may_start(e):
			_begin(e, d, p)
		return
	if broken_off(e):
		_stop(e, p)
		_let_act(e, d)
		return
	_wait(e, delta)
	left -= delta
	if state == State.TELL:
		_feed(e, p, false)
		if left <= 0.0:
			_blow(e, d)
		return
	_feed(e, p, true)
	if in_way(p.global_position, from, dir, d.half_width) and p.global_position.distance_to(e.global_position) > d.stop_px:
		p.hinder.hold(dir * d.pull_px / maxf(d.blow, 0.1), false, 1.0, HOLD, d.lean)
		p.hinder.braced = true
	if left <= 0.0:
		_end(e, d, p)


## 지금 시작해도 되는 틈인가: 쉬는 중이고, 더 큰 것이 돌거나 곧 열리지 않는다.
static func may_start(e: Enemy) -> bool:
	var a := e.attack
	if a.state != EnemyAttack.State.READY or a.is_chaining() or a.has_meta(BossBigBeat.LOCK) or a.hold_left > 0.0 or broken_off(e) or FoeHuntControl.wind_waits(e):
		return false
	var b := BossBigBeat.of(e)
	if b and b.clock and b.clock.ready() and (not a.start_check.is_valid() or bool(a.start_check.call(e.global_position))):
		return false  # 곧 열릴 필살이 먼저. 대장이 화면 밖이면 필살도 못 열리니 바람이 데려온다 (안 그러면 둘 다 서로 기다려 멍했다)
	return not (BossFrenzySkill.alone(e) or BossFrenzySkill.running(e) or e.has_meta(BossFrenzySkill.DEBUFF) or BossFairGate.resting(e) or e.has_meta(Brace.BEFORE))


## 도는 바람도 그쳐야 하나 (기절·휘청·단계 넘김·외침·필살).
static func broken_off(e: Enemy) -> bool:
	return e.is_stunned() or BossBreak.broken(e) or e.phase_invuln > 0.0 or BossFrenzyRoar.roaring(e) or e.has_meta(BossPhases.PENDING) \
		or BossBigBeat.active(e) or e.attack.state != EnemyAttack.State.READY


## 순수: at이 바람 길 안인가 (from에서 dir로 난 길의 옆 half px 안).
static func in_way(at: Vector2, start: Vector2, way: Vector2, half: float) -> bool:
	return absf((at - start).dot(way.orthogonal())) <= half


static func _wait(e: Enemy, delta: float) -> void:
	e.attack.hold(maxf(WAIT_HOLD, delta * 2.0))


func _begin(e: Enemy, d: BossFarWindData, p: Player) -> void:
	state = State.TELL
	left = d.tell
	from = p.global_position
	dir = (e.global_position - from).normalized()
	e.set_meta(NOW, true)
	FoeHuntControl.note_wind(e)
	_wait(e, 0.0)
	if d.pose != "":
		BossHeldPose.hold(e, d.pose, 0.0, d.pose_to, d.tell * 0.8, d.tell + d.blow)
	BigMoment.fire(d.tell_moment)
	if d.look:
		var v := BossWindView.make(e, d.look)
		_view = weakref(v) if v else null


func _blow(e: Enemy, d: BossFarWindData) -> void:
	state = State.BLOW
	left = d.blow
	var p := MetaRef.valid(e.target) as Player
	_dist = p.global_position.distance_to(e.global_position) if p else 0.0
	if Feedback.instance and d.blow_sfx != &"":
		Feedback.instance.play(d.blow_sfx, 0.0, 0.6)
	for n in e.get_parent().get_children() if e.get_parent() else []:
		var o := n as Enemy
		if o and o != e and o.data and not o.data.is_boss and not o.data.is_elite and o.data.boss_feel == null and o.health and not o.health.is_dead() \
				and (o.global_position - e.global_position).dot(dir) < 0.0 and in_way(o.global_position, from, dir, d.half_width) and o.global_position.distance_to(e.global_position) > d.stop_px \
				and o.attack and o.attack.state == EnemyAttack.State.READY:  # 예고 중인 졸병은 그대로 (예고 자리가 어긋나지 않게)
			o.apply_knockback(dir * d.mob_shove)


func _end(e: Enemy, d: BossFarWindData, p: Player) -> void:
	e.set_meta(COUNT, int(e.get_meta(COUNT, 0)) + 1)
	e.attack.hold(BossFarWindData.at(d.settle, e.difficulty_mode))
	e.set_meta(MOVED, _dist - p.global_position.distance_to(e.global_position))
	if e.difficulty_mode >= d.follow_from:
		var dist := p.global_position.distance_to(e.global_position)
		for id in d.follow:
			var hit := e.attack.patterns.filter(func(x: EnemyAttackData) -> bool: return String(x.resource_name) == id and dist <= x.trigger_range and dist >= x.min_range)
			if not hit.is_empty() and AttackSwap.to(e.attack, hit[0]):
				e.attack.hurry(BossFarWindData.at(d.settle, e.difficulty_mode))
				break
	var rest := BossFarWindData.at(d.every, e.difficulty_mode)
	_stop(e, p)
	cool = rest


## 그친다 (끝·끊김): 그림·자세·끌림을 걷는다. 끊긴 것도 얼마 뒤에야 다시 (곧장 또 불지 않게).
func _stop(e: Enemy, p: Player) -> void:
	if state == State.WAIT:
		return
	var blew := state == State.BLOW
	state = State.WAIT
	far = 0.0
	cool = 3.0
	e.remove_meta(NOW)
	BossHeldPose.drop(e)
	var v: Variant = _view.get_ref() if _view else null
	if v:
		(v as BossWindView).release()
	_view = null
	if p and blew:
		p.hinder.hold(Vector2.ZERO, false, 1.0, 0.0)


## 끊겼다: 남은 쉬는 시간도 cut_rest까지만 (기절에서 깨어 남은 2.6초를 또 쉬던 것, 12-25). 다른 까닭의 멈춤은 그대로.
static func _let_act(e: Enemy, d: BossFarWindData) -> void:
	if BossBigBeat.active(e):  # 필살이 끊었다: 다음 수는 그쪽이 정한다
		return
	e.attack.hurry(d.cut_rest)
	var g := FixedGiant.of(e)
	if g:
		g.quick = true  # 화면 밖이라 못 치는 수를 쥐고 있으면 곧바로 바꾼다


func _feed(e: Enemy, p: Player, strong: bool) -> void:
	var v: Variant = _view.get_ref() if _view else null
	if v == null:
		return
	(v as BossWindView).feed(from - dir * 90.0, e.global_position - dir * e.body_radius * 1.2, strong)
