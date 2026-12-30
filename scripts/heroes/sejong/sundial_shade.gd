class_name SundialShade
extends DamageZone
## 해시계 큰 변형 '남는 그늘' (패 v4, 메인 12-24): 바늘이 쓸고 간 부채 자리가 shade_time초 남아, 그 안의 적과 새로 들어온 적을 느리게 한다 (피해 없음).
## 새 그림 없음: 해시계 판 그림(vfx_impact.decal)을 바늘이 지난 조각부터 차례로 깔고 차례로 걷는다. 속은 옅은 그늘, 테의 구름무늬는 바깥으로 풀리며 희미하게 남는다
## (31: 판 전체를 먹빛으로 깔아 완성이 패 0장보다 칙칙해 보였다). 해시계 판보다 아래에 깔아 도는 금빛 판을 덮지 않는다. 붉은빛 없음 (예고로 읽히지 않게).

const TICK := 0.1
const HOLD := 0.3  # 한 번에 거는 느려짐(초): 나가면 곧 풀린다
const PIECES := 24

var skill: SundialSkill
var start_ang := 0.0
var dir_sign := 1.0
var sweep := 0.9
var turns := 1
var _wait := 0.0
var _gauged := {}  # 느려짐이 안 걸리는 우두머리: 무력화 게이지는 한 번만


static func lay(p_ctx: SkillContext, s: SundialSkill, center: Vector2, p_turns: int) -> SundialShade:
	var z := SundialShade.new()
	var v := s.vfx_impact
	z.ctx = p_ctx
	z.skill = s
	z.radius = s.radius
	z.damage = 0
	z.turns = p_turns
	z.sweep = v.piece_sweep if v else 0.9
	z.dir_sign = v.piece_dir if v else 1.0
	z.start_ang = p_ctx.player.facing.angle() if p_ctx.player.facing.length_squared() > 0.0001 else -PI * 0.5
	z.duration = z.sweep * p_turns + s.shade_time
	p_ctx.add_to_world(z, center)
	var f := Feedback.instance
	if f and is_instance_valid(f.decals) and f.decals.is_inside_tree():  # 판 그림(VfxDecals)보다 먼저 그린다
		z.reparent(f.decals.get_parent())
		z.z_as_relative = f.decals.z_as_relative
		z.z_index = f.decals.z_index
		z.get_parent().move_child(z, f.decals.get_index())
	return z


## 순수: 바늘이 at초에 지나는 자리가 age에 얼마나 짙은가 (0 = 없음). 마지막 바퀴가 지난 뒤 shade_time초 남는다.
func depth(at: float) -> float:
	var left := at + sweep * (turns - 1) + skill.shade_time - _age
	return clampf((_age - at) / 0.12, 0.0, 1.0) * clampf(left / 0.6, 0.0, 1.0)


## 순수: 그림의 짙기. 변형을 고른 판은 마지막 타(바늘이 꽂힘 · 그늘이 다 돎) 뒤 shade_out초에 판 전체가 고르게 옅어진다
## (38: 조각 차례로 걷히며 반쪽 원이 1초 넘게 남아 보였다). 느려짐은 depth 그대로.
func ink(at: float) -> float:
	if not SundialForms.picked(skill):
		return depth(at)
	var gone := (_age - sweep * turns - SundialForms.last_hit(skill)) / SundialFormData.get_default().shade_out
	return clampf((_age - at) / 0.12, 0.0, 1.0) * clampf(1.0 - gone, 0.0, 1.0)


func _physics_process(delta: float) -> void:
	if ctx and over():  # DamageZone와 같은 규칙
		queue_free()
		return
	_age += delta
	_wait -= delta
	if _wait <= 0.0 and ctx:
		_wait += TICK
		for en in ctx.enemies_in_radius(global_position, radius):
			if not en.health.is_alive() or depth(SweepRun.delay_of(global_position, en.global_position, start_ang, dir_sign, sweep)) <= 0.0:
				continue
			if BossBreak.immune(en):
				if _gauged.has(en.get_instance_id()):
					continue
				_gauged[en.get_instance_id()] = true
			en.slow(skill.slow_factor, HOLD)
	if _age >= duration:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var tex: Texture2D = skill.vfx_impact.decal if skill and skill.vfx_impact else null
	if tex == null:
		return
	var r := radius + skill.ring_edge_px
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	for i in PIECES:
		var a := ink(sweep * i / PIECES)
		if a <= 0.0:
			continue
		var a0 := start_ang + dir_sign * TAU * i / PIECES
		var d0 := Vector2.from_angle(a0)
		var d1 := Vector2.from_angle(a0 + dir_sign * TAU / PIECES)
		var c := Color(skill.shade_color, skill.shade_color.a * a)
		var rim := Color(skill.shade_rim, skill.shade_rim.a * a)
		var m := pts.size()  # 가운데 옅게 → 눈금까지 그늘 → 구름무늬 테는 29처럼 끝으로 갈수록 풀린다
		pts.append(Vector2.ZERO)
		uvs.append(Vector2.ONE * 0.5)
		cols.append(Color(c, c.a * 0.5))
		for ring: Array in [[0.7, c], [0.78, rim], [0.89, Color(rim, rim.a * 0.5)], [1.0, Color(rim, 0.0)]]:
			for d: Vector2 in [d0, d1]:
				pts.append(d * r * float(ring[0]))
				uvs.append(Vector2.ONE * 0.5 + d * 0.5 * float(ring[0]))
				cols.append(ring[1])
		idx.append_array([m, m + 1, m + 2])
		for j in [m + 1, m + 3, m + 5]:
			idx.append_array([j, j + 2, j + 1, j + 1, j + 2, j + 3])
	if not idx.is_empty():
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols, uvs, PackedInt32Array(), PackedFloat32Array(), tex.get_rid())
