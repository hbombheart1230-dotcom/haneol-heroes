class_name SynergyBrokenGround
extends SynergyCall
## 광개토 짝패 '무너지는 땅' (32): 정복자(counter)가 갈라 놓은 땅이 남아 있을 때 그 위에 뇌진격(tap)을 치면,
## 내려찍는 순간 땅의 다섯 자리가 잇달아 들렸다가 함께 꽂힌다 (BrokenGround가 나누고 GwLiftPair가 금 조각마다 든다). 갈라 놓은 땅이 없으면 아무 일도 없다.
## 솟는 판 위의 적이 한 번씩 맞는다: 졸병은 뇌진격이 이미 띄웠으니 피해만, 정예는 밀리고, 중장과 대장은 피해만. 한 번 쓴 땅은 없어진다.
## 피해 = 뇌진격 피해 × call_mult (정예부터는 strong_mult).

const META := &"broken_ground"

@export var strong_mult: float = 1.05
@export var ground_time: float = 5.0  ## 갈라 놓은 땅이 남는 시간 (초): 짝이 없으면 2초도 안 남아 이어 치기 어렵다
@export var push_px: float = 70.0


func on_cast(ctx: SkillContext, _charge: float) -> SkillRun:
	if ctx == null or ctx.player == null or ctx.skill == null:
		return null
	if ctx.skill is ConquerorSkill:
		return KeepRun.new(self, ctx)
	var called := ctx.skill as QuakeSkill
	if called and not mark(ctx.player).is_empty():
		return BreakRun.new(self, ctx, called)
	return null


## 지금 남아 있는 갈라진 땅 {at, reach, until} (없으면 빈 것).
static func mark(p: Player) -> Dictionary:
	var m: Dictionary = p.get_meta(META, {})
	return m if not m.is_empty() and float(m.until) > SynergyMark.now() else {}


## 정복자가 친 땅을 적어 두고, 그림도 그만큼 남긴다. 구역을 넘으면 지운다.
class KeepRun extends SkillRun:
	var player: Player
	var ground: GwQuakeGround
	var fx: Node
	var m := {}
	var edge: float

	func _init(eff: SynergyBrokenGround, ctx: SkillContext) -> void:
		var c := ctx.skill as ConquerorSkill
		player = ctx.player
		fx = ctx.fx
		edge = c.ring_edge_px
		m = {"at": player.global_position, "reach": c.radius, "edge": edge, "until": SynergyMark.now() + eff.ground_time}
		player.set_meta(META, m)
		cancelled = true  # 정복자의 발동 알림을 또 내지 않는다

	func tick(_delta: float) -> bool:
		if finished:
			return true
		var over := not is_instance_valid(player) or player.is_dead() or not is_same(player.get_meta(META, {}), m)
		if over or float(m.until) <= SynergyMark.now():
			return _end()
		if ground == null and is_instance_valid(fx):
			ground = GwQuakeGround.find(fx, m.at, m.reach + edge)
			if ground:
				ground.keep(float(m.until) - SynergyMark.now())
				m.plan = GwLiftPair.new(ground.reach, BrokenGround.WAVE, Rect2(), ground.mark)
		elif m.has("plan"):
			for i in 3:
				(m.plan as GwLiftPlan).look()  # 기다리는 동안 틀마다 칸 셋씩 본다
		return false

	func cancel() -> bool:
		if not finished and is_instance_valid(player) and is_same(player.get_meta(META, {}), m):
			player.remove_meta(META)
		return _end()

	func _end() -> bool:
		if is_instance_valid(ground):
			ground.release()
		finished = true
		return true


## 뇌진격이 땅에 닿으면 판이 차례로 솟는다.
class BreakRun extends SkillRun:
	var eff: SynergyBrokenGround
	var ctx := SkillContext.new()
	var quake: QuakeSkill
	var left: float
	var center: Vector2
	var hit_at: Vector2  # 뇌진격이 닿은 자리 (340은 여기서 잰다)
	var plates: Array[BrokenGround.Plate] = []
	var reach := 0.0
	var _t := 0.0
	var _done := {}
	var _lifted: GwLiftedGround
	var _art: GwLiftPair  # 들릴 조각들 (땅이 기다리는 동안 본 것)
	const WEAVE := 10  # 뛰어오른 동안 틀마다 짜는 조각 수

	func _init(p_eff: SynergyBrokenGround, c: SkillContext, q: QuakeSkill) -> void:
		eff = p_eff
		quake = q
		for k: StringName in [&"player", &"world", &"fx", &"enemy_source", &"hit_stop_enabled"]:
			ctx.set(k, c.get(k))
		ctx.skill = q
		left = q.land_delay() if BodyMotion.owns(c.player, q) else 0.0  # 내려찍는 바로 그 순간
		cancelled = true

	func tick(delta: float) -> bool:
		if finished:
			return true
		if not is_instance_valid(ctx.player) or not ctx.player.is_inside_tree() or ctx.player.is_dead():
			finished = true
			return true
		left -= delta
		if left > 0.0:
			_weave()
			return false
		if plates.is_empty() and not _open():
			finished = true
			return true
		_t = -left
		for en in StrongestFoe.within(BeatHits.alive(ctx.enemies_in_radius(center, reach)), hit_at):
			if _done.has(en.get_instance_id()) or not FoeMark.here(en) or not _up(BrokenGround.owner(plates, en.global_position - center)):
				continue
			_done[en.get_instance_id()] = true
			_strike(en)
		if _t >= BrokenGround.DOWN_AT:  # 다섯이 함께 꽂힌다
			finished = true
			ctx.shake(0.6)
			if Feedback.instance:
				Feedback.instance.play(&"rumble", 0.0)
		return finished

	## 이 판이 지금 솟아 있나 (무너져 내린 판에 뒤늦게 들어온 적은 안 맞는다).
	func _up(p: BrokenGround.Plate) -> bool:
		return _t >= p.when and _t <= BrokenGround.FALL_AT

	## 친 자리가 갈라진 땅에 닿았으면 판을 나눈다.
	func _open() -> bool:
		var m := SynergyBrokenGround.mark(ctx.player)
		var at := ctx.player.global_position
		if m.is_empty() or at.distance_to(m.at) > float(m.reach) + quake.reach():
			return false
		center = m.at
		reach = m.reach
		hit_at = at
		plates = BrokenGround.plan(reach, at - center)
		if plates.is_empty():
			return false  # 땅 끝에 겨우 닿았다: 솟을 판이 없다
		ctx.player.remove_meta(META)
		if is_instance_valid(ctx.fx):
			_lift(GwQuakeGround.find(ctx.fx, center, reach + float(m.edge)), m)
			if eff.label != "":
				ctx.fx.add_label(at - Vector2(0, 120), eff.label, eff.color)
		return true

	## 뛰어오른 동안 지금 자리에서 칠 것으로 보고 미리 짠다. 내려찍는 틀에 자리가 조금 달라졌으면 달라진 조각만 다시 짠다 (aim).
	func _weave() -> void:
		var m := SynergyBrokenGround.mark(ctx.player)
		if not m.has("plan"):
			return
		if _art == null:
			for i in WEAVE:  # 갈라지자마자 쳤으면 아직 볼 칸이 남았다: 이것도 틀마다 나눠서
				if not (m.plan as GwLiftPair).look():
					_art = m.plan
					break
			if _art == null:
				return
			var from := ctx.player.global_position - (m.at as Vector2)
			_art.aim(from, BrokenGround.plan(float(m.reach), from))
		for i in WEAVE:
			_art.weave()

	func _lift(ground: GwQuakeGround, m: Dictionary) -> void:
		if ground == null or not m.has("plan"):
			return
		_art = m.plan
		while _art.look():
			pass
		_art.hole = GwLiftPlan.sealed(ctx, ground)
		_art.aim(hit_at - center, plates)
		_lifted = GwLiftedGround.raise(ctx, ground, _art)
		if _lifted:
			ground.linger(BrokenGround.DOWN_AT - 0.2)

	func _strike(en: Enemy) -> void:
		var rank := StrongestFoe.rank(en)
		if ctx.hit(en, maxi(roundi(quake.damage * (eff.call_mult if rank == 0 else eff.strong_mult)), 1), false):
			hits += 1
		if not is_instance_valid(en) or not en.health.is_alive():
			return
		if rank == 1:
			ComboSteps.push_out(en, ctx.player.global_position, eff.push_px, 0.0)

	func cancel() -> bool:
		if finished:
			return false
		if is_instance_valid(_lifted):
			_lifted.queue_free()  # 구역을 넘으면 들린 조각도 함께 걷는다
		finished = true
		return true
