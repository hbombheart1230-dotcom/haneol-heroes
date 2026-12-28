class_name GwStormLayer
extends MultiMeshInstance2D
## 낙뢰 그림 한 겹 (GwStorm): 같은 그물을 여러 자리에 한 번의 그리기로. 놓을 때 자리·태어난 때·벌만 적고, 그 뒤는 셰이더가 나이로 그린다.
## 칸은 돌려 쓰고, 다 산 칸은 크기 0으로 비운다 (태어난 때는 4초마다 도는 짧은 시계라 묵은 칸이 되살아나지 않게).

const WRAP := 4.0  ## 셰이더의 mod와 같게. 사는 시간은 이보다 짧아야 한다.
const NONE := Transform2D(Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)

var _end := PackedFloat32Array()
var data := PackedColorArray()  ## 칸마다 셰이더에 준 값 (화면 없는 실행에선 MultiMesh에서 되읽을 수 없다)
var _next := 0
var _live := 0


static func make(parent: Node, mesh: ArrayMesh, shader: Shader, cap: int, uniforms: Dictionary) -> GwStormLayer:
	var l := GwStormLayer.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_2D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = cap
	for i in cap:
		mm.set_instance_transform_2d(i, NONE)
	l.multimesh = mm
	l._end.resize(cap)
	l._end.fill(-1.0)
	l.data.resize(cap)
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("noise_tex", InkNoise.texture())
	for k: String in uniforms:
		mat.set_shader_parameter(k, uniforms[k])
	l.material = mat
	l.visible = false
	parent.add_child(l)
	return l


## now에 놓는다. early = 이미 지난 초 (맞기까지 틈이 짧을 때 앞부분을 건너뛴다), life = 사는 초.
func put(xf: Transform2D, now: float, early: float, set_no: int, z: float, w: float, life: float) -> void:
	var i := _next
	_next = (_next + 1) % _end.size()
	if _end[i] < 0.0:
		_live += 1
	_end[i] = now - early + minf(life, WRAP - 0.5)
	multimesh.set_instance_transform_2d(i, xf)
	data[i] = Color(fposmod(now - early, WRAP), set_no, z, w)
	multimesh.set_instance_custom_data(i, data[i])
	visible = true
	(material as ShaderMaterial).set_shader_parameter("now", fposmod(now, WRAP))  # 쉬던 겹의 묵은 시각으로 한 틀 그려지지 않게


func tick(now: float) -> void:
	if _live <= 0:
		return
	for i in _end.size():
		if _end[i] >= 0.0 and now >= _end[i]:
			_end[i] = -1.0
			multimesh.set_instance_transform_2d(i, NONE)
			_live -= 1
	visible = _live > 0
	(material as ShaderMaterial).set_shader_parameter("now", fposmod(now, WRAP))


## 그 칸에 아직 그것이 사는가 (돌려 쓰는 칸이라 남의 것이 덮었을 수 있다). mark = 놓은 뒤의 data[i].
func holds(i: int, mark: Color) -> bool:
	return _end[i] >= 0.0 and data[i] == mark


## 한 칸만 비운다 (놓기 전의 _next).
func drop(i: int) -> void:
	if _end[i] >= 0.0:
		_end[i] = -1.0
		multimesh.set_instance_transform_2d(i, NONE)
		_live -= 1
		visible = _live > 0


## 놓인 것을 모두 비운다.
func clear() -> void:
	for i in _end.size():
		_end[i] = -1.0
		multimesh.set_instance_transform_2d(i, NONE)
	_live = 0
	visible = false


func live() -> int:
	return _live
