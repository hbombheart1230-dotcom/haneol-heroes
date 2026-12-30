class_name ShieldCall
extends RefCounted
## 방패 무리 짓기 (ShieldMarch에서 나눔): 혼자인 방패병이 곁의 방패병과 뒤에 숨을 졸병·활을 부른다. 난수 없음.


## 혼자인 방패병이 무리를 지을 수 있나.
static func _free(e: Enemy, now: float) -> bool:
	var p := MetaRef.valid(e.target) as Player
	if p == null or p.is_dead() or e.formation or ShieldBand.bound(e) or now < float(e.get_meta(ShieldMarch.REST, -INF)) or ShieldGrunt.is_down(e, now) \
			or e.health.is_dead() or e.is_stunned() or e.attack == null or e.attack.is_busy():
		return false
	var d := e.global_position.distance_to(p.global_position)
	return d >= (ShieldMarch.DATA.wall_keep if ShieldRow.fresh(e.get_parent() as EnemySpawner) else ShieldMarch.DATA.near) and d <= ShieldMarch.DATA.far and not OffscreenCatchup.is_off(e.get_viewport(), e.global_position, 0.0)


static func form(e: Enemy, now: float) -> void:
	if not _free(e, now):
		return
	var hero := e.target.global_position
	if ShieldWall.join(e, hero) or ShieldMarch.DATA.full(e, ShieldBand.of):
		return
	var b := ShieldBand.new()
	b.shields.append(e)
	var near: Array[Enemy] = []
	var mates: Array[Enemy] = []
	for n in EnemySteer.peers(e.get_tree()):
		if not is_instance_valid(n):
			continue
		var o := n as Enemy
		if o == null or o == e or o.data == null or o.health.is_dead():
			continue
		if o.data.is_boss:
			return
		var d := o.global_position.distance_to(e.global_position)
		if d <= ShieldMarch.DATA.call_radius and _follows(o):
			near.append(o)
		elif d <= ShieldMarch.DATA.pair_radius and ShieldGrunt.active(o) and o.data.behaviour.blocks_dash and _free(o, now):
			mates.append(o)
	var closer := func(x: Enemy, y: Enemy) -> bool:
		return x.global_position.distance_squared_to(e.global_position) < y.global_position.distance_squared_to(e.global_position)
	mates.assign(mates.filter(func(o: Enemy) -> bool: return not _paired(o, e)))
	mates.sort_custom(closer)
	b.shields.append_array(mates.slice(0, ShieldMarch.DATA.wall_max - 1))
	near.append_array(_archers(e))
	near.sort_custom(closer)
	b.men.assign(near.slice(0, ShieldMarch.DATA.men_max if b.shields.size() < 2 else ShieldMarch.DATA.wall_men))
	if b.men.size() < ShieldMarch.DATA.men_min and b.shields.size() < 2:
		return
	b.since = now
	b.clock = now
	b.watch = now
	for o: Enemy in b.shields + b.men:
		b.add(o)
	if b.shields.size() > 1:
		ShieldWall.start(b, hero)


## e에게 건너편인 이 방패병이 제 곁에 다른 짝을 두었나 (있으면 거기서 저희끼리 벽을 짓는다).
static func _paired(o: Enemy, e: Enemy) -> bool:
	if o.global_position.distance_to(e.global_position) <= ShieldMarch.DATA.pair_near:
		return false
	return EnemySteer.peers(o.get_tree()).any(func(x: Variant) -> bool:
		return is_instance_valid(x) and x is Enemy and x != o and x != e and ShieldGrunt.active(x) and x.data.behaviour.blocks_dash and not x.health.is_dead() \
			and not ShieldBand.bound(x) and x.global_position.distance_to(o.global_position) <= ShieldMarch.DATA.pair_near)


## 뒤에 숨을 졸병: 차례를 기다리는 근접 졸병 (치는 중·들어가는 중·움찔·큰 몸은 아님).
static func _follows(o: Enemy) -> bool:
	return o.brain != null and o.brain.in_squad() and o.brain.sweep_left <= 0.0 and not CommanderSpacing.is_big(o) and not ShieldBand.bound(o) and not GruntSquads.is_inside(o.brain.id) \
		and o.attack != null and not o.attack.is_busy() and not o.is_stunned() and not TroopFlinch.flinching(o)


## 곁의 쏘는 줄(둥근 대형 아님)에서 뒤에 숨을 활·총. 대형에는 그대로 남아 줄과 같은 순간에 쏘고, 풀리면 제자리로 돌아간다.
static func _archers(e: Enemy) -> Array[Enemy]:
	var out: Array[Enemy] = []
	var sp := e.get_parent() as EnemySpawner
	for f: FormationBrain in (sp.formations if sp else []):
		if not f.is_over() and f.data.shape != FormationData.Shape.RING and EnemyAttack.now_sec() >= f.wall_rest:  # 막 뚫린 줄은 쉬는 동안 다시 숨지 않는다
			for m: Enemy in f.alive():
				if m.attack and m.attack.is_shoot() and not ShieldBand.bound(m) and not m.is_stunned() and m.global_position.distance_to(e.global_position) <= ShieldMarch.DATA.line_radius:
					out.append(m)
	return out
