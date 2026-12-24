class_name ConstellationSeam
extends Node2D
## 성좌진 남는 별자리의 새 안 (30, 견줌 판만: ConstellationHoldLook.seam, 기본 끔): 굵은 붓 획을 겹쳐 두는 대신
## 별빛이 꽂힌 길이 갈라져 틈으로 금빛이 새어 나오고 (고동마다 다시 달아오름) 끝부터 식어 아문다. 광개토 낙뢰의 갈라진 땅(gw_crack)을 별빛 색으로.
## 겹마다 그리기 한 번 (GwStormLayer): 맞는 폭의 빛 · 갈라진 길 · 별 자리 빛. 판정은 읽기만, 난수는 VfxRng.

const NAME := ^"ConstellationSeam"
const LINE_PX := 5.5  ## 갈라진 틈의 반 굵기 (넓게 패 0장)
const COLORS := {"gold": Color(1.0, 0.84, 0.42), "deep": Color(0.85, 0.52, 0.16), "hot": Color(1.0, 0.95, 0.76), "ink": Color(0.12, 0.09, 0.06), "core": 0.35}

var _now := 0.0
var _band: GwStormLayer
var _cracks: GwStormLayer
var _stars: GwStormLayer
var _xf: Array[Transform2D] = []
var _set := PackedInt32Array()


static func of(fx: Node) -> ConstellationSeam:
	if fx == null or not fx.is_inside_tree():
		return null
	var s := fx.get_node_or_null(NAME) as ConstellationSeam
	if s == null:
		s = ConstellationSeam.new()
		s.name = String(NAME)
		fx.add_child(s)
	return s


func _ready() -> void:
	z_as_relative = false
	z_index = Feedback.instance.feel.skill_art_z if Feedback.instance and Feedback.instance.feel else 0
	_band = GwStormLayer.make(self, GwStormMesh.of(&"glow"), GwStorm.CRACK, 40, COLORS)
	_cracks = GwStormLayer.make(self, GwStormMesh.of(&"trail"), GwStorm.CRACK, 48, COLORS)
	_stars = GwStormLayer.make(self, GwStormMesh.of(&"glow"), GwStorm.CRACK, 40, COLORS)


## 별자리가 다 박혔다: 길마다 갈라진다. width = 맞는 폭(적 몸까지), thick = 넓게 패로 굵어진 배, life = 남는 초.
func open(pts: PackedVector2Array, width: float, thick: float, life: float) -> void:
	_xf.clear()
	_set.clear()
	(_cracks.material as ShaderMaterial).set_shader_parameter("line_px", LINE_PX * thick)
	for i in range(1, pts.size()):
		var d := pts[i] - pts[i - 1]
		if d.length() < 8.0:
			continue
		_xf.append(Transform2D(d, d.orthogonal() * (1.0 if VfxRng.f() < 0.5 else -1.0), pts[i - 1]))
		_set.append(VfxRng.range_i(0, int(GwStormMesh.SETS[&"trail"]) - 1))
		_cracks.put(_xf[-1], _now, 0.0, _set[-1], 1.0, life, life)
	pulse(pts, width, 1.0)


## 고동 한 번: 같은 틈이 가늘게 다시 달아오르고, 맞는 폭과 별 자리에 빛이 번쩍. k = 세기 (처음 1 → 끝 0: 고동마다 약해져 식어 가는 것이 보인다).
func pulse(pts: PackedVector2Array, width: float, k: float) -> void:
	for i in _xf.size():
		_cracks.put(_xf[i], _now, 0.03, _set[i], 0.0, 0.34, 0.34)
	for i in range(1, pts.size()):
		var d := pts[i] - pts[i - 1]
		if d.length() < 8.0:
			continue
		var n := d.normalized()
		_band.put(Transform2D(d * 0.5 + n * width * 0.3, n.orthogonal() * width * 0.55 * lerpf(0.6, 1.0, k), (pts[i] + pts[i - 1]) * 0.5), _now, 0.0, 0, 2.0, lerpf(0.16, 0.3, k), 0.3)
		_stars.put(Transform2D(Vector2(width * 0.4, 0.0), Vector2(0.0, width * 0.4), pts[i]), _now, 0.0, 0, 2.0, lerpf(0.2, 0.4, k), 0.4)


func _process(delta: float) -> void:
	_now += delta
	for l: GwStormLayer in [_band, _cracks, _stars]:
		l.tick(_now)
