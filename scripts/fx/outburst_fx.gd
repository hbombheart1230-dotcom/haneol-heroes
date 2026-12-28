class_name OutburstFx
extends Node2D
## 한 번의 힘으로 몸 밖으로 쏟아지는 작은 떼 (33 욕심 떨치기, 메인 "오려 붙인 그림이 아니라 터진 하나로"): 벌 줄기 · 푸른 댓잎 · 젖은 이끼와 물방울.
## 하나하나 셰이더가 그리고 그리기는 한 번 (MultiMesh). 몸·영웅 아래 층, 끝은 판정 안 (오이당만 밖, OutburstData.past). 난수는 VfxRng.

const SHADERS := {OutburstData.Look.BEE: preload("res://shaders/bee.gdshader"), OutburstData.Look.BAMBOO: preload("res://shaders/bamboo_leaf.gdshader"),
	OutburstData.Look.MOSS: preload("res://shaders/moss_drop.gdshader")}

var data: OutburstData
var radius := 150.0
var _t := 0.0
## 하나마다 {angle, end, wait, px, turn, seed}
var _bits: Array[Dictionary] = []
var _mesh: MultiMesh


static func play(parent: Node, d: OutburstData, at: Vector2, r: float) -> OutburstFx:
	if parent == null or d == null or r <= 1.0:
		return null
	var fx := OutburstFx.new()
	fx.data = d
	fx.radius = r
	fx._bits = bits(d, r)
	fx._t = d.head
	fx.z_as_relative = false
	fx.z_index = Feedback.instance.feel.skill_art_z if Feedback.instance else 0
	parent.add_child(fx)
	fx.global_position = at
	return fx


## 예열 (FxWarmupLayer): 이 떼가 쓰는 셰이더면 작은 떼 하나를 MultiMesh로 보이게 그려 둔다 (네모로는 안 데워진다).
static func warm(parent: Node, sh: Shader) -> bool:
	for look: int in SHADERS:
		if SHADERS[look] != sh:
			continue
		var d := OutburstData.new()
		d.look = look as OutburstData.Look
		d.lines = 2
		d.per_line = 1
		d.lag = 0.0
		d.fly = 1.0
		var fx := OutburstFx.new()
		fx.data = d
		fx.radius = 20.0
		fx._bits = bits(d, 20.0)
		fx._t = 0.05
		parent.add_child(fx)
		return true
	return false


static func bits(d: OutburstData, r: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var turn := VfxRng.f() * TAU
	for i in d.lines:
		var a := turn + TAU * (i + VfxRng.range_f(-0.38, 0.38)) / d.lines
		var far := VfxRng.range_f(d.reach.x, d.reach.y)
		var wait := VfxRng.f() * d.lag
		for j in d.per_line:
			var px := VfxRng.range_f(d.size.x, d.size.y)
			var end := minf(r * (far - 0.07 * j), r * d.past - px * 0.5)  # 판정(× past) 밖으로 안 나간다
			out.append({"angle": a + VfxRng.range_f(-d.stray, d.stray), "end": end, "wait": wait + d.lag * j, "px": px,
				"turn": VfxRng.range_f(-d.spin, d.spin), "seed": VfxRng.f()})
	return out


## 그 순간의 자리 (순수, 시험용). k = 나간 몫 (0~1).
static func at(b: Dictionary, d: OutburstData, r: float, k: float) -> Vector2:
	return Vector2.from_angle(float(b["angle"]) + d.curl * k) * lerpf(minf(r * d.from_k, float(b["end"])), float(b["end"]), k) + Vector2(0.0, d.sag * k * k - d.lift)


## 나간 몫: 세게 나가 끝에서 느려진다.
static func gone(age: float, d: OutburstData) -> float:
	var x := clampf(age / d.fly, 0.0, 1.0)
	return 1.0 - pow(1.0 - x, 2.4)


func _ready() -> void:
	_mesh = MultiMesh.new()
	_mesh.transform_format = MultiMesh.TRANSFORM_2D
	_mesh.use_colors = true
	_mesh.use_custom_data = true
	_mesh.mesh = ChainLinks._quad()
	_mesh.instance_count = _bits.size()
	var m := ShaderMaterial.new()
	m.shader = SHADERS[data.look]
	var n := MultiMeshInstance2D.new()
	n.multimesh = _mesh
	n.material = m
	add_child(n)
	for i in _bits.size():
		_mesh.set_instance_custom_data(i, Color(_bits[i]["seed"], 0, 0, 0))
	_put()


func _process(delta: float) -> void:
	_t += delta
	if _t >= data.life() + data.lag:
		queue_free()
		return
	_put()


func _put() -> void:
	for i in _bits.size():
		var b := _bits[i]
		var age := _t - float(b["wait"])
		var k := gone(age, data)
		var p := at(b, data, radius, k)
		var way := at(b, data, radius, minf(k + 0.03, 1.03)) - p
		var px := float(b["px"])
		_mesh.set_instance_transform_2d(i, Transform2D(way.angle() + float(b["turn"]) * k, Vector2(px, px * data.width_k), 0.0, p))
		_mesh.set_instance_color(i, Color(1, 1, 1, 0.0 if age <= 0.0 else 1.0 - smoothstep(data.fly, data.fly + data.fade, age)))
