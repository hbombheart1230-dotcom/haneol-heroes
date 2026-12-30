class_name GwPierce
extends RefCounted
## 낙뢰 변형의 큰 벼락 (39): 닿는 첫 순간과 마지막 타의 HOLD초만 몸 앞 겹(front)이 몸을 꿰뚫고, FADE초에 옅어지며 몸 뒤 겹(back)으로 넘어간다.
## 멈칫(시간이 느려짐) 동안에도 같은 틀 수만 앞에 있게 시간 배율을 되돌려 센다: 게임 시간으로 재면 멈칫 내내 대장의 몸과 예고를 덮는다. 그림뿐.

const HOLD := 0.045  ## 3틀 (60틀 기준)
const FADE := 0.035
const NEAR := 0.012  ## 닿기 이만큼(초) 앞부터 닿은 것으로 센다: 멈칫이 닿기 직전 틀에 걸리면 앞 겹에 오래 매였다
const STEP := 1.0 / 30.0  ## 한 틀에 세는 끝 (초)

var front: GwStormLayer
var back: GwStormLayer
var _blow := 0
var _since := 0.0
var _scale := 1.0  # 이번 틀의 delta에 든 시간 배율: 엔진은 틀의 처음 값을 쓰므로, 그 뒤 걸린 멈칫은 다음 틀부터다


func _init(p_front: GwStormLayer, p_back: GwStormLayer) -> void:
	front = p_front
	back = p_back


## 겹들의 tick 바로 뒤에 부른다. blow = 지금까지 몸을 꿰뚫은 번수 (0 = 아직 떨어지는 중: 앞 겹만).
func tick(blow: int, delta: float) -> void:
	var scale := _scale
	_scale = Engine.time_scale
	if front.live() == 0 and back.live() == 0:
		return
	if blow != _blow:
		_blow = blow
		_since = 0.0
	else:
		_since += minf(delta / maxf(scale, 0.01), STEP)
	var v := veil(_since) if blow > 0 else 1.0
	(front.material as ShaderMaterial).set_shader_parameter("veil", v)
	front.visible = front.live() > 0 and v > 0.0
	back.visible = back.live() > 0 and blow > 0 and _since >= HOLD


## 닿은 지 since초일 때 앞 겹의 짙기.
static func veil(since: float) -> float:
	return 1.0 - clampf((since - HOLD) / FADE, 0.0, 1.0)
