class_name SynergyScrollBloom
extends SynergyCall
## 사임당 짝패 '피어난 그림' (32, 메인 12-26): 화폭(charge)이 다 조여 닫히는 순간, 가둔 적마다 그 몸에서 매화(counter)가 터져 핀다 (ScrollBloomFx).
## 가운데에는 0장 크기의 매화 그림이 한 번. 맞는 것은 펼칠 때 화폭에 갇힌 적뿐이고, 꽃이 핀 적 = 맞은 적이다. 매화의 쉬는 시간·체력 회복·큰 나비와 따로.
## 갇힌 적이 없으면 안 부르고 잠기지도 않는다. delay = 화폭의 마지막 조임 뒤로 늦는 초.

@export_group("꽃 (ScrollBloomFx)")
## 가운데에서 가장 먼 적까지 꽃이 번지는 초.
@export var spread: float = 0.14
## 닫힌 화폭 가운데에서 이보다 멀리 벗어난 적에게는 안 핀다 (화폭 반경의 배).
@export var reach_k: float = 1.35


func on_cast(ctx: SkillContext, charge: float) -> SkillRun:
	var plum := call_def(ctx) as PlumBlossomSkill
	var canvas := (ctx.skill if ctx else null) as CanvasSkill
	if plum == null or canvas == null or float(ctx.player.get_meta(_key(), -INF)) > SynergyMark.now():
		return null
	var center := canvas.center_of(ctx)
	var r := canvas.radius_for(clampf(charge, 0.0, 1.0))
	var held := BeatHits.alive(ctx.enemies_in_radius(center, r))
	if held.is_empty():
		return null
	ctx.player.set_meta(_key(), SynergyMark.now() + lock)
	return BloomRun.new(self, SynergyEcho.fresh(ctx, plain(plum, call_mult)), center, r, held, canvas.delay + delay)


## 패 없는 매화 (0장의 그림과 크기), 피해 × mult.
static func plain(s: PlumBlossomSkill, mult: float) -> PlumBlossomSkill:
	var c := s.duplicate() as PlumBlossomSkill
	c.vfx_level = 0
	c.radius = c.radius_base
	return TapCombo.scaled_def(c, mult) as PlumBlossomSkill


## 화폭이 닫힐 때까지 기다렸다가 꽃을 터뜨린다.
class BloomRun extends SkillRun:
	var eff: SynergyScrollBloom
	var ctx: SkillContext
	var center: Vector2
	var radius: float
	var _held: Array[WeakRef] = []
	var _wait: float

	func _init(p_eff: SynergyScrollBloom, c: SkillContext, at: Vector2, r: float, foes: Array[Enemy], wait: float) -> void:
		eff = p_eff
		ctx = c
		center = at
		radius = r
		_wait = wait
		for f in foes:
			_held.append(weakref(f))
		cancelled = true  # 화폭의 발동 알림(소리·흔들림·점수)을 또 내지 않는다

	func tick(delta: float) -> bool:
		if finished:
			return true
		if not is_instance_valid(ctx.player) or ctx.player.is_dead():
			finished = true
			return true
		_wait -= delta
		if _wait > 0.0:
			return false
		finished = true
		_burst()
		return true

	func cancel() -> bool:
		finished = true
		return true

	func _burst() -> void:
		var plum := ctx.skill as PlumBlossomSkill
		var foes: Array[Enemy] = []
		for w in _held:
			var en := w.get_ref() as Enemy
			if en and en.health.is_alive() and en.global_position.distance_to(center) <= radius * eff.reach_k:
				foes.append(en)
		if foes.is_empty():
			return
		hits = foes.size()
		var late := func(en: Enemy) -> float: return eff.spread * clampf(en.global_position.distance_to(center) / maxf(radius, 1.0), 0.0, 1.0)
		if ctx.fx and eff.label != "":
			ctx.fx.add_label(ctx.player.global_position - Vector2(0, 120), eff.label, eff.color)
		ctx.impact(center, Vector2.ZERO, plum.radius, plum.radius + plum.ring_edge_px)
		ScrollBloomFx.start(ctx, center, foes, late)
		BeatHits.start(ctx, center, foes, plum.damage, plum.beats, plum.beat_interval, plum.beat_last_weight, false, plum.beat_sfx, Callable(), late)
