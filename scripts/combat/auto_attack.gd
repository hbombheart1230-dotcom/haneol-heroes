class_name AutoAttack
extends Node2D
## 자동 기본 공격 (영웅 공통). 수치는 BasicAttackData(영웅 데이터)에서 읽는다.
## - 근접: 사거리 안에 적이 있으면 가장 가까운 적 방향 부채꼴 베기.
## - 원거리: 근접 사거리 밖, 원거리 사거리 안의 가장 가까운 적에게 투사체 발사.
## 이동 중에도 계속 발동한다.

signal melee_swung(direction: Vector2, hits: int)
## 근접: 휘두르는 동작 시작 (피해는 melee_delay 뒤 칼이 닿을 때, PlayerView가 동작을 맞춘다).
signal melee_windup(direction: Vector2)
signal projectile_fired(projectile: Projectile)
## 원거리: 던지는 동작 시작 (손을 떠나기 전, PlayerView가 동작을 맞춘다).
signal ranged_windup(direction: Vector2)

@export var player: Player
## 비어 있으면 player.hero.attack, 그것도 없으면 기본값.
@export var data: BasicAttackData
@export var projectile_scene: PackedScene
## 투사체를 붙일 노드 (월드). 비어 있으면 플레이어의 부모.
@export var projectile_parent: Node

var _melee_cd: float = 0.0
var _ranged_cd: float = 0.0
var _glyph_i: int = 0
var _swing_dir: Vector2 = Vector2.DOWN
var _swing_time: float = 0.0
var aimed: Node2D  # 이번 근접이 겨눈 적 (없으면 null)
## 던지는 중인 탄: 손을 떠나기까지 남은 시간과 방향.
var _release_left: float = -1.0
var _release_dir: Vector2 = Vector2.ZERO
## 던지기 시작할 때의 수치 사본 (던지는 사이 성장이 같은 리소스를 바꿔도 이 탄은 그대로)과
## 그때의 데이터 (영웅이 바뀌어 data가 다른 것으로 바뀌면 던지지 않는다).
var _release_data: BasicAttackData
var _release_src: BasicAttackData
## 휘두르는 중: 칼이 닿기까지 남은 시간 (-1 = 없음)과 그때의 데이터 (바뀌면 버린다).
var _melee_left: float = -1.0
## 모으기(step_windup_pause)가 끝난 뒤로 미룬 전진 (모으는 동안에는 제자리).
var _stepin_left: float = -1.0
var _stepin_vec := Vector2.ZERO
var _melee_src: BasicAttackData
## 근접 우선 (A1): 원거리를 참은 시간. 평타 연계 (B4): 몇 번째 근접인지와 마지막 근접 뒤 흐른 시간.
var _hold: float = 0.0
var chain_step: int = 0
var _since_melee: float = INF
## 마지막으로 칼이 닿은 근접이 강타(연계 마지막)였는지 (PlayerView 멈춤 길이).
var last_heavy: bool = false
## 탭 연타 (A안): 마지막 손 평타 뒤 흐른 시간, 지금 나가는 평타가 손으로 낸 것인지 (신호 받는 쪽이 구분).
var _since_manual: float = INF
var last_manual: bool = false
## 지금 닿을 칼·놓을 탄이 손 평타인지 (닿기·놓기가 늦게 와도: 연타 글씨).
var swing_manual: bool = false
var shot_manual: bool = false
var aimless: bool = false  # 겨눈 적 없이 나가는 손 탭 한 발 (RangedShot.release)
## 연타 대상 고정 (HeroData.combo_lock): 1타가 맞힌 몹을 연타 동안 겨냥.
var lock := ComboLock.new()
var keep := AimKeep.new()  # 겨눈 적 붙잡기 (BasicAttackData.aim_keep)
## 연타 흐름: 마지막으로 칼이 닿은 뒤 흐른 시간 (캔슬 구간), 이번 원거리 연타 번호와 손에 든 탄의 번호·동작.
var _since_strike: float = INF
var ranged_step: int = 0
var _release_step: int = 0
var _release_anim: String = ""
## 마무리 기술 동작 중 (TapChain): 남은 시간 동안 평타(손·자동)를 내지 않는다.
var _busy_left: float = 0.0
## 기억해 둔 손 탭이 있는 동안 자동 평타가 먼저 나가 그 탭을 먹지 않게 (TapChain).
var _auto_hold: float = 0.0


func _ready() -> void:
	if data == null and player and player.hero:
		data = player.hero.attack
	if data == null:
		data = BasicAttackData.new()
	RangedFeel.attach(self)  # 원거리 한 발의 타격감 (scripts/fx/ranged_feel.gd)


## 사용 중인 수치 (테스트 등에서 _ready 전에 호출돼도 기본값을 준다).
func stats() -> BasicAttackData:
	if data == null:
		data = BasicAttackData.new()
	return data


func enemies() -> Array:
	if not is_inside_tree():
		return []
	var all := get_tree().get_nodes_in_group(Enemy.GROUP)
	for n in all:  # 자동 공격이 고르지 않는 적(목책)이 있을 때만 새 배열 (보통은 그대로)
		if n is Enemy and (n as Enemy).data and not (n as Enemy).data.auto_target:
			return all.filter(func(x: Node) -> bool: return not (x is Enemy and (x as Enemy).data and not (x as Enemy).data.auto_target))
	return all


## 공격 타이머 진행. 테스트에서 적 목록을 직접 넣을 수 있다.
func tick(delta: float, enemy_list: Array) -> void:
	_melee_cd = maxf(_melee_cd - delta, 0.0)
	_ranged_cd = maxf(_ranged_cd - delta, 0.0)
	_swing_time = maxf(_swing_time - delta, 0.0)
	_since_melee += delta
	_since_manual += delta
	_since_strike += delta
	_busy_left = maxf(_busy_left - delta, 0.0)
	_auto_hold = maxf(_auto_hold - delta, 0.0)
	if player == null:
		return
	if player.is_dead() or player.knock.active() or player.hinder.locked():  # 죽거나 날아가·쓰러지면 손에 든 탄·휘두르던 칼은 버린다
		_release_left = -1.0
		_melee_left = -1.0
		_stepin_left = -1.0
		_release_data = null
		return
	keep.tick(self, delta, enemy_list)
	if _stepin_left >= 0.0:
		_stepin_left -= delta
		if _stepin_left < 0.0 and not player.is_dashing() and player.hurt_time_left() <= 0.0:
			player.apply_recoil(_stepin_vec, stats().step_in_time)
	if _melee_left >= 0.0:  # 휘두르는 중: 칼이 닿는 순간 피해
		_melee_left -= delta
		if _melee_left < 0.0 and _melee_src == data:
			_strike(player.global_position, enemy_list)
	if _release_left >= 0.0:
		_release_left -= delta
		if _release_left < 0.0:
			RangedShot.release(self, enemy_list)
	if _busy_left > 0.0 or _auto_hold > 0.0:  # 마무리 동작 중·기억한 손 탭이 나가기 전엔 자동 평타가 끼어들지 않는다
		return
	if player.hinder.hushed():  # 숨죽이기 (갈다합 필살 답): 손을 뗀 동안 저절로 치지 않는다
		return
	var s := stats()
	if _hold == 0.0 and (not s.use_melee or _melee_cd > 0.0) and (not s.use_ranged or _ranged_cd > 0.0):
		return  # 어느 쪽도 아직 못 친다: 대상을 골라도 버린다 (고르기는 상태·난수를 안 건드린다, 걸음마다 적 수 × 여러 번)
	var from := player.global_position
	var nearest := RangedAim.target(self, enemy_list)  # 앞쪽 우선 (aim_back_penalty 0 = 가장 가까운 적)
	if nearest == null:
		return
	var to_nearest := nearest.global_position - from
	var d := stats()
	var dist := to_nearest.length()
	if dist <= d.melee_range and d.use_melee:
		_hold = 0.0
		if _melee_cd <= 0.0:
			keep.commit(player, d, nearest)
			aimed = nearest
			_melee(from, to_nearest, enemy_list)
	elif d.use_ranged and _ranged_cd <= 0.0:
		if d.use_melee and dist <= d.melee_range * d.engage_mult and _hold < d.engage_hold_max:
			_hold += delta  # 곧 붙는다: 원거리를 참고 칼을 기다린다
			return
		_hold = 0.0
		keep.commit(player, d, nearest)
		_fire(from, to_nearest.normalized(), to_nearest)


## 손 평타를 지금 낼 수 있는지: min_gap초가 지났고, 휘두르던 칼·손에 든 탄이 없다.
func can_manual(min_gap: float) -> bool:
	return player != null and not player.is_dead() and not player.knock.active() and not player.hinder.locked() and _since_manual >= min_gap and _melee_left < 0.0 		and _release_left < 0.0 and _since_strike >= stats().cancel_after and _busy_left <= 0.0  # 앞 타가 닿은 뒤에야 끊고 들어간다


## 마무리 기술 동작 동안 seconds초 평타를 막는다 (0이면 풀기, 대시가 끊는다).
func busy_for(seconds: float) -> void:
	_busy_left = maxf(seconds, 0.0)


func busy_left() -> float:
	return _busy_left


## 기억해 둔 손 탭이 나갈 때까지 (최대 seconds초) 자동 평타를 쉰다.
func hold_auto(seconds: float) -> void:
	_auto_hold = maxf(seconds, 0.0)


## 휘두른 칼이 아직 닿기 전인지 (대시로 끊기면 false).
func swing_pending() -> bool:
	return _melee_left >= 0.0


## 손 평타 (탭): 가장 가까운 적(원거리 사거리 안) 쪽으로, 없으면 바라보는 쪽으로 헛스윙.
## step: 근접 연계 동작 번호 (3 = 강타). ranged면 원거리 한 발 (세종 글자).
func manual_strike(step: int, ranged: bool, enemy_list: Array = []) -> void:
	var list := enemy_list if not enemy_list.is_empty() else enemies()
	var from := player.global_position
	var nearest := RangedAim.target(self, list, stats().manual_aim_far)
	if not ranged and player.hero:  # 연타 중이면 처음 때린 몹 (ComboLock)
		nearest = lock.pick(player.hero.combo_lock, player, step, stats().melee_range * ComboSteps.at(stats().step_range_mults, step, 1.0), nearest)
	keep.commit(player, stats(), nearest)
	var to: Vector2 = nearest.global_position - from if nearest else player.facing
	if nearest and not ranged:  # 지금 치고 있는 대상 (백스텝 기준)
		player.strike_target = nearest
		player.since_strike = 0.0
	_since_manual = 0.0
	_hold = 0.0
	_auto_hold = 0.0
	last_manual = true
	if ranged:
		ranged_step = step
		if nearest == null:
			to = RangedAim.ref_dir(player)  # 겨눌 적이 없으면 걷는 쪽, 서 있으면 보는 쪽 (앞서 던지며 붙잡은 옛 방향 말고, 12-23)
		_fire(from, to.normalized() if to.length_squared() > 0.0001 else player.facing, to if nearest else Vector2.ZERO)
		ranged_step = 0
	else:
		aimed = nearest
		_step_in(to, list, step, nearest != null)
		_melee(from, to, list, step)
		player.slow_for(stats().swing_slow_time, stats().swing_move_mult, true)  # 휘두르는 동안 느리게 (M1)
	last_manual = false


## 타별 짧은 전진 (손 평타만): 앞 적 몸 안으로는 안 들어가고, 적 예고가 영웅을 덮으면 생략.
## 마무리(4타) 전진 (TapChain): 연타와 같은 제한, 거리는 finisher_step_in_px.
func finisher_step(toward: Vector2, list: Array, has_target: bool) -> void:
	_step_in(toward, list, 0, has_target)


## step 0 = 마무리. has_target: 연타 대상이 있다 (없으면 바라보는 쪽으로 조금만).
func _step_in(toward: Vector2, list: Array, step: int, has_target: bool = true) -> void:
	var d := stats()
	if not d.step_in_enabled or toward.length_squared() < 0.0001 or player.is_dashing() or player.hurt_time_left() > 0.0:
		return  # 대시 중·맞아서 밀리는 중에는 전진을 얹지 않는다 (Codex 0f4456f 지적)
	var dir := toward.normalized()
	var from := player.global_position
	var px := ComboSteps.step_in(ComboSteps.want_step(d, step, dir, has_target, player.move_input), d.step_in_max,
		ComboSteps.gap_ahead(list, from, dir, player.body_radius) - 4.0, ComboSteps.in_windup(list, from))
	px = StepGuard.safe_px(get_tree() if is_inside_tree() else null, from, dir, px, player.body_radius)
	if px <= 0.0:
		return
	var pause := ComboSteps.at(d.step_windup_pause, step, 0.0) if step > 0 else 0.0  # 마무리(step 0)는 1타 모으기를 읽지 않는다
	if pause > 0.0:  # 모은 뒤에 내딛는다 (Codex 22d062c 지적)
		_stepin_left = pause
		_stepin_vec = dir * px
	else:
		player.apply_recoil(dir * px, d.step_in_time)


## 이번 타의 모으기(초): 휘두르기 전 첫 칸에서 멈춤 (PlayerView가 그림을 멈춘다).
func step_pause() -> float:
	return ComboSteps.at(stats().step_windup_pause, chain_step, 0.0)


func _melee(from: Vector2, toward: Vector2, enemy_list: Array, step: int = -1) -> void:
	var d := stats()
	_melee_cd = d.melee_interval
	_swing_dir = toward.normalized() if toward.length_squared() > 0.0001 else player.facing
	FaceTarget.on_strike(player, _swing_dir, d)  # 치는 쪽을 본다 (strike_face_time, 0이면 끔)
	chain_step = step if step > 0 else next_chain_step(chain_step, _since_melee, d)
	_since_melee = 0.0
	swing_manual = last_manual
	melee_windup.emit(_swing_dir)
	var delay := melee_delay() + step_pause()
	MeleePull.on_windup(self, from, _swing_dir, enemy_list, delay)  # 3타 직전 끌어당기기 (광개토, 데이터에 있을 때만)
	if delay > 0.0:
		_melee_left = delay
		_melee_src = data
		return
	_strike(from, enemy_list)


## 다음 연계 번호: window초 안에 이어지면 하나 더, 마지막 다음이나 끊기면 첫 동작 (chain_first_step, chain_len 0 = 늘 1).
static func next_chain_step(step: int, since: float, d: BasicAttackData) -> int:
	if d.chain_len <= 0:
		return 1
	return ComboSteps.next_step(0 if since > d.chain_window else step, d)


## 이번 근접이 연계 마지막 강타인지.
func is_heavy() -> bool:
	var d := stats()
	return d.chain_len > 1 and chain_step == d.chain_len


## 이번 근접 동작 이름: 시트에 attack2·attack3가 있으면 연계 번호대로, 없으면 attack.
func chain_anim() -> String:
	var sheet := player.hero.sprite_sheet if player and player.hero else null
	var anim := "attack%d" % chain_step if chain_step >= 2 else "attack"
	return anim if sheet and sheet.has_anim(anim) else "attack"


## 이 영웅의 근접 피해 지연 (데이터 또는 시트의 맞닿는 프레임, 연계 동작마다).
func melee_delay() -> float:
	return AttackTiming.melee_delay_for(self)


## 칼이 닿는 순간: 그때 부채꼴 안의 적에게 피해·넉백.
func _strike(from: Vector2, enemy_list: Array) -> void:
	CastFreeze.basic_begin()  # 평타 멈춤은 그대로 (기술 한 번 = 멈칫 한 번에 들지 않음)
	MeleeStrike.strike(self, from, enemy_list)
	CastFreeze.basic_end()


## 칼이 박히는 멈춤 (BladeBiteData, 영웅에 있을 때만): 맞은 게 있으면 이번 타 길이로 한 번. 반환: 멈춤(초), 없으면 0.
func _bite(hits: Array) -> float:
	CastFreeze.basic_begin()
	var t := MeleeStrike.bite(self, hits)
	CastFreeze.basic_end()
	return t


## 원거리: 던지는 동작을 시작하고 release_delay초 뒤 손에서 놓는다 (0이면 바로).
## target = 겨눈 적까지 (물러서며 던지기 기준, 없으면 0 = 안 물러섬).
func _fire(from: Vector2, dir: Vector2, target: Vector2 = Vector2.ZERO) -> void:
	var d := stats()
	_ranged_cd = d.ranged_interval
	_release_step = maxi(ranged_step, 1)
	shot_manual = last_manual
	_release_anim = ranged_anim_now()
	ranged_windup.emit(dir)
	RangedAim.on_throw(player, dir, d)  # 던지는 쪽으로 몸 돌림 (throw_face_time 0 = 끔)
	var delay := release_delay()
	if delay > 0.0:
		_release_left = delay
		_release_dir = dir
		_release_data = d.duplicate()
		_release_src = data
		return
	RangedShot.spawn_step(self, from, dir, d)
	RangedAim.backstep(player, target, d)  # 바로 놓는 영웅도 release()와 같게 (쏜 반동 뒤)


## 이번 원거리 동작: 연타 2·3번이고 시트에 throw2·throw3가 있으면 그것, 아니면 ranged_anim.
func ranged_anim_now() -> String:
	var base := String(stats().ranged_anim)
	var sheet := player.hero.sprite_sheet if player and player.hero else null
	var alt := "throw%d" % ranged_step
	return alt if ranged_step >= 2 and sheet and sheet.has_anim(alt) else base


## 손을 떠나기까지(초): 데이터, 음수면 시트 던지는 동작의 맞닿는 프레임 (근접 melee_delay와 같은 방식).
func release_delay() -> float:
	return AttackTiming.release_delay_for(self)


## 탄이 나가는 자리 (영웅 기준 오프셋): 시트에 무기 끝이 기록돼 있으면 던지는 동작의 맞닿는 프레임에서
## (T2, 방향마다 다름), 없으면 release_offset (앞으로 x, 위로 y).
func release_point(dir: Vector2, d: BasicAttackData) -> Vector2:
	return AttackTiming.release_point_for(self, dir, d)


func _physics_process(delta: float) -> void:
	tick(delta, enemies())
	queue_redraw()


func _draw() -> void:
	if _swing_time <= 0.0:
		return
	var a := _swing_dir.angle()
	var sd := stats()
	var half := deg_to_rad(sd.melee_arc_degrees * ComboSteps.at(sd.step_arc_mults, chain_step, 1.0) * 0.5)
	var flip := ComboSteps.at(sd.step_trail_flip, chain_step, 1.0)  # 2타는 반대쪽에서
	var alpha := _swing_time / 0.12
	var art := Feedback.feel_data().crescent_art
	var col := stats().swing_color
	if art:  # 붓으로 그린 초승달 베기 (오른쪽 = 베는 방향, scripts/fx/swing_crescent.gd)
		var r := sd.melee_range * ComboSteps.at(sd.step_range_mults, chain_step, 1.0)
		SwingCrescent.draw(self, art, a, r, half, flip, col, alpha, chain_step, Feedback.feel_data())
		return
	InkPaint.arc(self, Vector2.ZERO, stats().melee_range * 0.85, a - half, a + half, 10.0, Color(col, col.a * alpha))  # 그림 없을 때도 붓 호
