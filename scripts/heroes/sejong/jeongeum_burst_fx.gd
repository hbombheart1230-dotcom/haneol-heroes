class_name JeongeumBurstFx
extends Node2D
## 정음진 완성의 끝 터짐 (JeongeumBurstData): 시전 자리에서 바깥으로 풀려 휘며 끝이 둘로 갈라지는 붓 획 여섯이 한 번에 확 퍼지고 0.4초 안에 사라진다.
## 띠 그물 하나(그리기 한 번), 앞 층 z5, 이 기술에서 가장 밝은 순간. 난수는 VfxRng (만들 때 한 번), 시간은 게임 시간.

const SHADER := preload("res://shaders/jeongeum_burst.gdshader")

var data: JeongeumBurstData
var _radius := 110.0
var _t := 0.0
var _mesh := ArrayMesh.new()
var _plan: Array = []  # 획마다 {rho, ang, speed, delay, life, seed}


static func make(ctx: SkillContext, d: JeongeumBurstData, look: SjLetterData, radius: float, at: Vector2) -> JeongeumBurstFx:
	if ctx == null or d == null or look == null:
		return null
	var fx := JeongeumBurstFx.new()
	fx.data = d
	fx._radius = radius
	fx._make_plan()
	ctx.add_to_world(fx, at)
	fx._dress(look)
	return fx


func _make_plan() -> void:
	var base := VfxRng.f() * TAU
	for i in data.strokes:
		_plan.append({"rho": base + TAU * i / data.strokes + VfxRng.range_f(-0.2, 0.2), "ang": VfxRng.range_f(-0.5, 0.5), "speed": VfxRng.range_f(0.8, 1.2),
			"delay": VfxRng.range_f(0.0, data.stagger), "life": data.life * VfxRng.range_f(0.85, 1.0), "seed": VfxRng.f()})


func _dress(look: SjLetterData) -> void:
	z_as_relative = false
	z_index = 5
	var m := ShaderMaterial.new()
	m.shader = SHADER
	for k: String in ["hot", "gold", "deep", "ink"]:
		m.set_shader_parameter(k, look.get(k))
	m.set_shader_parameter("hot", Color(1.0, 0.98, 0.9))  # 심은 거의 흰 상아빛
	var mi := MeshInstance2D.new()
	mi.mesh = _mesh
	mi.material = m
	add_child(mi)
	_step()


func _process(delta: float) -> void:
	_t += delta
	if _t >= end_time():
		queue_free()
		return
	_step()


## 끝나는 때 (초).
func end_time() -> float:
	return data.stagger + data.life + 0.02


## 순수: 시작 자리 (가운데에서 반지름 × start_k, 획 방향 쪽).
func start_at(i: int) -> Vector2:
	return Vector2.from_angle(_plan[i].rho) * _radius * data.start_k


## 그림이 판정 크기 밖으로 나가지 않게 (clamp_out × 반지름).
func clamped(p: Vector2) -> Vector2:
	var lim := _radius * data.clamp_out
	return p if p.length() <= lim else p.normalized() * lim


func _step() -> void:
	var st := RibbonMesh.new()
	for i in _plan.size():
		_stroke(st, i)
	st.commit(_mesh)


func _stroke(st: RibbonMesh, i: int) -> void:
	var s: Dictionary = _plan[i]
	var p: float = (_t - s.delay) / s.life
	if p < 0.0 or p >= 1.0:
		return
	var b := start_at(i)
	var kk := data.curl
	var far: float = data.speed * s.speed * s.life * 0.45 * (1.0 - pow(1.0 - p, 3.0))  # 확 퍼지고 느리게 멈춤
	var ln := data.length * pow(1.0 - p, 0.6)
	var phi0: float = float(s.rho) + PI * 0.5 + float(s.ang)
	var d0 := maxf(far - ln, 0.0)
	var w := data.width * (1.0 - p * 0.7)
	var pts := PackedVector2Array()
	var ws := PackedFloat32Array()
	var ss := PackedFloat32Array()
	for k in 8:
		var q := k / 7.0
		var d := lerpf(d0, far, q)
		pts.append(clamped(b + Vector2(sin(phi0 + kk * d) - sin(phi0), -(cos(phi0 + kk * d) - cos(phi0))) / kk))
		ws.append(w * smoothstep(0.0, 0.5, q) * (1.0 - 0.3 * q))
		ss.append(q)
	var col := Color(0.5, p, s.seed, 1.0)
	st.strip(pts, ws, ss, col)
	# 끝 갈래: 끝에서 3분의 1 앞에서 한 가닥이 비껴 갈라진다
	var from := pts[5]
	var dir := (pts[7] - pts[5]).normalized().rotated(0.45 if s.ang >= 0.0 else -0.45)
	var fl := ln * 0.3 + 12.0
	st.strip(PackedVector2Array([from, clamped(from + dir * fl * 0.5), clamped(from + dir * fl)]), PackedFloat32Array([w * 0.6, w * 0.4, 0.0]), PackedFloat32Array([0.7, 0.85, 1.0]), col)
