class_name SundialTurnFx
extends Node2D
## 해시계 쓸어버리기 '도는 그늘' (32, 메인 12-26): 판이 깨진 자리에서 바늘의 그림자가 긴 붓 획 하나로 뻗어 한 바퀴 쓴다.
## 지나는 순간 닿은 적마다 한 번 맞고, 졸병은 제자리에서 젖혀지며 느려진다. 바닥 층 (몸을 덮지 않음), 끝에 고리가 남지 않는다. 그리기 하나.

const SEG := 10

var ctx: SkillContext
var damage := 0
var d: SundialFormData
var start_ang := 0.0
var dir_sign := 1.0
var hits := 0
var _t := 0.0
var _done := {}
var _from := 0.0  # 지난 틱까지 돈 각


static func spawn(p_ctx: SkillContext, s: SundialSkill, at: Vector2, p_damage: int) -> SundialTurnFx:
	var fx := SundialTurnFx.new()
	fx.ctx = p_ctx
	fx.damage = p_damage
	fx.d = SundialFormData.get_default()
	fx.dir_sign = s.vfx_impact.piece_dir if s.vfx_impact else 1.0
	fx.start_ang = p_ctx.player.facing.angle() if p_ctx.player.facing.length_squared() > 0.0001 else -PI * 0.5
	p_ctx.add_to_world(fx, at)
	SjBrushMesh.under(fx)
	return fx


## 순수: age초에 바늘 그늘이 돈 각 (0~TAU). 천천히 떼어 빠르게 돌고 끝에서 멎는다.
func turned(age: float) -> float:
	var k := clampf((age - d.turn_grow) / d.turn_time, 0.0, 1.0)
	return TAU * k * k * (3.0 - 2.0 * k)


func _physics_process(delta: float) -> void:
	_t += delta
	if ctx.player == null or not is_instance_valid(ctx.player) or ctx.player.is_dead():
		queue_free()
		return
	if _t >= d.turn_grow and _t - delta < d.turn_grow + d.turn_time:  # 다 돌면 그만 친다 (스러지는 그늘은 치지 않음)
		_cut(turned(_t))
	queue_redraw()
	if _t >= d.turn_grow + d.turn_time + d.turn_fade:
		queue_free()


## 그늘이 지금 지나는 각의 적 (적마다 한 번): 지난 틱부터 돈 만큼 + 그늘의 두께(turn_band)만큼 뒤까지. 이미 지나간 자리로 들어온 적은 안 맞는다.
## 끝은 뒤로 휘어 있으니 먼 적은 조금 늦게.
func _cut(gone: float) -> void:
	var fresh := 0
	for en in ctx.enemies_in_radius(global_position, d.turn_reach):
		var id := en.get_instance_id()
		if _done.has(id) or not en.health.is_alive():
			continue
		var off := en.global_position - global_position
		if off.length() > d.turn_reach:  # 다른 변형과 같은 자: 몸 가운데까지
			continue
		var late := d.turn_bend * pow(clampf(off.length() / d.turn_reach, 0.0, 1.0), 2.0)
		var at := SweepRun.delay_of(global_position, en.global_position, start_ang, dir_sign, TAU)
		var under := off.length() <= en.body_radius * en.size_mult  # 바늘 뿌리를 밟고 선 적은 각과 상관없이
		if not under and ((at > gone - late and gone < TAU) or at < _from - late - d.turn_band):
			continue
		_done[id] = true
		if CritterSwat.is_boss_tier(en) or not JeongForms.strike(ctx, en, damage, false):  # 떼의 몫: 대장·중장은 지나간다
			continue
		hits += 1
		fresh += 1
		if en.health.is_alive():
			en.slow(d.turn_slow, d.turn_slow_time)
			if en.reaction:
				en.reaction.swell(d.turn_flinch, off.orthogonal() * -dir_sign)
	_from = gone
	if fresh > 0:
		ctx.shake(d.turn_shake)


func _draw() -> void:
	var a := clampf(1.0 - (_t - d.turn_grow - d.turn_time) / d.turn_fade, 0.0, 1.0)
	var grow := clampf(_t / d.turn_grow, 0.0, 1.0)
	grow = 1.0 - pow(1.0 - grow, 3.0)
	var brush := ShadeStroke.new()
	var now := turned(_t)
	for i in range(d.turn_trails, -1, -1):  # 뒤에 끌리는 마른 붓결 → 그늘
		var back := now - d.turn_gap * i
		if back < 0.0:
			continue
		var k := float(i) / (d.turn_trails + 1)
		brush.add(_way(back, grow, 1.0 - 0.1 * i), d.turn_px * (1.0 - 0.45 * k), Color(d.shade_color, d.shade_color.a * a * pow(1.0 - k, 2.0)), d.turn_soft, dir_sign)
	var rim := _way(now, grow, 0.99)  # 앞날의 금빛 마른 붓 결 한 줄: 그늘의 도는 쪽 가장자리
	for q in rim.size():
		rim[q] -= rim[q].orthogonal().normalized() * dir_sign * d.turn_px * 0.3 * minf(q / 4.0, 1.0)
	brush.add(rim, d.turn_px * d.edge_px, Color(d.edge_color, d.edge_color.a * a), 0.0, dir_sign)
	brush.flush(self)


## 그늘 한 획의 길 (노드 기준): 가운데서 끝으로, 끝은 뒤로 휜다.
func _way(ang: float, grow: float, far: float) -> PackedVector2Array:
	var way := PackedVector2Array()
	for q in SEG:
		var f := float(q) / (SEG - 1)
		way.append(Vector2.from_angle(start_ang + dir_sign * (ang - d.turn_bend * f * f)) * lerpf(18.0, d.turn_reach * grow * far, f))
	return way


## 붓 획 여럿을 그리기 한 번으로 (가운데 쪽은 가늘고 끝으로 갈수록 굵어졌다가 갈라진 끝).
class ShadeStroke:
	var _pts := PackedVector2Array()
	var _cols := PackedColorArray()
	var _uvs := PackedVector2Array()
	var _idx := PackedInt32Array()

	## soft = 도는 뒤쪽 가장자리의 진하기 몫 (앞쪽은 1).
	func add(way: PackedVector2Array, px: float, c: Color, soft := 1.0, turn := 1.0) -> void:
		var back := Color(c, c.a * soft)
		for k in way.size():
			var f := float(k) / (way.size() - 1)
			var side := (way[mini(k + 1, way.size() - 1)] - way[maxi(k - 1, 0)]).orthogonal().normalized() * px * 0.5
			var n := _pts.size()
			_pts.append_array([way[k] - side, way[k] + side])
			_cols.append_array([c, back] if turn > 0.0 else [back, c])
			_uvs.append_array([Vector2(1.0 - f, 0), Vector2(1.0 - f, 1)])  # 뾰족한 쪽이 가운데, 갈라진 쪽이 끝
			if k > 0:
				_idx.append_array([n - 2, n - 1, n, n - 1, n + 1, n])

	func flush(c: CanvasItem) -> void:
		if not _idx.is_empty():
			RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(), _idx, _pts, _cols, _uvs, PackedInt32Array(), PackedFloat32Array(), StarTail.ART.get_rid())
