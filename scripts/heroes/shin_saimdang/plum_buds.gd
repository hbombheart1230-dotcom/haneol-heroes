class_name PlumBuds
extends Node2D
## 매화 '더 넓게' (32): 넓게 한 장마다 큰 매화 밖으로 가지가 하나 뻗어 작은 매화가 핀다. 반경만 22씩 커져 고른 것이 안 보였다 (40명 재기: 넓게 한 장 +3%).
## 자리는 큰 꽃 바로 밖에서 적이 많은 곳부터 (화면 안, 서로와 큰 꽃에 겹치지 않게). 피면서 둘레를 치고 느린 꽃자리를 남긴 뒤, 꽃잎이 가운데 쪽으로 불어
## 지나가는 적을 친다 (적은 영웅 곁에 몰려 바깥 꽃만으로는 거의 헛쳤다). 꽃 하나가 적 하나를 한 번만 (피해 bud_share배). 회복은 없다.
## 맞은 적에게서 튀는 변형 '꽃잎 튐'(PetalHop)과 달리 땅에 핀다. 그림은 있는 매화 그림의 굵은 가지와 큰 꽃 쪽만 오려 쓴다, 적 아래 층 (SkillArtLayer). 수치는 PlumBlossomSkill의 bud_*.

const FLOWER := preload("res://assets/vfx/plum.png")
const PETAL := preload("res://assets/vfx/plum_petal.png")
const WASH := preload("res://assets/vfx/ink_wash.png")
const ANGLES := 48      ## 자리를 고를 때 둘러보는 방향 수
const APART := 1.8     ## 작은 꽃끼리의 거리 (작은 꽃 반경의 배)
const NEAR := 0.7       ## 큰 꽃 끝에서 작은 꽃 가운데까지 (작은 꽃 반경의 배)
const TOP := 340.0      ## 영웅 위로 이만큼까지 (그 위는 체력 막대), 아래는 LOW까지 (단추)
const LOW := 400.0
const ROOT := Vector2(42, 168)    ## 그림에서 가지 밑동
const MIDDLE := Vector2(110, 75)  ## 오린 그림의 가운데
const CUT: Array[Vector2] = [Vector2(14, 8), Vector2(206, 8), Vector2(206, 128), Vector2(110, 140), Vector2(75, 186), Vector2(14, 186)]
const BLOOMS: Array[Vector3] = [Vector3(70, 66, 62), Vector3(147, 100, 34), Vector3(158, 43, 34)]  ## 꽃 자리와 지름: 그림의 꽃잎이 비어 있어 밑에 분홍을 깐다
const GROW := 0.12      ## 가지가 뻗는 초
const POP := 0.14       ## 꽃이 피는 초
const DRY := 0.4
const BLOW_AFTER := 0.1  ## 피고 나서 꽃잎이 떠나기까지
const APART_HITS := 0.06  ## 한 적이 다음 꽃에 맞기까지 (못 맞은 꽃은 꽃잎이 지나는 동안 다시 닿는다)
const PETALS := 15       ## 꽃 하나에서 부는 꽃잎 수
const PETAL_SIZE := 58.0
const PETAL_LIT := Color(1.9, 1.6, 1.75)  ## 짙은 꽃잎 그림을 밝은 매화빛으로

var ctx: SkillContext
var sk: PlumBlossomSkill
var spots: Array[Vector2] = []  ## 큰 꽃 가운데에서 본 자리
var _mults := {}  ## 누른 순간의 받는 피해 배율 (반격·처벌 배율이 큰 꽃에서 끊겨도 그대로 받게, BeatHits keep_cast_mult와 같다)
var _t := 0.0
var _open := 0
var _hit: Array[Dictionary] = []  ## 꽃마다 이미 친 적의 id
var _taken := {}  ## 적의 id → 지금까지 맞은 꽃 수 (bud_hits까지)
var _last := {}   ## 적의 id → 마지막으로 맞은 때 (꽃 둘이 한 틱에 겹치지 않게)
var _seeds := PackedVector3Array()  ## 꽃잎마다 옆 자리, 앞뒤, 도는 처음 각 (그림만)


static func start(p_ctx: SkillContext, p_sk: PlumBlossomSkill, center: Vector2, cards: int) -> PlumBuds:
	if p_ctx == null or cards <= 0 or p_sk.bud_share <= 0.0:
		return null
	var n := PlumBuds.new()
	n.ctx = p_ctx
	n.sk = p_sk
	n.spots = pick(p_ctx, p_sk, center, mini(cards, p_sk.bud_max))
	for i in n.spots.size():
		n._hit.append({})
	for i in PETALS * n.spots.size():
		n._seeds.append(Vector3(VfxRng.range_f(-1.0, 1.0), VfxRng.range_f(0.0, 1.0), VfxRng.range_f(0.0, TAU)))
	for en in p_ctx.enemies_in_radius(center, p_sk.radius + p_sk.bud_radius * 3.0):
		n._mults[en.get_instance_id()] = en._damage_mult
	p_ctx.add_to_world(n, center)
	return n


## 작은 꽃 자리: 큰 꽃 바로 밖 한 바퀴에서 적이 많은 곳부터. 적이 없어도 고른 장 수만큼 핀다 (위아래로 고르게).
static func pick(p_ctx: SkillContext, p_sk: PlumBlossomSkill, center: Vector2, count: int) -> Array[Vector2]:
	var foes := p_ctx.enemies_in_radius(center, p_sk.radius + p_sk.bud_radius * 3.0)
	var hero := p_ctx.player.global_position if is_instance_valid(p_ctx.player) else center
	var out: Array[Vector2] = []
	var free: Array[Vector3] = []  # 화면 안의 자리 (x, y, 둘레 적 수): 적은 자리마다 한 번만 센다
	for step in 2:
		var far := p_sk.radius + p_sk.bud_radius * (NEAR + 0.6 * step)
		for a in ANGLES:
			var at := Vector2.from_angle(-PI * 0.5 + TAU * a / ANGLES) * far
			var seen := center + at - hero
			if absf(seen.x) > CanvasSkill.SCREEN_HALF_W - p_sk.bud_radius * 0.35 or seen.y < -TOP or seen.y > LOW:
				continue  # 세로 화면 옆 밖, 체력 막대와 단추 밑
			var score := -0.4 * step
			for en in foes:
				if en.health.is_alive() and en.global_position.distance_to(center + at) <= p_sk.bud_radius:
					score += 1.0
			free.append(Vector3(at.x, at.y, score))
	for i in count:
		var best := Vector2.INF
		var most := -INF
		for f in free:
			var at := Vector2(f.x, f.y)
			if out.any(func(o: Vector2) -> bool: return o.distance_to(at) < p_sk.bud_radius * APART):
				continue
			var score := f.z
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
		_bloom(_open)
		_open += 1
	for i in _open:
		var was := blown(_t - delta - open_at(i))
		var now := blown(_t - open_at(i))
		if now > was:  # 꽃잎이 지나간 자리의 적
			for en in ctx.enemies_near_segment(global_position + lane(i, was), global_position + lane(i, now), sk.bud_blow_width):
				_strike(i, en)
	if _t >= open_at(maxi(spots.size() - 1, 0)) + sk.bud_time + DRY:
		queue_free()
	queue_redraw()


## 꽃잎이 간 몫 0~1 (피고 나서 t초).
func blown(t: float) -> float:
	return clampf((t - BLOW_AFTER) / maxf(sk.bud_blow_secs, 0.01), 0.0, 1.0)


## i번 꽃에서 가운데 쪽으로 k만큼 간 자리. 가운데(영웅 자리) 조금 앞에서 끝난다.
func lane(i: int, k: float) -> Vector2:
	return spots[i].lerp(spots[i].normalized() * sk.radius * sk.bud_blow_to, k)


## i번 꽃이 적 하나를 친다 (꽃마다 한 번, 적마다 꽃 bud_hits송이까지). 지금 무적이면 몫을 쓰지 않는다.
func _strike(i: int, en: Enemy) -> void:
	if not is_instance_valid(en) or not en.health.is_alive() or en._damage_mult <= 0.0:
		return
	var id := en.get_instance_id()
	var n := int(_taken.get(id, 0))
	if _hit[i].has(id) or n >= sk.bud_hits or _t - float(_last.get(id, -1.0)) < APART_HITS:
		return
	var first: bool = _hit[i].is_empty()
	_hit[i][id] = true
	_taken[id] = n + 1
	_last[id] = _t
	var k: float = _mults.get(id, en._damage_mult)
	if k <= 0.0:  # 누를 때 무적이던 적은 지금 배율 그대로 (SundialSkill과 같음)
		k = en._damage_mult
	if not ctx.hit(en, maxi(roundi(sk.damage * sk.bud_share * k / en._damage_mult), 1), false):
		return
	if first:
		SkillMultiHit.tick(ctx, en)  # 화면 밀림과 퍽은 꽃마다 한 번 (적마다 더하면 떼에서 화면이 크게 밀린다)
	else:
		HitImpact.on_enemy(en, ctx.from_pos(), SkillMultiHit.data().tick_step, ctx.spark_color(), ctx.hit_style())


func _bloom(i: int) -> void:
	var at := global_position + spots[i]
	for en in ctx.enemies_in_radius(at, sk.bud_radius):
		_strike(i, en)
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
		if z.is_in_group(DamageZone.GROUP):
			z.remove_from_group(DamageZone.GROUP)  # 작은 꽃자리는 무쇠 무사의 밟기를 부르지 않는다


func _draw() -> void:
	if sk == null:
		return
	for pass_i in 2:  # 꽃잎 밑의 옅은 분홍 먼저, 가지와 꽃 나중 (같은 그림끼리 모아 그리기를 묶는다)
		for i in spots.size():
			var t := _t - open_at(i)
			var k := grown(t)
			if k <= 0.0:
				continue
			var fade := clampf((sk.bud_time + DRY - t) / DRY, 0.0, 1.0)
			var out := spots[i].normalized()
			var unit := sk.bud_radius / ROOT.distance_to(MIDDLE)  # 그림 1px = 세계 px: 밑동은 큰 꽃 쪽 끝, 그림 가운데가 치는 자리 가운데
			draw_set_transform(spots[i] - out * sk.bud_radius, out.angle() - (MIDDLE - ROOT).angle(), Vector2.ONE * unit * k)
			if pass_i == 0:
				for f in BLOOMS:
					var s := f.z * clampf((t - 0.02) / POP, 0.0, 1.0)  # 가지가 뻗고 나서 꽃이 부푼다
					draw_texture_rect(WASH, Rect2(Vector2(f.x, f.y) - ROOT - Vector2.ONE * s * 0.5, Vector2.ONE * s), false, Color(sk.bud_wash, sk.bud_wash.a * fade))
			else:
				var pts := PackedVector2Array()
				var uvs := PackedVector2Array()
				for c in CUT:
					pts.append(c - ROOT)
					uvs.append(c / 256.0)
				draw_colored_polygon(pts, Color(sk.bud_tint, fade), uvs, FLOWER)
	for i in _open:  # 안으로 부는 꽃잎: 머리는 치는 자리를 따라가고 뒤로 흩어진다
		var t := _t - open_at(i) - BLOW_AFTER
		var dir := -spots[i].normalized()
		for j in PETALS:
			var s := _seeds[i * PETALS + j]
			var k := (t - s.y * 0.12) / maxf(sk.bud_blow_secs, 0.01)
			if k <= 0.0 or k >= 1.5:
				continue
			var at := lane(i, minf(k, 1.0)) + dir * 40.0 * maxf(k - 1.0, 0.0) + dir.orthogonal() * (s.x * sk.bud_blow_width * 0.85 + 14.0 * sin(k * 5.0 + s.z))
			draw_set_transform(at, s.z + k * 6.0, Vector2(1.0, 0.5 + 0.5 * absf(cos(k * 7.0 + s.z))))
			draw_texture_rect(PETAL, Rect2(-Vector2.ONE * PETAL_SIZE * 0.5, Vector2.ONE * PETAL_SIZE), false, Color(PETAL_LIT, clampf((1.5 - k) / 0.5, 0.0, 1.0)))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 피는 때에서 t초 지난 가지의 크기 (0 → 살짝 넘침 → 1). 치기 GROW초 전부터 뻗는다. 순수 계산.
static func grown(t: float) -> float:
	var k := clampf((t + GROW) / (GROW + POP), 0.0, 1.0)
	return 1.0 + 2.2 * pow(k - 1.0, 3.0) + 1.2 * pow(k - 1.0, 2.0) if k > 0.0 else 0.0
