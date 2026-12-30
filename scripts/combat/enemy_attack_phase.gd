class_name EnemyAttackPhase
extends RefCounted
## EnemyAttack의 단계 넘김 (순수 로직, enemy_attack.gd 400줄이라 나눔 — 동작 같음):
## 스스로 예고를 시작해도 되나(대기 문), 예고 시작(겨눔·앞질러 조준·걸어 들어가기), 예고 틱, 예고 끝 타격 → 경직.


## 대기(READY) 틱: 거리·쿨다운·동시 상한·박자·큰 한 방 미루기를 모두 지나면 true.
static func may_start(a: EnemyAttack, self_pos: Vector2, player: Player) -> bool:
	if player == null or player.is_dead() or a._cooldown > 0.0 or a.hold_left > 0.0 or RiderStance.waits(a):
		return false
	var dist := self_pos.distance_to(player.global_position)
	DrawnMoveDue.settle(a)
	if DrawnMoveDue.waiting(a):  # 지옥 대장: 앞세울 큰 한 방이 시작 문을 잠깐 기다리는 중
		if DrawnMoveDue.take(a, self_pos, dist):
			return true
		if DrawnMoveDue.waiting(a):
			return false
	if not ((a._chained or dist <= a.data.trigger_range + a._walkup()) and gates_open(a, self_pos)):
		if FollowShare.linked(a):  # 섞어서 이은 둘째 타가 화면 밖에서 묵었다가 불쑥 나가지 않게
			_drop_stale_chain(a)
		return false
	return DrawnMoveDue.take(a, self_pos, dist) or not DrawnMoveDue.waiting(a)  # 지옥 대장: 오래 안 나온 뽑힌 기술 먼저


## 거리·쿨다운 말고 모든 시작 문 (틱 밖 시작 — 맞춰 덤비기 SYNC·끝 자리 내려치기 DASH_END — 도 여기를 지난다, 12-20:
## 예전 사본은 예고 예약 칸·일제 사격 칸·큰 한 방 미루기를 안 봐서 동시 예고 상한을 넘을 수 있었다).
static func gates_open(a: EnemyAttack, self_pos: Vector2) -> bool:
	return EnemyLeap.can_start(a.data) \
			and (not a.start_check.is_valid() or bool(a.start_check.call(self_pos))) \
			and (a._chained or not a.beat_hold.is_valid() or not bool(a.beat_hold.call())) \
			and (a.data.bypass_cap or (EnemyAttack.volley_room() if a.data.volley else EnemyAttack.active_windups + WindupReserve.slots() < EnemyAttack.max_concurrent)) \
			and (not a.data.volley or a.first_shot_free or EnemyBrain.volley_open(a.ai, EnemyAttack.now_sec())) \
			and (a._chained or not a.hush_hold.is_valid() or not bool(a.hush_hold.call())) \
			and (a._chained or not a.big_defer.is_valid() or not bool(a.big_defer.call()))


## 겨눔(예고) 시작. 준비(READY)일 때만 (대형 FormationBrain은 거리·쿨다운·동시 상한을 보지 않고 모두 같은 순간 부른다).
static func begin(a: EnemyAttack, self_pos: Vector2, player: Player) -> bool:
	if a.state != EnemyAttack.State.READY or player == null or TellUnderUi.banner_holding() or SetPieceHush.holding() or not EnemyLeap.can_start(a.data):  # 첫 띠 동안은 대형·맞서기 겨눔도 시작 않음 (12-07), 뛰기·땅굴은 동시 2개까지 (모든 시작 길)
		return false
	if TroopFlinch.holds_back(a):  # 기가 꺾인 졸병: 남이 시켜도 (함께 치기·되치기·함께 돌진·반격 버릇) 풀릴 때까지 새 예고 없음
		return false
	if a.shot_gate.is_valid() and not bool(a.shot_gate.call(self_pos)):  # 대형 일제 사격·북 사격·이어치기·맞춰 덤비기 모두 여기를 지난다
		_drop_stale_chain(a)
		return false
	# 이어 달리는 돌진: 앞 방향에서 꺾을 수 있는 만큼만. 앞 돌진이 벽에 막혔으면 제한 없이 (벽 쪽으로만 겨눠 제자리에 서던 것, 독립 검토 ef91c1f8)
	var turn_from := a.aim_dir if a._chained and a.data.chain_turn_max_deg > 0.0 and not a.last_charge_clipped else Vector2.ZERO
	a.state = EnemyAttack.State.WINDUP
	a.windup_serial += 1
	EnemyAttack.windups_started += 1
	a._chain_hit = a._chained
	if not a._chain_hit and BossPatternPicker.is_head(a, a.data):
		a.set_meta(BossPatternPicker.HEAD, a.data)  # 이번 공격의 첫 타 (다음 고르기가 본다)
	DrawnMoveDue.note(a)
	if not a._chain_hit:
		FoeHuntControl.note(a)  # 적장 사냥: 제어 기술이 잇따르지 않게
	a._chained = false
	a.first_shot_free = false  # 첫 예고에만 박자를 건너뛴다
	if a.guard_next:
		a._armor_left = maxf(a._armor_left, a.data.windup + 0.05)
		a.guard_next = false
	EnemyAttack.active_windups += 1
	if EnemyAttack.active_windups == 1:
		EnemyAttack.volley_windups = 0  # 바로 전 0이었다 = 아무도 예고 중 아님 (일제 수 ≤ 전체 수): 지난 판·시험이 남긴 수만 버린다
	a.in_volley = false
	if a.data.volley:
		a.mark_volley()
	var w := TellShowData.get_default().windup_for(a.data, a.tell_level)  # 난이도별 예고 보이기 (나: 짧게, 기본은 a.data.windup 그대로)
	a._timer = w
	if a.data.draw_name != "" and a.first_use.has(a.data.draw_name):  # 처음 쓰는 뽑기 기술: 외침 + 예고 더 길게
		a._timer += float(a.first_use[a.data.draw_name])
		a.first_use.erase(a.data.draw_name)
		if a.on_first_use.is_valid():
			a.on_first_use.call(a.data)
	a._windup_total = a._timer
	a.escape_blocked = Callable()  # 새 예고: 함께 깔릴 표시가 다시 넣는다
	a.remove_meta(LandingReadAuthor.DONE)  # 앞 예고가 끊겨 남은 표시
	if a.has_meta(TellShowData.RINGED):
		a.remove_meta(TellShowData.RINGED)
	_aim(a, self_pos, player, w, turn_from)
	AttackTrack.start(a, self_pos, player)
	a._evaded = false
	a._was_inside = a.contains(player.global_position)
	return true


## 화면 밖이라 못 낸 근접 이어치기가 STALE_CHAIN초 넘게 묵으면 버리고 처음 공격부터 (이어치기는 거리·숨죽임·상한 문을 건너뛰어서,
## 몇 초 뒤 화면에 들자마자 불쑥 나가면 안 된다 — 독립 검토 12-25).
const STALE_CHAIN := 1.0

static func _drop_stale_chain(a: EnemyAttack) -> void:
	if a._chained and not a.is_shoot() and a.since_strike() > a._recover_total + STALE_CHAIN:
		a._chained = false
		AttackSwap.restore(a, ChainRestart.next(a, a._last_dist))


## 겨눌 자리·방향·걸어 들어갈 거리 (예고 길이 w로 앞질러 조준).
static func _aim(a: EnemyAttack, self_pos: Vector2, player: Player, w: float, turn_from: Vector2) -> void:
	a.target_point = player.global_position
	if a.lead_k > 0.0 and not a.is_shoot() and w >= a.lead_min_windup:  # 영웅이 가던 쪽 앞을 겨눈다 (예고 그림도 그 자리, 실제 예고 길이로)
		a.target_point += (player.velocity * w * a.lead_k).limit_length(a.lead_max)
	elif a.shot_lead_k > 0.0 and a.is_shoot():
		a.target_point += SmartMoves.shot_lead(player.velocity, w, self_pos.distance_to(a.target_point), a.data.projectile_speed, a.shot_lead_k, a.shot_lead_max, float(a.get_meta(&"lead_err_deg", 0.0)))
	a.aim_origin = self_pos
	a.walkup_px = clampf(self_pos.distance_to(player.global_position) - a.data.trigger_range, 0.0, a._walkup())
	if a.walkup_px > 0.0 and a.ai:  # 걸어서 시작했으면 한 걸음 더 들어가 친다 (영웅이 예고 끝이 아니라 안쪽에)
		a.walkup_px += a.ai.walkup_depth
	if a.walkup_px <= 0.0:
		a.walkup_px = -a.data.give_ground(self_pos.distance_to(player.global_position))  # 너무 붙었다: 한 걸음 물러나며 벤다 (고침은 BossFrameRead.aim도)
	var to_p := a.target_point - self_pos
	a.aim_dir = to_p.normalized() if to_p.length_squared() > 0.01 else Vector2.DOWN
	if turn_from != Vector2.ZERO:  # 만주 말 돌진: 영웅 쪽으로 chain_turn_max_deg까지만 꺾는다
		var lim := deg_to_rad(a.data.chain_turn_max_deg)
		a.aim_dir = turn_from.rotated(clampf(turn_from.angle_to(a.aim_dir), -lim, lim))
	a.aim_origin += a.aim_dir * a.walkup_px  # 걸어 도착할 자리부터 예고가 뜬다


## 예고(WINDUP) 틱: 몸 따라가기·빠져나가기 회피·늦게 치기 한 박자, 다 차면 land.
static func windup_tick(a: EnemyAttack, delta: float, self_pos: Vector2, player: Player) -> EnemyAttack.Result:
	# 사격·충격파는 예고 중에도 자기 위치를 따라간다 (밀려나도 원이 몸을 따라감, Codex c1b3e34 지적).
	if a.is_shoot() or a.data.kind == EnemyAttackData.Kind.SHOCKWAVE:
		a.aim_origin = self_pos
	if not a.is_shoot():
		a._check_escape(player)
	AttackTrack.tick(a, delta, self_pos, player)  # 따라 겨눔: 끝 lock초에 굳음
	a._timer -= delta
	if a._timer <= 0.0 and a.late_hold > 0.0 and not a._holding and not a._chain_hit and not a.is_shoot():  # 늦게 치기: 고리가 다 찬 채 한 박자 (끝 번쩍임이 한 번 더)
		a._holding = true
		a._timer = a.late_hold
		return EnemyAttack.Result.NONE
	if a._timer <= 0.0 and a.is_shoot() and a.fire_hold.is_valid() and bool(a.fire_hold.call()):
		a._timer = 0.0  # 우두머리 큰 수 예고 동안: 다 찬 채 기다렸다 끝나면 바로 쏜다
		return EnemyAttack.Result.NONE
	if a._timer <= 0.0:
		return land(a, player)
	return EnemyAttack.Result.NONE


## 실제로 칠 때까지 남은 초: 다 찬 뒤 쥐고 있는 한 박자(late_hold)까지. 예고 중이 아니면 INF (맞기 직전의 그림이 일찍 나오지 않게).
static func strike_left(a: EnemyAttack) -> float:
	var waits := a.late_hold > 0.0 and not a._holding and not a._chain_hit and not a.is_shoot()
	return a.windup_left() + (a.late_hold if waits else 0.0)


## 예고가 다 찼다: 치고(사격은 FIRED) 경직으로. 반환 = 이번 타 결과.
static func land(a: EnemyAttack, player: Player) -> EnemyAttack.Result:
	var r := EnemyAttack.Result.FIRED if a.is_shoot() else (EnemyAttack.Result.LAUNCHED if ChargeRun.deferred(a) or BossRun.waits(a, player) else a.strike(player))
	a.last_hit = r == EnemyAttack.Result.HIT
	a._end_windup()
	a.state = EnemyAttack.State.RECOVER
	a._timer = a.data.recovery
	if r != EnemyAttack.Result.HIT and a.data.miss_recovery > 0.0:  # 빗나간 돌진: 크게 미끄러져 빈틈
		a._timer = a.data.miss_recovery
	a._recover_total = a._timer
	a._skip_follow = false
	var by_hit := a.data.follow_if_evaded and r == EnemyAttack.Result.HIT  # 피한 자리 이어 치기는 맞았으면 없음 (어려움 읽는 수)
	if a.data.follow_if_hit and (r != EnemyAttack.Result.HIT or not BossCommit.on()):  # 맞았을 때만 잇는 수 (갈고리 끝 베기), 결정타 끔 = 홑공격
		a._skip_follow = true
		a._timer = maxf(a._timer, a.data.miss_recovery)  # 이어치지 않으면 원래 때릴 틈
		a._recover_total = a._timer
	if a.has_meta(LandingReadAuthor.DONE):  # 피한 뒤 다른 적장이 이미 쳤다: 이어서 셋 없음
		a.remove_meta(LandingReadAuthor.DONE)
		a._skip_follow = true
	if TraitLink.rests(a):  # 중장 성질의 고리: 세 번에 한 번쯤만
		a._skip_follow = true
	FollowShare.settle(a, r, player)  # 섞어서 잇는 수: 몫에 안 들면 이번엔 홑공격
	a.hit_kept_follow = by_hit and not a._skip_follow
	a._skip_follow = a._skip_follow or by_hit
	a._cooldown = a.data.follow_gap if a.data.follow_up and not a._skip_follow else a.data.cooldown
	a._since_strike = 0.0
	if a.basic:
		a.basic.on_strike(a.age)
	if a.data.reuse_after > 0.0:  # 다시 쓰기 기다림 (열쇠는 기술 이름 — 이름 하나에 기다림 하나, 기다림이 있는 수가 칠 때만 적는다)
		a.used_at[BossPatternPicker.key_of(a.data)] = a.age
	a.last_kind = BossPatternPicker.shape_of(a.data)
	a.last_struck = a.data
	if r != EnemyAttack.Result.LAUNCHED:
		a.strikes += 1  # 친 횟수는 BossFrame 쉼이 본다 (달리는 돌진은 닿거나 끝날 때, settle_run)
	return r


## 달리던 돌진이 닿았거나 끝났다 (ChargeRun): 빗나간 셈으로 잡아 둔 회복·이어치기를 결과에 맞춘다. 시계는 예고 끝부터.
static func settle_run(a: EnemyAttack, r: EnemyAttack.Result) -> void:
	if r == EnemyAttack.Result.HIT:
		a.last_hit = true
		a._recover_total = a.data.recovery
		a._timer = maxf(a.data.recovery - a._since_strike, 0.02)
		if a.data.follow_if_evaded:
			a.hit_kept_follow = not a._skip_follow
			a._skip_follow = true
			a._cooldown = maxf(a.data.cooldown - a._since_strike, 0.0)
	a.strikes += 1


## 방금 맞힌 타를 영웅이 늦게 피한 것으로 봐줬다 (LateDodge): 친 적도 제때 피한 것과 같은 회복·이어치기·쉼으로.
static func forgive(e: Enemy) -> void:
	var a := e.attack
	if a.state != EnemyAttack.State.RECOVER:
		return
	a.last_hit = false
	a._evaded = true
	if a.data.miss_recovery > 0.0:
		a._recover_total = a.data.miss_recovery
		a._timer = maxf(a.data.miss_recovery - a._since_strike, 0.02)
	if a.hit_kept_follow:  # 피한 자리 이어치기
		a.hit_kept_follow = false
		a._skip_follow = false
		FollowShare.forgiven(a)
	elif a.data.follow_if_hit:  # 맞았을 때만 잇는 수
		a._skip_follow = true
	a._cooldown = maxf((a.data.follow_gap if a.data.follow_up and not a._skip_follow else a.data.cooldown) - a._since_strike, 0.0)
	CommanderBeat.wait_read(e)
	if a.data.kind == EnemyAttackData.Kind.CHARGE:
		MidCues.on_charge_missed(e)
	BossMomentum.on_strike(e, EnemyAttack.Result.EVADED)
