class_name StampLetterFx
extends Node2D
## 정음진 몰아치기 '찍히는 글자' (32): 고리가 있던 둘레에서 흩어진 획이 가장 센 적에게 날아와 그 발밑에 큰 글자 하나로 한 번 찍힌다.
## 내려찍는 0.15초만 몸 위, 날아올 때와 찍힌 뒤는 바닥 층: ㅂ의 두 세로획이 몸 양옆에 선다. 그리기 하나. 피해는 찍히는 순간 그 적에게만 한 번.

const COPIES := 2      ## 획마다 날아오는 조각 수 (닿으며 하나로 스민다)
const FLY := 0.26
const STEP := 0.04     ## 획 사이 늦춤 (획순대로)
const STAY := 0.5      ## 찍힌 채 머무는 시간
const DRY := 0.35
const DOWN := 0.07      ## 내려찍는 시간: 이때만 몸 위로 올라온다
const PRESS := 0.08     ## 찍힌 뒤 이만큼 더 몸 위에 있다가 바닥으로 스민다
const TALL := 2.1     ## 글자 크기 = 적 키의 이 배
const THICK := 0.1     ## 획의 반 폭 (글자 크기의 몫)
const FEET := -0.42     ## 글자 가운데 = 발밑에서 적 키의 이만큼 위

var ctx: SkillContext
var foe: Enemy
var letter := "ㅂ"
var damage := 0
var ring := 200.0
var stamped := false
var _t := 0.0
var _tall := 90.0
var _over := 5
var _up := false
var _mat: ShaderMaterial


static func spawn(p_ctx: SkillContext, p_foe: Enemy, p_ring: float, p_damage: int, p_over: int = 5) -> StampLetterFx:
	var fx := StampLetterFx.new()
	fx.ctx = p_ctx
	fx.foe = p_foe
	fx.ring = p_ring
	fx.damage = p_damage
	fx._tall = clampf(-GuardIcon.head_top(p_foe, GuardIconData.get_default()), 60.0, 170.0)
	p_ctx.add_to_world(fx, p_foe.global_position)
	fx._over = p_over
	SjBrushMesh.under(fx)
	return fx


func stamp_at() -> float:
	return FLY + STEP * (JamoStrokes.STROKES[letter].size() - 1) + 0.06


func _ready() -> void:
	var n: int = JamoStrokes.STROKES[letter].size()
	var px := _tall * TALL
	var from := PackedVector4Array()
	var mid := SjBrushMesh.mids(letter)
	var mids := PackedVector2Array()
	var turn := VfxRng.f() * TAU
	for c in COPIES:
		for i in n:
			var way := Vector2.from_angle(turn + TAU * (i + c * n) * 0.382) * ring * VfxRng.range_f(0.8, 1.05)
			from.append(Vector4(way.x, way.y, STEP * i, VfxRng.range_f(-1.6, 1.6)))
			mids.append(mid[i])
	for i in range(from.size(), 12):
		from.append(Vector4.ZERO)
		mids.append(Vector2.ZERO)
	_mat = SjBrushMesh.material({"kind": 0, "size": px, "thick": px * THICK, "fly": FLY, "stamp_at": stamp_at(), "strokes": n, "from": from, "mids": mids})
	var m := MeshInstance2D.new()
	m.mesh = SjBrushMesh.letter(letter, COPIES)
	m.material = _mat
	m.position = Vector2(0, _tall * FEET)
	add_child(m)


func _physics_process(delta: float) -> void:
	_t += delta
	var hit := stamp_at()
	if not stamped and is_instance_valid(foe):
		global_position = foe.global_position
	if not stamped and _t >= hit:
		stamped = true
		if ctx and is_instance_valid(foe) and foe.health.is_alive():
			ctx.hit(foe, damage)
			ctx.shake(0.3)
	var up := _t >= hit - DOWN and _t < hit + PRESS
	if up != _up:
		_up = up
		if up:
			z_as_relative = false
			z_index = _over  # 도는 글자와 같은 층
		else:
			SjBrushMesh.under(self)
	_mat.set_shader_parameter("age", _t)
	_mat.set_shader_parameter("heat", exp(-(_t - hit) * 7.0) if _t >= hit else 0.0)
	_mat.set_shader_parameter("gone", clampf((_t - hit - STAY) / DRY, 0.0, 1.0))
	if _t >= hit + STAY + DRY:
		queue_free()
