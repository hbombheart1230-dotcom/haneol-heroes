class_name PilsalHookAnswer
extends RefCounted
## 필살 답 HOOK (구루시마 '사슬 끊기', 12-17 사용자: "피하기만 했는데 기꺾?" → 영웅이 우두머리에게 무언가를 해야 기꺾).
## 기 모으는 동안 hook_at초에 구루시마가 뱃전 갈고리를 영웅 옆 land_px 갑판에 던진다 (hook_flight초 날아감) — 갈고리가 갑판을 물고 사슬이 팽팽.
## 영웅 바로 곁이면 자동 평타로 저절로 끊겨 답이 안 됨 (12-17 영상) → 옆으로 떨어뜨려 걸어가 쳐야 한다.
## 사슬(답 물체, PilsalAnswerData.target)을 쳐 끊으면 배가 기울어 기세를 꺾었다 + 그로기 (BossPilsalAnswer.tick: 남은 답 0).
## 끊지 못하면 어디로 비켜 가도 마지막 타는 온 갑판을 덮어 반드시 맞는다 (12-17 사용자: 걸어 나가 피하는 답은 없음 — 피하기 예외는 와키 하나).
## 그림은 구루시마 것만 (PilsalChainView: Codex image_gen 쇠사슬·갈고리·끊김·물보라), 영웅·다른 효과를 빌려 쓰지 않는다.

const STATE := &"pilsal_hook_state"  # 0 아직 안 던짐·날아감 · 1 갑판을 물음 (사슬)
const HOOK_AT := &"pilsal_hook_at"
const LAND_AT := &"pilsal_hook_land_at"
const AIM := &"pilsal_hook_aim"
const VIEW := &"pilsal_hook_view"
const PUSH := &"pilsal_hook_push"  # 던질 때 본 밀 쪽 (큰 밀기가 있을 때, PilsalPushPlan)
const SPOT := &"pilsal_hook_spot"  # 지금 칠 자리 (끊긴 자리)
const SLIDE := 1600.0  # 칠 자리가 사슬을 따라 미끄러지는 빠르기 (px/초)
const BITTEN := 1


static func is_hook(d: PilsalAnswerData) -> bool:
	return d != null and d.kind == PilsalAnswerData.Kind.HOOK


static func on(e: Enemy) -> bool:
	return e.has_meta(STATE)


## 갈고리가 갑판을 물었나.
static func bitten(e: Enemy) -> bool:
	return int(e.get_meta(STATE, 0)) == BITTEN


## 답 창 열림 (BossPilsalAnswer.start).
static func start(e: Enemy, d: PilsalAnswerData) -> void:
	e.set_meta(STATE, 0)
	e.set_meta(HOOK_AT, EnemyAttack.now_sec() + d.hook_at)
	e.remove_meta(AIM)
	e.remove_meta(LAND_AT)


## 순수: 갈고리 떨어질 자리 — 영웅에게서 우두머리→영웅 줄의 옆으로 px (side = 1 오른쪽 · -1 왼쪽).
static func land_point(boss: Vector2, hero: Vector2, px: float, side: float, angle_deg: float = 90.0) -> Vector2:
	var dir := (hero - boss).normalized() if hero.distance_squared_to(boss) > 1.0 else Vector2.DOWN
	return hero + dir.rotated(-deg_to_rad(angle_deg) * signf(side)) * px


## 순수: 사슬 끊을 자리 — 갈고리에서 우두머리 쪽으로 frac (영웅 가까이, 거인 몸 밖).
static func strike_point(boss: Vector2, aim: Vector2, frac: float) -> Vector2:
	return aim.lerp(boss, frac)


## 순수: 사슬에서 영웅에게 가장 가까운 칠 자리 — 갈고리 쪽 frac부터 대장에게서 keep px 떨어진 데까지.
static func nearest(boss: Vector2, aim: Vector2, frac: float, keep: float, hero: Vector2) -> Vector2:
	var a := strike_point(boss, aim, frac)
	var far := boss.distance_to(aim)
	if keep <= 0.0 or boss.distance_to(a) <= keep:
		return a
	return Geometry2D.get_closest_point_to_segment(hero, a, boss + (aim - boss) / far * keep)


## 칠 자리를 영웅 곁으로 (매 틱, 사슬이 박힌 동안).
static func _slide(e: Enemy, d: PilsalAnswerData, p: Player) -> void:
	for w: Variant in e.get_meta(BossPilsalAnswer.TARGETS, []):
		if is_instance_valid(w) and not (w as Enemy).health.is_dead():
			if d.chain_slide_px > 0.0:
				var to := nearest(mouth(e), e.get_meta(AIM), d.chain_frac, d.chain_slide_px, p.global_position)
				(w as Enemy).global_position = (w as Enemy).global_position.move_toward(to, SLIDE * e.get_physics_process_delta_time())
			e.set_meta(SPOT, (w as Enemy).global_position)


## 남은 답: 사슬이 서 있으면 산 사슬 수, 아니면 1 (아직 안 물었음).
static func left(e: Enemy, alive: int) -> int:
	return alive if int(e.get_meta(STATE, 0)) == BITTEN else 1


static func mouth(e: Enemy) -> Vector2:
	return e.global_position + Vector2(0, -e.body_radius * EnemySprite.look(e) * 0.35)


## 매 틱 (BossPilsalAnswer.tick).
static func tick(e: Enemy) -> void:
	if not on(e):
		return
	var d := BossPilsalAnswer.data_of(e)
	var p := MetaRef.valid(e.target) as Player
	if d == null or p == null:
		return
	var now := EnemyAttack.now_sec()
	if bitten(e):
		_slide(e, d, p)
	if not e.has_meta(AIM) and now >= float(e.get_meta(HOOK_AT, INF)):  # 던짐
		var n := int(e.get_meta(BossPilsalAnswer.OK, 0)) + int(e.get_meta(BossPilsalAnswer.FAIL, 0))
		var aim := _aim_point(e, p, d, 1.0 if n % 2 == 0 else -1.0)
		e.set_meta(AIM, aim)
		e.set_meta(LAND_AT, now + d.hook_flight)
		var v := PilsalChainView.make(e, aim, d.hook_flight)
		if v:
			e.set_meta(VIEW, v)
		if Feedback.instance:
			Feedback.instance.play(&"tell_pull", 0.0, 0.85)
	elif e.has_meta(LAND_AT) and now >= float(e.get_meta(LAND_AT)):  # 떨어짐
		e.remove_meta(LAND_AT)
		var aim: Vector2 = e.get_meta(AIM)
		var v := _view(e)
		e.set_meta(STATE, BITTEN)
		var sp := e.get_parent() as EnemySpawner
		var w := sp.spawn_at(d.target, strike_point(mouth(e), aim, d.chain_frac)) if sp and d.target else null
		if w:
			w.add_to_group(BossPilsalAnswer.GROUP)
			PilsalChainGauge.attach(w, d, p)  # 체력이 아니라 치는 시간 (12-22)
			var list: Array[Enemy] = [w]
			e.set_meta(BossPilsalAnswer.TARGETS, list)
		PilsalAnswerText.top_text(e, d, 1, float(e.get_meta(BossPilsalAnswer.UNTIL, now)) - now)  # 안내는 칠 것이 생긴 지금부터
		if v:
			v.bite(w)
		if Feedback.instance:
			Feedback.instance.play(&"mat_blade", 0.0, 0.7)  # 쇠 갈고리가 갑판에 박힘


## 갈고리 자리: 큰 밀기가 있으면 영웅을 온전히 밀 수 있는 자리 (갑판 한쪽 끝, PilsalPushPlan), 없으면 예전 고정 각. 늘 화면 안 갑판.
static func _aim_point(e: Enemy, p: Player, d: PilsalAnswerData, side: float) -> Vector2:
	var view := PilsalAnswerSpots.view_rect()
	if d.hindrance and d.hindrance.blast_px > 0.0:
		var best := PilsalPushPlan.plan_far(p.global_position, d.land_px, d.hindrance.blast_total(), d.chain_frac, view, PilsalPushPlan.space_of(e, p), d.hook_gap)
		if not best.is_empty():
			e.set_meta(PUSH, best["dir"])
			return best["aim"]
	return PilsalAnswerSpots.clamp_into(land_point(mouth(e), p.global_position, d.land_px, side, d.land_angle), view)


## 사슬이 끊겼다 (BossPilsalAnswer.tick 성공 직전): 끊김·물보라 그림.
static func snapped(e: Enemy) -> void:
	var v := _view(e)
	var at := e.get_meta(AIM, e.global_position) as Vector2
	if v:
		v.snap(e.get_meta(SPOT) if e.has_meta(SPOT) else strike_point(mouth(e), at, BossPilsalAnswer.data_of(e).chain_frac if BossPilsalAnswer.data_of(e) else 0.3))
		e.remove_meta(VIEW)  # 그림은 제 손으로 걷힌다
	if Feedback.instance:
		Feedback.instance.play(&"e_heavy", 0.0, 0.7)
		Feedback.instance.play(&"mat_water", 0.0, 0.8)
		Feedback.instance.add_trauma(Feedback.instance.feel.poise_trauma)


static func _view(e: Enemy) -> PilsalChainView:
	return MetaRef.live(e, VIEW) as PilsalChainView


static func clear(e: Enemy) -> void:
	var v := _view(e)
	if v:
		v.release()
	for k in [STATE, HOOK_AT, LAND_AT, AIM, VIEW, PUSH, SPOT]:
		e.remove_meta(k)
