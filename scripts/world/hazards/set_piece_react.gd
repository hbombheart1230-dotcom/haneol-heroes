class_name SetPieceReact
extends RefCounted
## 역사 장면 박자가 적 하나하나에 거는 반응 (12-16 "판이 움직이게"): 멈칫·넘어짐·밀림·흩어짐.
## 몫 = SetPieceTrigger.share (우두머리 0이면 아무것도 안 함, 적장 절반 — 적장은 넘어지지 않고 밀리기만).
## 한 적에게 같은 박자를 두 번 걸지 않게 박자마다 본 적을 적어 둔다 (done: 인스턴스 id → true).


## 장면이 건드릴 수 있는 살아 있는 적과 그 몫 [[Enemy, k], ...] (몫 0 = 우두머리는 뺀다).
static func targets(ev: BattleEvent) -> Array:
	var out: Array = []
	if ev == null or ev.host == null:
		return out
	for x in ev.host.enemies():
		var en := x as Enemy
		if en == null or not is_instance_valid(en) or en.health == null or not en.health.is_alive():
			continue
		var k := SetPieceTrigger.share(ev.data, en)
		if k > 0.0:
			out.append([en, k])
	return out


## 멈칫 (조짐): 잡몹은 그대로 멈춤, 적장은 기절 규칙으로 짧게 (Enemy.hold).
static func freeze(en: Enemy, k: float, seconds: float) -> void:
	if seconds > 0.0:
		en.hold(seconds * k)


## 넘어뜨리기 (졸개 몫 1만) + 밀림. 적장(몫 < 1)은 휘청 밀림만.
static func knock(en: Enemy, k: float, from: Vector2, push: float, can_fall: bool = true) -> void:
	var dir := (en.global_position - from).normalized()
	if dir == Vector2.ZERO:
		dir = Vector2.DOWN
	if can_fall and k >= 1.0:
		EnemyHits.knock_down(en, true)
	en.shove(dir * push * k)


## 겁먹고 물러섬: from에서 멀어지는 쪽으로 약하게 (넘어지지 않음).
static func back_off(en: Enemy, k: float, from: Vector2, push: float) -> void:
	var dir := (en.global_position - from).normalized()
	en.apply_knockback((dir if dir != Vector2.ZERO else Vector2.DOWN) * push * k)


## 퍼지는 고리 앞이 지나간 적에게 한 번씩 f(en, k)를 건다 (가운데 c, 지금 반지름 r). 걸린 수.
static func ring_pass(list: Array, done: Dictionary, c: Vector2, r: float, f: Callable) -> int:
	var n := 0
	for pair in list:
		if not is_instance_valid(pair[0]):  # 장면 사이 죽어 사라진 적
			continue
		var en := pair[0] as Enemy
		if done.has(en.get_instance_id()) or en.health == null or not en.health.is_alive():
			continue
		if en.global_position.distance_to(c) <= r:
			done[en.get_instance_id()] = true
			f.call(en, pair[1])
			n += 1
	return n

