class_name BossFrameStep
extends RefCounted
## 자리 옮기기 (BossFrameData.step_*, 12-10 적장 이빨 — 틀이 걸린 우두머리만): 공격 회복이 끝나 쉬는 차례가 되면(이어치기 차례 아님)
## 우두머리가 영웅 옆으로 (조금 뒤로 섞어) step_px만큼 빠르게 비켜 선다 — 끝난 자리에 서서 맞아 주지 않게. 옆은 번갈아.
## 이동은 EnemySteer.chase가 velocity_of로 가져간다 (따라붙는 내닫기와 같은 길: 걷기 대신, move_and_slide·걸을 곳 안 그대로).
## 다음 공격 예고가 열리면(바쁨) 걷기 계산을 안 하므로 저절로 끝난다. 무력화·기절·체크·광폭 외침·단계 무적·큰 박자면 그만.
## 맞서는 장수(BossDuelData)는 backdash_after 공격(연타 마무리) 뒤엔 옆걸음 대신 영웅 반대쪽으로 빠르게 뒤로 내닫는다.
## 틀이 없으면 아무것도 안 함.

## 진행 중인 비켜서기 {dir, left, last, stuck}.
const STEP := &"frame_step"
## 지난 틱의 공격 상태 (회복 → 쉼 넘어감을 본다), 다음 옆 (1·-1).
const LAST_STATE := &"frame_step_state"
const SIDE := &"frame_step_side"
## 회복 중인 공격 이름 (회복이 끝날 때 무엇 뒤인지 — 그때는 이미 다음 공격으로 바뀌어 있다).
const LAST_NAME := &"frame_step_last"
## 비켜 선 수 (시험·시뮬 기록).
const COUNT := &"frame_steps"


## 비켜 설 방향 (순수): 영웅 쪽 to_hero의 옆(side 1·-1)에 뒤로 back만큼 섞은 단위 벡터.
static func step_dir(to_hero: Vector2, side: float, back: float) -> Vector2:
	var n := to_hero.normalized() if to_hero.length_squared() > 0.01 else Vector2.DOWN
	return (n.orthogonal() * side - n * back).normalized()


## 비켜 서도 되는 때. in_check면 무력화 체크 셈 동안의 내닫기 (BossCheckWindows: 체크·큰 박자 중에도 됨).
static func can_step(e: Enemy, in_check: bool = false) -> bool:
	var a := e.attack
	if a == null or a.state != EnemyAttack.State.READY or a.is_chaining():
		return false
	if BossBreak.broken(e) or e.is_stunned() or (not in_check and BossBreakCheck.checking(e)) or BossFrenzyRoar.roaring(e) or e.phase_invuln > 0.0 \
			or (not in_check and (BossBigBeat.active(e) or BossFrenzySkill.alone(e))):  # 포효 뒤 첫 광폭 기술보다 먼저 빠지지 않는다 (12-23)
		return false
	var p := MetaRef.valid(e.target) as Player
	return p != null and not p.is_dead()


## 매 물리 틱 (BossFrame.tick).
static func tick(e: Enemy, f: BossFrameData) -> void:
	var a := e.attack
	if a == null or f.step_px <= 0.0:
		return
	var prev := int(e.get_meta(LAST_STATE, -1))
	e.set_meta(LAST_STATE, int(a.state))
	if a.state == EnemyAttack.State.RECOVER and a.data:
		e.set_meta(LAST_NAME, a.data.resource_name)
	if e.has_meta(STEP):
		_advance(e, f)
	elif prev == EnemyAttack.State.RECOVER and a.state == EnemyAttack.State.READY and can_step(e):
		start(e, f)


## 비켜서기 시작.
static func start(e: Enemy, f: BossFrameData) -> void:
	var p := MetaRef.valid(e.target) as Player
	if p == null or (f.step_within > 0.0 and p.global_position.distance_to(e.global_position) > f.step_within):  # 이미 멀리 달아났다: 물러서지 않고 뒤쫓는다
		return
	if BossReentry.after_combo(e):  # 주기가 찼으면 옆걸음 대신 빠졌다가 다시 들어온다 (12-23)
		return
	var duel := BossDuelData.of_data(e.data)
	var to_hero := p.global_position - e.global_position
	if duel and String(e.get_meta(LAST_NAME, "")) in duel.backdash_after:  # 연타 마무리 뒤: 곧장 뒤로 내닫아 빠짐
		e.set_meta(STEP, {"dir": BossRanks.open_dir(e, step_dir(to_hero, 0.0, 1.0), duel.backdash_px), "left": duel.backdash_px, "last": e.global_position, "stuck": 0.0,
			"speed": duel.backdash_speed_mult})
		e.set_meta(COUNT, int(e.get_meta(COUNT, 0)) + 1)
		return
	if BossEscortWalk.yielding(e):  # 호위에게 자리를 내주는 중: 옆걸음 대신 그 걸음 (연타 뒤 뒤로 내닫기는 위에서 그대로)
		return
	var side := float(e.get_meta(SIDE, 1.0))
	e.set_meta(SIDE, -side)
	e.set_meta(STEP, {"dir": BossRanks.open_dir(e, step_dir(to_hero, side, f.step_back), f.step_px), "left": f.step_px,
		"last": e.global_position, "stuck": 0.0, "speed": f.step_speed_mult})
	e.set_meta(COUNT, int(e.get_meta(COUNT, 0)) + 1)


## 무력화 체크 셈의 내닫기 (BossCheckWindows): off만큼 speed 배율로 (체크 중에도 이어짐).
## in_check가 거짓이면 평소 비켜서기처럼 체크·큰 박자에 그만둔다 (BossReentry 물러남).
static func dash(e: Enemy, off: Vector2, speed: float, in_check: bool = true) -> void:
	if off.length_squared() < 1.0:
		return
	e.set_meta(STEP, {"dir": off.normalized() if in_check else BossRanks.open_dir(e, off.normalized(), off.length()), "left": off.length(), "last": e.global_position, "stuck": 0.0, "speed": speed,
		"check": in_check})
	e.set_meta(COUNT, int(e.get_meta(COUNT, 0)) + 1)


static func stop(e: Enemy) -> void:
	e.remove_meta(STEP)


## 움직인 만큼 남은 거리를 줄이고, 다 갔거나 막혔거나 그만둘 때면 끝.
static func _advance(e: Enemy, f: BossFrameData) -> void:
	var s: Dictionary = e.get_meta(STEP)
	if not can_step(e, bool(s.get("check", false))):
		stop(e)
		return
	var moved := e.global_position.distance_to(s["last"])
	s["left"] = float(s["left"]) - moved
	s["last"] = e.global_position
	s["stuck"] = float(s["stuck"]) + e.get_physics_process_delta_time() if moved < 0.5 else 0.0
	if float(s["left"]) <= 0.5 or float(s["stuck"]) >= f.step_stuck:
		stop(e)


## 비켜서는 중이면 이번 프레임 속도, 아니면 Vector2.INF (EnemySteer.chase가 걷기로).
static func velocity_of(e: Enemy) -> Vector2:
	if not e.has_meta(STEP):
		return Vector2.INF
	var f := BossFrame.of(e)
	if f == null:
		return Vector2.INF
	var s: Dictionary = e.get_meta(STEP)
	var v := e.move_speed * float(s.get("speed", f.step_speed_mult)) * e.speed_scale()
	var dt := e.get_physics_process_delta_time()
	if dt > 0.0:
		v = minf(v, float(s["left"]) / dt)  # 남은 거리를 넘지 않는다
	return (s["dir"] as Vector2) * v
