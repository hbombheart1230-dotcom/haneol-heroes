class_name EnemyArt
extends RefCounted
## 적 임시 그래픽: 수묵풍 실루엣 + 인주 빛 예고 영역. 정식 그래픽 교체 시 이 파일만 바꾼다.
## 종류는 data.id로 구분: chaser(창), archer(활), heavy(두꺼운 갑옷). 보스(is_boss)는 모두 투구·대검·금빛.


## 발밑 공용 그림자를 그리는가. 분신 가짜는 없다 (진짜를 가려낼 단서). 목책은 제 그림에 그림자가 있다 (12-29, 둘이 겹쳐 떠 보였다).
static func casts_foot_shadow(e: Enemy) -> bool:
	return not EnemyClones.is_decoy(e) and not (e.data and e.data.id == PalisadeArt.ENEMY_ID)


static func draw(e: Enemy) -> void:
	if EnemyLeap.is_hidden(e):  # 솟기·뛰기로 숨은 몸: 예고만 (그림자는 EnemyLeap이 그림)
		_telegraph(e)
		return
	EnemyAura.draw(e)  # 먹물 장판은 맨 아래
	BossInk.draw_ring(e, Vector2(0, e.body_radius * 0.7 + FixedGiant.sink(e)), e.body_radius * EnemySprite.look(e) * Feedback.feel_data().enemy_shadow_scale)  # 우두머리 먹 고리: 예고 채움 아래
	_telegraph(e)
	var r := e.body_radius
	var id: StringName = e.data.id if e.data else &"chaser"
	if e.data and e.data.is_boss:
		id = &"boss"
	var seed := float(e.get_instance_id() % 97)
	var feel := Feedback.feel_data()  # 큰 적일수록 넓고 진한 먹 그림자 (무게감)
	var rr := r * EnemySprite.look(e)  # 그림자는 그림 크기를 따라 (크기 기준표)
	var big := clampf((rr - 18.0) / maxf(feel.enemy_shadow_big_radius - 18.0, 1.0), 0.0, 1.0)
	var boss := e.data != null and e.data.is_boss  # 우두머리는 더 크고 진하게
	if casts_foot_shadow(e):
		var air := AirLook.shadow(e)  # 뜬 몸: 그림자는 땅에 남아 작고 옅게
		if RisingRockFx.raised(e) > 0.0:
			air.y *= 0.2  # 바위에 올라선 몸: 그림자가 받치는 바위를 시커멓게 덮었다 (33)
		Ink.weight_shadow(e, Vector2(0, r * 0.7 + FixedGiant.sink(e) - GwSlabRide.surface(e)), rr * feel.enemy_shadow_scale * (feel.boss_shadow_scale if boss else 1.0) * air.x * JumpLook.shadow(e.air_k).x,
			JumpLook.ink(e, minf(lerpf(feel.enemy_shadow_alpha, feel.enemy_shadow_alpha_big, big) * (feel.boss_shadow_alpha if boss else 1.0), 0.9)) * air.y, Transform2D.IDENTITY, boss)
	if e.sprite:
		return  # 몸은 구워진 스프라이트가 그린다
	var body := Color(1, 1, 1) if e.flash_left() > 0.0 else Ink.INK
	var to_target := Vector2.DOWN
	if e.target and is_instance_valid(e.target):
		var d := e.target.global_position - e.global_position
		if d.length_squared() > 1.0:
			to_target = d.normalized()
	if e.data and e.data.aura and e.data.move_speed <= 0.0:  # 깃발 (서 있기만 하는 적): 왜군 노보리 — FlagArt (메인 12-10 붓 그림, 12-15 우두머리 깃발처럼)
		FlagArt.draw(e, r)
		return
	match id:
		&"pilsal_chain":  # 구루시마 필살 답 사슬: 그림은 PilsalChainView (여기선 아무것도 안 그림)
			pass
		&"pilsal_ice_seal":  # 모용희 필살 답: 얼음 燕 도장 (PilsalSealArt, Codex image_gen 그림)
			PilsalSealArt.draw(e, r)
		&"pilsal_powder_keg":  # 소다 필살 답: 화약통 (PilsalKegArt, Codex image_gen 그림)
			PilsalKegArt.draw(e, r)
		&"gyeongbok_palisade":  # 목책: 그림은 PalisadeArt (두 겹 통나무 목책, 솟고 가라앉음, 그리기 호출 하나).
			# 예전 여기서 그리던 먹 쪽 가는 말뚝 셋은 어두운 궁 바닥에 묻혔다 (사용자 2026-12-04 "아예 안 보임")
			if not e.has_meta(PalisadeArt.NAME):
				e.set_meta(PalisadeArt.NAME, true)
				PalisadeArt.ensure.call_deferred(e)  # 그리는 중엔 자식을 달지 않는다
		&"silla_boss_shield":  # 왜 장수 큰 나무 방패 (보스 앞 방패벽): 그림은 BossShieldArt (땅에서 솟아 선다, 12-24)
			if not e.has_meta(BossShieldArt.NAME):
				e.set_meta(BossShieldArt.NAME, true)
				BossShieldArt.ensure.call_deferred(e)  # 그리는 중엔 자식을 달지 않는다
		&"noryang_burning_plank":  # 불붙은 널판 (노량 시마즈 막기): 붓 획 그림 둘 + 번진 불씨 둘 (빨강 아님 — 붉은 인주는 예고 전용)
			var wood := Color(1, 1, 1) if e.flash_left() > 0.0 else e.data.color.lerp(Ink.INK, 0.35)
			_brush(e, InkPaint.STREAK, Vector2(-r * 1.0, -r * 0.1), Vector2(r * 1.0, -r * 0.95), r * 0.55, wood)
			_brush(e, InkPaint.STREAK, Vector2(r * 1.0, r * 0.35), Vector2(-r * 0.9, -r * 0.15), r * 0.5, wood)
			_brush(e, InkPaint.WASH, Vector2(r * 0.15, -r * 1.05), Vector2(r * 0.6, -r * 1.05), r * 0.45, Color(1.0, 0.62, 0.25, 0.85))
			_brush(e, InkPaint.WASH, Vector2(-r * 0.6, -r * 0.4), Vector2(-r * 0.25, -r * 0.4), r * 0.35, Color(1.0, 0.72, 0.35, 0.75))
		&"archer":
			Ink.blob(e, Vector2(0, -r * 0.3), r * 0.85, body, seed, 0.2, 1.1)
			var bow := Vector2(0, -r * 0.4) + to_target * r * 0.9
			e.draw_arc(bow, r * 0.8, to_target.angle() - 1.2, to_target.angle() + 1.2, 12, Ink.INK, 3.0)
			e.draw_circle(Vector2(0, -r * 1.25), r * 0.35, Color(0.35, 0.55, 0.3))  # 초록 두건
		&"heavy":
			Ink.blob(e, Vector2(0, -r * 0.3), r, body, seed, 0.08, 1.0)
			for k in 3:  # 갑옷 미늘
				var y := -r * 0.6 + k * r * 0.4
				e.draw_line(Vector2(-r * 0.7, y), Vector2(r * 0.7, y), Color(0.55, 0.45, 0.65), 4.0)
			e.draw_circle(Vector2(0, -r * 1.2), r * 0.4, Color(0.4, 0.3, 0.5))
		&"boss":
			Ink.blob(e, Vector2(0, -r * 0.3), r * 1.05, body, seed, 0.1, 1.1)
			Ink.ring(e, Vector2(0, -r * 0.3), r * 0.9, 6.0, Ink.GOLD, 1.0, seed)
			e.draw_circle(Vector2(0, -r * 1.3), r * 0.42, Ink.GOLD)  # 투구
			Ink.stroke(e, Vector2(0, -r * 1.75), Vector2(0, -r * 1.25), 8.0, Ink.SEAL)  # 투구 술
			var blade := to_target * r * 2.0
			Ink.stroke(e, to_target * r * 0.4, blade, 12.0, Ink.INK)
			e.draw_line(to_target * r * 0.6, blade, Color(0.85, 0.85, 0.8), 3.0)
		_:  # chaser: 창병
			Ink.blob(e, Vector2(0, -r * 0.3), r * 0.9, body, seed, 0.18, 1.1)
			e.draw_circle(Vector2(0, -r * 1.2), r * 0.32, Ink.SEAL)  # 붉은 두건
			Ink.stroke(e, -to_target * r * 0.6, to_target * r * 1.5, 4.0, Color(0.35, 0.25, 0.15))


## 공격 직후 경직(빈틈): 머리 위 흰 먹 소용돌이 (이때 치면 더 아프다).
static func _opening(e: Enemy) -> void:
	var a := e.attack
	if a == null or a.state != EnemyAttack.State.RECOVER:
		return
	var top := Vector2(0, -e.body_radius * 2.4)
	var spin := -Time.get_ticks_msec() * 0.006
	InkPaint.arc(e, top, e.body_radius * 0.55, spin, spin + PI * 1.5, 8.0, Color(Ink.INK, 0.55), 7)  # 붓 소용돌이: 먹 밑 + 흰 획
	InkPaint.arc(e, top, e.body_radius * 0.55, spin, spin + PI * 1.5, 5.0, Color(Ink.PAPER, 0.95), 7)


## 예고 그리는 부분: 채움(바닥, 적 노드)과 테두리(기술 효과 위 층, TelegraphRim). 색 규칙 B (사용자 2026-11-24).
const FILL := 1
const RIM := 2


## 예고 영역: 인주 빛으로 차오르고 먹선 테두리. 테두리는 TelegraphRim이 있으면 그쪽(기술 효과 위)에서 그린다.
static func _telegraph(e: Enemy) -> void:
	_opening(e)
	if not e.has_node(^"TelegraphRim"):
		telegraph_part(e, e, FILL | RIM)
	elif not fill_on_top(e):  # 영웅 가까운 예고의 채움은 TelegraphRim 밑 층이 그린다
		telegraph_part(e, e, FILL)


## 이 적의 예고 채움을 영웅·효과 위 층에 그리나: 영웅이 적 또는 예고 과녁에서 tell_near_top_px 안.
static func fill_on_top(e: Enemy) -> bool:
	var px := Enemy.ai_data().tell_near_top_px
	var a := e.attack
	if ChargeRun.running(e):  # 달리는 몸에 그리면 띠가 끌려간다 (TelegraphRim._pin)
		return true
	if px <= 0.0 or not telling(e):
		return false
	var p := MetaRef.valid(e.target) as Node2D
	if p == null:
		return false
	return p.global_position.distance_to(e.global_position) <= px or p.global_position.distance_to(a.target_point) <= px


## 예고 그림이 떠 있나: 예고 중이거나, 돌진 몸이 아직 달리는 중 (맞을 수 있는 동안 띠가 남는다, ChargeRun).
static func telling(e: Enemy) -> bool:
	return e.attack != null and (e.attack.state == EnemyAttack.State.WINDUP or ChargeRun.running(e))


## 예고 한 부분을 c(적과 같은 좌표계)에 그린다. part = FILL·RIM 비트.
static func telegraph_part(e: Enemy, c: CanvasItem, part: int) -> void:
	var a := e.attack
	if not telling(e) or EnemyLeap.tell_hidden(e):  # 땅굴이 따라가는 동안은 자취만 (LeapFeelData)
		return
	if PilsalThreat.hides_tell(a):  # 답 못 한 '반드시 맞는' 마지막 칼: 피할 영역 대신 어둠·정적 (PilsalThreat, 메인 12-17)
		return
	var ts_k := BossHell.turn_stamp_scale(e) if part & RIM != 0 else 0.0
	if ts_k > 0.0:  # 지옥 방향 틀기: 몸 앞 새 방향에 짧은 도장 — 바닥 예고가 아니라 '돌아섰다' 몸짓 신호라 바닥 없는 판에도 (메인 12-05 '나')
		var tip := e.to_local(e.global_position + a.aim_dir * BossHell.turn_stamp_ahead(e))
		TelegraphPaint.turn_stamp(c, tip, ts_k, (tip - e.to_local(e.global_position)).normalized(), BossHell.turn_stamp_ahead(e) * 0.6, BossHell.turn_stamp_alpha(e))
	var ts := TellShowData.get_default()
	var runs := ChargeRun.running(e)
	if not ts.floor_visible(a, a.tell_level) and not (runs and not ts.no_floor(a.tell_level)) and not Whiteout.keeps_tell(a) and not BossDebuff.keeps_tell(a):  # 난이도별 예고 보이기 (가·다, 기본은 늘 보임)
		if part & RIM != 0 and ts.no_floor(a.tell_level) and ts.slam_mark:
			var tracked := LockCue.lock_of(a.data) > 0.0
			if EnemyLeap.jumping(e) and not (EnemyLeap.hell_told(e) and LockCue.crowded(e)):  # 뛰는 몸: 땅 그림자 하나로 말한다 (굳는 순간 짙고 커짐). 무리에 가려질 때만 굳은 뒤 획도
				return
			if tracked or (a.data.kind == EnemyAttackData.Kind.SLAM and a.data.radius > 0.0):  # ④ 떨어질 자리 작은 표시 (반지름 0 = 부르기, 떨어지는 것 없음). 따라오는 공격은 띠도: 굳는 순간 조여든다 (LockCue)
				_slam_mark(c, e.to_local(LockCue.spot(a) if tracked else a.target_point), ts.slam_mark_radius, LockCue.dot_scale(LockCue.since(e)) if tracked else lerpf(LockCue.LOOSE, 1.0, a.windup_ratio()), a.windup_ratio())
		return
	var k := 1.0 if runs else a.windup_ratio()
	# 공통 예고 규칙: 채움이 진해지고 (fill), 테두리는 처음부터 (edge), 맞기 직전엔 번쩍. 그림새는 TelegraphStyleData (TelegraphPaint).
	var flash := not runs and a.is_flashing(Enemy.ai_data().strike_flash_time) or BossHell.turn_flashing(e) or AttackTrack.flashing(a)  # 지옥 방향 틀기: 꺾인 순간 한 번
	var do_fill := part & FILL != 0
	var do_rim := part & RIM != 0
	var origin := (c as Node2D).to_local(a.aim_origin)
	TelegraphPaint.owner(a.data.has_meta(CommanderKit.BIG), CommanderKit.tier_of(e))  # 적장: 큰 공격 굵은 획 + 등급 색 테
	_tell_shape(e, c, a, origin, k, flash, do_fill, do_rim)
	TelegraphPaint.owner(false, 0)


static func _tell_shape(e: Enemy, c: CanvasItem, a: EnemyAttack, origin: Vector2, k: float, flash: bool, do_fill: bool, do_rim: bool) -> void:
	match a.data.kind:
		EnemyAttackData.Kind.SHOOT:  # 조준선 자체가 테두리
			if do_rim and not RangedTelegraphLayer.claim(e):  # 전장 한 층이 모아 그린다 (InkBatch)
				RangedTelegraph.draw(e, c, k, flash)
		EnemyAttackData.Kind.CONE:
			TelegraphPaint.cone(c, origin, a.aim_dir.angle(), deg_to_rad(a.data.angle_degrees * 0.5), a.data.radius, k, flash, do_fill, do_rim)
		EnemyAttackData.Kind.CHARGE, EnemyAttackData.Kind.PULL, EnemyAttackData.Kind.THRUST:
			if a.data.kind == EnemyAttackData.Kind.THRUST and a.data.band_tilt_deg != 0.0:  # 비스듬한 띠 (29)
				for ax: Array in a.data.strips(origin, a.aim_dir):
					TelegraphPaint.band(c, ax[0], ax[1], a.data.tilt_dir(a.aim_dir).orthogonal() * float(ax[2]) * 0.5, k, flash, do_fill, do_rim)
				return
			var d := a.aim_dir
			TelegraphPaint.band(c, origin - d * a.data.back_px(), origin + d * a.data.length, d.orthogonal() * a.data.width * 0.5,
				k, flash, do_fill, do_rim, true, not flash and TelegraphOverlap.quiet(e))  # 겹친 졸병 띠는 하나만 채움
		EnemyAttackData.Kind.SHOCKWAVE:
			if a.data.ring_inner > 0.0:  # 속 빈 고리 (안쪽은 안전, 칼바람 쓸기)
				TelegraphRing.ring(c, origin, a.data.ring_inner, a.data.radius, k, flash, do_fill, do_rim, 3.0)
			else:
				TelegraphPaint.circle(c, origin, a.data.radius, k, flash, do_fill, do_rim, 3.0)
		_:  # SLAM: 플레이어 자리
			TelegraphPaint.circle(c, e.to_local(a.target_point), a.data.radius, k, flash, do_fill, do_rim, 4.0, a.data.drop_weight == null)


## ④ 가: 영웅 자리에 떨어지는 공격의 떨어질 자리 — 짧은 붓 획 넷이 가운데로 조여든다 (12-30 사용자 '올챙이 알 같은 동그라미': 원판·점·테를 뺌).
## 한지빛 가는 획 + 가는 먹 테: 먹 획은 어두운 몸이 몰린 데와 어두운 바닥에서 묻혔다 (빨강 아님). open = 벌어진 몫 (LockCue.dot_scale), 굳는 순간 딱 모인다. 가운데로 갈수록 끝이 빠지는 획. 한 그림이라 묶음 하나.
static func _slam_mark(c: CanvasItem, at: Vector2, r: float, open: float, k: float) -> void:
	var ts := TellShowData.get_default()
	var near := r * ts.slam_mark_gap * open  # 획의 뾰족한 끝이 모이는 자리
	var far := near + r * ts.slam_mark_stroke
	for edge in [true, false]:
		var col := Color(0.08, 0.07, 0.08, 0.7 + 0.25 * k) if edge else Color(0.97, 0.93, 0.82, 0.75 + 0.25 * k)
		for i in 4:
			var way := Vector2.from_angle(TAU * (i + 0.5) / 4.0 + 0.12) * Vector2(1.0, 0.75)  # 땅에 누운 듯 납작하게
			InkPaint.along(c, InkPaint.STROKE, at + way * far, at + way * near, r * ts.slam_mark_thick * (1.5 if edge else 1.0), col, 0.08 if edge else 0.0)


## 붓 그림 한 장을 a→b로 늘여 그린다 (기본 도형 대신, 불붙은 널판).
static func _brush(e: Enemy, tex: Texture2D, a: Vector2, b: Vector2, thick: float, c: Color) -> void:
	var d := b - a
	e.draw_set_transform(a, d.angle(), Vector2.ONE)
	e.draw_texture_rect(tex, Rect2(0.0, -thick * 0.5, d.length(), thick), false, c)
	e.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
