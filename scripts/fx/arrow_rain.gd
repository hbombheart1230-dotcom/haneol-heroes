class_name ArrowRain
extends StrikeField
## 오시와케 필살의 쇠 화살 비 (33, ArrowRainData): 살 곳 쪽에 먼저 성기게 후드득 → 칠 때 영웅 자리에 큰 쇠화살 하나가 꽂히고, 그 둘레로 번지며
## 온 바닥에 빽빽이 꽂힌다 → 부르르 떨다 깃부터 삭는다. 꽂힌 살대가 살 곳 쪽으로 기울어도 줄을 넘지 않게 놓는다.

const SHADER := preload("res://shaders/arrow_rain.gdshader")
const STUCK := 0.86  ## 꽂힌 뒤 보이는 길이 몫
const CLIP := 1000.0  ## arrow_rain.gdshader의 clip_px와 같다
const CLEAR := 74.0  ## 영웅 발밑: 큰 것 말고는 비운다

var way := Vector2.DOWN  # 날아가는 쪽 (화면)


func _mesh() -> Mesh:
	return strips([1, 1, 3, 2])  # 끌리는 획 · 화살 · 긁힌 줄 · 튀는 흙


func _params(m: ShaderMaterial) -> void:
	var a := d as ArrowRainData
	m.set_shader_parameter("way", way)
	m.set_shader_parameter("speed", a.speed)
	m.set_shader_parameter("streak", a.streak)
	m.set_shader_parameter("seen", a.seen)
	m.set_shader_parameter("ref_px", (a.arrow_px.x + a.arrow_px.y) * 0.5)


func _lay() -> void:
	var a := d as ArrowRainData
	var side := 1.0 if VfxRng.f() < 0.5 else -1.0
	var e := _e.get_ref() as Node2D if _e else null
	if e and absf(e.global_position.x - center.x) > 12.0:  # 살대가 대장 반대쪽 위로 뻗게
		side = signf(e.global_position.x - center.x)
	way = Vector2(a.slant * side, 1.0).normalized()
	var lean := -a.lead_lean * side
	var tilt := way.rotated(lean)
	var at := _pull_in(center + Vector2(0.0, 26.0), a.lead_px, tilt)
	put(at, 0.0, a.lead_px, lean, Color(_open(at, tilt), VfxRng.f(), a.lead_px * 0.55 / 400.0, 0.6))
	for j in a.cracks:
		var turn := (j + VfxRng.range_f(-0.3, 0.3)) / a.cracks
		var far := VfxRng.range_f(a.crack_px.x, a.crack_px.y)
		var to := Vector2(cos(turn * TAU), sin(turn * TAU) * 0.6)
		while far > 40.0 and not (fits(at, to * far + to.orthogonal() * far * 0.18) and fits(at, to * far - to.orthogonal() * far * 0.18)):
			far *= 0.8
		put(at, 0.0, 0.0, 0.0, Color(1.0, turn, far / 400.0, 0.0))
	_volley(1, 0.0, 1.0)
	if SkillGrowthData.mode > 0:
		_volley(a.more_every, a.more_late, a.more_k)


## 화면을 덮는 한 겹: 칸 every개에 하나. 첫 겹만 살 곳에 먼저 성기게 떨어진다.
func _volley(every: int, late: float, k: float) -> void:
	var a := d as ArrowRainData
	var i := 0
	for at in cells():
		i += 1
		var px := VfxRng.range_f(a.arrow_px.x, a.arrow_px.y) * k
		var lean := VfxRng.range_f(-0.13, 0.13)
		var scuff := (way * Vector2(1.0, 0.5)).angle() / TAU + VfxRng.range_f(-0.07, 0.07)
		if i % every == 0 and at.distance_to(center) > CLEAR and fits(at, -way * px * STUCK) and fits(at, way * px * 0.4):
			put(at, at.distance_to(center) / a.ripple + VfxRng.range_f(0.0, 0.03) + late, px, lean, Color(_open(at, way.rotated(lean)), scuff, px * 0.4 / 400.0, 0.5))
		elif late == 0.0 and i % a.first_every == 0 and kind == PilsalRange.Kind.TWICE and (at - center).dot(dir) > exit + EDGE:
			put(at, VfxRng.range_f(0.0, 0.07), px * a.first_k, lean, Color(0.0, scuff, px * 0.3 / 400.0, 0.35))


## 날아온 길을 거슬러 살 곳에 닿기까지의 거리 (0.55~1 = 0~CLIP px): 이보다 멀리서는 안 보인다 — 살 곳이 위일 때 그 위로 빽빽이 날지 않게.
func _open(at: Vector2, from: Vector2) -> float:
	var far := 0.0
	while far < CLIP and fits(at - from * far, Vector2.ZERO):
		far += 20.0
	return 0.55 + 0.45 * minf(far / CLIP, 1.0)


## 큰 화살이 살 곳을 넘지 않게 뒤로 물린다.
func _pull_in(at: Vector2, px: float, from: Vector2) -> Vector2:
	for i in 20:
		if fits(at, -from * px * STUCK):
			break
		at -= dir * 14.0
	return at
