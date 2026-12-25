class_name PlumBuds
extends Node2D
## 매화 '더 넓게' (32): 넓게 한 장마다 큰 매화 밖으로 가지가 하나 뻗어 작은 매화가 핀다. 반경만 22씩 커져 고른 것이 안 보였다 (40명 재기: 넓게 한 장 +3%).
## 자리는 큰 꽃 바로 밖에서 적이 많은 곳부터 (화면 안, 서로와 큰 꽃에 겹치지 않게). 적마다 한 번 치고 (피해 bud_share배) 느린 꽃자리를 남긴다. 회복은 없다.
## 맞은 적에게서 튀는 변형 '꽃잎 튐'(PetalHop)과 달리 땅에 핀다. 그림은 있는 매화와 붓 획, 적 아래 층 (SkillArtLayer). 수치는 PlumBlossomSkill의 bud_*.

const FLOWER := preload("res://assets/vfx/plum.png")
const TWIG := preload("res://assets/vfx/brush_line.png")
const ANGLES := 24      ## 자리를 고를 때 둘러보는 방향 수
const APART := 1.95     ## 작은 꽃끼리의 거리 (작은 꽃 반경의 배)
const NEAR := 1.0       ## 큰 꽃 끝에서 작은 꽃 가운데까지 (작은 꽃 반경의 배)
const ROOT := PI * 0.9  ## 그림에서 가지 밑동이 있는 쪽
const GROW := 0.12      ## 가지가 뻗는 초
const POP := 0.14       ## 꽃이 피는 초
const DRY := 0.4

var ctx: SkillContext
var sk: PlumBlossomSkill
var spots: Array[Vector2] = []  ## 큰 꽃 가운데에서 본 자리
var _mults := {}  ## 누른 순간의 받는 피해 배율 (반격·처벌 배율이 큰 꽃에서 끊겨도 그대로 받게, BeatHits keep_cast_mult와 같다)
var _t := 0.0
var _open := 0


static func start(p_ctx: SkillContext, p_sk: PlumBlossomSkill, center: Vector2, cards: int) -> PlumBuds:
	if p_ctx == null or cards <= 0 or p_sk.bud_share <= 0.0:
		return null
	var n := PlumBuds.new()
	n.ctx = p_ctx
	n.sk = p_sk
	n.spots = pick(p_ctx, p_sk, center, mini(cards, p_sk.bud_max))
	for en in p_ctx.enemies_in_radius(center, p_sk.radius + p_sk.bud_radius * 3.0):
		n._mults[en.get_instance_id()] = en._damage_mult
	p_ctx.add_to_world(n, center)
	return n


## 작은 꽃 자리: 큰 꽃 바로 밖 한 바퀴에서 적이 많은 곳부터. 적이 없어도 고른 장 수만큼 핀다 (위아래로 고르게).
static func pick(p_ctx: SkillContext, p_sk: PlumBlossomSkill, center: Vector2, count: int) -> Array[Vector2]:
	var foes := p_ctx.enemies_in_radius(center, p_sk.radius + p_sk.bud_radius * 3.0)
	var hero_x := p_ctx.player.global_position.x if is_instance_valid(p_ctx.player) else center.x
	var out: Array[Vector2] = []
	for i in count:
		var best := Vector2.INF
		var most := -INF
		for step in 2:
			var far := p_sk.radius + p_sk.bud_radius * (NEAR + 0.6 * step)
			for a in ANGLES:
				var at := Vector2.from_angle(-PI * 0.5 + TAU * a / ANGLES) * far
				if absf(center.x + at.x - hero_x) > CanvasSkill.SCREEN_HALF_W - p_sk.bud_radius * 0.5:
					continue  # 세로 화면 옆 밖
				if out.any(func(o: Vector2) -> bool: return o.distance_to(at) < p_sk.bud_radius * APART):
					continue
				var score := -0.4 * step
				for en in foes:
					if en.health.is_alive() and en.global_position.distance_to(center + at) <= p_sk.bud_radius:
						score += 1.0
				for o in out:
					score += 0.0002 * o.distance_to(at)  # 같으면 서로 먼 곳
				if score > most:
					most = score
					best = at
		if best != Vector2.INF:
			out.append(best)
	return out


## i번째 꽃이 피는 (치는) 때.
func open_at(i: int) -> float:
	return sk.bud_delay + sk.bud_gap * i


func _physics_process(delta: float) -> void:
	_t += delta
	while _open < spots.size() and _t >= open_at(_open):
		_strike(global_position + spots[_open])
		_open += 1
	if _t >= open_at(maxi(spots.size() - 1, 0)) + sk.bud_time + DRY:
		queue_free()
	queue_redraw()


func _strike(at: Vector2) -> void:
	var dmg := roundi(sk.damage * sk.bud_share)
	for en in ctx.enemies_in_radius(at, sk.bud_radius):
		if not is_instance_valid(en) or not en.health.is_alive():
			continue
		var k: float = _mults.get(en.get_instance_id(), en._damage_mult)
		ctx.tick_hit(en, maxi(roundi(dmg * k / en._damage_mult) if en._damage_mult > 0.0 else dmg, 1))
	if sk.field_slow < 1.0:
		var z := DamageZone.new()
		z.ctx = ctx
		z.radius = sk.bud_radius
		z.duration = sk.bud_time
		z.interval = 0.25
		z.damage = 0
		z.slow_factor = sk.field_slow
		z.no_art = true
		ctx.add_to_world(z, at)


func _draw() -> void:
	if sk == null:
		return
	for pass_i in 2:  # 가지 먼저, 꽃 나중 (같은 그림끼리 모아 그리기를 묶는다)
		for i in spots.size():
			var t := _t - open_at(i)
			var grow := clampf((t + GROW) / GROW, 0.0, 1.0)
			if grow <= 0.0:
				continue
			var fade := clampf((sk.bud_time + DRY - t) / DRY, 0.0, 1.0)
			var out := spots[i].normalized()
			if pass_i == 0:  # 큰 꽃 끝에서 작은 꽃까지 뻗는 붓 가지
				var from := sk.radius * 0.9
				var span := (spots[i].length() - from) * grow
				draw_set_transform(out * from, out.angle(), Vector2.ONE)
				draw_texture_rect(TWIG, Rect2(0.0, -7.0, span, 14.0), false, Color(sk.bud_twig, fade))
			elif t > 0.0:
				var k := clampf(t / POP, 0.0, 1.0)
				var s := sk.bud_radius * 2.0 * (lerpf(0.35, 1.12, k) if k < 1.0 else lerpf(1.12, 1.0, clampf((t - POP) / 0.1, 0.0, 1.0)))
				draw_set_transform(spots[i], out.angle() + PI - ROOT, Vector2.ONE)
				draw_texture_rect(FLOWER, Rect2(-Vector2.ONE * s * 0.5, Vector2.ONE * s), false, Color(sk.bud_tint, fade))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
