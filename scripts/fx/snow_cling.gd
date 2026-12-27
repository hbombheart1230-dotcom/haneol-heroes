class_name SnowCling
extends Node2D
## 눈보라에 걸린 표시 (모용희 33): 바람 불어오는 쪽 몸 반에 눈이 쌓인다 — 맞서 있으면 차오르고, 등지면 바람 쪽으로 털려 날아간다.
## 12-27 처음 보는 눈 둘 다 몸에 남은 것이 없어 "멀쩡히 서 있다"고 했다. 있는 붓 획 그림 한 장, 그리기 한 번.

const UP_TIME := 0.9  ## 다 쌓이는 초
const OFF_TIME := 0.3  ## 털리는 초
const BODY := Vector2(25.0, 52.0)  ## 허리 가운데에서 몸 가장자리까지 (px)
const FAN := 1.5  ## 바람 쪽을 가운데로 양옆 라디안 (반 바퀴 아래: 비스듬한 바람에도 반대쪽 몸으로 안 넘어간다)
const CLUMPS := 14
const FEET := 9  ## 발치에 쌓이는 덩이: 어깨만 희면 털 깃으로 읽혔다 (12-28)
const FEET_AT := Vector2(30.0, 86.0)  ## 허리에서 발치까지 (양옆 반 폭, 아래). 50은 허벅지에 걸친 흰 칼로 보였다
const HEAD_Y := -27.0  ## 이보다 위는 얼굴·머리
const PX := 19.0  ## 작게: 크면 얼굴을 덮고 네모 덩이로 뭉친다
const FLY := 90.0  ## 털린 눈이 날아가는 px

var veil: WeakRef
var legs: LassoLegs
var _k := 0.0  # 쌓인 몫 0~1
var _off := 1.0  # 털린 진행 (1 = 다 날아감)
var _full := 0.0  # 털리기 시작할 때 쌓여 있던 몫


static func attach(w: Whiteout) -> SnowCling:
	var c := SnowCling.new()
	c.veil = weakref(w)
	c.legs = LassoLegs.new(w.boss)
	c.top_level = true
	c.z_as_relative = false
	c.z_index = w.z_index + 1  # 눈보라 바로 위, 날아오는 탄·예고 아래
	w.add_child(c)
	return c


## 순수: i번째 덩이의 자리 (허리에서). wind = 바람이 가는 쪽 — 눈은 그 반대쪽 몸에 붙는다.
static func spot(i: int, wind: Vector2) -> Vector2:
	var u := (i + 0.5) / CLUMPS * 2.0 - 1.0
	var s := Vector2.from_angle((-wind * BODY).angle() + u * FAN) * BODY * (0.82 + 0.16 * sin(i * 2.7))
	if s.y < HEAD_Y:  # 머리는 비우고 두 어깨로: 정수리에 쌓이면 흰 모자·흰 머리로 읽혔다 (12-28)
		s = Vector2((1.0 if u >= 0.0 else -1.0) * (13.0 + 5.0 * absf(sin(i * 5.3))), HEAD_Y + 9.0 * absf(sin(i * 3.1)))
		if s.dot(wind) > -6.0:  # 비스듬한 바람: 등진 쪽 어깨엔 안 쌓인다
			s.x = -s.x
	return s


## 순수: 발치 i번째 덩이의 자리 (허리에서): 두 발을 감싸는 낮은 둔덕, 바람 불어오는 쪽이 조금 높다.
static func foot(i: int, wind: Vector2) -> Vector2:
	var u := (i + 0.5) / FEET * 2.0 - 1.0
	return Vector2(u * FEET_AT.x, FEET_AT.y - 13.0 * (1.0 - u * u) + 4.0 * wind.x * u + 5.0 * sin(i * 2.3))


## 순수: i번째 덩이의 크기 몫 (쌓인 몫 k에서: 가운데부터 차오른다).
static func grown(i: int, k: float) -> float:
	var u := absf((i + 0.5) / CLUMPS * 2.0 - 1.0)
	return smoothstep(u * 0.55, u * 0.55 + 0.45, k) * (1.0 - 0.35 * u)


func _physics_process(delta: float) -> void:
	var w := veil.get_ref() as Whiteout
	if w == null or not is_instance_valid(w.player):
		return
	if w.backed() or w.left < SlipField.DRY:
		if _k > 0.0:
			_full = _k
			_k = 0.0
			_off = 0.0
	else:
		_k = minf(_k + delta / UP_TIME, 1.0)
	_off = minf(_off + delta / OFF_TIME, 1.0)
	queue_redraw()


func _draw() -> void:
	var w := veil.get_ref() as Whiteout
	if w == null or not is_instance_valid(w.player):
		return
	var at := to_local(legs.waist(w.player))
	var pal := w.data.palette
	if _off < 1.0:
		_clumps(at + w.dir * FLY * ease(_off, 0.5), w.dir, _full, 1.0 - _off, pal)
	_clumps(at, w.dir, _k, 1.0, pal)


func _clumps(at: Vector2, wind: Vector2, k: float, a: float, pal: FlowPaletteData) -> void:
	if k <= 0.0:
		return
	for pass_i in 3:  # 옅은 테 → 몸 → 흰 심
		var col: Color = [pal.deep, pal.core, pal.hot][pass_i]
		for i in CLUMPS:
			var s := PX * grown(i, k) * ([1.22, 1.0, 0.6][pass_i] as float) * (1.0 + 0.25 * sin(i * 4.1))
			if s > 2.0:
				InkPaint.stamp(self, InkPaint.STROKE, at + spot(i, wind) + wind * (7.0 * sin(i * 3.7) - (3.0 if pass_i == 2 else 0.0)), (spot(i, wind) / BODY).orthogonal().angle() + 0.3 * sin(i * 1.9), Vector2(s * 1.7, s * 0.6), Color(col, a))  # 몸 윤곽을 따라 눕는 눈: 둥근 덩이는 솜·연기로, 바람 결로 세우면 흰 모자로 읽혔다
		for i in FEET:
			var s := PX * 1.25 * smoothstep(0.1, 0.9, k) * ([1.22, 1.0, 0.6][pass_i] as float) * (1.0 + 0.25 * sin(i * 3.3))
			if s > 2.0:
				InkPaint.stamp(self, InkPaint.STROKE, at + foot(i, wind) - Vector2(0, 3.0 if pass_i == 2 else 0.0), 0.7 * sin(i * 1.9), Vector2(s * 1.3, s * 0.85), Color(col, a))
