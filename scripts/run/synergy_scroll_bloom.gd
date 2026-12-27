class_name SynergyScrollBloom
extends SynergyCall
## 사임당 짝패 '피어난 그림' (32, 메인 12-26): 화폭(charge)이 작은 화폭·변형까지 다 끝나면 남은 먹이 큰 매화(counter) 한 송이로 피어나고, 터진 꽃잎이 가둔 적을 훑는다 (ScrollBloomFx).
## 맞는 것은 펼칠 때 화폭에 갇힌 적뿐이고, 분홍 획이 그어진 적 = 맞은 적이다 (그새 숨거나 무적이 된 적은 뺀다). 꽃이 놓인 자리에서 화폭의 끝(reach_end) 안만, 타마다 다시 본다 (화면 안은 가둘 때만). 매화의 쉬는 시간·체력 회복·큰 나비와 따로.
## 갇힌 적이 없으면 안 피고 잠기지도 않는다. delay = 화폭이 다 끝난 뒤로 늦는 초.

## 대장급에게 주는 몫 (call_mult는 졸병).
@export var boss_mult: float = 0.5
@export_group("꽃 (ScrollBloomFx)")
## 화폭의 먹을 걷는 초.
@export var clear_secs: float = 0.1
## 꽃잎이 터지고부터 가장 먼 적까지 훑는 초.
@export var spread: float = 0.14
## 닫힌 화폭 가운데에서 이보다 멀리 벗어난 적은 안 맞는다 (화폭 반경의 배).
@export var reach_k: float = 1.35


func on_cast(ctx: SkillContext, charge: float) -> SkillRun:
	var plum := call_def(ctx) as PlumBlossomSkill
	var canvas := (ctx.skill if ctx else null) as CanvasSkill
	if plum == null or canvas == null or float(ctx.player.get_meta(_key(), -INF)) > SynergyMark.now():
		return null
	var center := canvas.center_of(ctx)
	var r := canvas.radius_for(clampf(charge, 0.0, 1.0))
	var held := StrongestFoe.in_sight(BeatHits.alive(ctx.enemies_in_radius(center, r)))  # 가둘 때만 화면 안
	if held.is_empty():
		return null
	ctx.player.set_meta(_key(), SynergyMark.now() + lock)
	return BloomRun.new(self, SynergyEcho.fresh(ctx, plain(plum, call_mult)), center, r, held, canvas.done_at() + delay, inks(canvas), canvas.reach_end())


## 패 없는 매화 (0장의 크기), 피해 × mult.
static func plain(s: PlumBlossomSkill, mult: float) -> PlumBlossomSkill:
	var c := s.duplicate() as PlumBlossomSkill
	c.vfx_level = 0
	c.radius = c.radius_base
	return TapCombo.scaled_def(c, mult) as PlumBlossomSkill


## 걷을 먹: 화폭이 펼칠 때·조일 때·닫힐 때의 그림과 높은 단계에서 얹히는 그림.
static func inks(s: CanvasSkill) -> Array:
	var out: Array = [s.vfx_impact, s.beat_vfx, s.final_vfx, s._ink_only(s.beat_vfx), s._ink_only(s.final_vfx)]  # 완성은 베낀 그림으로 터진다
	if s.vfx_impact and s.vfx_impact.stage_look:
		for a in s.vfx_impact.stage_look.chosen():
			out.append(a.vfx)
	return out


## 화폭이 닫힐 때까지 기다렸다가 꽃을 피운다.
class BloomRun extends SkillRun:
	var eff: SynergyScrollBloom
	var ctx: SkillContext
	var center: Vector2
	var radius: float
	var end: float  ## 꽃이 놓인 자리에서 이보다 먼 적은 안 맞는다 (화폭의 끝)
	var _held: Array[WeakRef] = []
	var _wait: float
	var _inks: Array

	func _init(p_eff: SynergyScrollBloom, c: SkillContext, at: Vector2, r: float, foes: Array[Enemy], wait: float, ink: Array, p_end: float) -> void:
		eff = p_eff
		ctx = c
		center = at
		radius = r
		end = p_end
		_wait = wait
		_inks = ink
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
			if en and en.health.is_alive() and en.health.damageable and en.damage_mult() > 0.0 and en.global_position.distance_to(center) <= radius * eff.reach_k:
				foes.append(en)
		foes = StrongestFoe.within(foes, center, end)  # 꽃에서 화폭의 끝(end) 넘게 멀면 안 친다. 화면 밖은 꽃잎이 닿으면 맞는다 (놓는 기술 = 놓인 자리 기준, 메인 12-26)
		if foes.is_empty():
			return
		hits = foes.size()
		var late := func(en: Enemy) -> float: return ScrollBloomFx.OPEN + eff.spread * clampf(en.global_position.distance_to(center) / maxf(radius, 1.0), 0.0, 1.0)
		if ctx.fx and eff.label != "":
			ctx.fx.add_label(ctx.player.global_position - Vector2(0, 120), eff.label, eff.color)
		VfxClear.hurry(_inks, center, radius * 0.5, eff.clear_secs)
		for n in ctx.player.get_parent().get_children():
			if (n is CanvasSwirl or n is SaCanvasFormFx) and (n as Node2D).global_position.distance_to(center) <= radius:  # 마르던 먹 가닥도 함께
				n.create_tween().tween_property(n, ^"modulate:a", 0.0, eff.clear_secs)
		ScrollBloomFx.start(ctx, center, radius, foes, late, _open.bind(ctx, center, end))
		var rake := BeatHits.start(ctx, center, foes, plum.damage, plum.beats, plum.beat_interval, plum.beat_last_weight, false, plum.beat_sfx, Callable(), late,
			func(en: Enemy) -> float: return eff.boss_mult / maxf(eff.call_mult, 0.01) if StrongestFoe.rank(en) >= 2 else 1.0)
		rake.can_hit = _open.bind(ctx, center, end)

	## 지금 이 타가 들어가나: 영웅이 서 있고, 적이 화폭의 끝 안.
	static func _open(en: Enemy, c: SkillContext, from: Vector2, far: float) -> bool:
		return is_instance_valid(c.player) and not c.player.is_dead() and not StrongestFoe.within([en] as Array[Enemy], from, far).is_empty()
