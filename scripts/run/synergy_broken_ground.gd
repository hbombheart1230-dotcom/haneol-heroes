class_name SynergyBrokenGround
extends SynergyCall
## 광개토 짝패 '무너지는 땅' (32): 정복자(counter)가 갈라 놓은 땅이 남아 있을 때 그 위에 뇌진격(tap)을 치면,
## 닿은 데서부터 큰 판 다섯이 세 박자로 솟구쳤다가 꽂힌다 (BrokenGround가 나누고 BrokenGroundFx가 그린다). 갈라 놓은 땅이 없으면 아무 일도 없다.
## 솟는 판 위의 적이 한 번씩 맞는다: 졸병은 판에 실려 함께 솟았다 떨어지고 (그림만), 정예는 밀리고, 중장과 대장은 피해만. 한 번 쓴 땅은 없어진다.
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
		m = {"at": player.global_position, "reach": c.radius, "until": SynergyMark.now() + eff.ground_time}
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
	var _riding := {}  # 판에 실린 졸병 → 그 판
	var _shook := false

	func _init(p_eff: SynergyBrokenGround, c: SkillContext, q: QuakeSkill) -> void:
		eff = p_eff
		quake = q
		for k: StringName in [&"player", &"world", &"fx", &"enemy_source", &"hit_stop_enabled"]:
			ctx.set(k, c.get(k))
		ctx.skill = q
		left = q.beat_interval + (q.land_delay() if BodyMotion.owns(c.player, q) else 0.0)
		cancelled = true

	func tick(delta: float) -> bool:
		if finished:
			return true
		if not is_instance_valid(ctx.player) or not ctx.player.is_inside_tree() or ctx.player.is_dead():
			return _end()
		left -= delta
		if left > 0.0:
			return false
		if plates.is_empty() and not _open():
			finished = true
			return true
		_t = -left
		for en in StrongestFoe.fair(BeatHits.alive(ctx.enemies_in_radius(center, reach)), hit_at):
			if _done.has(en.get_instance_id()) or not FoeMark.here(en) or not _up(BrokenGround.owner(plates, en.global_position - center)):
				continue
			_done[en.get_instance_id()] = true
			_strike(en)
		_ride()
		if not _shook and _t >= BrokenGround.DOWN_AT:  # 마지막 판이 꽂힌다
			_shook = true
			ctx.shake(0.6)
			if Feedback.instance:
				Feedback.instance.play(&"rumble", 0.0)
		return _end() if _shook else false

	## 솟은 판 위의 졸병을 그 판 높이로 그린다 (자리·판정·행동은 땅 그대로). 한 판에 실리면 그 판이 꽂힐 때까지.
	func _ride() -> void:
		for en in ctx.enemies_in_radius(center, reach):
			if AirJuggle.lift_scale(en) <= 0.0:
				continue
			var spot := en.global_position - center
			var p: BrokenGround.Plate = _riding.get(en)
			if p == null:
				p = BrokenGround.owner(plates, spot)
				if not _up(p) or en.global_position.distance_to(hit_at) > StrongestFoe.PICK:
					continue
				_riding[en] = p
			AirLook.ride(en, p.lift(spot, _t))
			if _t > p.when + BrokenGround.UP + BrokenGround.DROP:
				_riding.erase(en)

	func _end() -> bool:
		for en: Variant in _riding:
			if is_instance_valid(en):
				AirLook.ride(en, 0.0)
		_riding.clear()
		finished = true
		return true

	## 이 판이 지금 솟아 있나 (무너져 내린 판에 뒤늦게 들어온 적은 안 맞는다).
	func _up(p: BrokenGround.Plate) -> bool:
		return _t >= p.when and _t - p.when <= BrokenGround.UP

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
			BrokenGroundFx.spawn(ctx.fx, center, plates)
			if eff.label != "":
				ctx.fx.add_label(at - Vector2(0, 120), eff.label, eff.color)
		return true

	func _strike(en: Enemy) -> void:
		var rank := StrongestFoe.rank(en)
		if ctx.hit(en, maxi(roundi(quake.damage * (eff.call_mult if rank == 0 else eff.strong_mult)), 1), false):
			hits += 1
		if not is_instance_valid(en) or not en.health.is_alive():
			return
		if rank == 1:
			ComboSteps.push_out(en, ctx.player.global_position, eff.push_px, 0.0)

	func cancel() -> bool:
		return false if finished else _end()
