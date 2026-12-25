class_name PlumTree
extends Node2D
## 매화 '더 넓게' (32): 한 그루가 통째로 더 크게 핀다. 줄기에서 바깥으로 붓이 그어지고(StrokeReveal의 획 셰이더), 넓게가 많을수록 바깥 꽃까지 핀 뒤,
## 꽃잎이 안에서 바깥으로 한 번 불며 닿는 적을 치고 졸병을 바깥으로 날린다. 0장은 예전 그림 그대로라 만들지 않는다.
## 겹은 둘: 매화 그림 한 장(터짐 그림과 꽃자리 그림을 대신한다)과 꽃잎. 적 아래 층 (SkillArtLayer). 수치는 PlumBlossomSkill의 tree_*와 wind_*.

const ART := preload("res://assets/vfx/plum.png")
const PETAL := preload("res://assets/vfx/plum_petal.png")
const ART_FILL := 0.87          ## 그림에서 보이는 매화의 반지름 몫
const ROOT := Vector2(0.19, 0.62)  ## 줄기 밑동 (그림 UV)
const FAR := 0.84               ## 밑동에서 가장 먼 꽃잎까지 (UV)
const PETAL_SIZE := 58.0
const PETAL_LIT := Color(1.9, 1.6, 1.75)  ## 짙은 꽃잎 그림을 밝은 매화빛으로

var ctx: SkillContext
var sk: PlumBlossomSkill
var cards := 0
var reach := 0.0  ## 꽃잎이 치는 끝 (큰 매화의 맞는 반경, 화면 안)
var art: Sprite2D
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
	p_ctx.add_to_world(n, center)
	return n


func _ready() -> void:
	art = Sprite2D.new()
	art.texture = ART
	art.scale = Vector2.ONE * art_side() / ART.get_width()
	art.show_behind_parent = true
	add_child(art)
	StrokeReveal.attach(art)
	var m := art.material as ShaderMaterial
	if m:
		m.set_shader_parameter("root", Vector3(ROOT.x, ROOT.y, FAR))
		m.set_shader_parameter("bloom_to", sk.tree_bloom[mini(cards, sk.tree_bloom.size()) - 1])
		m.set_shader_parameter("paint", 0.3)  # 가지 먼저, 꽃 나중
	_shade()


## 그림 한 변(px): 보이는 매화의 반지름 = 맞는 반경 × tree_over.
func art_side() -> float:
	return 2.0 * reach * sk.tree_over[mini(cards, sk.tree_over.size()) - 1] / ART_FILL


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
	_shade()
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


## 매화 그림: 그어지고 → 꽃잎이 떠나면 옅게 가라앉아 꽃자리로 남고 → 끝에서 붓이 마른다.
func _shade() -> void:
	if art == null:
		return
	StrokeReveal.update(art, _t + sk.tree_draw * 0.25, life(), sk.tree_draw)
	var calm := clampf((_t - sk.wind_at - sk.wind_secs) / 0.4, 0.0, 1.0)
	art.modulate = Color(sk.tree_tint, lerpf(sk.tree_tint.a, sk.tree_rest, calm))


func _draw() -> void:
	if sk == null:
		return
	for s in _seeds:
		var k := (_t - sk.wind_at) / maxf(sk.wind_secs, 0.01) - s.y
		if k <= 0.0 or k >= 1.4:
			continue
		var far := reach * lerpf(0.12, s.w * 1.05, StrokeReveal.ease_out(minf(k, 1.0))) + 30.0 * maxf(k - 1.0, 0.0)
		draw_set_transform(Vector2.from_angle(s.x + 0.5 * k) * far, s.z + k * 5.0, Vector2(1.0, 0.5 + 0.5 * absf(cos(k * 6.0 + s.z))))
		draw_texture_rect(PETAL, Rect2(-Vector2.ONE * PETAL_SIZE * 0.5, Vector2.ONE * PETAL_SIZE), false, Color(PETAL_LIT, clampf((1.4 - k) / 0.5, 0.0, 1.0)))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
