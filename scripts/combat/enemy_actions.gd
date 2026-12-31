class_name EnemyActions
extends RefCounted
## 적 공격 결과 처리 (enemy.gd가 400줄을 넘지 않게 나눔): 화살 발사, 돌진(빗나가면 더 미끄러짐), 혀로 끌어당기기·밀쳐내기, 남는 장판.


static func on_attack_result(e: Enemy, r: EnemyAttack.Result) -> void:
	if r == EnemyAttack.Result.LAUNCHED:  # 돌진: 몸이 달려가 닿을 때 친다 (대장은 늦게 닿을 때만, BossRun)
		if ChargeRun.deferred(e.attack):
			ChargeRun.launch(e)
		else:
			BossRun.start(e)
		return
	var d := e.attack.data
	var was := StrikeLift.before(e) if r == EnemyAttack.Result.HIT and HurtCue.lift_z > 0 else {}
	EnemyLeap.land(e)  # 솟기·뛰기: 그림자 자리에 몸이 나타나며 내려친다
	SlamWeight.land(e)  # 떨어지던 추가 닿는다: 쿵 (땅 갈라짐·돌먼지·흔들림)
	TellSound.strike(e, d)  # 휘두름·내려침·발사 소리 (E1)
	if PilsalShapeFx.took(e):  # 필살의 새 모양은 치는 그림이 따로 (옛 획이 덮지 않게). 마지막 칼의 당김·흔들림·멈춤은 대장마다 같다
		PilsalCam.boss_strike(e, d)
	elif not BossDebuff.own_art(d):  # 사슬·혀는 제 그림이 있다
		EnemyAttackFx.strike(e)  # 지휘관 휘두름 자취·맞닿음 터짐 (겉모습만, 돌진 전 자리에서)
	else:
		BossGrabView.reach(e)
	TroopHitFx.strike(e)  # 졸개·정예·중장 친 순간 번쩍·먹 호·병종 그림 (겉모습만, 12-17)
	if not was.is_empty():  # 영웅을 맞힌 그림만 어두운 막 위로 (39)
		StrikeLift.up([StrikeLift.after(e, was)])
	if r == EnemyAttack.Result.FIRED:
		fire_arrow(e)
	elif d.kind == EnemyAttackData.Kind.CHARGE:
		var extra := (d.miss_overshoot if r != EnemyAttack.Result.HIT else 0.0) + d.slide_px  # 끝에서 늘 미끄러짐 (경복궁 추장)
		var end := e.attack.charge_end() + e.attack.aim_dir * extra
		if PilsalShapeFx.took(e) and e.has_meta(PilsalShapeFx.RIDE):  # 말 떼와 함께 띠를 따라 (갈로한 필살)
			end = e.get_meta(PilsalShapeFx.RIDE)
			e.remove_meta(PilsalShapeFx.RIDE)
		var stop := charge_stop(e, end) if e.data and e.data.boss_feel else end
		e.attack.last_charge_clipped = stop.distance_to(end) > 1.0  # 벽에 막혔으면 이어 달리는 돌진은 꺾임 제한 없이 다시 겨눈다
		MountStride.note_charge(e, stop, d.charge_time)  # 기마 다리 재생을 돌진 빠르기에 맞추려고 (그림만)
		e._charge_to(stop, d.charge_time)
		BossBinds.raise_walls(e, d)  # 경복궁 막아 두기: 지나간 길 양옆 목책
		if r != EnemyAttack.Result.HIT:
			MidCues.on_charge_missed(e)  # 4군 6진 기마: 되돌아 달리기
	else:
		BossCommit.lunge(e)  # 대장 결정타: 칠 때 몸이 영웅 쪽으로 내딛는다 (부채꼴·찌르기만)
	settle(e, r)


## 친 결과가 정해진 뒤 (돌진은 몸이 닿은 때, ChargeRun): 제어·장판·표시·이어치기 박자.
static func settle(e: Enemy, r: EnemyAttack.Result) -> void:
	var d := e.attack.data
	BossDebuff.on_result(e, r == EnemyAttack.Result.HIT)  # 디버프 기술: 젖은 바닥 깔기·헛나간 그림
	if d.spawn_on_strike:
		plant(e, d)
	if d.curtain_px > 0.0:  # 묵포도도 비 개구리: 먹비 장막
		RainCurtain.spawn(e.get_parent(), RainCurtain.spot_of(e), d.curtain_radius, d.curtain_life)
	if d.wake_stun_mult < 1.0:  # 요동 뿔나팔수: 오라 안 아군 기절을 줄인다
		EnemyAura.wake(e, d.wake_stun_mult)
	if r != EnemyAttack.Result.FIRED:  # 우두머리급이 친 범위의 풀벌레 (한 방 최대 수, CritterSwat)
		CritterSwat.swat(e, e.attack.contains)
	CritterSwat.shake(e)  # 공격마다 몸 둘레 풀벌레 털기 (사격 포함)
	Brace.on_strike(e)  # 버티기 털기(정예·보스 틀)였으면 원래 공격으로
	CommanderBeat.on_result(e, r)  # 적장 피한 자리 이어치기: 영웅 피하기 무적이 끝날 때 떨어지게
	if BossMark.marks_for(e):  # 함께 터질 표시 (화약 단지·불배·화살 비·빠질 길 막기): 이 공격이 칠 때 같이
		BossMark.fire(e)
	if d.patch and e.get_parent():
		for at: Vector2 in patch_spots(e.attack, d, BossBinds.patch_point(e, d)):  # 초충도 늪은 입 앞, 시마즈 돌진은 지나간 줄
			GroundPatch.lay(e.get_parent(), d.patch, at, MetaRef.valid(e.target) as Player, e)
	if r == EnemyAttack.Result.HIT and MetaRef.valid(e.target) is Player:
		control(e, d, MetaRef.valid(e.target) as Player)
	BossPilsalDodge.on_strike(e, r)  # 필살: 잡기 → 붙잡아 던지기 (제어 뒤에 덮어씀), 마지막 칼 → 피하기 판정
	BossMomentum.on_strike(e, r)  # 큰 수를 아슬하게 피함: 기세 칸 (다 차면 짧은 휘청)
	GiantOpening.on_strike(e, d)  # 거인 발 구르기 뒤 빈틈 (받는 피해 배율, 맞든 빗나가든)


## 예고 시작 (enemy.gd): 예고 소리 + 다른 자리에서 함께 터질 표시 (BossMark: 화약 단지·불배).
static func on_windup(e: Enemy) -> void:
	BufferMark.on_windup(e)
	TraitTips.meet(e)  # 재주 적 처음 만남: 이름 + 한 줄 (처음 한 번)
	if e.attack.data.lob:  # 포탄 포물선은 전장 층이 그린다
		ShotTrailLayer.ensure(e)
	if e.has_meta(MidAnswers.BEFORE):  # 바꿔 둔 공격이 예고까지 갔다 (끊기면 원래 공격으로, MidAnswers)
		e.set_meta(MidAnswers.RAN, true)
	if e.attack.data.land_behind and e.has_meta(MidCues.WALL_DIR) and MetaRef.valid(e.target) is Player:  # 영웅 뒤 벽 쪽에 내려앉음 (창 개구리)
		var beh := e.brain.beh if e.brain else null
		var hp := MetaRef.valid(e.target) as Player
		var goal := hp.global_position + (e.get_meta(MidCues.WALL_DIR) as Vector2) * (beh.wall_land_px if beh else 70.0)
		goal = WalkArea.clamp_point(hp.walk_area, goal) if hp.walk_area.size() >= 3 else goal  # 걸을 수 있는 곳 안
		e.set_meta(EnemyLeap.LEAP_GOAL, goal)  # 그림자가 그 자리로 미끄러진다 (EnemyLeap.tick이 예고 자리를 그림자에 맞춤)
		e.attack.target_point = goal
	if e.attack.data.strike_at_self or e.attack.data.aim_frac < 1.0:  # 제 발밑·제 자리와 영웅 사이를 친다 (표시·추·판정·세우기 모두 이 자리)
		var k := 0.0 if e.attack.data.strike_at_self else e.attack.data.aim_frac
		e.attack.target_point = e.global_position.lerp(e.attack.target_point, k)
		e.attack.aim_origin = e.global_position
		e.attack.walkup_px = 0.0
	TellSound.play(e, windup_sound(e.attack.data, e.attack.tell_level))  # 급(졸병·정예·대장)마다 크기·높낮이 (예고 소리 E1). 고른 난이도로 (똑똑함 단계 아님)
	BossPilsalDodge.on_windup(e)  # 필살 마지막 칼: 예고 길이 손잡이 (내닫기 읽기보다 먼저 — 마지막 칼은 읽기가 건너뜀)
	BossFrameRead.aim(e)  # 보스 틀: 내닫기 끝 자리 다시 겨눔·무적 끝에 맞춘 예고 (띠도 그 자리에 깔리게 먼저)
	if BossMark.marks_for(e):
		BossMark.spawn(e)
	EnemyAttackFx.windup(e)  # 지휘관 예고 꾸밈 (군대 벌, 겉모습만)
	BossPresence.on_windup(e)  # 보스 틀 큰 수: 카메라 당김 + 잠깐 느린 시간
	EnemyLeap.start(e)  # 솟기·뛰기면 몸을 숨기고 그림자
	BossDebuff.on_windup(e)  # 디버프 기술: 제 예고 그림 (사슬 돌리기)
	BossBinds.tell(e)  # 경복궁 막아 두기: 벽 설 자리 먹 그림자
	SlamWeight.spawn(e)  # 내려찍기: 하늘에서 떨어지는 쇳덩이 추 (drop_weight 있는 공격만)
	if e.data and e.data.is_boss:
		BossHell.on_windup(e)  # 지옥 반 박자 늦춤·방향 틀기 차례 (지옥만; 예고를 여는 모든 길이 여기를 지난다 — 통합 검토)
		BossFrameRead.late(e)  # 보스 틀: 큰 수 늦게 치기 (데이터 late_hold)
	CommanderBeat.on_windup(e)  # 적장 큰 공격: 늦게 치기 차례 + 둘레 졸병 같은 박자 (CommanderThreatData)
	LateStop.settle(e)  # 지옥 늦춤이 보이게 (예고·몸이 멎음), 대장은 잇달아 늦추지 않게. 정예·중장은 보이기만 (37)
	if e.data and e.data.voice:  # 우두머리 기합: 공격 예고 (4초 간격이라 큰 공격 위주로 들림, VoiceData.gaps)
		e.data.voice.say(e, &"windup")


## 맞은 영웅 제어: 당기기(PULL)·밀치기(push_distance). 버팀(CcGuard) 중 다른 적이면 안 걸린다.
static func control(e: Enemy, d: EnemyAttackData, p: Player) -> void:
	if p.late.fatal():  # 죽는 한 대 (늦은 회피 창): 쓰러질 몸은 밀지도 날리지도 않는다
		return
	if PilsalResult.took(e):  # 필살 마지막 타: 날아감까지 한 곳에서 (12-24)
		return
	p.cc_guard.chained = SoundSlots.binds(d)
	if d.debuff:  # 대장 디버프 (쇠사슬 끌기 등): 한 번에 하나만
		BossDebuff.land(e, d, p)
		return
	var to_me := e.global_position - p.global_position
	var dir := to_me.normalized() if to_me.length_squared() > 0.01 else Vector2.UP
	if d.kind == EnemyAttackData.Kind.PULL and d.pull_distance > 0.0:
		var dist := minf(d.pull_distance, maxf(to_me.length() - e.body_radius - p.body_radius, 0.0))
		if p.apply_control(e, dir * dist, d.pull_time):
			BossPresence.on_control(e, d, p)  # 보스 틀: 멈춤·흔들림·먹 끌린 자국
	elif d.push_distance > 0.0:
		if p.apply_control(e, -dir * d.push_distance, d.pull_time):
			BossPresence.on_control(e, d, p)
			BossBinds.wall_slam(e, d, p)  # 만주 밀어내기: 벽에 꽝 → 묶임
			HeroKnockRun.arm_push(e, d, p)  # 대장 밀치기: 막히면 벽 튕김 (광폭 밀기·털기·셈 밀치기)
	elif HeroKnockRun.try_start(e, d, p):  # 우두머리 강타: 날아감·뜸 (HeroKnockData, 큰 한 방 밀림 대신)
		pass
	elif d.root_time <= 0.0 and d.kind != EnemyAttackData.Kind.PULL and e.attack.is_big_hit():
		big_push(e, p, dir)
	if d.root_time > 0.0:  # 쇠사슬 올가미: 걷기만 멈춤, 내닫기로 풀림
		if p.cc_guard.root(e, d.root_time, Feedback.feel_data().cc_guard_time):
			BossFairGate.on_control(e, d)  # 공정함: 묶인 동안(+쉼) 못 읽는 수 없음 (12-13 공용 고침 2, 밀고 당기기와 같게)


## 큰 한 방 밀림 (영웅 제어 B1, HeroCcFeelData.big_push_px, 0 = 끔): 정예·중간·우두머리의 큰 한 방에 맞으면 적 반대쪽으로.
## 공격에 제 밀치기·끌기·묶기가 있으면 그것만 (부르는 쪽이 거름). 버팀 중이면 안 밀리고, 밀려도 버팀은 안 걸림 (CcGuard.push). 내닫기로 끊긴다.
static func big_push(e: Enemy, p: Player, to_enemy: Vector2) -> bool:
	var c := HeroCcFeelData.get_default()
	if c.big_push_px <= 0.0:
		return false
	return p.cc_guard.push(-to_enemy * c.big_push_px * p.cc_taken_scale(), c.big_push_time)


## 세우는 것들의 밑자리: 영웅 발밑에서 세우는 쪽으로 (spawn_toward_px), 우두머리 발밑까지는 안 감. 그림(BossHitFx.spot)도 이 자리를 쓴다.
static func plant_base(e: Enemy, d: EnemyAttackData) -> Vector2:
	var room := maxf(e.attack.target_point.distance_to(e.global_position) - (e.data.body_radius if e.data else 0.0) * 2.0, 0.0)
	return e.attack.target_point.move_toward(e.global_position, minf(d.spawn_toward_px, room))


## 예고 자리(target_point)에 적을 세운다 (깃발 꽂기). 같은 적이 spawn_cap 이상 살아 있으면 세우지 않는다.
static func plant(e: Enemy, d: EnemyAttackData) -> void:
	var sp := e.get_parent() as EnemySpawner
	if sp == null:
		return
	var n := 0
	for c in sp.get_children():
		if c is Enemy and (c as Enemy).data == d.spawn_on_strike and not (c as Enemy).health.is_dead() and not c.has_meta(EnemyDeathPose.META):  # 떠나는 기마는 자리를 안 차지한다
			n += 1
	var side := e.attack.aim_dir.orthogonal()
	var far := BossFlagFar.frame_for(e, d)  # 군기 멀리 여럿 (12-17 시험): 영웅 발밑 대신 전장 둘레
	var count := maxi(far.flag_count if far else d.spawn_count, 1)
	var cap := count if far else d.spawn_cap  # 멀리 군기는 모두 합쳐 이만큼
	var far_at := PackedVector2Array()
	if far:  # 싸움 자리 둘레 (12-17 '안 보임'), 살아 있는 군기를 뺀 빈 자리에 (12-25). 난이도 배율이 자료를 복사해도 세게 살아 있는 군기로 센다
		var taken := PackedVector2Array(BossFlag.live(e).map(func(w: Enemy) -> Vector2: return w.global_position))
		far_at = BossFlagFar.places(BossFlagFar.fight_center(e), e.global_position, far.flag_far_px, count, taken,
				func(p: Vector2) -> Vector2: return sp.safe_point(p, p, 40.0, 160.0))
		n = taken.size()
		count = far_at.size()
	var base := plant_base(e, d)
	for i in count:  # 여럿이면 예고 자리에서 보스→영웅 방향에 가로로 나란히, 사이 빈틈 spawn_gap (방패벽)
		if n >= cap:
			break
		var at := base + side * (float(i) - (count - 1) * 0.5) * d.spawn_gap
		if d.spawn_arc > 0.0:  # 영웅 뒤를 감싸는 호 (보스 쪽은 빈틈)
			var t := float(i) / maxi(count - 1, 1) - 0.5
			at = base + Vector2.from_angle(e.attack.aim_dir.angle() + deg_to_rad(d.spawn_arc) * t) * d.spawn_gap
		if far:
			at = far_at[i]
		var w := sp.spawn_at(sp.band_scaler.call(d.spawn_on_strike, false) if sp.band_scaler.is_valid() else d.spawn_on_strike,sp.safe_point(at, e.global_position, 60.0, 200.0) if count == 1 and not far else at)
		if w and far:
			BossFlagFar.sturdy(w, far.flag_hp_mult)
		if w:
			PlantHit.on_plant(e, w)  # 솟으며 흙이 튐 (오시와케 방패벽)
			ShieldBlock.planted(w, e, e.attack.aim_dir)  # 세운 방패: 앞면을 영웅 쪽으로 고정 (hold_facing만)
			BossFrame.note_plant(e, w)  # 보스 틀: 세운 것이 살아 있는 동안 막는 상태
			BossPresence.on_plant(e, w)  # 보스 틀: 군기 크게 + 먹 튐
			BossFlag.on_plant(e, w)  # 깃발 A: '깃발을 꺾어라' 알림, 꺾으면 무력화 게이지 깎기
		n += 1
		if d.tip_event != &"":  # 벽이면 처음 한 번 빈틈으로 빠지라고 알린다 (FirstTimeTip)
			FirstTimeTip.notify(d.tip_event)
		if w and d.spawn_on_strike.lifetime > 0.0:
			Lifetime.attach(sp, w, d.spawn_on_strike.lifetime)
		if w and d.spawn_on_strike.break_reels_owner > 0.0:  # 명량 대장기: 부서지면 세운 우두머리가 휘청
			var t := d.spawn_on_strike.break_reels_owner
			var ref: WeakRef = weakref(e)
			w.killed.connect(func(_w: Enemy) -> void:
				var o := ref.get_ref() as Enemy
				if o:  # 우두머리가 먼저 사라졌으면 없음
					BossReel.reel(o, t))


## 돌진 끝을 벽·장애물·전장 끝 앞에서 멈춘다 (보스: 돌진이 벽을 뚫고 지나가지 않게). 길을 CHARGE_STEP px씩 짚는다.
const CHARGE_STEP := 20.0


static func charge_stop(e: Enemy, end: Vector2) -> Vector2:
	var sp := e.get_parent() as EnemySpawner
	if sp == null:
		return end
	var from := e.global_position
	var n := maxi(ceili(from.distance_to(end) / CHARGE_STEP), 1)
	var last := from
	var room := e.body_radius * e.size_mult
	var r := sp.arena_rect.grow(-room) if sp.arena_rect.has_area() else Rect2()
	# 걸을 수 있는 곳(#216)이 있으면 그것이 전장 끝이다 (사각보다 넓은 무대에서 돌진이 제자리에 멈추지 않게): 몸 앞끝까지 안이어야
	var poly := sp.walk_area
	var ahead := (end - from).normalized() * room
	for i in range(1, n + 1):
		var p := from.lerp(end, float(i) / n)
		var outside := (not WalkArea.contains(poly, p) or not WalkArea.contains(poly, p + ahead)) if poly.size() >= 3 				else (r.has_area() and not r.has_point(p))
		if outside or (sp.blocked_check.is_valid() and bool(sp.blocked_check.call(p, room * 0.6))):
			return last
		last = p
	return end


## 화살·조총 탄은 예고 줄 위에서 나고(판정, ShotLine 39) 그림은 무기 끝(맞닿는 프레임의 활·총구)에서 줄로 합류한다. 조총 불꽃은 총구에서 (T2).
static func fire_arrow(e: Enemy) -> void:
	var d := e.attack.data
	var tip := EnemySprite.weapon_tip(e, String(d.anim), e.attack.aim_dir)
	var hero := MetaRef.valid(e.target) as Player
	for dir in SmartMoves.shot_dirs(e.attack):  # 부채 화살이면 마지막 발이 여러 발 (예고 줄도 같은 방향들)
		var a := EnemyArrow.new()
		a.direction = dir
		a.setup(hero, e.global_position, d)
		a.start_on_line(tip)
		a.shooter = e
		a.volley_key = VolleyBeat.key_for(e)
		a.visual_scale = e.data.shot_scale if e.data else 1.0
		a.streak = ShotTrailData.streak_of(e, d)
		if d.stick_on_miss and hero:  # 쏠 때 영웅 자리에서 꽂힌다
			a.stick_at = a.global_position.distance_to(hero.global_position)
		e.get_parent().add_child(a)
	if d.fire_vfx:
		Feedback.vfx_burst(d.fire_vfx, tip, e.attack.aim_dir)
	if d.smoke_vfx:  # 흰 화약 연기 (일제 사격이면 횡대 앞 연기 줄)
		Feedback.vfx_burst(d.smoke_vfx, tip, e.attack.aim_dir)


## 공격 소리: 데이터에 적힌 것, 없으면 종류별 기본값 (EnemyAIData.attack_sfx).
static func sfx_for(d: EnemyAttackData, windup: bool) -> StringName:
	var own := d.windup_sfx if windup else d.strike_sfx
	if own != &"":
		return own
	var pair: Array = Enemy.ai_data().attack_sfx.get(int(d.kind), [])
	return pair[0 if windup else 1] if pair.size() == 2 else &""


## 그 난이도의 예고 소리: 지옥(바닥 예고 없음)은 공격에 따로 정한 것(총 장전 등)만 나고 나머지는 소리 없이 (사용자 37 "예고 소리 빼").
static func windup_sound(d: EnemyAttackData, level: int) -> StringName:
	var ts := TellShowData.get_default()
	var kind := ts.windup_sfx_for(d, level)
	if kind != &"" or (d.windup_sfx == &"" and ts.no_floor(level)):
		return kind
	return sfx_for(d, true)


## 대형의 겨눔: 여럿을 대신해 한 번, 졸병 크기로.
static func play_windup(a: EnemyAttack) -> void:
	var k := windup_sound(a.data, a.tell_level)
	if k != &"" and Feedback.instance:
		Feedback.instance.play(k, 0.06)


## 치는 소리. volley = 대형의 일제 사격 (대형 밖 철포병은 예전 그대로): 같은 소리를 VolleyFeelData.sfx_gap 안에 한 번만 (8발이 한 묶음).
static func play_sfx(d: EnemyAttackData, volley: bool = false) -> void:
	var k := sfx_for(d, false)
	if k != &"" and Feedback.instance:
		Feedback.instance.play(k, VolleyFeelData.default().sfx_gap if volley else 0.06)  # 일제 사격은 한 묶음 소리


## 장판 자리 (순수): patch_trail > 0이면 예고 줄(aim_origin → aim_dir × length)을 그 수로 나눈 가운데마다, 아니면 한 자리 그대로.
static func patch_spots(a: EnemyAttack, d: EnemyAttackData, one: Vector2) -> Array[Vector2]:
	var out: Array[Vector2] = []
	if d.patch_trail <= 0 or a.aim_dir.length_squared() < 0.01:
		out.append(one)
		return out
	for i in d.patch_trail:
		out.append(a.aim_origin + a.aim_dir * d.length * (float(i) + 0.5) / float(d.patch_trail))
	return out
