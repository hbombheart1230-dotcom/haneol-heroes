class_name PlumTree
extends Node2D
## 매화 '더 넓게' (32): 첫 타는 29의 붓 고리와 휘도는 먹이 패만큼 커진 것 그대로 (PlumBlossomSkill). 그 고리가 지나간 자리에서 가지 묶음 셋이 붓으로 그어지고 꽃이 핀 뒤,
## 꽃잎이 안에서 바깥으로 한 번 불며 닿는 적을 치고 졸병을 바깥으로 날린다. 0장은 예전 그림 그대로라 만들지 않는다.
## 가지와 꽃은 그 자리에서 그린다 (SaPlumBrush, 그리기 두 번). 적 아래 층 (SkillArtLayer). 수치는 PlumBlossomSkill의 tree_*와 wind_*.

## 묶음 셋 [고리 위의 뿌리 각, 뻗는 쪽, 크기]: 크기와 각도를 달리해 고리 둘레에 (오른쪽도 비지 않게, 세로 화면의 옆으로 잘리지 않게 위아래 쪽으로).
const CLUMPS: Array[Vector3] = [Vector3(3.35, 1.0, 1.0), Vector3(5.25, 1.0, 0.72), Vector3(1.1, 1.0, 0.54)]
const KNOTS := 6
const WAVE: Array[float] = [0.0, -1.0, 1.1, -0.5, 1.2, -1.0, 0.3]    ## 꺾이는 자리가 고리에서 드나드는 몫
const TWIGS: Array[float] = [0.0, 1.7, 1.15, 1.5, 0.9, 1.1]          ## 꺾인 자리마다 잔가지 길이 (마디의 몫)
const ORDER: Array[int] = [0, 2, 5, 3, 1, 4, 6]                      ## 꽃이 피는 자리의 차례 (잔가지 끝 다섯, 가지 끝, 가운데 마디)
const GROW := 0.2
const PETAL_SIZE := 58.0
const PETAL_LIT := Color(1.9, 1.6, 1.75)  ## 짙은 꽃잎 그림을 밝은 매화빛으로

var ctx: SkillContext
var sk: PlumBlossomSkill
var cards := 0
var reach := 0.0  ## 꽃잎이 치는 끝 (큰 매화의 맞는 반경, 화면 안)
var _clumps: Array[Dictionary] = []  ## {knots, twigs [[자리, 뻗음]], thick, late, flowers [[자리, 크기, 돌림, 기울기, 늦음]]}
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
	for i in CLUMPS.size():
		n._clumps.append(n._clump(CLUMPS[i], 0.05 * i))
	p_ctx.add_to_world(n, center)
	return n


func _ready() -> void:
	_bark = Node2D.new()
	_bark.show_behind_parent = true
	add_child(_bark)
	_bark.draw.connect(_paint_bark)


## 가지 묶음 하나의 모양: 뿌리에서 고리를 따라 굽이치며 뻗고, 굽은 자리마다 안팎으로 잔가지. 넓게가 많을수록 길고 꽃이 많다. 순수 셈.
func _clump(c: Vector3, late: float) -> Dictionary:
	var knots := PackedVector2Array()
	var span := (1.05 + 0.12 * cards) * pow(c.z, 0.6) * c.y
	for i in KNOTS + 1:
		var u := float(i) / KNOTS
		knots.append(Vector2.from_angle(c.x + span * u) * reach * (0.88 + 0.08 * sin(u * 2.6) + 0.022 * WAVE[i]))
	var twigs := []
	var spots := []
	for i in range(1, KNOTS):
		var go := (knots[i] - knots[i - 1]).rotated((0.85 if i % 2 == 1 else -0.85) * c.y) * TWIGS[i] * (1.0 + 0.08 * cards)
		if (knots[i] + go).length() > reach:  # 고리 밖으로 길게 삐져나가지 않게
			go *= 0.55
		twigs.append([knots[i], go])
		spots.append(knots[i] + go)
	spots.append(knots[KNOTS])
	spots.append(knots[2])
	var flowers := []
	for j in mini(3 + cards, ORDER.size()):
		flowers.append([spots[ORDER[j]], (108.0 if j % 3 == 0 else 90.0) * pow(c.z, 0.4) * VfxRng.range_f(0.8, 1.1), VfxRng.range_f(0.0, TAU), VfxRng.range_f(0.75, 1.0), 0.03 * j])
	return {"knots": knots, "twigs": twigs, "thick": (46.0 + 3.0 * cards) * pow(c.z, 0.7), "late": late, "flowers": flowers, "size": c.z}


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
	_bark.queue_redraw()
	queue_redraw()


## 꽃잎이 적 하나를 한 번 치고 (대장·중장은 빼고: 넓게는 떼의 몫, 대장에게는 큰 나비가 한 방이다) 졸병은 바깥으로 날린다 (갑옷·우두머리는 ComboSteps.launch의 배율대로). 지금 무적이면 몫을 쓰지 않는다.
func _strike(en: Enemy) -> void:
	if not is_instance_valid(en) or not en.health.is_alive() or en._damage_mult <= 0.0 or en.data.is_boss or en.data.boss_feel != null:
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


## 끝에서 마르는 몫 (0~1).
func _dry() -> float:
	return clampf((_t - life() + 0.4) / 0.4, 0.0, 1.0)


## 진하기: 꽃잎이 떠난 뒤 옅게 가라앉아 꽃자리로 남는다.
func _calm() -> float:
	return lerpf(1.0, sk.tree_rest, clampf((_t - sk.wind_at - sk.wind_secs) / 0.4, 0.0, 1.0))


## 가지: 묶음마다 조금씩 늦게, 뿌리에서 끝으로 그어지고 붓이 지나간 마디에서 잔가지가 난다.
func _paint_bark() -> void:
	var b := SaBrushBatch.new()
	var a := _calm() * (1.0 - _dry())
	for c in _clumps:
		var k := clampf((_t - sk.tree_at - float(c["late"])) / GROW, 0.0, 1.0)
		if k <= 0.0:
			continue
		var knots: PackedVector2Array = c["knots"]
		var thick: float = c["thick"]
		SaPlumBrush.branch(b, knots, thick, a, _dry() * 0.7, k)
		SaPlumBrush.branch(b, PackedVector2Array([knots[0].lerp(knots[1], 0.25), knots[0], knots[0].rotated(-0.16 * float(c["size"])) * 1.03, knots[0].rotated(-0.32 * float(c["size"])) * 1.06]), thick, a, _dry() * 0.7, minf(k * 3.0, 1.0))  # 고리를 따라 빠지는 밑동
		var twigs: Array = c["twigs"]
		for i in twigs.size():
			SaPlumBrush.twig(b, twigs[i][0], twigs[i][1], 1.0 if i % 2 == 0 else -1.0, thick * lerpf(0.55, 0.2, float(i + 1) / KNOTS), a, _dry() * 0.7, clampf((k - float(i + 1) / KNOTS) * 3.0, 0.0, 1.0))
	b.flush(_bark, SaBrushBatch.STREAK)


## 꽃과 바람에 날리는 꽃잎 (한 묶음).
func _draw() -> void:
	if sk == null:
		return
	var b := SaBrushBatch.new()
	for c in _clumps:
		for f: Array in c["flowers"]:
			var open := clampf((_t - sk.tree_at - float(c["late"]) - 0.06 - float(f[4])) / 0.16, 0.0, 1.0)
			SaPlumBrush.bloom(b, f[0], f[1], f[2], f[3], open, _dry(), _calm())
	for s in _seeds:
		var k := (_t - sk.wind_at) / maxf(sk.wind_secs, 0.01) - s.y
		if k <= 0.0 or k >= 1.4:
			continue
		var far := reach * lerpf(0.12, s.w * 1.05, StrokeReveal.ease_out(minf(k, 1.0))) + 30.0 * maxf(k - 1.0, 0.0)
		b.piece(Vector2.from_angle(s.x + 0.5 * k) * far, Vector2(1.0, 0.5 + 0.5 * absf(cos(k * 6.0 + s.z))) * PETAL_SIZE, s.z + k * 5.0, Color(PETAL_LIT, clampf((1.4 - k) / 0.5, 0.0, 1.0)))
	b.flush(self, SaPlumBrush.PETAL)
