class_name SundialTurnFx
extends Node2D
## 해시계 쓸어버리기 '도는 그늘' (32, 메인 12-26): 해시계의 첫 바늘에 바로 붙어 큰 바늘(SundialNeedle)이 그늘을 끌며 판 밖까지 한 바퀴 쓴다 (40: 판과 함께 끝난다). 그늘은 해시계 판 그림의 눈금 자리 (새 그림 없음).
## 지나는 순간 닿은 적마다 한 번 맞고, 졸병은 제자리에서 젖혀지며 느려진다. 바닥 층 (몸을 덮지 않음), 끝에 고리가 남지 않는다. 그리기 셋.
## 33: 바늘 뒤에 금빛 붓 띠가 꼬리가 갈라지며 따라 돌고, 맞은 졸병마다 별가루 (흐린 눈금 그늘만으로는 치는 것이 안 보였다). 띠의 바깥 끝 = 바늘의 끝.

const WAKE_UV := 0.76  ## 판 그림에서 눈금이 끝나고 구름무늬 테가 시작하는 자리 (반지름의 몫)
const WAKE_RINGS: Array[Vector2] = [Vector2(0.0, 0.4), Vector2(0.3, 1.0), Vector2(0.85, 1.0), Vector2(1.0, 0.0)]

var ctx: SkillContext
var skill: SundialSkill
var damage := 0
var d: SundialFormData
var start_ang := 0.0
var dir_sign := 1.0
var hits := 0
var time := 0.9  ## 한 바퀴 (판의 바늘과 같다)
var gen := 0
var _t := 0.0
var _brush: MeshInstance2D
var _done := {}
var _from := 0.0  # 지난 틱까지 돈 각


static func spawn(p_ctx: SkillContext, s: SundialSkill, at: Vector2, ang: float, p_damage: int) -> SundialTurnFx:
	var fx := SundialTurnFx.new()
	fx.ctx = p_ctx
	fx.skill = s
	fx.damage = p_damage
	fx.d = SundialFormData.get_default()
	fx.dir_sign = s.vfx_impact.piece_dir if s.vfx_impact else 1.0
	fx.time = s.vfx_impact.piece_sweep if s.vfx_impact else 0.9
	fx.gen = SundialForms.zone_of(p_ctx)
	fx.start_ang = ang
	p_ctx.add_to_world(fx, at)
	SjBrushMesh.under(fx)
	fx._brush = fx._make_brush()
	return fx


## 한 바퀴의 두 획 (그물 하나, 돌 때마다 새로 만들지 않는다): 셰이더의 머리가 바늘을 따라간다.
func _make_brush() -> MeshInstance2D:
	var ways: Array[PackedVector2Array] = []
	for at: float in [d.turn_brush_at.x, d.turn_brush_at.y]:
		var way := PackedVector2Array()
		for i in 65:
			way.append(Vector2.from_angle(start_ang + dir_sign * TAU * i / 64.0) * d.needle_reach * at)
		ways.append(way)
	var m := MeshInstance2D.new()
	m.mesh = SjBrushMesh.ribbons(ways, PackedFloat32Array([1.0, d.turn_brush_thin]))
	m.material = SjBrushMesh.material({"kind": 1, "thick": d.turn_brush_px, "fly": 1.0, "age": 0.0, "tail": 0.01, "heat": 0.22, "split": true, "ink": Color(StarThread.INK, 1.0)})
	# 눈금 그늘 위에 (밑이면 금빛이 올리브색으로 죽는다). 띠는 바늘 뒤로만 끌려 바늘을 덮지 않는다.
	m.visible = false
	add_child(m)
	return m


## 띠의 머리 = 바늘. 다 돌면 꼬리가 바늘을 따라잡으며 마른다.
func _sweep() -> void:
	var now := turned(_t) / TAU
	var left := clampf(1.0 - (_t - d.turn_grow - time) / d.turn_fade, 0.0, 1.0)
	_brush.visible = now > 0.01 and left > 0.0
	var m := _brush.material as ShaderMaterial
	m.set_shader_parameter("age", 1.0 - sqrt(1.0 - now))
	m.set_shader_parameter("tail", maxf(minf(now, d.turn_brush_long / TAU) * left, 0.01))
	m.set_shader_parameter("gone", (1.0 - left) * 0.7)


## 순수: age초에 바늘 그늘이 돈 각 (0~TAU): 판의 바늘과 같은 빠르기로 고르게.
func turned(age: float) -> float:
	return TAU * clampf((age - d.turn_grow) / time, 0.0, 1.0)


func _physics_process(delta: float) -> void:
	_t += delta
	if ctx.player == null or not is_instance_valid(ctx.player) or ctx.player.is_dead() or SundialForms.zone_of(ctx) != gen:
		queue_free()
		return
	if _t >= d.turn_grow and _t - delta < d.turn_grow + time:  # 다 돌면 그만 친다 (스러지는 그늘은 치지 않음)
		_cut(turned(_t))
	_sweep()
	queue_redraw()
	if _t >= d.turn_grow + time + d.turn_fade:
		queue_free()


## 그늘이 지금 지나는 각의 적 (적마다 한 번): 지난 틱부터 돈 만큼 + 바늘의 두께(turn_band)만큼 뒤까지. 이미 지나간 자리로 들어온 적은 안 맞는다.
func _cut(gone: float) -> void:
	var fresh := 0
	for en in ctx.enemies_in_radius(global_position, d.turn_reach):
		var id := en.get_instance_id()
		if _done.has(id) or not en.health.is_alive():
			continue
		var off := en.global_position - global_position
		if off.length() > d.turn_reach:  # 다른 변형과 같은 자: 몸 가운데까지
			continue
		var at := SweepRun.delay_of(global_position, en.global_position, start_ang, dir_sign, TAU)
		var under := off.length() <= en.body_radius * en.size_mult  # 바늘 뿌리를 밟고 선 적은 각과 상관없이
		if not under and ((at > gone and gone < TAU) or at < _from - d.turn_band):
			continue
		_done[id] = true
		if CritterSwat.is_boss_tier(en) or not JeongForms.strike(ctx, en, damage, false):  # 떼의 몫: 대장·중장은 지나간다
			continue
		hits += 1
		fresh += 1
		StarRayFx.burst(en.global_position + Vector2(0, -en.body_radius), 0.0, 0.0, false)  # 별가루만 (크기·수는 StarRayData)
		if en.health.is_alive():
			en.slow(d.turn_slow, d.turn_slow_time)
			if en.reaction:
				en.reaction.swell(d.turn_flinch, off.orthogonal() * -dir_sign)
	_from = gone
	if fresh > 0:
		ctx.shake(d.turn_shake)


func _draw() -> void:
	var a := clampf(1.0 - (_t - d.turn_grow - time) / d.turn_fade, 0.0, 1.0)
	var now := turned(_t)
	var span := minf(now, d.turn_wake) * a  # 다 돌면 그늘의 꼬리가 바늘을 따라잡으며 걷힌다
	wake(self, skill, start_ang + dir_sign * now, dir_sign, span, Color(d.wake_color, d.wake_color.a * a))
	var needle := SundialNeedle.new()
	for i in range(d.turn_trails, -1, -1):  # 뒤에 끌리는 잔상 → 바늘 (완성의 바늘과 같은 셈)
		var way := Vector2.from_angle(start_ang + dir_sign * (now - d.turn_gap * i))
		if i == 0 or now > d.turn_gap * i:
			needle.add(way * -d.needle_back, way * d.needle_reach, Color(1, 1, 1, a * (1.0 - float(i) / (d.turn_trails + 1)) * (1.0 if i == 0 else 0.45)))
	needle.flush(self)


## 바늘(head 각) 뒤로 span만큼 끌리는 그늘: 판 그림의 눈금 자리만, 뒤와 바깥으로 풀려 고리가 남지 않는다. 그리기 하나.
static func wake(c: CanvasItem, s: SundialSkill, head: float, side: float, span: float, color: Color) -> void:
	var tex: Texture2D = s.vfx_impact.decal if s and s.vfx_impact else null
	if tex == null or span <= 0.02 or color.a <= 0.0:
		return
	var r := SundialFormData.get_default().needle_reach
	var n := ceili(span / 0.12)
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	for i in n + 1:
		var dir := Vector2.from_angle(head - side * span * i / n)
		var a := color.a * (1.0 - float(i) / n)
		for ring: Vector2 in WAKE_RINGS:  # 자리, 짙기
			pts.append(dir * r * ring.x)
			uvs.append(Vector2.ONE * 0.5 + dir * 0.5 * WAKE_UV * ring.x)
			cols.append(Color(color, a * ring.y))
		if i < n:
			for j in WAKE_RINGS.size() - 1:
				var m := i * WAKE_RINGS.size() + j
				idx.append_array([m, m + 1, m + WAKE_RINGS.size(), m + 1, m + WAKE_RINGS.size() + 1, m + WAKE_RINGS.size()])
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(), idx, pts, cols, uvs, PackedInt32Array(), PackedFloat32Array(), tex.get_rid())
