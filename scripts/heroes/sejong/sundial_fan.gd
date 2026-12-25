class_name SundialFan
extends DamageZone
## 해시계 넓게 = 바늘 그림자가 넓어진다 (32): 도는 바늘 뒤로 먹 그늘이 부채로 끌리고, 장마다 더 넓다.
## 그늘이 지나는 적은 약하게 한 번 더 맞는다 (해시계 피해 × fan_share × 장 수, 발동마다 적 하나에 한 번). 0장에는 없다.
## 새로 얹는 것이 아니라 바늘 뒤 잔상 둘(VfxPieces)이 이 그늘 한 겹으로 바뀐다. 적 아래 바닥 층 (SkillArtLayer).
## 도는 그늘은 바늘과 함께 끝난다: 변형 '남는 그늘'(SundialShade)은 판에 남아 늦추기만 한다. 새 그림 없음 (마른 붓 획).

const ART := preload("res://assets/vfx/brush_line.png")
const PIECES := 18
const TIP := 0.55    ## 바늘 끝 (반경의 몫)
const INNER := 0.08  ## 축 (반경의 몫)

var skill: SundialSkill
var cards := 0
var start_ang := 0.0
var dir_sign := 1.0
var sweep := 0.9
var turns := 1
var _hit := {}
var _mults := {}  # 발동 순간의 피해 배율 (반격 배율이 도중에 풀려도, SundialSkill 뒤 바퀴와 같음)


static func start(p_ctx: SkillContext, s: SundialSkill, center: Vector2, targets: Array[Enemy], p_turns: int, p_cards: int) -> SundialFan:
	var v := s.vfx_impact
	if p_cards <= 0 or s.fan_share <= 0.0 or v == null or v.piece_sweep <= 0.0:
		return null
	var z := SundialFan.new()
	z.ctx = p_ctx
	z.skill = s
	z.cards = p_cards
	z.radius = s.radius
	z.damage = 0
	z.turns = p_turns
	z.sweep = v.piece_sweep
	z.dir_sign = v.piece_dir
	z.start_ang = p_ctx.player.facing.angle() if p_ctx.player.facing.length_squared() > 0.0001 else -PI * 0.5
	z.duration = z.sweep * (p_turns + z.width() / TAU)
	for en in targets:
		z._mults[en.get_instance_id()] = en._damage_mult
	p_ctx.add_to_world(z, center)
	return z


## 부채의 너비 (라디안): 장마다 넓어진다.
func width() -> float:
	return deg_to_rad(skill.fan_deg + skill.fan_deg_per_card * cards)


## 바늘이 돈 각 (라디안). 다 돈 뒤에도 셈은 이어져 꼬리가 바늘을 따라잡으며 닫힌다.
func turned() -> float:
	return TAU * _age / sweep


## 이 자리가 바늘보다 얼마나 뒤인가 (라디안). 아직 안 지났거나 이미 닫힌 자리는 -1.
func behind(pos: Vector2) -> float:
	var off := pos - global_position
	var p := turned()
	var d := fposmod(p - dir_sign * (off.angle() - start_ang), TAU)
	return d if p - d >= 0.0 and p - d <= TAU * turns else -1.0


func _physics_process(delta: float) -> void:
	_age += delta
	var w := width()
	for en in ctx.enemies_in_radius(global_position, radius):
		var id := en.get_instance_id()
		if _hit.has(id) or not en.health.is_alive():
			continue
		var d := behind(en.global_position)
		if d < w * 0.5 or d > w:  # 그늘 한가운데에 들 때: 바늘의 한 대와 겹치지 않게
			continue
		_hit[id] = true
		var dmg := skill.damage * skill.fan_share * cards
		var now: float = en._damage_mult
		if now > 0.0:
			dmg *= float(_mults.get(id, now)) / now
		if ctx.fx:
			ctx.fx.number_scale = skill.more_number
		ctx.tick_hit(en, maxi(roundi(dmg), 1))
		if ctx.fx:
			ctx.fx.number_scale = 1.0
	if _age >= duration:
		queue_free()
	queue_redraw()


func _draw() -> void:
	if skill == null:
		return
	var p := turned()
	var head := minf(p, TAU * turns)
	var tail := maxf(p - width(), 0.0)
	if head - tail < 0.01:
		return
	var r := radius + skill.ring_edge_px
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	for i in PIECES + 1:
		var at := lerpf(tail, head, float(i) / PIECES)
		var u := clampf(1.0 - (p - at) / width(), 0.0, 1.0)  # 1 = 바늘, 0 = 꼬리
		var c := Color(skill.fan_color, skill.fan_color.a * pow(minf(u * 1.8, 1.0), 0.8))
		var dir := Vector2.from_angle(start_ang + dir_sign * at)
		var out := lerpf(TIP, 1.0, smoothstep(0.0, 0.35, (p - at) / width()))  # 바늘 끝에서 시작해 닿는 끝까지 붓처럼 퍼진다 (네모난 머리 없이)
		for side in 2:
			pts.append(dir * r * (INNER if side == 0 else out))
			uvs.append(Vector2(u * 0.6, float(side)))
			cols.append(c)
		if i > 0:
			var m := pts.size() - 2
			idx.append_array([m - 2, m - 1, m, m, m - 1, m + 1])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols, uvs, PackedInt32Array(), PackedFloat32Array(), ART.get_rid())
