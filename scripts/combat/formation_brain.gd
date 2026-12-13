class_name FormationBrain
extends RefCounted
## 대형 한 묶음의 머리 (FormationData, 생성기가 tick): 구성원 자리 배정·줄 유지, 사격 주기(FormationCycle),
## 겨눔은 같은 순간 모두에게 시작해 각자 예고가 같은 순간 끝나고 같은 순간 쏜다. 구성원은 스스로 겨누지 않는다 (start_check).
## 신호로 예고·소리·그림을 붙인다 (다른 파일): aimed(구성원들) · fired(구성원들) · phase_changed · member_lost · broken · routed.

signal phase_changed(phase: int)
## 같은 순간 겨눔 시작 (구성원 각자 EnemyAttack이 WINDUP, 남은 시간이 모두 같다).
signal aimed(members: Array)
## 겨눈 구성원이 모두 쏘았다 (또는 끊겼다).
signal fired(members: Array)
signal member_lost(slot: int)
## 구성원이 모두 쓰러졌다.
signal broken
## 다 모은 한 방이 줄을 꿰뚫어 한꺼번에 무너졌다 (FormationRout, 0.4.5 C3).
signal routed


var data: FormationData
var spawner: EnemySpawner
## 대형 가운데 (전장 좌표)와 영웅 쪽 방향.
var anchor: Vector2
var facing: Vector2
var cycle: FormationCycle
## 무리 차례 사격 (FormationData.fire_groups): 뒤 무리를 늦춰 둔다.
var volley := FormationVolley.new()
## 자리 번호 → 적 (비면 null).
var members: Array = []
var _joined := 0
var _waited := 0.0
## 대형 가운데가 화면 밖에 이어서 있은 초 (OffscreenCatchup.anchor_mult).
var _off_for := 0.0
## 제자리 대형이 한 번 섰는지 (그 뒤로는 화면 밖이 돼도 걸어 들어오지 않음).
var _held := false
var _aiming: Array = []
var _aim_wait := -1.0
## 마지막 겨눔 시작 시각 (EnemyAttack.now_sec, 다른 대형이 박자를 엇갈리게 본다).
var aimed_at := -INF
var _offsets := PackedVector2Array()
## 이번 틱 걸어 들어오는 가운데 속도 (0 = 아님): 구성원 자리 따라가기 하한 (12-13 ①).
var _walk_speed := 0.0
## 걸어 들어오는데 가운데가 나아가지 못한 시간 (걸을 수 있는 곳 끝에 막힘). walk_in_stall을 넘으면 이번 주기는 걸어 들어오기를 그만둔다.
var _stall := 0.0
var _done := false
## 0 이상이면 끝난 뒤 늦게 온 구성원도 이 초 뒤 흩어져 사라진다 (쏘고 물러난 줄, BossFrameCalls.leave). 음수 = 혼자 싸움 (예전 그대로).
var late_life := -1.0


func _init(d: FormationData, sp: EnemySpawner, p_anchor: Vector2, p_facing: Vector2) -> void:
	data = d
	spawner = sp
	anchor = p_anchor
	facing = p_facing
	cycle = FormationCycle.new(d)
	members.resize(d.count)
	_offsets = _layout(d.count, int(p_anchor.x * 7.0 + p_anchor.y))


## 구성원 하나가 나왔다 (생성기 warn_spawn의 configure).
func join(e: Enemy, slot: int) -> void:
	if _done and late_life >= 0.0 and spawner:  # 물러난 줄에 늦게 옴: 같이 흩어짐 (혼자 겨누지 않음)
		if e.attack:
			_hold(e)
		else:
			e.ready.connect(func() -> void: _hold(e), CONNECT_ONE_SHOT)
		Lifetime.attach(spawner, e, late_life).dissolve = true
		return
	if _done or slot < 0 or slot >= members.size():
		return  # 대형이 이미 깨졌다 (먼저 온 사람이 다 쓰러짐): 늦게 온 사람은 보통 적처럼 혼자 싸운다
	members[slot] = e
	e.formation = self
	e.formation_slot = slot
	if e.attack:
		_hold(e)
	else:  # 생성기 configure는 add_child 전 (_ready 전)이라 attack이 아직 없다: _ready 뒤에 건다
		e.ready.connect(func() -> void: _hold(e), CONNECT_ONE_SHOT)
	_joined += 1


## 구성원 하나를 내지 않았다 (자리 둘레가 다 막힘): 온 것으로 세어 모이기를 form_timeout까지 기다리지 않는다. 자리는 비어 있다.
func skip() -> void:
	_joined += 1


## 구성원 하나를 대형에서 뺀다 (상자 뒤에 가려 제자리, EnemyUnstick 2026-12-04): 자리는 비우고, 그 뒤로는 보통 적처럼 혼자 겨눈다.
func release(e: Enemy) -> void:
	var i := members.find(e)
	if i < 0:
		return
	members[i] = null
	_aiming.erase(e)
	e.formation = null
	e.formation_slot = -1
	if e.attack:
		e.attack.start_check = Callable()


## 혼자 겨누지 않는다 (대형이 같은 순간 시작).
func _hold(e: Enemy) -> void:
	if e.attack:
		e.attack.start_check = func(_p: Vector2) -> bool: return false


## 자리의 전장 좌표 (걸을 수 있는 곳 안).
func slot_point(slot: int) -> Vector2:
	var off := _offsets[slot] if slot < _offsets.size() else Vector2.ZERO
	return spawner.pockets.out(spawner.bounded(anchor + off)) if spawner else anchor + off  # 자리가 주머니면 가까운 열린 곳 (한산 짐 상자 너머 총수)


func alive() -> Array:
	return members.filter(func(e: Variant) -> bool: return e != null and is_instance_valid(e) and not (e as Enemy).health.is_dead())


func is_over() -> bool:
	return _done


## 대형을 끝낸다 (쏘고 물러나는 줄, BossFrameCalls.leave): 더 겨누지 않고 끝난 것으로 센다.
func finish() -> void:
	_done = true


func tick(delta: float) -> void:
	if _done:
		return
	_prune()
	_waited += delta
	var ready := _joined >= data.count or _waited >= data.form_timeout
	if ready and alive().is_empty():
		_done = true
		broken.emit()
		return
	var player := MetaRef.valid(spawner.target if spawner else null) as Node2D
	_latch_hold()
	var walk_in := _walk_in()
	_walk_speed = 0.0
	var arrived := _move_anchor(delta, player, walk_in)
	cycle.tick(delta, arrived and not walk_in, ready, walk_in)
	if cycle.entered == FormationCycle.Phase.MOVE:
		_stall = 0.0
	if cycle.entered == FormationCycle.Phase.MOVE and player:
		_face(player.global_position)
	if cycle.entered == FormationCycle.Phase.AIM:
		_aim_wait = 0.0
		if not volley_blocked():
			_aim_all(player as Player)
	elif cycle.phase == FormationCycle.Phase.AIM and _aiming.is_empty():
		if not volley_blocked():  # 다른 대형 일제 사격과 엇갈릴 때까지는 기다림도 세지 않는다
			_aim_wait += delta
			_aim_all(player as Player)
	elif cycle.phase == FormationCycle.Phase.AIM and volley.pending():  # 뒤 무리 차례를 기다리는 중 (앞 무리가 다 쏘았어도)
		_aim_late(volley.due(delta), player as Player)
	elif cycle.phase == FormationCycle.Phase.AIM and _aiming.all(func(e: Variant) -> bool:
			return not is_instance_valid(e) or (e as Enemy).attack.state != EnemyAttack.State.WINDUP):
		fired.emit(_aiming)
		_aiming = []
		cycle.aim_done()
	if cycle.entered != -1:
		phase_changed.emit(cycle.entered)


## 구성원 이동 속도 (EnemySteer.chase가 대형 구성원이면 이것을 쓴다): 자기 자리로, 가까우면 선다.
func steer(e: Enemy) -> Vector2:
	var to := slot_point(e.formation_slot) - e.global_position
	var d := to.length()
	if d <= data.slot_tolerance:
		return Vector2.ZERO
	var slow := clampf(d / maxf(data.steer_slow_dist, 1.0), data.steer_min_mult, 1.0)  # 자리 가까우면 천천히
	var v := e.move_speed * e.speed_scale() * slow * OffscreenCatchup.mult(e)  # 화면 밖이면 자리로 빨리 (12-10)
	var cu := OffscreenCatchup.get_default()
	if _walk_speed > 0.0 and cu:  # 가운데가 걸어 들어오는 중: 구성원이 처지지 않게 (12-13 ①)
		v = maxf(v, _walk_speed * cu.member_follow_mult * slow)
	return to / d * v


## HOP 구성원이 뛸 방향 (Enemy → EnemyBrain.tick_hop): 자기 자리 쪽, 길이 = 남은 거리 ÷ 한 번 뛰는 거리 (넘어 뛰지 않게).
func hop_dir(e: Enemy) -> Vector2:
	var to := slot_point(e.formation_slot) - e.global_position
	var beh := e.data.behaviour if e.data else null
	var reach := beh.hop_distance if beh else data.hop_reach
	return to / maxf(reach, 1.0) if to.length() < reach else to.normalized()


func _prune() -> void:
	var lost := false
	for i in members.size():
		var e: Variant = members[i]
		if e != null and (not is_instance_valid(e) or (e as Enemy).health.is_dead()):
			members[i] = null
			member_lost.emit(i)
			lost = true
	if lost and data.close_ranks:  # 빈자리 좁히기: 남은 사람을 앞쪽 자리부터 다시
		var left := alive()
		members.fill(null)
		_offsets = _layout(left.size())
		for i in left.size():
			members[i] = left[i]
			(left[i] as Enemy).formation_slot = i


## 가운데가 화면 안쪽(ranged_inset)에 아직 안 들어와 걸어 들어오는 중인지 (12-13 A, OffscreenCatchupData.formation_walk_in).
## 모이기·겨눔 중, 한 번 선 제자리 대형은 아님 (_latch_hold가 먼저 '섰음'을 건다).
func _walk_in() -> bool:
	var cu := OffscreenCatchup.get_default()
	if cu == null or not cu.enabled or not cu.formation_walk_in or spawner == null or not spawner.is_inside_tree():
		return false
	if cycle.phase == FormationCycle.Phase.FORM or cycle.phase == FormationCycle.Phase.AIM or (data.move == FormationData.Move.HOLD and _held) \
			or _stall >= cu.walk_in_stall:  # 막혀 못 들어옴: 예전처럼 주기대로 (멈춤에 갇혀 안 쏘지 않게, 검토 12-13)
		return false
	return not OffscreenCatchup.hold_ready(spawner.get_viewport(), anchor)


## 제자리(HOLD) 대형: 멈춤·장전 중에 걸어 들어왔어도 화면 안쪽에 들면 '섰음' (다시 영웅을 따라오지 않게, 12-10 독립 검토).
func _latch_hold() -> void:
	if data.move == FormationData.Move.HOLD and not _held and spawner and spawner.is_inside_tree() and cycle.phase != FormationCycle.Phase.FORM \
			and OffscreenCatchup.hold_ready(spawner.get_viewport(), anchor):
		_held = true


## 대형 가운데 옮기기. 반환: 움직임을 끝낼 만큼 왔는지.
## walk_in이면 단계(멈춤·장전 포함)와 상관없이 영웅 쪽으로 걷는다 (화면 밖에서 줄이 뒤처지지 않게, 순간이동 아님).
func _move_anchor(delta: float, player: Node2D, walk_in: bool = false) -> bool:
	if player == null or cycle.phase == FormationCycle.Phase.FORM or not (cycle.is_moving() or walk_in):
		return false
	var to := player.global_position - anchor
	var dist := to.length()
	var speed := (data.member.move_speed if data.member else 0.0) * data.speed_mult
	var cu := OffscreenCatchup.get_default()
	if cu and cu.enabled and spawner and spawner.is_inside_tree() and OffscreenCatchup.is_off(spawner.get_viewport(), anchor, cu.margin):
		_off_for += delta
	else:
		_off_for = 0.0
	speed *= OffscreenCatchup.anchor_mult(data.member, dist > data.stop_range or walk_in, _off_for)  # 화면 밖 가운데: 다가올 때만 빨리 (12-10, 물러날 땐 그대로)
	if walk_in:
		speed = OffscreenCatchup.walk_in_speed(speed, player)  # 뛰는 영웅도 따라잡게 (12-13 ①), 화면 안에 들면 원래 속도
		_walk_speed = speed
		if dist >= 1.0:
			var was := anchor
			anchor = spawner.bounded(anchor + to / dist * minf(speed * delta, dist))
			_stall = _stall + delta if anchor.distance_to(was) < speed * delta * 0.25 else 0.0
		return false
	match data.move:
		FormationData.Move.ADVANCE, FormationData.Move.HOP:
			if dist <= data.stop_range:
				return true
			anchor = spawner.bounded(anchor + to / dist * minf(speed * delta, dist - data.stop_range))
		FormationData.Move.KITE:  # 거리 띠를 지킨다: 멀면 다가오고 (쏴도 닿게), 가까우면 물러난다
			var gap := dist - data.stop_range
			if absf(gap) <= data.kite_band:
				return true
			anchor = spawner.bounded(anchor + to / maxf(dist, 1.0) * signf(gap) * minf(speed * delta, absf(gap)))
		FormationData.Move.HOLD:  # 화면 밖에 생긴 제자리 대형: 화면 안쪽까지 걸어 들어온 뒤 선다 (12-10)
			if _held or not spawner.is_inside_tree() or OffscreenCatchup.hold_ready(spawner.get_viewport(), anchor) or dist < 1.0:
				_held = true  # 한 번 섰으면 다시 따라오지 않는다 (둘레 덫은 영웅이 벗어날 수 있게, 독립 검토)
				return true
			anchor = spawner.bounded(anchor + to / dist * minf(speed * delta, dist))
	return false


func _face(target: Vector2) -> void:
	if data.shape == FormationData.Shape.RING:
		return
	var f := target - anchor
	if f.length_squared() > 1.0:
		facing = f.normalized()
		_offsets = _layout(members.size() if not data.close_ranks else alive().size())


## 자리 계산 + 세로 화면이면 옆 폭을 화면 폭 안에 (12-13 ②, OffscreenCatchup.fit_width).
func _layout(n: int, seed_i: int = 0) -> PackedVector2Array:
	var o := FormationLayout.offsets(data, n, facing, seed_i)
	var vp := spawner.get_viewport() if spawner and spawner.is_inside_tree() else null
	return FormationLayout.fit_side(data, o, facing, OffscreenCatchup.fit_width(vp))


## 같은 순간 모두 겨눔 시작. 못 겨누는 사람(회복·기절·경직·넘어짐)이 있으면 data.aim_gather까지 기다려 다 같이,
## 그 뒤엔 준비된 사람만. 아무도 못 겨누면 AIM에 남아 다시 (data.aim_retry까지) — 겨눔 없이 장전으로 넘어가지 않게.
func _aim_all(player: Player) -> void:
	_aiming = []
	if player == null or player.is_dead():
		cycle.aim_done()
		return
	var al := alive()
	var able := al.filter(func(e: Enemy) -> bool: return why_not(e) == "")
	if able.is_empty():
		if _aim_wait >= data.aim_retry:  # 끝내 아무도 못 겨눴다: 이번 주기는 넘긴다
			cycle.aim_done()
		return
	if able.size() < al.size() and _aim_wait < data.aim_gather:
		return  # 남은 사람이 준비되기를 조금 기다린다
	var now := volley.split(data, able)  # 무리 차례면 앞 무리만 지금, 나머지는 늦춰 둔다 (FormationVolley)
	while true:
		for e: Enemy in now:
			if is_instance_valid(e) and e.attack.begin_windup(e.global_position, player):
				_aiming.append(e)
		if not _aiming.is_empty() or not volley.pending():
			break
		now = volley.next_group()  # 앞 무리가 아무도 못 쏨 (가림·화면 밖): 다음 무리가 바로
	if _aiming.is_empty():
		volley.clear()
		if _aim_wait >= data.aim_retry:  # 끝내 아무도 못 겨눔 (모두 가림): 이번 주기는 넘긴다 — 겨눔에 갇혀 움직이지 않던 것 (검토 12-08)
			cycle.aim_done()
		return
	aimed_at = EnemyAttack.now_sec()
	EnemyActions.play_sfx((_aiming[0] as Enemy).attack.data, true)  # 예고 소리는 한 번 (여럿이 겹치지 않게)
	_group_sfx()
	aimed.emit(_aiming)


## 늦춘 무리 차례: 아직 겨눌 수 있는 사람만 겨눔 시작 (예고 소리·무리 소리 한 번).
func _aim_late(list: Array, player: Player) -> void:
	if player == null or player.is_dead():
		volley.clear()
		return
	var started: Array = []
	for e: Enemy in list:
		if e.formation == self and not e.health.is_dead() and why_not(e) == "" and e.attack.begin_windup(e.global_position, player):
			started.append(e)
	if started.is_empty():
		return
	_aiming.append_array(started)
	aimed_at = EnemyAttack.now_sec()  # 다른 대형은 이 무리 겨눔에서도 volley_gap을 띄운다
	EnemyActions.play_sfx((MetaRef.valid(started[0]) as Enemy).attack.data, true)  # 방금 겨눈 적 (begin_windup 통과)
	_group_sfx()
	aimed.emit(started)


func _group_sfx() -> void:
	if data.group_sfx != &"" and Feedback.instance:
		Feedback.instance.play(data.group_sfx, 0.0)


## 같이 있는 다른 대형이 겨눈 지 volley_gap초가 안 됐다 (박자 엇갈림).
func volley_blocked() -> bool:
	if spawner == null:
		return false
	var now := EnemyAttack.now_sec()
	for o: FormationBrain in spawner.formations:
		if o != self and not o.is_over() and now - o.aimed_at < data.volley_gap:
			return true
	return false


## 이 구성원이 지금 겨눌 수 없는 까닭 (겨눌 수 있으면 ""). 탐침·시험이 빠진 사람을 볼 때도 쓴다.
func why_not(e: Enemy) -> String:
	if e.attack == null:
		return "no_attack"
	if e.attack.state != EnemyAttack.State.READY:
		return EnemyAttack.State.keys()[e.attack.state].to_lower()
	if e.is_stunned():
		return "stunned"
	if e.reaction and e.reaction.is_down():
		return "down"
	if e.reaction and e.reaction.is_staggered():
		return "staggered"
	if BossHush.holds(e):
		return "hush"  # 우두머리 큰 한 방 동안 (BossHushData)
	return ""
