class_name EnemyBrain
extends RefCounted
## 적 한 마리의 움직임 판단 (공격권·둘레 돌기·물러나며 쏘기·뛰기·매복·휩쓸기·정면 막기).
## 노드에 의존하지 않는 순수 로직이라 테스트에서 직접 부른다. Enemy가 매 프레임 묻는다.

var ai: EnemyAIData
var beh: EnemyBehaviourData
var id: int = 0
## 근접형(공격권 대상)인지: 거리 유지형(궁수)·보스·정예는 아님.
var melee: bool = true
## 휩쓸기(무리 이벤트): 이 방향으로 sweep_left초 동안 곧장 간다.
var sweep_dir: Vector2 = Vector2.ZERO
var sweep_left: float = 0.0
var _hop_cd: float = 0.0
var _hop_left: float = 0.0
var _hop_vel: Vector2 = Vector2.ZERO
var revealed: bool = true
var _strafe_side: float = 1.0
var _shifting: bool = false
## steer()가 정한 속도 배율 (배열을 매 프레임 만들지 않게 따로 둔다).
var speed_k: float = 1.0
## Enemy가 매 틱 알려 준다 (feel/melee-ai): 난이도 단계, 다음 공격까지 남은 초, 영웅 속도.
var level: int = 0
var ready_in: float = 0.0
var hero_vel: Vector2 = Vector2.ZERO
var hit_age: float = INF  # 마지막으로 맞은 뒤 지난 초
## 자리 잡기 (RingSlots, EnemySteer.sense가 매 틱 알려 준다): 졸병인가 (정예·중장은 제 규칙), 싸움 시각, 내 자리, 걸을 수 있는 곳.
var grunt: bool = true
var now: float = 0.0
var me: Vector2 = Vector2.ZERO
var ground: PackedVector2Array = PackedVector2Array()
## 내가 보는 영웅 자리: 조금씩 늦게 따라간다 (적마다 달라 내닫기에 한꺼번에 돌지 않는다).
var seen: Vector2 = Vector2.INF
var on_ring: bool = false  # 이번 걸음에 둘레 자리로 가거나 자리에 섰나
var _look_at: float = -INF  # 다음에 더 나은 자리를 볼 시각


func _init(p_ai: EnemyAIData, p_beh: EnemyBehaviourData, p_id: int, p_melee: bool) -> void:
	ai = p_ai if p_ai else EnemyAIData.new()
	beh = p_beh
	id = p_id
	melee = p_melee and (beh == null or beh.uses_token)
	_strafe_side = 1.0 if p_id % 2 == 0 else -1.0
	if beh and beh.style == EnemyBehaviourData.Style.HOP:
		_hop_cd = beh.hop_interval * (0.3 + float(p_id % 7) / 10.0)
	if beh and beh.style == EnemyBehaviourData.Style.AMBUSH:
		revealed = false


func style() -> EnemyBehaviourData.Style:
	return beh.style if beh else EnemyBehaviourData.Style.CHASE


## 쫓을 방향을 공격권·둘레 돌기·매복에 맞게 고친다. dir = 플레이어 쪽 단위 벡터, dist = 거리.
## 반환: 방향(길이 ≤ 1). 속도 배율은 speed_k에.
func steer(dir: Vector2, dist: float) -> Vector2:
	speed_k = 1.0
	on_ring = false
	if sweep_left > 0.0:
		speed_k = ai.wall_speed_mult
		return sweep_dir
	if style() == EnemyBehaviourData.Style.AMBUSH and not revealed:
		if dist <= beh.ambush_range:
			revealed = true
		else:
			speed_k = beh.ambush_speed_mult
			return dir
	if not melee:
		return dir
	var can_take := not EnemyAIData.on(ai.token_return_level, level) or ready_in <= ai.token_lead  # ㉮ 쉬는 적은 공격권을 쥐지 않는다
	if not can_take:  # 쉬는 적은 공격권을 놓고, 둘레 자리로 빠져 돈다 (칠 때가 되면 다시 달라고 한다)
		AttackTokens.release(id)
		return _to_slot(dir, dist) if takes_slot() and hit_age >= ai.rest_hit_stay else dir
	if takes_slot():
		return _slot_steer(dir, dist)
	if dist <= ai.engage_radius and AttackTokens.request(id, StageSmarts.melee_tokens(ai.max_melee_tokens)):
		return dir
	if dist > ai.release_radius:
		AttackTokens.release(id)
	if AttackTokens.has(id) or dist > ai.engage_radius:  # 멀면 그냥 다가온다
		return dir
	# 공격권 없음: hold_radius 고리로 가서 옆걸음으로 돈다.
	var radial := dir * clampf((dist - ai.hold_radius) / ai.hold_band, -1.0, 1.0)
	var side := dir.orthogonal() * _strafe_side * ai.strafe_ratio
	if EnemyAIData.on(ai.flank_level, level) and hero_vel.length() > ai.flank_min_speed:  # ㉰ 영웅이 가는 쪽 둘레로 돌아 들어간다
		var along := dir.orthogonal().dot(hero_vel.normalized())
		if absf(along) > ai.flank_side_min:
			side = dir.orthogonal() * signf(along) * ai.flank_strafe_ratio
	return (radial + side).limit_length(1.0)


## 둘레 자리를 잡는 적인지: 곧장 쫓는 근접 졸병만 (매복·뛰기·정예·중장은 제 움직임 그대로).
func takes_slot() -> bool:
	return grunt and melee and EnemyAIData.on(ai.rest_ring_level, level) and style() == EnemyBehaviourData.Style.CHASE


## 칠 준비가 된 졸병: 안쪽이 비고 내 차례면 공격권을 받아 뛰어들고, 아니면 둘레 자리로.
func _slot_steer(dir: Vector2, dist: float) -> Vector2:
	if dist > ai.release_radius:
		AttackTokens.release(id)
	var ang := (-dir).angle()
	if not AttackTokens.has(id):
		RingSlots.step_out(id)
		var first := dist <= ai.engage_radius and RingSlots.my_turn(id, ai, now, dist, ang)  # 자리가 없어도 손은 들어 둔다 (비는 순간 가장 가까운 적이 들게)
		if not first or not AttackTokens.request(id, StageSmarts.melee_tokens(ai.max_melee_tokens)):
			return _to_slot(dir, dist)
	RingSlots.enter(id, ang)
	return dir


func _to_slot(dir: Vector2, dist: float) -> Vector2:
	RingSlots.step_out(id)
	if dist > ai.slot_from:  # 멀면 그냥 다가온다
		RingSlots.leave(id)
		return dir
	var slot := RingSlots.of(id)
	if slot < 0 or now >= _look_at:
		_look_at = now + ai.slot_look * (0.8 + 0.1 * (id % 5))
		slot = RingSlots.take(id, ai, now, seen, me, ground)
	if slot < 0:
		return dir
	on_ring = true
	return RingSlots.walk(slot, ai, now, seen, me)


## 내가 보는 영웅 자리를 늦게 따라가게 (구역을 건너뛰어 멀어졌으면 바로).
func look(hero: Vector2, at: float) -> void:
	var dt := clampf(at - now, 0.0, 0.25)
	now = at
	if seen.distance_to(hero) > ai.slot_from or not seen.is_finite():
		seen = hero
	seen = seen.lerp(hero, 1.0 - exp(-dt / maxf(ai.slot_lag * (0.6 + 0.2 * (id % 5)), 0.01)))


## 거리 유지 고리 (C1): 대상 쪽으로 파고드는 성분을 stop_dist 앞 band부터 줄여 stop_dist에서 0으로,
## 더 안쪽이면 바깥으로 조금 민다. 옆걸음 성분은 그대로 (둘레로 퍼진다). to_dir = 대상 쪽 단위 벡터.
static func stand_off(dir: Vector2, to_dir: Vector2, dist: float, stop_dist: float, band: float) -> Vector2:
	if stop_dist <= 0.0 or band <= 0.0:
		return dir
	var inward := dir.dot(to_dir)
	var out := dir
	if inward > 0.0:
		out -= to_dir * inward * clampf((stop_dist + band - dist) / band, 0.0, 1.0)
	if dist < stop_dist:
		out -= to_dir * clampf((stop_dist - dist) / band, 0.0, 1.0) * 0.5
	return out


## 공격 중에도 움직이는 경우의 방향 (물러나며 쏘기, 쏜 뒤 자리 옮기기). 없으면 Vector2.ZERO.
func busy_dir(attack: EnemyAttack, dir: Vector2) -> Vector2:
	var kite := maxf(attack.data.kite_while_aiming, attack.kite_extra if attack.is_shoot() else 0.0) if attack else 0.0
	if attack and attack.state == EnemyAttack.State.WINDUP and kite > 0.0:
		_shifting = false
		return -dir * kite
	var back := Vector2.ZERO  # 쏜 뒤 물러나기 (kite_after_shot, 경복궁 추장 v6)
	if attack and attack.state == EnemyAttack.State.RECOVER and attack.is_shoot() and attack.data.kite_after_shot > 0.0:
		back = -dir * attack.data.kite_after_shot
	var shift := shift_dir(attack, dir)  # 쏜 뒤 옆걸음 (shift_after_volley, 15)
	_shifting = shift != Vector2.ZERO
	return shift + back  # 둘 다 켜지면 비스듬히 뒤로 (옆걸음 좌우 바꾸기는 그대로)


## 쏜 뒤 자리 옮기기 (shift_after_volley): 묶음 끝 한 발의 회복 동안 옆으로. 새 묶음마다 좌우를 바꾼다.
func shift_dir(attack: EnemyAttack, dir: Vector2) -> Vector2:
	if beh == null or beh.shift_after_volley <= 0.0 or attack == null or attack.state != EnemyAttack.State.RECOVER:
		return Vector2.ZERO
	if attack.data.kind != EnemyAttackData.Kind.SHOOT or attack.data.follow_up != null:
		return Vector2.ZERO
	if not _shifting:
		_strafe_side = -_strafe_side
	return dir.orthogonal() * _strafe_side * beh.shift_after_volley


## 뛰기 진행. 뛰는 중이면 그 속도, 아니면 Vector2.ZERO. dir = 플레이어 쪽.
func tick_hop(delta: float, dir: Vector2, busy: bool) -> Vector2:
	if style() != EnemyBehaviourData.Style.HOP:
		return Vector2.ZERO
	if _hop_left > 0.0:
		_hop_left = maxf(_hop_left - delta, 0.0)
		return _hop_vel
	_hop_cd -= delta
	if _hop_cd <= 0.0 and not busy and (beh.hop_stop <= 0.0 or dir.length_squared() > 0.0025):  # hop_stop 안이면 제자리 (거인 오이당)
		_hop_cd = beh.hop_interval
		_hop_left = beh.hop_time
		var swerve := deg_to_rad(FightRng.range_f(-beh.hop_swerve_deg, beh.hop_swerve_deg))
		var base := dir
		if beh.hop_around:  # 옆으로, 뛸 때마다 반대쪽 (거리 유지 고리를 깨지 않게)
			_strafe_side = -_strafe_side
			base = dir.orthogonal() * _strafe_side
		_hop_vel = base.rotated(swerve) * beh.hop_distance / maxf(beh.hop_time, 0.01)
		return _hop_vel
	return Vector2.ZERO


func is_hopping() -> bool:
	return _hop_left > 0.0


## 뛰는 중 몸이 떠오른 높이(px).
func hop_lift() -> float:
	if _hop_left <= 0.0 or beh == null:
		return 0.0
	var k := 1.0 - _hop_left / maxf(beh.hop_time, 0.01)
	return 4.0 * beh.hop_height * k * (1.0 - k)


## 매복 중 투명도 (드러나면 1).
func alpha() -> float:
	return beh.ambush_alpha if style() == EnemyBehaviourData.Style.AMBUSH and not revealed else 1.0


func tick_sweep(delta: float) -> void:
	sweep_left = maxf(sweep_left - delta, 0.0)


## 받는 피해 배율: 경직 중 처벌 × 정면 방패 × 변종.
func damage_mult(attack: EnemyAttack, facing: Vector2, to_player: Vector2, affix_mult: float) -> float:
	var m := affix_mult
	if attack and attack.state == EnemyAttack.State.RECOVER:
		m *= ai.punish_mult
	if guarded(attack, facing, to_player):
		m *= beh.front_guard_mult
	return m


## 정면 방패에 막히는지: 영웅이 앞쪽 front_guard_deg 안 (guard_opens_on_attack이면 공격 중엔 안 막는다).
func guarded(attack: EnemyAttack, facing: Vector2, to_player: Vector2) -> bool:
	if beh == null or beh.front_guard_deg <= 0.0 or to_player.length_squared() <= 0.01 or facing.length_squared() <= 0.01:
		return false
	if beh.guard_opens_on_attack and attack and attack.is_busy():
		return false
	return facing.normalized().dot(to_player.normalized()) >= cos(deg_to_rad(beh.front_guard_deg * 0.5))


## 일제 사격 박자인지 (모든 철포병이 같은 시계를 본다).
static func volley_open(ai_data: EnemyAIData, now_sec: float) -> bool:
	if ai_data == null or ai_data.volley_interval <= 0.0:
		return true
	return fmod(now_sec, ai_data.volley_interval) < ai_data.volley_window


func forget() -> void:
	RingSlots.forget(id)
	AttackTokens.release(id)
