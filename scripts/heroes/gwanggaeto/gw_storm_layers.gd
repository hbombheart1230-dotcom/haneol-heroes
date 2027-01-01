class_name GwStormLayers
extends Node2D
## 광개토 벼락 그림의 겹 (39, GwStorm에서 나눔): 그물 겹을 만들고, 매 틀 시간을 넣고, 겹에 놓을 자리를 셈한다. 무엇을 언제 놓는가는 GwStormRoad·GwStorm.
## 층: 땅(갈라짐·기는 전기)은 적 아래, 번개·불꽃·돌은 적 위. 겹마다 그리기 한 번 (벼락 수와 무관).
## FxLayer의 자식 하나 (세계 좌표). 시간은 게임 시간이라 멈칫 동안 기둥도 가장 밝은 채 멈춰 선다.

const BOLT := preload("res://shaders/gw_bolt.gdshader")
const CRACK := preload("res://shaders/gw_crack.gdshader")
const DEBRIS := preload("res://shaders/gw_debris.gdshader")
const FALL := 0.06  ## 하늘에서 땅까지 (초). 셰이더 fall과 같다: 맞기 이만큼 앞서 놓으면 맞는 순간 땅에 닿는다
const GROUND_K := 1.9  ## 큰 벼락의 갈라짐이 판정 끝의 몇 배까지 뻗나 (기둥 폭의 두세 배, 끝은 가늘다)
const SQUASH := 0.62  ## 땅 그림을 바닥에 눕히는 비율 (VfxGround와 같게)
const LIVE_BEAT := 0.35  ## 길에 밴 벼락이 다시 번쩍이는 사이 (초). 판정(ShockTrailZone)과 같다
const GATHER := 0.2  ## 불씨가 달려와 꽂히는 시간 (gw_bolt gather_time)

## 그림 안: ga = 금빛 몸에 먹 결, na = 가운데만 뜨거운 심.
static var look := &"na"

var _now := 0.0
var _count := 0
var _under: Node2D
var _over: Node2D
var _bolts: GwStormLayer
var _big: GwStormLayer
var _arcs: GwStormLayer
var _crawl: GwStormLayer
var _low: GwStormLayer  # 감전 지대: 몸 아래 땅을 달리는 전기
var _live: GwStormLayer  # 남은 벼락: 길에 남은 한 획
var _live_top: GwStormLayer  # 몸 위로 지나가는 것 (꽂히는 창, 튀는 줄)
var _cracks: GwStormLayer
var _glow: GwStormLayer
var _shafts: GwStormLayer
var _burst: GwStormLayer
var _big_cracks: GwStormLayer
var _sparks: GwStormLayer
var _stones: GwStormLayer
var _trails: GwStormLayer
var _runs: GwStormLayer
var _behind := {}  # 변형의 큰 벼락: 기둥·솟는 빛·불꽃이 맞는 적의 몸 뒤에 선다 (빛이 대장의 몸과 예고 동작을 덮었다, 39)
var _pierce: GwPierce  # 그 기둥은 닿는 순간만 몸을 꿰뚫는다
var _pierce_at := 0.0  # 닿는 때
var _all: Array[GwStormLayer] = []  # 매 틀 시간을 넣는 겹 모두 (차례 그대로, 한 번만 모은다)
var _clear: Array[GwStormLayer] = []  # 영웅을 덮지 않게 비치는 겹


func _ready() -> void:
	add_to_group(CastLife.RUN_OUT)
	var f := Feedback.instance
	_under = Node2D.new()
	_under.z_as_relative = false
	_under.z_index = f.feel.skill_art_z if f and f.feel else 0
	add_child(_under)
	_over = Node2D.new()
	add_child(_over)
	var hot := {"core": 1.0 if look == &"na" else 0.0}
	_glow = _layer(_under, &"glow", CRACK, 14, {})
	_cracks = _layer(_under, &"crack", CRACK, 24, hot)
	_big_cracks = _layer(_under, &"big_crack", CRACK, 3, hot)
	_trails = _layer(_under, &"trail", CRACK, 6, hot.merged({"line_px": 5.0}))
	_crawl = _layer(_under, &"crawl", BOLT, 12, hot)
	_low = _layer(_under, &"run", BOLT, 6, hot.merged({"ebb": Vector2(0.12, 0.3)}))
	_live = _layer(_under, &"live", BOLT, 26, hot.merged({"pulse": LIVE_BEAT}))
	_behind = {
		&"big": _layer(_under, &"big", BOLT, 3, hot),
		&"shaft": _layer(_under, &"shaft", CRACK, 3, hot),
		&"burst": _layer(_under, &"glow", CRACK, 6, {}),
		&"spark": _layer(_under, &"spark", DEBRIS, 12, hot),
	}
	_stones = _layer(_over, &"stone", DEBRIS, 3, {"stones": true})
	_bolts = _layer(_over, &"bolt", BOLT, 16, hot)
	_arcs = _layer(_over, &"arc", BOLT, 28, hot)
	_shafts = _layer(_over, &"shaft", CRACK, 3, hot)
	_runs = _layer(_over, &"run", BOLT, 20, hot)
	_big = _layer(_over, &"big", BOLT, 3, hot)
	_pierce = GwPierce.new(_layer(_over, &"big", BOLT, 3, hot), _behind[&"big"])
	_live_top = _layer(_over, &"live", BOLT, 14, hot.merged({"gather_time": GATHER}))
	_burst = _layer(_over, &"glow", CRACK, 3, {})
	_sparks = _layer(_over, &"spark", DEBRIS, 20, hot)
	_all.assign([_glow, _cracks, _big_cracks, _trails, _crawl, _low, _live, _live_top, _runs, _shafts,
		_stones, _bolts, _arcs, _big, _burst, _sparks, _pierce.front] + _behind.values())
	_clear.assign([_big, _live_top, _behind[&"big"], _pierce.front])


func _layer(parent: Node, kind: StringName, shader: Shader, cap: int, uniforms: Dictionary) -> GwStormLayer:
	return GwStormLayer.make(parent, GwStormMesh.of(kind), shader, cap, uniforms)


func _process(delta: float) -> void:
	_now += delta
	if process_mode == Node.PROCESS_MODE_ALWAYS and not get_tree().paused:
		process_mode = Node.PROCESS_MODE_INHERIT
	for l in _all:
		l.tick(_now)
	_pierce.tick(int(_now >= _pierce_at - GwPierce.NEAR), delta)
	if Feedback.instance and is_instance_valid(Feedback.instance.player):  # 영웅을 덮지 않게 비치는 자리
		for l in _clear:
			if l.live() > 0:
				(l.material as ShaderMaterial).set_shader_parameter("hero", Feedback.instance.player.global_position)


## 벼락이 땅을 비추는 빛.
func _light(at: Vector2, r: float, life: float) -> void:
	_glow.put(Transform2D(0.0, Vector2(r, r * SQUASH), 0.0, at), _now, 0.0, 0, 2.0, life, life)


## 길이 1 그물을 a→b에 (비틀지 않고 고르게 늘린다). flip = +1/-1로 뒤집기를 정한다 (0이면 아무 쪽).
func _along(a: Vector2, b: Vector2, flip: float = 0.0) -> Transform2D:
	var d := b - a
	return Transform2D(d, d.orthogonal() * (flip if flip != 0.0 else (1.0 if VfxRng.f() < 0.5 else -1.0)), a)


## 좌우를 뒤집어 같은 벌도 달라 보이게.
func _at(at: Vector2) -> Transform2D:
	return Transform2D(Vector2(1.0 if VfxRng.f() < 0.5 else -1.0, 0.0), Vector2.DOWN, at)


func _pick(kind: StringName) -> int:
	return VfxRng.range_i(0, int(GwStormMesh.SETS[kind]) - 1)
