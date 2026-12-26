class_name GaleLettersFx
extends Node2D
## 정음진 쓸어버리기 '흩날리는 글자' (32): 큰 글자 여덟이 바람에 날리듯 휘며 바깥으로 쓸려 나가고, 저마다 긴 붓 꼬리를 끈다.
## 지나가는 끝에 닿은 적은 한 번씩 맞고 졸병은 바깥으로 밀린다. 몸 아래 층, 그리기 둘 (꼬리 한 그물, 글자 한 묶음).

const NEAR := 60.0  ## 떠나는 자리 (가운데에서 px)
const STEPS := 26

var ctx: SkillContext
var look: SjLetterData
var damage := 0
var d: JeongFormData
var hits := 0
var _t := 0.0
var _turn := 0.0
var _done := {}
var _mat: ShaderMaterial
var _band: SjBand


static func spawn(p_ctx: SkillContext, p_look: SjLetterData, at: Vector2, p_damage: int) -> GaleLettersFx:
	var fx := GaleLettersFx.new()
	fx.ctx = p_ctx
	fx.look = p_look
	fx.d = JeongFormData.get_default()
	fx.damage = p_damage
	p_ctx.add_to_world(fx, at)
	SjBrushMesh.under(fx)
	return fx


## 글자 i의 길에서 몫 h의 자리 (순수).
static func at_path(i: int, h: float, turn: float, f: JeongFormData) -> Vector2:
	var a := turn + TAU * i / f.gale_letters.length() + f.gale_swirl * pow(h, 0.8)
	return Vector2.from_angle(a) * lerpf(NEAR, f.gale_reach * (1.0 if i % 2 == 0 else 0.86), h)


## 시간의 몫 x에서 나간 몫: 처음에 빠르고 끝에서 느려진다 (sj_brush.gdshader kind 1과 같은 셈).
static func head(k: float) -> float:
	var x := clampf(k, 0.0, 1.0)
	return 1.0 - (1.0 - x) * (1.0 - x)


func _ready() -> void:
	_turn = VfxRng.f() * TAU
	var ways: Array[PackedVector2Array] = []
	for i in d.gale_letters.length():
		var w := PackedVector2Array()
		for j in STEPS + 1:
			w.append(at_path(i, float(j) / STEPS, _turn, d))
		ways.append(w)
	_mat = SjBrushMesh.material({"kind": 1, "thick": d.gale_tail, "fly": d.gale_time})
	var m := MeshInstance2D.new()
	m.mesh = SjBrushMesh.ribbons(ways)
	m.material = _mat
	add_child(m)
	if look:
		_band = SjBand.make(self, look, d.gale_letters, d.gale_px, 0.0, 0.08, 1.0)


func _physics_process(delta: float) -> void:
	_t += delta
	var h := head(_t / d.gale_time)
	_mat.set_shader_parameter("age", _t)
	var gone := clampf((_t - d.gale_time + 0.1) / d.gale_dry, 0.0, 1.0)
	_mat.set_shader_parameter("heat", 0.5 * (1.0 - h))
	_mat.set_shader_parameter("gone", gone)
	if _band:
		var pts := PackedVector2Array()
		var rot := PackedFloat32Array()
		for i in d.gale_letters.length():
			pts.append(at_path(i, h, _turn, d))
			rot.append(0.5 * sin(_t * 9.0 + i * 1.7) * (1.0 - h * 0.5))  # 바람에 뒤척인다
		_band.show_at(pts, rot, _t + 0.1, _t, 9.0)
		(_band.material as ShaderMaterial).set_shader_parameter("dry", gone)
	_sweep(lerpf(NEAR, d.gale_reach, h) + d.gale_px * 0.4)
	if _t >= d.gale_time + d.gale_dry:
		queue_free()


func _sweep(r: float) -> void:
	if not JeongForms.alive(ctx):
		return
	for en in StrongestFoe.fair(ctx.enemies_in_radius(global_position, r), ctx.player.global_position):  # 영웅에서 340 안, 화면 안
		if _done.has(en.get_instance_id()) or not en.health.is_alive():
			continue
		_done[en.get_instance_id()] = true
		var dmg := maxi(roundi(damage * (d.gale_boss if CritterSwat.is_boss_tier(en) else 1.0)), 1)
		if JeongForms.strike(ctx, en, dmg, false):
			hits += 1
			if not CritterSwat.is_boss_tier(en) and en.health.is_alive() and en.launch and not en.launch.active():
				var way := en.global_position - global_position
				ComboSteps.launch(en, way.normalized() if way.length_squared() > 0.01 else Vector2.UP, d.gale_push)
