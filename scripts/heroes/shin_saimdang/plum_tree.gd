class_name PlumTree
extends Node2D
## 매화 '더 넓게' (32): 첫 타는 29의 붓 고리와 휘도는 먹이 패만큼 커진 것 그대로 (PlumBlossomSkill). 그 고리가 지나간 자리에서 가지 묶음 셋이 붓으로 그어지고 꽃이 핀 뒤,
## 꽃잎이 안에서 바깥으로 한 번 불며 닿는 적을 치고 졸병을 바깥으로 날린다. 가지와 꽃은 바로 지고, 꽃잎 몇 장만 느려지는 자리에 내려앉는다. 0장은 예전 그림 그대로라 만들지 않는다.
## 가지와 꽃은 그 자리에서 그린다 (SaPlumBrush, 그리기 두 번). 적 아래 층 (SkillArtLayer). 수치는 PlumBlossomSkill의 tree_*와 wind_*.

enum { BARE, BIG, SIDE, BUD }  ## 잔가지 끝에 핀 것: 없음, 큰 꽃, 옆을 보는 작은 꽃, 봉오리
## 묶음 셋: 뿌리 각, 뻗는 쪽, 크기, 길이 (라디안), 고리에서 드나드는 몫들 (저마다 휜 모양이 다르다), 잔가지 [마디, 길이, 각, 핀 것], 가지 끝에 핀 것.
## 한 묶음에 큰 꽃 하나, 옆을 보는 작은 꽃 하나, 봉오리 한둘. 넓게가 많을수록 꽃이 느는 것이 아니라 고리와 가지가 길어진다. 세로 화면의 옆으로 잘리지 않게 위아래 쪽으로.
const CLUMPS: Array[Dictionary] = [
	{"at": 3.35, "dir": 1.0, "size": 1.0, "span": 1.0, "rings": [0.88, 0.86, 0.93, 0.98, 0.94, 0.97, 0.91], "tip": SIDE,
		"twigs": [[1, 0.6, -0.9, BARE], [2, 0.75, 0.85, BUD], [3, 0.5, -0.75, BIG], [4, 0.95, 0.8, BARE], [5, 0.7, -0.7, BUD]]},
	{"at": 6.05, "dir": -1.0, "size": 0.8, "span": 0.8, "rings": [1.0, 0.94, 0.88, 0.87, 0.92, 0.99, 1.0], "tip": BUD,
		"twigs": [[1, 0.7, 0.8, BUD], [2, 0.8, -0.7, SIDE], [4, 0.55, 0.9, BIG], [5, 0.6, -0.8, BARE]]},
	{"at": 1.0, "dir": 1.0, "size": 0.66, "span": 0.7, "rings": [0.84, 0.93, 0.99, 0.98, 0.91, 0.82, 0.74], "tip": BUD,
		"twigs": [[2, 0.9, -0.7, SIDE], [3, 0.45, 0.8, BIG], [4, 0.9, -0.6, BUD]]},
]
const FLOWER: Array[float] = [0.0, 140.0, 96.0, 68.0]  ## 핀 것마다 크기
const GROW := 0.2
const PETAL_SIZE := 58.0
const PETAL_LIT := Color(1.9, 1.6, 1.75)  ## 짙은 꽃잎 그림을 밝은 매화빛으로

var ctx: SkillContext
var sk: PlumBlossomSkill
var cards := 0
var reach := 0.0  ## 꽃잎이 치는 끝 (큰 매화의 맞는 반경, 화면 안)
var _clumps: Array[Dictionary] = []  ## {knots, root, twigs [[자리, 뻗음, 휘는 쪽, 굵기 몫, 마디 몫]], thick, late, flowers [[자리, 핀 것, 크기, 돌림, 향한 각, 늦음]]}
var _bark: Node2D
var _mults := {}  ## 누른 순간의 받는 피해 배율 (반격·처벌 배율이 큰 꽃에서 끊겨도 그대로 받게, BeatHits keep_cast_mult와 같다)
var _hit := {}    ## 꽃잎에 이미 맞은 적의 id
var _held := {}   ## 누를 때 이미 묶였거나 느려진 적의 id (화폭·발묵으로 모아 둔 떼는 흩지 않는다)
var _t := 0.0
var _seeds := PackedVector4Array()  ## 꽃잎마다 방향, 늦음, 도는 처음 각, 멀리 가는 몫 (그림만)


static func start(p_ctx: SkillContext, p_sk: PlumBlossomSkill, center: Vector2, p_cards: int) -> PlumTree:
	if p_ctx == null or p_cards <= 0 or p_sk.wind_share <= 0.0:
		return null
	var n := PlumTree.new()
	n.ctx = p_ctx
	n.sk = p_sk
	n.cards = p_cards
	n.reach = minf(p_sk.radius, p_sk.tree_reach_max)
	for en in p_ctx.enemies_in_radius(center, n.reach * 1.3):
		n._mults[en.get_instance_id()] = en._damage_mult
		if en.is_stunned() or en._slow_left > 0.0:
			n._held[en.get_instance_id()] = true
	var count := p_sk.wind_petals + p_sk.wind_petals_per_card * p_cards
	for i in count:
		n._seeds.append(Vector4(TAU * (i + VfxRng.range_f(-0.4, 0.4)) / count, VfxRng.range_f(0.0, 0.35), VfxRng.range_f(0.0, TAU), VfxRng.range_f(0.55, 1.0)))
	for i in CLUMPS.size() if p_sk.branch_ratio <= 0.0 else 0:  # 튀는 꽃잎을 고르면 가지와 꽃은 그 변형의 셋뿐 (꽃잎 바람과 그 타는 그대로)
		n._clumps.append(n._clump(CLUMPS[i], 0.05 * i))
	p_ctx.add_to_world(n, center)
	return n


func _ready() -> void:
	_bark = Node2D.new()
	_bark.show_behind_parent = true
	add_child(_bark)
	_bark.draw.connect(_paint_bark)


## 가지 묶음 하나의 모양: 뿌리에서 고리를 따라 굽이치며 뻗고, 굽은 자리에서 잔가지. 꽃은 잔가지 끝에 붙는다. 넓게가 많을수록 길다.
func _clump(c: Dictionary, late: float) -> Dictionary:
	var rings: Array = c["rings"]
	var last := rings.size() - 1
	var dir: float = c["dir"]
	var size: float = c["size"]
	var at: float = c["at"]
	var span := float(c["span"]) * (0.8 + 0.25 * cards)
	var knots := PackedVector2Array()
	for i in last + 1:
		knots.append(Vector2.from_angle(at + dir * span * i / last) * reach * 0.95 * float(rings[i]))
	var root := PackedVector2Array([knots[0].lerp(knots[1], 0.45), knots[0]])  # 고리를 따라 가늘게 빠지는 밑동
	for back: float in [0.17, 0.36, 0.55]:
		root.append(Vector2.from_angle(at - dir * back * sqrt(size)) * reach * 0.95 * (float(rings[0]) + 0.02 - 0.06 * back))
	var big := pow(size, 0.35)
	var twigs := []
	var flowers := []
	for t: Array in c["twigs"]:
		var q: int = t[0]
		var u := float(q) / last
		var go := (knots[q] - knots[q - 1]).normalized().rotated(float(t[2]) * dir) * (93.0 + 10.0 * cards) * pow(size, 0.4) * float(t[1])
		if (knots[q] + go * 0.8).length() > reach:  # 꽃이 맞는 끝보다 멀리 나가지 않게
			go *= 0.6
		var bend := 1.0 if float(t[2]) * dir < 0.0 else -1.0
		twigs.append([knots[q], go, bend, 0.55 - 0.3 * u, u])
		if int(t[3]) != BARE:  # 획이 끝에서 옅어지므로 꽃은 보이는 끝 (8할)에
			flowers.append([knots[q] + go * 0.8, t[3], FLOWER[t[3]] * big * VfxRng.range_f(0.92, 1.08), VfxRng.range_f(0.0, TAU), go.angle(), 0.2 * u])
	var end := SaBrushBatch.along(SaBrushBatch.curve(knots), 0.86)
	flowers.append([end, c["tip"], FLOWER[c["tip"]] * big, VfxRng.range_f(0.0, TAU), (knots[last] - knots[last - 1]).angle(), 0.2])
	return {"knots": knots, "root": root, "twigs": twigs, "thick": (44.0 + 4.0 * cards) * pow(size, 0.7), "late": late, "flowers": flowers}


## 꽃잎 바람의 앞이 간 거리 (누르고 t초). 안에서 빨리 나가 끝에서 느려진다.
func front(t: float) -> float:
	return reach * StrokeReveal.ease_out(clampf((t - sk.wind_at) / maxf(sk.wind_secs, 0.01), 0.0, 1.0))


func life() -> float:
	return maxf(sk.field_time, sk.wind_at + sk.wind_secs + 0.3)


func _physics_process(delta: float) -> void:
	_t += delta
	if _t >= sk.wind_at and _t - delta < sk.wind_at + sk.wind_secs:
		var was := ctx.origin
		ctx.origin = global_position  # 튐과 밀림도 매화에서 바깥으로 (그사이 영웅이 내달렸어도)
		for en in ctx.enemies_in_radius(global_position, front(_t)):
			_strike(en)
		ctx.origin = was
	if _t >= life():
		queue_free()
	if _t < sk.wind_at + sk.wind_secs + 0.5 or _dry() > 0.0:  # 내려앉은 꽃잎은 마르기 전까지 그대로라 다시 그리지 않는다
		_bark.queue_redraw()
		queue_redraw()


## 꽃잎이 적 하나를 한 번 치고 (대장·중장은 빼고: 넓게는 떼의 몫, 대장에게는 큰 나비가 한 방이다) 졸병은 바깥으로 날린다 (갑옷·우두머리는 ComboSteps.launch의 배율대로). 지금 무적이면 몫을 쓰지 않는다.
func _strike(en: Enemy) -> void:
	if not is_instance_valid(en) or not en.health.is_alive() or en._damage_mult <= 0.0 or not en.health.damageable or en.data.is_boss or en.data.boss_feel != null:
		return
	var id := en.get_instance_id()
	if _hit.has(id):
		return
	var first := _hit.is_empty()
	_hit[id] = true
	var k: float = _mults.get(id, en._damage_mult)
	if k <= 0.0:  # 누를 때 무적이던 적은 지금 배율 그대로 (SundialSkill과 같음)
		k = en._damage_mult
	if not ctx.hit(en, maxi(roundi(sk.damage * sk.wind_share * cards * k / en._damage_mult), 1), false):
		return
	if en.health.is_alive() and not _held.has(id):
		ComboSteps.push_out(en, global_position, sk.wind_launch, 0.0)
	if first:
		SkillMultiHit.tick(ctx, en)  # 화면 밀림과 퍽은 한 번 (적마다 더하면 떼에서 화면이 크게 밀린다)
	else:
		HitImpact.on_enemy(en, ctx.from_pos(), SkillMultiHit.data().tick_step, ctx.spark_color(), ctx.hit_style())


## 가지와 꽃이 함께 지는 몫 (0~1): 꽃잎이 다 떠나면 바로 (누르고 55틀 안).
func _gone() -> float:
	return clampf((_t - sk.wind_at - sk.wind_secs) / 0.3, 0.0, 1.0)


## 내려앉은 꽃잎이 마르는 몫 (0~1).
func _dry() -> float:
	return clampf((_t - life() + 0.4) / 0.4, 0.0, 1.0)


## 가지: 묶음마다 조금씩 늦게, 뿌리에서 끝으로 그어지고 붓이 지나간 마디에서 잔가지가 난다.
func _paint_bark() -> void:
	var b := SaBrushBatch.new()
	var a := 1.0 - _gone()
	for c in _clumps:
		var k := (_t - sk.tree_at - float(c["late"])) / GROW  # 1을 넘어서도 간다: 끝 쪽 잔가지까지 다 뻗게
		if k <= 0.0:
			continue
		var thick: float = c["thick"]
		for t: Array in c["twigs"]:
			SaPlumBrush.twig(b, t[0], t[1], t[2], thick * float(t[3]), a, 0.0, clampf((k - float(t[4])) * 3.0, 0.0, 1.0))
		SaPlumBrush.branch(b, c["knots"], thick, a, 0.0, minf(k, 1.0))
		SaPlumBrush.branch(b, c["root"], thick, a, 0.0, minf(k * 3.0, 1.0))
	b.flush(_bark, SaBrushBatch.STREAK)


## 꽃과 바람에 날리는 꽃잎 (한 묶음).
func _draw() -> void:
	if sk == null:
		return
	var b := SaBrushBatch.new()
	for c in _clumps:
		for f: Array in c["flowers"]:
			var open := clampf((_t - sk.tree_at - float(c["late"]) - 0.07 - float(f[5])) / 0.16, 0.0, 1.0)
			if int(f[1]) == BUD:
				SaPlumBrush.bud(b, f[0], f[2], f[4], open, _gone())
			else:
				var side := int(f[1]) == SIDE
				SaPlumBrush.bloom(b, f[0], f[2], f[3], 0.45 if side else 0.88, open, _gone(), 1.0, float(f[4]) + PI * 0.5)
	for i in _seeds.size():
		var s := _seeds[i]
		var k := (_t - sk.wind_at) / maxf(sk.wind_secs, 0.01) - s.y
		var lands := i % 2 == 0  # 절반은 느려지는 자리 안에 내려앉아 그 자리를 알린다
		if k <= 0.0 or (k >= 1.4 and not lands):
			continue
		k = minf(k, 1.4)
		var far := reach * lerpf(0.12, s.w * (sk.field_k if lands else 1.05), StrokeReveal.ease_out(minf(k, 1.0))) + 30.0 * maxf(k - 1.0, 0.0)
		var a := clampf((1.4 - k) / 0.5, 0.0, 1.0)
		if lands:
			a = lerpf(sk.tree_rest, 1.0, a) * (1.0 - _dry())
		b.piece(Vector2.from_angle(s.x + 0.5 * k) * far, Vector2(1.0, 0.5 + 0.5 * absf(cos(k * 6.0 + s.z))) * PETAL_SIZE * (s.w if lands else 1.0), s.z + k * 5.0, Color(PETAL_LIT, a))
	b.flush(self, SaPlumBrush.PETAL)
