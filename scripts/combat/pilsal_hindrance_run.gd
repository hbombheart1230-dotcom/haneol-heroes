class_name PilsalHindranceRun
extends RefCounted
## 필살 원소 길막기를 몸에 건다 (PilsalHindranceData · 박자 PilsalHindrance · 영웅 쪽 HeroHinder).
## BossPilsalAnswer가 큰 필살 답 창을 열 때 start, 매 틱 tick, 창이 닫히거나 사슬이 끝나면 clear.
## 영웅 값은 돌풍 동안 매 틱 다시 걸어 이어지고, 다시 걸 이가 없으면 HeroHinder.hold초 뒤 저절로 풀린다
## (대장이 쓰러지거나 구역이 넘어가 tick이 멈춰도 값이 남지 않음). 그림(PilsalTyphoonView)도 갱신이 끊기면 스스로 걷힌다.

const OPEN := &"pilsal_hinder_open"
const VIEW := &"pilsal_hinder_view"
const GUST := &"pilsal_hinder_gust"
const BLASTED := &"pilsal_hinder_blast"  # 이번 창에 큰 밀기를 걸었다 (민 쪽)
const ROOM := &"pilsal_hinder_room"  # 그때 밀 수 있던 거리 (기록·재기)


static func data(e: Enemy) -> PilsalHindranceData:
	var d := BossPilsalAnswer.data_of(e)
	return d.hindrance if d else null


## 큰 필살 답 창 열림. 길막기가 없는 대장은 아무것도 하지 않는다.
static func start(e: Enemy) -> void:
	if data(e) == null:
		return
	e.set_meta(OPEN, EnemyAttack.now_sec())
	e.set_meta(GUST, -1)


static func on(e: Enemy) -> bool:
	return e != null and is_instance_valid(e) and e.has_meta(OPEN)


static func tick(e: Enemy) -> void:
	if not on(e):
		return
	var h := data(e)
	var p := MetaRef.valid(e.target) as Player
	if h == null or p == null or p.is_dead() or not BossPilsalAnswer.answering(e):
		clear(e)
		return
	_blast(e, h, p)
	var t := EnemyAttack.now_sec() - float(e.get_meta(OPEN))
	var ph := PilsalHindrance.phase(h, t)
	var g: Variant = guard_point(e)
	if ph == PilsalHindrance.Phase.NONE or g == null:
		return
	var dash_dir := p._dash_dir if p._since_dash_start <= t else Vector2.ZERO  # 이번 창에 내닫은 쪽만
	var dir := PilsalHindrance.wind_dir(h, g, p.global_position, dash_dir, e.difficulty_mode)  # 고른 난이도 (똑똑함 단계 difficulty_level은 보통에서도 1 이상일 수 있음)
	if ph == PilsalHindrance.Phase.BLAST and e.has_meta(BLASTED):
		dir = e.get_meta(BLASTED)
	var v := _view(e)
	if v == null:
		v = PilsalTyphoonView.make(e, h)
		if v:
			e.set_meta(VIEW, v)
	if v:
		v.feed(ph, dir, g, p.global_position)
	var gi := PilsalHindrance.gust_index(h, t)
	if gi != int(e.get_meta(GUST, -1)):
		e.set_meta(GUST, gi)
		if gi >= 0 and h.gust_sfx != &"" and Feedback.instance:
			Feedback.instance.play(h.gust_sfx, 0.0, 0.6)
	if ph == PilsalHindrance.Phase.GUST:
		p.hinder.hold(dir * h.push_px, h.block_walk, h.dash_k, h.hold, Vector2(h.lean_deg, h.lean_time))


## 큰 밀기: 갈고리가 갑판에 박히는 틱에 한 번, 사슬 반대쪽 넓은 데로 (내닫는 중이면 내닫기가 끝나는 때 — HeroBlast).
static func _blast(e: Enemy, h: PilsalHindranceData, p: Player) -> void:
	if h.blast_px <= 0.0 or e.has_meta(BLASTED) or not PilsalHookAnswer.bitten(e):
		return
	var g: Variant = guard_point(e)
	if g == null:
		return
	var now := _aim_push(e, h, p)
	var dir: Vector2 = now[0]
	var er: WeakRef = weakref(e)
	var pr: WeakRef = weakref(p)
	var again := func() -> Array:  # 내닫기 뒤에 시작하면 그 자리에서 다시
		var be := er.get_ref() as Enemy
		var hp := pr.get_ref() as Player
		return _aim_push(be, h, hp) if be and hp and guard_point(be) != null else []
	p.hinder.throw(dir, maxf(now[1], 1.0), h.blast_time, h.blast_slide_px, h.blast_slide_time, Vector2(h.blast_lean_deg, h.blast_time), h.blast_lift,
		again if p.is_dashing() else Callable())
	var fb := Feedback.instance
	if fb:
		fb.add_trauma(h.blast_shake, dir)
		fb.kick(dir, h.blast_kick_px)
		for s in h.blast_sfx:
			fb.play(s, 0.0, 0.7)


## 지금 영웅 자리에서 밀 [쪽, 날리는 거리]. 갈 수 있는 데까지만 (화면 끝·대장 몸 앞에서 멈춤): 미끄러짐 몫은 남기고 날리는 몫을 줄인다.
static func _aim_push(e: Enemy, h: PilsalHindranceData, p: Player) -> Array:
	var chain: Vector2 = guard_point(e)
	var away := PilsalPushPlan.away_from(p.global_position, chain, e.get_meta(PilsalHookAnswer.PUSH, Vector2.DOWN))
	var best := PilsalPushPlan.best_dir(p.global_position, away, h.blast_total(), PilsalPushPlan.space_of(e, p))
	e.set_meta(BLASTED, best["dir"])
	e.set_meta(ROOM, best["room"])
	return [best["dir"], maxf(minf(h.blast_px, float(best["room"]) - h.blast_slide_px), 0.0)]


## 지키는 자리: 구루시마는 사슬 칠 자리 (갈고리를 던진 뒤부터). 그 밖은 첫 답 물체, 없으면 null (바람 없음).
static func guard_point(e: Enemy) -> Variant:
	if PilsalHookAnswer.on(e):
		if not e.has_meta(PilsalHookAnswer.AIM):
			return null
		var d := BossPilsalAnswer.data_of(e)
		return PilsalHookAnswer.strike_point(PilsalHookAnswer.mouth(e), e.get_meta(PilsalHookAnswer.AIM), d.chain_frac if d else 0.05)
	for w: Variant in e.get_meta(BossPilsalAnswer.TARGETS, []):
		if is_instance_valid(w):
			return (w as Node2D).global_position
	return null


static func _view(e: Enemy) -> PilsalTyphoonView:
	return MetaRef.live(e, VIEW) as PilsalTyphoonView


## 창 닫힘·사슬 끝·접힘: 그림 걷고 영웅 값 바로 풀기.
static func clear(e: Enemy) -> void:
	if e == null or not is_instance_valid(e):
		return
	var v := _view(e)
	if v:
		v.release()
	var p := MetaRef.valid(e.target) as Player
	if p and e.has_meta(OPEN):
		p.hinder.reset()
	for k in [OPEN, VIEW, GUST, BLASTED, ROOM]:
		e.remove_meta(k)
