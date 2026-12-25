class_name GaleLettersFx
extends Node2D
## 정음진 쓸어버리기 '흩날리는 글자' (32): 큰 글자 여덟이 바람에 날리듯 휘며 바깥으로 쓸려 나가고, 저마다 긴 붓 꼬리를 끈다.
## 지나가는 끝에 닿은 적은 한 번씩 맞고 졸병은 바깥으로 밀린다. 몸 아래 층, 그리기 둘 (꼬리 한 그물, 글자 한 묶음).

const SHADER := preload("res://shaders/sj_brush.gdshader")
const LETTERS := "ㄱㄴㅁㅅㅈㅎㅍㄹ"
const FLY := 0.7
const DRY := 0.25
const SWIRL := 1.15    ## 나가며 도는 각
const PX := 92.0       ## 글자 크기
const TRAIL := 24.0    ## 꼬리 반 굵기
const STEPS := 26

var ctx: SkillContext
var look: SjLetterData
var near := 60.0
var reach := 350.0
var damage := 0
var push := 90.0
var hits := 0
var _t := 0.0
var _turn := 0.0
var _done := {}
var _mat: ShaderMaterial
var _band: SjBand


static func spawn(p_ctx: SkillContext, p_look: SjLetterData, at: Vector2, p_reach: float, p_damage: int) -> GaleLettersFx:
	var fx := GaleLettersFx.new()
	fx.ctx = p_ctx
	fx.look = p_look
	fx.reach = p_reach
	fx.damage = p_damage
	p_ctx.add_to_world(fx, at)
	SjBrushMesh.under(fx)
	return fx


## 글자 i의 길에서 몫 h의 자리 (순수).
static func at_path(i: int, h: float, turn: float, near_px: float, far: float) -> Vector2:
	var a := turn + TAU * i / LETTERS.length() + SWIRL * pow(h, 0.8)
	return Vector2.from_angle(a) * lerpf(near_px, far * (1.0 if i % 2 == 0 else 0.86), h)


static func head(t: float) -> float:
	var x := clampf(t / FLY, 0.0, 1.0)
	return 1.0 - (1.0 - x) * (1.0 - x)


func _ready() -> void:
	_turn = VfxRng.f() * TAU
	var ways: Array[PackedVector2Array] = []
	for i in LETTERS.length():
		var w := PackedVector2Array()
		for j in STEPS + 1:
			w.append(at_path(i, float(j) / STEPS, _turn, near, reach))
		ways.append(w)
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	for p: Array in [["kind", 1], ["thick", TRAIL], ["fly", FLY], ["seed", VfxRng.f() * 50.0]]:
		_mat.set_shader_parameter(p[0], p[1])
	var m := MeshInstance2D.new()
	m.mesh = SjBrushMesh.ribbons(ways, 100.0)
	m.material = _mat
	add_child(m)
	if look:
		_band = SjBand.make(self, look, LETTERS, PX, 0.0, 0.08, 1.0)


func _physics_process(delta: float) -> void:
	_t += delta
	var h := head(_t)
	_mat.set_shader_parameter("age", _t)
	_mat.set_shader_parameter("heat", 0.5 * (1.0 - h))
	_mat.set_shader_parameter("gone", clampf((_t - FLY + 0.1) / DRY, 0.0, 1.0))
	if _band:
		var pts := PackedVector2Array()
		var rot := PackedFloat32Array()
		for i in LETTERS.length():
			pts.append(at_path(i, h, _turn, near, reach))
			rot.append(0.5 * sin(_t * 9.0 + i * 1.7) * (1.0 - h * 0.5))  # 바람에 뒤척인다
		_band.show_at(pts, rot, _t + 0.1, _t, 9.0)
		(_band.material as ShaderMaterial).set_shader_parameter("dry", clampf((_t - FLY) / DRY, 0.0, 1.0))
	_sweep(lerpf(near, reach, h) + PX * 0.4)
	if _t >= FLY + DRY:
		queue_free()


func _sweep(r: float) -> void:
	if ctx == null or ctx.player == null or not is_instance_valid(ctx.player):
		return
	for en in ctx.enemies_in_radius(global_position, r):
		if _done.has(en.get_instance_id()) or not en.health.is_alive():
			continue
		_done[en.get_instance_id()] = true
		if ctx.hit(en, damage, false):
			hits += 1
			if not CritterSwat.is_boss_tier(en) and en.health.is_alive() and en.launch and not en.launch.active():
				var way := en.global_position - global_position
				ComboSteps.launch(en, way.normalized() if way.length_squared() > 0.01 else Vector2.UP, push)
