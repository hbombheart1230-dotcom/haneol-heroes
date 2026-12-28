class_name FireScar
extends Node2D
## 불칼이 벤 자리 (33, 시마즈 광폭 "십자 베기"): 칼 길이 하얗게 타 들어가고, 그 길을 따라 불이 차례로 옮겨붙어 날름거리다, 잉걸이 도는 그을린 금으로 가라앉는다.
## 금이 다음 타까지 남아 둘째 베기가 첫 금을 가로지르면 십자가 된다. 모두 셰이더가 나이로 셈한다. 그리기 둘 (금 · 불 혀와 불티), 둘 다 몸 아래.
## 벤 금은 판정 꼴 안에만, 불 혀는 거기서 화면 위로 넘쳐 오른다 (옆으로 찌르거나 위로 벤 데서는 낮게). 판정·때는 건드리지 않는다. 시뮬(GameTime.clock)에는 없음. 난수는 VfxRng.

const SHADER := preload("res://shaders/fire_scar.gdshader")
const STEP := 12.0  ## 금의 점 사이 px
const DRAW := Vector2(0.06, 0.14)  ## 칼이 다 지나가는 초: 띠 · 부채
const RIM := 40.0  ## 부채: 금의 반 너비 px (바깥 끝 = 판정 끝)
const FLAME := 0.5  ## 가장 늦은 불 혀가 꺼지는 초
const LIT_TIME := 0.3  ## 벤 뒤 이 초까지만 올린다
const LIT_Z := 17  ## 영웅이 맞아 화면이 어두워진 동안 (HurtCue) 막 위·영웅 아래: 벤 칼금은 어둠 속에서 하얗게 달아 있다

var _t := 0.055  # 맞는 틀에 이미 칼금이 길 끝까지 (맞는 순간 화면이 멎어, 늦으면 빈 바닥이 보인다)
var _stay := 1.5
var _cool := 0.6
var _mats: Array[ShaderMaterial] = []
var _pts := PackedVector2Array()  # 금의 가운데 점
var _full := PackedFloat32Array()  # 그 점의 너비 몫 (끝은 한 점)
var _side := PackedVector2Array()  # 그 점의 옆 (반 너비)
var _rows: Array[Dictionary] = []  # {at, delay, px, way, lean}


## 곧은 띠: 몸에서 띠 끝까지.
static func thrust(parent: Node, k: BossFrenzySkillData, from: Vector2, aim: Vector2, length: float, width: float) -> FireScar:
	var fx := _new(parent, k)
	if fx == null:
		return null
	var way := aim.normalized()
	var n := maxi(ceili(length / STEP), 2)
	for i in n + 1:
		fx._pts.append(from + way * length * i / n)
		fx._side.append(way.orthogonal() * width * 0.5)
		fx._full.append(point(float(i) / n))
	var nor := way.orthogonal()
	var many := roundi(length / 24.0)  # 크고 긴 혀 몇 갈래 (잘게 많으면 사진 같은 불로 읽혔다)
	for i in many:
		var s := minf((i + VfxRng.f()) / many, 0.93)
		var off := (1.0 if i % 2 == 0 else -1.0) * VfxRng.range_f(0.1, 0.5) * width * 0.5 * point(s)  # 칼금 양옆에서 번갈아
		var px := k.scar_tall * VfxRng.range_f(0.8, 1.35) * lerpf(0.45, 1.0, point(s)) * lerpf(0.62, 1.0, absf(way.y))
		fx._rows.append({"at": from + way * length * s + nor * off, "delay": when(s, DRAW.x) + 0.03 + VfxRng.f() * 0.05, "px": px, "way": way, "off": off,
			"lean": signf(off) * nor.x * lerpf(0.22, 0.5, point(s))})  # 불은 늘 화면 위로: 세로로 찌르면 칼금에서 바깥위로 갈라져 솟는다
	return fx._light(parent, k)


## 부채: 판정 끝을 따라 side 쪽으로 돈다. 불은 금에서만 솟는다 (안쪽에 따로 두면 뿌리 없는 불 조각으로 떠 보였다).
static func cone(parent: Node, k: BossFrenzySkillData, origin: Vector2, aim: Vector2, radius: float, deg: float, side: float) -> FireScar:
	var fx := _new(parent, k)
	if fx == null:
		return null
	var half := deg_to_rad(deg) * 0.5
	var mid := aim.angle()
	var n := maxi(ceili(radius * half * 2.0 / STEP), 4)
	for i in n + 1:
		var out := Vector2.from_angle(mid + side * lerpf(-half, half, float(i) / n))
		fx._pts.append(origin + out * (radius - RIM))
		fx._side.append(out * RIM)
		fx._full.append(pow(sin(PI * clampf(0.04 + 0.94 * i / n, 0.0, 1.0)), 0.55))
	for ring: Vector3 in [Vector3(0.88, 20.0, 1.1), Vector3(0.8, 44.0, 0.85)]:  # 반지름 몫 · 사이 px · 키 몫
		var many := roundi(radius * ring.x * half * 2.0 / ring.y)
		for i in many:
			var s := (i + VfxRng.f()) / many
			var out := Vector2.from_angle(mid + side * lerpf(-half, half, clampf(s, 0.03, 0.97)))
			var px := k.scar_tall * ring.z * VfxRng.range_f(0.55, 1.15) * lerpf(0.55, 1.0, clampf(out.y * 0.5 + 0.7, 0.0, 1.0))
			fx._rows.append({"at": origin + out * radius * (ring.x + VfxRng.range_f(-0.08, 0.08)), "delay": when(s, DRAW.y) + (0.9 - ring.x) * 0.12 + VfxRng.f() * 0.06,
				"px": px, "way": out.orthogonal() * -side, "off": 0.0, "lean": out.x * 0.2})
	return fx._light(parent, k)


## 순수: 찌른 띠의 너비 몫. 몸 쪽 한 점에서 금세 판정 띠 너비로 굵어져 그대로 가다가 끝에서 한 점으로 모인다 (창끝).
static func point(s: float) -> float:
	return sqrt(clampf(s / 0.16, 0.0, 1.0)) * pow(1.0 - clampf((s - 0.55) / 0.45, 0.0, 1.0), 0.85)


## 순수: 길의 s 몫에 칼끝이 닿는 때 (빠르게 나가 끝에서 느려진다).
static func when(s: float, secs: float) -> float:
	return secs * (1.0 - sqrt(1.0 - clampf(s, 0.0, 1.0)))


static func _new(parent: Node, k: BossFrenzySkillData) -> FireScar:
	return null if parent == null or k == null or k.scar == null or GameTime.clock.is_valid() else FireScar.new()


func _light(parent: Node, k: BossFrenzySkillData) -> FireScar:
	_stay = k.scar_stay
	for ground: bool in [true, false]:  # 금 · 불
		var m := ShaderMaterial.new()
		m.shader = SHADER
		m.set_shader_parameter("noise_tex", InkNoise.texture())
		for c: String in ["hot", "core", "body", "deep", "ink"]:
			m.set_shader_parameter(c, k.scar.get(c))
		m.set_shader_parameter("ground", ground)
		m.set_shader_parameter("t", _t)
		m.set_shader_parameter("wide", _side[0].length())
		m.set_shader_parameter("stay", Vector2(_stay, _cool))
		m.set_shader_parameter("seed", VfxRng.f())
		_mats.append(m)
	material = _mats[0]
	_rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["at"].y < b["at"].y)  # 앞의 불이 위에
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_2D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = StrikeField.strips([10, 1, 1])
	mm.instance_count = _rows.size()
	for i in _rows.size():
		var r := _rows[i]
		mm.set_instance_transform_2d(i, Transform2D(0.0, r["at"]))
		mm.set_instance_custom_data(i, Color(r["delay"], r["px"], VfxRng.f(), r["off"]))
		mm.set_instance_color(i, Color(fposmod((r["way"] as Vector2).angle() / TAU, 1.0) * 0.99, VfxRng.f(), VfxRng.f(), 0.5 + clampf(r["lean"], -0.5, 0.5)))
	var n := MultiMeshInstance2D.new()
	n.multimesh = mm
	n.material = _mats[1]
	RenderingServer.canvas_item_set_custom_rect(n.get_canvas_item(), true, Rect2(-20000, -20000, 40000, 40000))
	add_child(n)
	var at := SoilWake.slot(parent, FireScar)  # 몸 아래, 앞 금 위
	parent.add_child(self)
	parent.move_child(self, at)
	global_position = Vector2.ZERO
	return self


## 예열: 금(삼각형 묶음)과 불(MultiMesh)은 길이 달라 둘 다 그려 본다.
static func warm(parent: Node) -> void:
	var k := BossFrenzySkillData.new()
	k.scar = FlowPaletteData.new()
	var fx := thrust(parent, k, Vector2.ZERO, Vector2.RIGHT, 60.0, 40.0)
	if fx:
		fx.set_process(false)
		for m in fx._mats:
			m.set_shader_parameter("t", 0.25)


func _process(delta: float) -> void:
	_t += delta
	if _t >= maxf(_stay + _cool, FLAME) + DRAW.y:
		queue_free()
		return
	z_index = LIT_Z if _t < LIT_TIME and HurtCue.lift_z > 0 and not HeroOcclusion.hero_covered else 0  # 갓 벤 것만: 식은 금이 다른 맞음에 몸 위로 튀지 않게, 가려진 영웅을 덮지 않게
	for m in _mats:
		m.set_shader_parameter("t", _t)


## 그을린 금 (한 번만 놓는다). 색 = (칼끝이 닿는 때, 길의 몫, 너비 몫, 1), UV = (길이 px, 가로 -1..1).
func _draw() -> void:
	var verts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var arc := _side[0].distance_to(_side[-1]) > 1.0
	var far := 0.0
	for i in _pts.size():
		far += _pts[i].distance_to(_pts[i - 1]) if i > 0 else 0.0
		var s := float(i) / (_pts.size() - 1)
		verts.append_array([_pts[i] - _side[i], _pts[i] + _side[i]])
		uvs.append_array([Vector2(far, -1.0), Vector2(far, 1.0)])
		var c := Color(when(s, DRAW.y if arc else DRAW.x), s, _full[i], 1.0)
		cols.append_array([c, c])
		if i > 0:
			var o := i * 2
			idx.append_array([o - 2, o - 1, o + 1, o - 2, o + 1, o])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, verts, cols, uvs)
