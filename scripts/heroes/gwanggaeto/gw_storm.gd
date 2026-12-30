class_name GwStorm
extends Node2D
## 광개토 낙뢰 그림 (27, 사용자 "그래픽 개선 좀 강력하게"): 멈춘 그림 없이 그물 + 셰이더 + 던진 물체 셈으로만. 판정·피해·박자·반경은 LightningSkill 그대로.
## 한 순간 한 박자 — 작은 벼락은 하늘에서 0.06초에 꽂혀 한 번 깜빡이고 사라지며 (셋에 하나만 뚜렷, 나머지는 가늘게) 불꽃 몇 줄기와 가는 갈라짐만 남긴다.
## 끝 큰 벼락이 주인공: 화면 위에서 끝까지 굵은 기둥 → 땅이 사방으로 갈라지며 틈으로 금빛 → 흙·돌이 튀고 (완성·변형은 돌 없이) → 잔전기가 땅을 기며 꺼진다.
## 층: 땅(갈라짐·기는 전기)은 적 아래, 번개·불꽃·돌은 적 위. 겹마다 그리기 한 번 (벼락 수와 무관).
## FxLayer의 자식 하나 (세계 좌표). 시간은 게임 시간이라 멈칫 동안 기둥도 가장 밝은 채 멈춰 선다.

const NAME := &"GwStorm"
const BOLT := preload("res://shaders/gw_bolt.gdshader")
const CRACK := preload("res://shaders/gw_crack.gdshader")
const DEBRIS := preload("res://shaders/gw_debris.gdshader")
const FALL := 0.06  ## 하늘에서 땅까지 (초). 셰이더 fall과 같다: 맞기 이만큼 앞서 놓으면 맞는 순간 땅에 닿는다
const MAIN_EVERY := 3  ## 작은 벼락 몇에 하나를 뚜렷하게
const GROUND_K := 1.9  ## 큰 벼락의 갈라짐이 판정 끝의 몇 배까지 뻗나 (기둥 폭의 두세 배, 끝은 가늘다)
const FILL_FROM := GwStroke.FILL_FROM  ## 벽력돌파: 이 폭부터 (넓은 벼락 한 장)
const LIVE_BEAT := 0.35  ## 길에 밴 벼락이 다시 번쩍이는 사이 (초). 판정(ShockTrailZone)과 같다
const OPEN := 0.03  ## 큰 벼락이 닿는 순간 땅은 이미 이만큼(초) 갈라져 있다: 바로 멈칫이 와서, 가장 센 순간에 땅이 성한 채 멈춰 있었다 (34)
const SQUASH := 0.62  ## 땅 그림을 바닥에 눕히는 비율 (VfxGround와 같게)

## 그림 안: ga = 금빛 몸에 먹 결, na = 가운데만 뜨거운 심.
static var look := &"na"

var _now := 0.0; var _count := 0
var _under: Node2D; var _over: Node2D
var _bolts: GwStormLayer; var _big: GwStormLayer; var _arcs: GwStormLayer
var _crawl: GwStormLayer
var _low: GwStormLayer  # 감전 지대: 몸 아래 땅을 달리는 전기
var _live: GwStormLayer  # 남은 벼락: 길에 남은 한 획
var _live_top: GwStormLayer  # 몸 위로 지나가는 것 (꽂히는 창, 튀는 줄)
const GATHER := 0.2  ## 불씨가 달려와 꽂히는 시간 (gw_bolt gather_time)
const LIMBS: Array[Vector2] = [Vector2(0.28, 105.0), Vector2(0.55, 72.0), Vector2(0.78, 48.0)]  ## 박힌 몸에서 터지는 벼락의 곁가지 [줄기의 몫, 길이 px]
const LANCE_MIN := 260.0  ## 꽂히는 창의 가장 짧은 길이 (px)
var _last_run := []  # 마지막으로 길을 달린 굵은 벼락 [자리, 벌]
var _cracks: GwStormLayer; var _glow: GwStormLayer
var _shafts: GwStormLayer; var _burst: GwStormLayer
var _big_cracks: GwStormLayer; var _sparks: GwStormLayer
var _stones: GwStormLayer; var _trails: GwStormLayer
var _runs: GwStormLayer
var _behind := {}  # 변형의 큰 벼락: 기둥·솟는 빛·불꽃이 맞는 적의 몸 뒤에 선다 (빛이 대장의 몸과 예고 동작을 덮었다, 39)
var _pierce_at := 0.0; var _pierce: GwPierce  # 그 기둥은 닿는 순간만 몸을 꿰뚫는다 (_pierce_at = 닿는 때)


## fx(FxLayer)에 붙은 것 (없으면 만든다).
static func of(fx: Node) -> GwStorm:
	if fx == null or not fx.is_inside_tree():
		return null
	var s := fx.get_node_or_null(NodePath(NAME)) as GwStorm
	if s == null:
		s = GwStorm.new()
		s.name = NAME
		fx.add_child(s)
	return s


## 판 시작 예열: 그물을 만들고 겹마다 하나씩 그려 셰이더를 미리 짠다 (parent = FxWarmupLayer, 두어 틀 뒤 같이 사라진다).
## 옅음은 부모(예열 층)의 0.012만 쓴다 — 여기서 더 낮추면 합이 0.007 아래로 가 엔진이 아예 안 그려 셰이더가 안 데워진다 (BossHitFx.warm 12-25와 같은 고침).
static func warm(parent: Node) -> void:
	var s := GwStorm.new()
	parent.add_child(s)
	s.fall(Vector2.ZERO, 0.0, false)
	s.fall(Vector2.ZERO, 0.0, true)
	s.land(Vector2.ZERO, 40.0)
	s.land_big(Vector2.ZERO, 40.0)
	s.arc(Vector2.ZERO, Vector2(40, 0))
	s.path_run(Vector2.ZERO, Vector2(40, 0))
	s.path_burn(Vector2.ZERO, Vector2(40, 0), 40.0)
	s.field_tick(Vector2.ZERO, 40.0)
	s.path_live(s.path_stroke(Vector2.ZERO, Vector2(40, 0)), 2)
	s.path_ember(Vector2.ZERO, Vector2(40, 0), 0.1)
	s.path_lance(Vector2.ZERO, Vector2(40, 0))
	s.path_plant(Vector2.ZERO, 80.0, true)
	s.web_flash(Vector2.ZERO, Vector2(40, 0), s.web_link(Vector2.ZERO, Vector2(40, 0)))
	GwQuakeGround.warm(parent)  # 정복자의 땅도 같이
	DeepSealFx.warm(parent)
	ConquerorSealFx.warm(parent)
	RisingRockSlab.warm(parent); GwLiftedGround.warm(parent)


## 싸움이 비고 패가 열렸다 (CastLife.settle): 이미 꽂힌 벼락은 멈춘 화면에 얼어붙지 않고 마저 꺼진다.
func run_out() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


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
	_behind = {&"big": _layer(_under, &"big", BOLT, 3, hot), &"shaft": _layer(_under, &"shaft", CRACK, 3, hot), &"burst": _layer(_under, &"glow", CRACK, 6, {}), &"spark": _layer(_under, &"spark", DEBRIS, 12, hot)}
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


func _layer(parent: Node, kind: StringName, shader: Shader, cap: int, uniforms: Dictionary) -> GwStormLayer:
	return GwStormLayer.make(parent, GwStormMesh.of(kind), shader, cap, uniforms)


func _process(delta: float) -> void:
	_now += delta
	if process_mode == Node.PROCESS_MODE_ALWAYS and not get_tree().paused:
		process_mode = Node.PROCESS_MODE_INHERIT
	for l: GwStormLayer in [_glow, _cracks, _big_cracks, _trails, _crawl, _low, _live, _live_top, _runs, _shafts, _stones, _bolts, _arcs, _big, _burst, _sparks, _pierce.front] + _behind.values():
		l.tick(_now)
	_pierce.tick(int(_now >= _pierce_at - GwPierce.NEAR), delta)
	if Feedback.instance and is_instance_valid(Feedback.instance.player):  # 영웅을 덮지 않게 비치는 자리
		for l: GwStormLayer in [_big, _live_top, _behind[&"big"], _pierce.front]:
			if l.live() > 0:
				(l.material as ShaderMaterial).set_shader_parameter("hero", Feedback.instance.player.global_position)


## 맞기까지 left초 남았을 때 하늘에서 꽂기 시작 (left < FALL이면 그만큼 건너뛴다).
## strands = 큰 기둥으로 끌려드는 곁줄기 수 (0~8), thick = 기둥 굵기 배율 — 자료(LightningSkill.big_strands·big_thick)에서 와서 패가 키울 수 있다.
func fall(at: Vector2, left: float, big: bool, faint: bool = false, strands: int = 3, thick: float = 1.0, stay: float = 0.49, dim_at: float = 0.0, behind: bool = false) -> void:
	var early := FALL - clampf(left, 0.0, FALL)
	if big:
		var xf := _at(at); var set_no := _pick(&"big")
		_pierce_at = _now + FALL - early if behind else _pierce_at
		for l: GwStormLayer in ([_behind[&"big"], _pierce.front] if behind else [_big]):  # 같은 기둥을 앞·뒤 겹이 때를 나눠 그린다
			l.put(xf, _now, early, set_no, 1.0 + clampf(dim_at, 0.0, 0.45),  # dim_at초 뒤부터 반 밝기 (0 = 없음)
				clampi(strands, 0, GwStormMesh.STRANDS) + clampf(thick, 0.2, 7.5) / 8.0, FALL + stay)
		return
	var main := not faint and (thick > 1.0 or _count % MAIN_EVERY == 0)
	_count += 1
	_bolts.put(_at(at), _now, early, _pick(&"bolt"), 0.0, maxf(thick, 1.0) if main else VfxRng.f() * 0.99, 0.24)  # 1보다 크면 그만큼 굵은 줄기 (모으기 칸)


## 큰 벼락 앞의 숨 멈춤: 하늘에 남은 작은 벼락을 걷는다 (흐린 줄이 걸린 채 멈추면 숨이 비지 않았다, 34).
static func hush(fx: FxLayer) -> void:
	var s := fx.get_node_or_null(NodePath(NAME)) as GwStorm if is_instance_valid(fx) else null
	if s:
		s._bolts.clear()


## 맞은 순간: 불꽃 튐 + 가는 갈라짐 (reach = 판정 끝 px, wide = 금만 이 배로 크게).
func land(at: Vector2, reach: float, faint: bool = false, wide: float = 1.0) -> void:
	_cracks.put(Transform2D(0.0, Vector2(reach, reach * SQUASH) * wide, 0.0, at), _now, 0.0, _pick(&"crack"), 0.0, 0.55 if faint else 0.8, 0.8)
	_light(at, reach * (1.1 if faint else 1.7), 0.2)
	_sparks.put(_at(at), _now, 0.0, _pick(&"spark"), 0.7 if faint else 1.0, 0.26, 0.26)


## 큰 벼락이 맞은 순간: 크게 갈라지는 땅, 솟는 흙·돌, 사방 불꽃, 땅을 기는 전기.
## soft = 땅의 빛만 0.1초 뒤 반으로 (튀는 벼락의 첫 줄이 묻히지 않게, 갈라진 땅은 그대로).
## behind = 솟는 빛과 불꽃이 몸 뒤에서 터진다 (변형). stones = 튀는 돌: 0장에서 자란 것까지만. 완성·변형에서는 모난 먹 테가 벌집처럼 보여 뺐다 (메인 12-28).
func land_big(at: Vector2, reach: float, soft: bool = false, stones: bool = true, behind: bool = false) -> void:
	_glow.put(Transform2D(0.0, Vector2(reach, reach * SQUASH) * 2.0, 0.0, at), _now, 0.0, 0, 3.0, 1.7, 1.7)
	_light(at, reach * 3.2, 0.3 if soft else 0.75)
	var set_no := _pick(&"big_crack")
	var ground := Transform2D(0.0, Vector2(reach, reach * SQUASH) * GROUND_K, 0.0, at)
	_big_cracks.put(ground, _now, OPEN, set_no, 1.3 if soft else 1.0, 1.6, 1.6)
	(_behind[&"shaft"] if behind else _shafts).put(ground, _now, OPEN, set_no, 4.0, 0.3 if soft else 0.62, 0.62)
	(_behind[&"burst"] if behind else _burst).put(Transform2D(0.0, Vector2(reach * 1.5, reach * 0.5), 0.0, at), _now, 0.0, 0, 2.0, 0.22, 0.22)
	if stones: _stones.put(_at(at), _now, 0.0, 0, 1.0, 1.15, 1.15)
	if behind: _sparks.put(_at(at), _now, 0.0, _pick(&"spark"), 1.0, 0.26, 0.26)  # 맞은 자리는 몸 위에도 작게 튄다
	for i in 3:
		(_behind[&"spark"] if behind else _sparks).put(_at(at), _now, 0.0, (i + _count) % int(GwStormMesh.SETS[&"spark"]), 1.9 - 0.3 * i, 0.42, 0.42)
	for i in int(GwStormMesh.SETS[&"crawl"]):
		_crawl.put(Transform2D(0.0, Vector2(reach, reach * SQUASH) * VfxRng.range_f(1.0, 1.3), 0.0, at), _now, 0.0, i, 2.0, VfxRng.f(), 0.8)


## 한 기둥의 거듭 꽂힘: 갈라짐과 불꽃만, 빛은 아주 짧게 (쌓여 하얘지지 않게). swell = 벼락 기둥이 굵어진 배율: 발밑의 빛이 함께 커진다.
func land_again(at: Vector2, reach: float, swell: float = 1.0) -> void:
	_cracks.put(Transform2D(0.0, Vector2(reach, reach * SQUASH), 0.0, at), _now, 0.0, _pick(&"crack"), 0.0, 0.55, 0.8)
	_light(at, reach * 1.1 * swell, 0.08 if swell <= 1.0 else 0.13)
	_count += 1
	_sparks.put(_at(at), _now, 0.0, _pick(&"spark"), 1.0, 0.26, 0.26)


## 이 낙뢰의 큰 벼락에 돌이 튀는가: 0장에서 자란 것까지만 (완성 = 한 기둥, 변형 = 튀는 벼락·벼락 기둥은 아니다).
static func stony(l: LightningSkill) -> bool:
	return l.leap_count == 0 and l.pillar_strikes <= 1


## 벼락이 땅을 비추는 빛.
func _light(at: Vector2, r: float, life: float) -> void:
	_glow.put(Transform2D(0.0, Vector2(r, r * SQUASH), 0.0, at), _now, 0.0, 0, 2.0, life, life)


## 적에서 적으로 건너뛰는 사슬.
func arc(a: Vector2, b: Vector2) -> void:
	_arcs.put(_along(a, b), _now, FALL * 0.5, _pick(&"arc"), 3.0, VfxRng.f(), 0.26)


## 벽력돌파 1: 내닫는 순간 지나온 길 a→b가 가늘게 쩍 갈라진다. width = 판정 폭.
func path_open(a: Vector2, b: Vector2, width: float, soot: bool = true, crack: float = 1.3) -> void:
	if soot:
		_scorch(a, b, width, 0.8, 0.9)
	var set_no := _pick(&"trail")
	_trails.put(_along(a, b), _now, 0.0, set_no, 0.0, crack, crack)


## 길을 달리는 벼락 한 획 (한 번 쓸 때 하나): 타마다 이 획이 같은 길에서 번쩍인다. 반환 [자리, 벌].
## full = 완성: 굵은 가지가 폭 끝까지 뻗은 벼락 (GwStroke.FULL). width를 주면 가지 끝이 맞는 끝(길 반 폭 + 적 몸)에 닿게 옆으로 벌리거나 모은다 (줄기 굵기는 그대로).
func path_stroke(a: Vector2, b: Vector2, width: float = 0.0, full: bool = false) -> Array:
	var n := VfxRng.range_i(0, GwStormMesh.RUNS - 1) + (GwStroke.FULL if full else 0)
	var xf := _along(a, b)
	if width >= FILL_FROM:
		xf.y *= GwStroke.fit(n, a.distance_to(b), width)
	return [xf, n]


## 길의 벼락 하나를 놓는다: 가운데 굵은 줄기, 넓은 벼락 패는 장마다 거기서 갈라진 곁벼락 하나씩 (같은 겹이라 그리기 수는 그대로).
func _road(stroke: Array, width: float, early: float, w: float, extra: float, life: float) -> void:
	var look_no := GwStroke.look(stroke[1], width)
	_runs.put(stroke[0], _now, early, look_no, 4.0, GwStroke.thick(w, width) + extra, life)
	for k in GwStroke.forks(width, stroke[1]):
		_runs.put(GwStroke.fork(stroke, width, k), _now, early, look_no, 4.0 + 0.1 * (k + 1), GwStroke.thick(w, width) + extra, life)


## 벽력돌파 2: 굵은 벼락이 길을 따라 뒤쫓아 달린다 (FALL초에 끝까지, 쾅보다 그만큼 앞서 부른다).
func path_run(a: Vector2, b: Vector2, width: float = 97.0, stroke: Array = [], big: bool = false, k: float = 1.0) -> void:
	_last_run = stroke if stroke else path_stroke(a, b, width)
	_road(_last_run, width, 0.0, minf(GwStroke.run_w(width, _last_run[1]) * k, THICKEST), BIG if big and width >= FILL_FROM else 0.0, 0.5)


## 거듭 치는 벼락 (한 번 더): 쾅에 앞서 타마다 같은 획이 가늘게 번쩍인다. 맞기 BEAT_LEAD초 앞서 부른다.
## hold = 다음 타까지 (초): 가지는 걷히고 가운데 줄기만 옅고 가늘게 남는다 (통째로 꺼지면 끊겨 보였다, 메인 12-27). 0이면 다음 타 전에 꺼진다.
const BEAT_LEAD := 0.03
const HOLD := 32.0  ## 굵기에 더하면 (셰이더): 번쩍인 뒤 줄기만 가는 줄로 남는다
const THICKEST := 7.75  ## 셰이더의 굵기 칸(4분의 1 단위로 32까지)을 넘지 않게
const BIG := 64.0  ## 굵기에 더하면 (셰이더): 거듭 친 끝의 쾅은 0.1초 동안 한 뼘 더 굵다


## k = 그 타의 굵기 배율, lead = 맞기 이만큼(초) 앞서 달리기 시작한다 (남은 벼락: 칠 때마다 굵고 묵직해진다).
func path_beat(stroke: Array, width: float, hold: float = 0.0, k: float = 1.0, lead: float = BEAT_LEAD) -> void:
	_last_run = stroke
	_road(stroke, width, FALL - lead, GwStroke.beat_w(width, stroke[1]) * k, HOLD if hold > 0.0 else 0.0, FALL + maxf(hold, 0.02))


## 벽력돌파 3 (쾅): 길이 통째로 갈라져 달아올랐다 그을린 채 식는다. 끝에서 벼락이 땅을 기며 흩어진다.
## crack = 그을린 금이 남는 초: 꽂히는 벼락은 불씨가 걷힐 때 금도 함께 걷혀 길이 빈다 (남은 벼락과 갈리게, 33).
func path_burn(a: Vector2, b: Vector2, width: float, soot: bool = true, crack: float = 1.5) -> void:
	if soot:
		_scorch(a, b, width, 1.15, 1.0)
	var set_no := _pick(&"trail")
	_trails.put(_along(a, b), _now, 0.0, set_no, 1.0, crack, crack)
	for k: float in [0.3, 0.65, 1.0]:
		_sparks.put(_at(a.lerp(b, k)), _now, 0.0, _pick(&"spark"), 0.8 + 0.7 * k, 0.36, 0.36)
	_light(b, width * 1.1, 0.35)
	for i in 3:
		_crawl.put(Transform2D(0.0, Vector2(width, width * SQUASH) * VfxRng.range_f(0.9, 1.2), 0.0, b), _now, 0.0, i * 2, 2.0, VfxRng.f(), 0.7)


## 감전 지대 (벽력돌파 큰 변형): 한 번 칠 때마다 길을 따라 낮은 전기가 한 번 달리고 세 곳에서 땅을 기며 튄다. 하늘 벼락은 없다
## (그것은 '벼락 길'). at = 길 가운데, r = 지대 반경, dir = 길 방향. 모두 몸 아래 땅에, 길 방향으로만 흐른다 (가로지르면 적을 덮었다).
## 맞는 곳은 둥그니 넓은 벼락부터는 원 안을 흩은 갈라짐 셋으로 채운다.
## stroke = 그 길을 달려간 완성의 획: 칠 때마다 몸 아래에서 폭을 채워 번쩍였다가, 조금 가늘어진 채 다음에 칠 때(hold초)까지 이어진다. 비면 쾅이 아직 서 있어 안 그린다.
func field_tick(at: Vector2, r: float, dir: Vector2 = Vector2.RIGHT, width: float = 97.0, hold: float = 0.0, stroke: Array = []) -> void:
	var fill := width >= FILL_FROM
	var turn := _count * 2.4  # 황금각: 몇 번 치면 원이 고르게 찬다
	_count += 1
	if not fill:
		_low.put(_along(at - dir * r, at + dir * r), _now, 0.0, VfxRng.range_i(0, GwStormMesh.RUNS - 1), 4.0, 3.0 + VfxRng.f() * 0.99, 0.4)
	elif stroke:
		_low.put(stroke[0], _now, 0.0, GwStroke.look(stroke[1], width), 4.0,
			GwStroke.thick(GwStroke.beat_w(width, stroke[1]), width) + (HOLD if hold > 0.0 else 0.0), hold + FALL if hold > 0.0 else 0.42)
	for i in 3:
		var spot := at + dir * r * (float(i - 1) * 0.6 + VfxRng.range_f(-0.12, 0.12)) + dir.orthogonal() * width * VfxRng.range_f(-0.24, 0.24)
		if fill:
			spot = at + field_spot(turn, i, VfxRng.f()) * r
		_cracks.put(Transform2D(0.0, Vector2(70.0, 70.0 * SQUASH), 0.0, spot), _now, 0.0, _pick(&"crack"), 0.0, 0.8, 0.45)
		_light(spot, 110.0, 0.3)
		_crawl.put(Transform2D(dir * r * 0.5, dir.orthogonal() * r * 0.16, spot), _now, 0.0, _pick(&"crawl"), 2.0, VfxRng.f(), 0.6)


## 남은 벼락 (벽력돌파 변형): 길을 달려간 그 획이 몸 아래에 가는 줄로 남아 beats번 다시 환해진다 (마지막 뒤에는 남지 않는다, 8 = 굵기 1).
func path_live(stroke: Array, beats: int) -> void:
	_live.put(stroke[0], _now, FALL, stroke[1] % GwStormMesh.RUNS, 5.0, beats + 8.0 + VfxRng.f() * 0.99, FALL + beats * LIVE_BEAT)


## 남은 벼락의 n번째 타 (모두 beats번): 갈수록 굵고, 칠 때마다 길바닥이 한 군데씩 뒤에서 앞으로 갈라져 남는다. 마지막은 길이 통째로 달아오른다.
const RISE: Array[float] = [0.45, 0.8, 1.15]
const LEADS: Array[float] = [0.0, 0.02, 0.04]  ## 작은 것은 번쩍 하고, 클수록 길을 달려오는 것이 보인다
func path_rise(a: Vector2, b: Vector2, stroke: Array, width: float, n: int, beats: int) -> void:
	if n == 0:
		path_live(stroke, beats)
	if n < beats - 1:
		path_beat(stroke, width, 0.12, RISE[mini(n, RISE.size() - 1)], LEADS[mini(n, LEADS.size() - 1)])
		var at := a.lerp(b, (n + 0.6) / (beats - 1))
		var left := (beats - 1 - n) * LIVE_BEAT + 0.35  # 마지막 타까지 남아 있다
		_cracks.put(Transform2D(0.0, Vector2(1.0, SQUASH) * minf(width * (0.45 + 0.2 * n), width * 0.5 + 20.0), 0.0, at), _now, 0.0, _pick(&"crack"), 0.0, left, left)
		_light(at, width * (0.8 + 0.3 * n), 0.14)
		return
	path_run(a, b, width, stroke, true, 1.3)
	path_burn(a, b, width, false, 1.1)


## 꽂히는 벼락 (벽력돌파 변형) 1: 달려간 획이 한 번 희미하게 번쩍이고 가는 불씨로 남는다.
func path_ember(a: Vector2, b: Vector2, time: float) -> void:
	_live.put(_last_run[0] if _last_run else _along(a, b), _now, FALL, _last_run[1] % GwStormMesh.RUNS if _last_run else 0, 5.0, 2.0, FALL + time)


## 2: 그 획이 뒤에서 앞으로 달려와 (GATHER초, 갈수록 빠르고 굵게) to의 몸을 꿰고 박힌다. 박힌 채 0.22초 희게, 그 뒤 앞으로 빨려 들며 꺼진다.
func path_lance(a: Vector2, to: Vector2) -> void:
	var way := (to - a).normalized() if a.distance_to(to) > 1.0 else Vector2.RIGHT
	var from := to - way * maxf(a.distance_to(to), LANCE_MIN)
	_live_top.put(_along(from, to + way * 80.0), _now, 0.0, _last_run[1] % GwStormMesh.RUNS if _last_run else 0, 7.0, 0.0, GATHER + 0.33)


## 3: 박히는 순간 그 발밑이 크게 갈라지며 전기가 땅을 기며 흩어진다. over = 벼락이 몸을 꿰고 머리 위로 터져 나간다 (꽂히는 벼락만: 짝 '벼락 길'은 그대로).
func path_plant(to: Vector2, r: float = 80.0, over: bool = false) -> void:
	_light(to, 260.0, 0.3)
	if over:
		_overhead(to + Vector2(0, -40))
	_big_cracks.put(Transform2D(0.0, Vector2(r, r * SQUASH) * GROUND_K, 0.0, to), _now, 0.0, _pick(&"big_crack"), 1.0, 1.1, 1.1)
	_sparks.put(_at(to), _now, 0.0, _pick(&"spark"), 0.8, 0.26, 0.26)  # 작게: 크면 노란 덩이가 적의 다리와 배를 덮는다
	for i in 3:
		_crawl.put(Transform2D(0.0, Vector2(130, 130 * SQUASH) * VfxRng.range_f(0.9, 1.2), 0.0, to), _now, 0.0, i * 2, 2.0, VfxRng.f(), 0.6)


## 박힌 몸에서 머리 위로 터지는 벼락 하나 (몸 앞으로). 기운 줄기에서 가는 가지가 어긋나게 갈라진다: 한 점에서 고르게 뻗으면 삼지창으로 읽혔다 (12-28).
func _overhead(from: Vector2) -> void:
	var side := 1.0 if VfxRng.f() < 0.5 else -1.0
	var up := Vector2.UP.rotated(side * VfxRng.range_f(0.12, 0.34)) * VfxRng.range_f(165.0, 190.0)
	_live_top.put(_along(from, from + up), _now, 0.0, VfxRng.range_i(GwStormMesh.LINKS.x, GwStormMesh.LINKS.y), 6.0, 6.0, 0.36)
	for limb in LIMBS:
		side = -side
		var at := from + up * limb.x
		_arcs.put(_along(at, at + up.normalized().rotated(side * VfxRng.range_f(0.55, 1.1)) * limb.y * VfxRng.range_f(0.8, 1.2)), _now, -0.03, _pick(&"arc"), 3.0, VfxRng.f(), 0.18)  # 줄기가 뻗은 뒤에 갈라지고 함께 꺼진다


## 튀는 벼락 (낙뢰 변형) 1: 적에게서 옆 적으로 번갯줄 하나가 발밑으로 달려가고, 가는 불씨로 남는다. 반환: 그림 벌 (번쩍일 때 같은 획).
func web_link(a: Vector2, b: Vector2) -> int:
	var set_no := VfxRng.range_i(GwStormMesh.LINKS.x, GwStormMesh.LINKS.y)
	_live.put(_along(a, b, 1.0), _now, 0.03, set_no, 6.0, 8.0, 0.55)
	return set_no


## 2: 이어진 그 줄들이 함께 한 번 번쩍인다 (몸 위로 0.16초만).
func web_flash(a: Vector2, b: Vector2, set_no: int) -> void:
	var xf := _along(a + Vector2(0, -26), b + Vector2(0, -26), 1.0)
	_live_top.put(xf, _now, 0.03, set_no, 6.0, 6.0, 0.36)
	_live.put(_along(a, b, 1.0), _now, 0.03, set_no, 6.0, 2.0, 0.36)  # 몸 위의 것이 걷힌 뒤 바닥에서 꺼진다


## 감전 지대에서 i번째로 튀는 자리 (반경 1 원 안, 시험).
static func field_spot(turn: float, i: int, roll: float) -> Vector2:
	return Vector2.from_angle(turn + TAU * i / 3.0) * lerpf(0.5, 0.85, roll)


## 길 a→b를 따라 길쭉한 그을음 (반 폭 = 폭 × k): 넓은 벼락 패는 폭만큼 (37). 3.4 = 길을 따라 마른 붓결로 갈라지는 그을음 (39): 한 덩이로 두면 끝난 뒤 검은 구름으로 남았다.
func _scorch(a: Vector2, b: Vector2, width: float, k: float, life: float) -> void:
	var half := width * k
	var d := b - a
	_glow.put(Transform2D(d * 0.5 + d.normalized() * half, d.normalized().orthogonal() * half, (a + b) * 0.5), _now, 0.0, 0, 3.4, life, life)


## 길이 1 그물을 a→b에 (비틀지 않고 고르게 늘린다). flip = +1/-1로 뒤집기를 정한다 (0이면 아무 쪽).
func _along(a: Vector2, b: Vector2, flip: float = 0.0) -> Transform2D:
	var d := b - a
	return Transform2D(d, d.orthogonal() * (flip if flip != 0.0 else (1.0 if VfxRng.f() < 0.5 else -1.0)), a)


## 벼락 소리·떨림·무대 장치만 남긴 기술 그림 자료 (SkillContext.impact에 줄 것): 그림은 GwStorm이 맡는다.
static func quiet(d: SkillVfxData) -> SkillVfxData:
	if d == null:
		return null
	var c: SkillVfxData = _quiet.get(d.get_instance_id())
	if c == null:
		c = d.duplicate() as SkillVfxData
		c.bolt_segments = 0
		c.decal = null
		c.count = 0
		c.ground_time = 0.0
		c.stage_look = null
		c.stack = null
		_quiet[d.get_instance_id()] = c
	return c


static var _quiet: Dictionary = {}


## 좌우를 뒤집어 같은 벌도 달라 보이게.
func _at(at: Vector2) -> Transform2D:
	return Transform2D(Vector2(1.0 if VfxRng.f() < 0.5 else -1.0, 0.0), Vector2.DOWN, at)


func _pick(kind: StringName) -> int:
	return VfxRng.range_i(0, int(GwStormMesh.SETS[kind]) - 1)
