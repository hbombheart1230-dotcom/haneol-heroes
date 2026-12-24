class_name SundialShade
extends DamageZone
## 해시계 큰 변형 '남는 그늘' (패 v4, 메인 12-24): 바늘이 쓸고 간 부채 자리가 shade_time초 남아, 그 안의 적과 새로 들어온 적을 느리게 한다 (피해 없음).
## 새 그림 없음: 해시계 판 그림(vfx_impact.decal)을 먹빛으로 옅게, 바늘이 지난 조각부터 차례로 깔리고 차례로 걷힌다. 테두리·붉은빛 없음 (예고로 읽히지 않게).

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
	return z


## 순수: 바늘이 at초에 지나는 자리가 age에 얼마나 짙은가 (0 = 없음). 마지막 바퀴가 지난 뒤 shade_time초 남는다.
func depth(at: float) -> float:
	var left := at + sweep * (turns - 1) + skill.shade_time - _age
	return clampf((_age - at) / 0.12, 0.0, 1.0) * clampf(left / 0.6, 0.0, 1.0)


func _physics_process(delta: float) -> void:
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
		var a := depth(sweep * i / PIECES)
		if a <= 0.0:
			continue
		var a0 := start_ang + dir_sign * TAU * i / PIECES
		var d0 := Vector2.from_angle(a0)
		var d1 := Vector2.from_angle(a0 + dir_sign * TAU / PIECES)
		var c := Color(skill.shade_color, skill.shade_color.a * a)
		idx.append_array([pts.size(), pts.size() + 1, pts.size() + 2])
		pts.append_array([Vector2.ZERO, d0 * r, d1 * r])
		cols.append_array([c, c, c])
		uvs.append_array([Vector2.ONE * 0.5, Vector2.ONE * 0.5 + d0 * 0.46, Vector2.ONE * 0.5 + d1 * 0.46])
	if not idx.is_empty():
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols, uvs, PackedInt32Array(), PackedFloat32Array(), tex.get_rid())
