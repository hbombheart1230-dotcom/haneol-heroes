class_name PilsalShapeFx
extends Node2D
## 새 모양 필살의 치는 순간 (12-23 사용자 "그림 붙이는 거 어색해", 기준 = 시마즈): 큰 붓 획(ElementStrokeFx)이 길을 따라 그어지고
## 머물다 꼬리부터 마른다. 획은 PilsalShape의 위험한 곳 안에만 — 바깥 끝이 곧 판정 끝.
##   HALF  반쪽: 살 곳 줄과 나란한 큰 획이 줄 앞까지 밀려오고, 그 뒤를 둘째 획이 잇는다. creep이면 굳는 순간부터 천천히 (갈다합 눈사태).
##   LANE  말 떼: 화면을 가로지르는 한 획, 대장도 그 띠를 따라 달린다 (RIDE).
##   POCKET·FAN 살 곳에서 바깥으로 뻗는 큰 획 여럿 (넘친 못물 · 등 뒤만 뺀 불길).
##   CROSS 엇갈린 두 줄: 낫 한 획, 한 박자 뒤 가로지르는 또 한 획.
## 획은 BossFrameData.pilsal_blow_stroke, 몸 아래 층 (under_bodies).

const TOOK := &"pilsal_shape_took"
const RIDE := &"pilsal_shape_ride"  # 우두머리 meta: 돌진이 끝날 자리 (LANE, EnemyActions)
const RIDE_PX := 460.0
const RAY_LEN := 950.0
const RAY_W := 235.0
const POCKET_RAYS := 8
const FAN_RAYS := 5
const CREEP := &"pilsal_shape_creep"
const LONG := 1500.0  # 획 길이 (양 끝은 화면 밖)
const SCYTHE := 1250.0  # 낫 획 길이 (양 끝 뾰족한 데가 화면 가장자리에)
const SCYTHE_W := 0.8  # 낫 먹 폭 (줄 너비의 몫)
const NEXT := 0.13  # 둘째 낫이 늦는 시간
const HALF_W := 430.0  # 반쪽 획 하나의 먹 폭
const BEHIND := 380.0  # 둘째 획이 뒤에 놓이는 거리
const BOW := 45.0  # 획이 살짝 휜다
## 획 그림(wind_stroke)에서 먹이 찬 폭의 몫과 그 가운데 (그림 높이 몫): 먹을 판정 폭에 맞추고 가운데에 놓으려고 잰 값.
const INK_K := 0.6
const INK_MID := 0.36
## 반쪽을 덮는 획은 그림의 굵은 가운데만 쓴다: 양 끝이 뾰족하면 물살·눈사태가 아니라 나뭇잎으로 보였다 (12-23 영상).
const WALL_UV := Rect2(0.13, 0.0, 0.58, 1.0)
const FROM := -640.0  # 밀려오기 시작하는 데 (줄 기준)
const SLAM := 0.12  # 치는 순간 남은 길을 덮치는 시간
const CREPT := 0.62  # 치기 전까지 온 몫

const CREST_W := 105.0  # 눈사태 앞머리 물마루의 먹 폭
const CLODS := 22  # 앞머리에서 튀는 눈덩이
const BEHIND_FADE := 0.55  # 지나간 자리의 획은 옅게

var _crest: ElementStrokeFx  # 앞머리 거친 획 (눈사태만)
var _clods: Node2D
var _front := Vector2.ZERO  # 줄 위 가운데 (밀려오기 전 자리 기준)
var _along := Vector2.RIGHT
var _slide := Vector2.ZERO  # 처음 비켜 있는 만큼
var _t := 0.0
var _creep := 0.0  # 치기까지 밀려오는 시간 (0 = 이미 침)
var _at := 0.0  # 온 몫 (0~1)
var _slam_from := 0.0
var _boss: WeakRef


## 굳은 순간: 느리게 밀려오기 시작 (BossFrameData.pilsal_blow_creep). 칠 때 play가 이어받는다.
static func creep(e: Enemy) -> void:
	var f := BossFrame.of(e)
	if f == null or not f.pilsal_blow_creep or f.pilsal_range_kind != PilsalRange.Kind.HALF:
		return
	drop(e)
	var v := _make(e, f, f.pilsal_range_lock)
	if v:
		v._creep = maxf(f.pilsal_range_lock, 0.05)
		v._boss = weakref(e)
		e.set_meta(CREEP, v)


## 밀려오던 것을 거둔다 (치기 전에 범위가 걷힘: PilsalRange.clear). 친 뒤의 획은 제 손으로 마른다.
static func drop(e: Enemy) -> void:
	var v := MetaRef.live(e, CREEP) as PilsalShapeFx
	e.remove_meta(CREEP)
	if v:
		v.queue_free()


static func play(e: Enemy, f: BossFrameData) -> void:
	var v := MetaRef.live(e, CREEP) as PilsalShapeFx
	e.remove_meta(CREEP)
	if v and not v.is_queued_for_deletion():
		v._creep = 0.0
		v._t = 0.0
		v._slam_from = v._at
	else:
		v = _make(e, f, 0.0)
	if v and e.attack:
		e.set_meta(TOOK, e.attack.windup_serial)
	if f.pilsal_range_kind == PilsalRange.Kind.LANE and PilsalRange.active(e):
		var way: Vector2 = e.get_meta(PilsalRange.DIR)
		var mid: Vector2 = e.get_meta(PilsalRange.CENTER)
		e.set_meta(RIDE, mid + way * RIDE_PX * (1.0 if (e.global_position - mid).dot(way) <= 0.0 else -1.0))
	if v and Feedback.instance:
		Feedback.instance.add_trauma(Feedback.instance.feel.poise_trauma * 1.4)


## 이 타의 치는 그림을 이 획이 맡았나: 평소 타격 그림(소용돌이 등)은 위험한 곳 밖에도 떨어져 살 곳이 거짓말이 된다.
static func took(e: Enemy) -> bool:
	return e.attack != null and int(e.get_meta(TOOK, -1)) == e.attack.windup_serial


static func _make(e: Enemy, f: BossFrameData, wait: float) -> PilsalShapeFx:
	if not PilsalRange.active(e) or e.get_parent() == null or f.pilsal_blow_stroke == null:
		return null
	var v := PilsalShapeFx.new()
	e.get_parent().add_child(v)
	e.get_parent().move_child(v, 0)  # 몸 아래·바닥 위 (BossMark와 같은 자리)
	v.global_position = Vector2.ZERO
	var d := f.pilsal_blow_stroke
	if wait > 0.0:  # 밀려오는 동안 마르지 않게
		d = d.duplicate() as ElementStrokeData
		d.hold += wait
	var dir: Vector2 = e.get_meta(PilsalRange.DIR)
	if f.pilsal_range_kind == PilsalRange.Kind.HALF:
		v._slide = dir * FROM
		v.position = v._slide
	var tier := TierLookData.tier(e.data)
	for s in strokes(f.pilsal_range_kind, e.get_meta(PilsalRange.CENTER), dir, PilsalRange.exit_of(e), f.pilsal_range_size):
		var aim: Vector2 = s["aim"]
		var w: float = float(s["w"]) / INK_K
		var fx := ElementStrokeFx.band(v, d, Vector2.ZERO, aim, float(s["len"]), w)
		if fx == null:
			continue
		var n := -aim.orthogonal()  # 그림의 v가 커지는 쪽 (ElementStrokeFx._draw)
		fx.position = (s["a"] as Vector2) + aim * float(s["len"]) + n * w * (0.5 - INK_MID)
		fx.twist_amp = float(s["bow"])
		if s.get("wall", false):
			fx.uv = WALL_UV
		fx.delay = float(s["late"])
		if not d.whole_fade:
			(fx.material as ShaderMaterial).set_shader_parameter("noise_uv", StrokeReveal.data().noise_uv * 2.0)  # 큰 획: 갉는 결이 뭉툭하지 않게
		if f.pilsal_blow_creep and float(s["late"]) > 0.0:
			fx.self_modulate.a = BEHIND_FADE
		ElementDustFx.along(v, d, fx, tier)
	if f.pilsal_blow_creep and f.pilsal_range_kind == PilsalRange.Kind.HALF:
		v._add_crest(d, e.get_meta(PilsalRange.CENTER), dir, PilsalRange.exit_of(e))
	return v


## 눈사태 앞머리 (메인 12-23 '가장 밋밋'): 흰 물마루 같은 거친 획 하나와 그 앞뒤로 구르는 눈덩이 (붓점, _draw_clods). 줄을 넘지 않는다.
func _add_crest(d: ElementStrokeData, c: Vector2, dir: Vector2, exit: float) -> void:
	_along = dir.orthogonal()
	_front = c + dir * exit
	var w := CREST_W / INK_K
	_crest = ElementStrokeFx.band(self, d, Vector2.ZERO, _along, LONG, w)
	if _crest:
		_crest.position = _front - dir * (CREST_W * 0.5 + 14.0) + _along * LONG * 0.5 - _along.orthogonal() * w * (0.5 - INK_MID)
		_crest.twist_amp = 16.0
		_crest.turns_k = 5.0  # 물마루처럼 울퉁불퉁
		_crest.self_modulate = Color(1.25, 1.25, 1.25)
	_clods = Node2D.new()  # 획들 위에
	_clods.draw.connect(_draw_clods)
	add_child(_clods)


func _draw_clods() -> void:
	var fade := 1.0 if _creep > 0.0 else clampf(1.0 - _t / 0.7, 0.0, 1.0)
	var back := -_slide.normalized()  # 밀려가는 쪽
	for i in CLODS:
		var u := fposmod(sin(i * 12.9898) * 43758.5453, 1.0)
		var v := fposmod(sin(i * 78.233) * 24634.6345, 1.0)
		var beat := fposmod(_t * (1.6 + v) + u, 1.0)  # 튀어 올랐다 떨어지기를 되풀이
		var at := _front + _along * lerpf(-620.0, 620.0, (i + u) / CLODS) - back * (18.0 + 95.0 * v * (1.0 - beat))
		var r := lerpf(13.0, 34.0, v) * (0.75 + 0.5 * sin(PI * beat))
		var up := Vector2(0, -46.0 * sin(PI * beat))
		_clods.draw_set_transform(at + up, TAU * (u + _t * (0.4 + v)), Vector2.ONE)
		_clods.draw_texture_rect(InkPaint.DOT, Rect2(-r * 1.15, -r * 1.15, r * 2.3, r * 2.3), false, Color(0.42, 0.55, 0.66, 0.7 * fade))
		_clods.draw_texture_rect(InkPaint.DOT, Rect2(-r, -r, r * 2.0, r * 2.0), false, Color(1, 1, 1, fade))
	_clods.draw_set_transform(Vector2.ZERO)


## 획들의 길 (순수, 시험용): [{a 시작, aim, w 먹 폭, bow 휨, late 늦음}]. 먹은 위험한 곳을 넘지 않는다.
static func strokes(kind: int, c: Vector2, dir: Vector2, exit: float, size: float = 0.0) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if kind == PilsalRange.Kind.HALF:
		var aim := dir.orthogonal()
		if aim.y < -0.1 or (absf(aim.y) <= 0.1 and aim.x < 0.0):
			aim = -aim  # 위에서 아래로, 왼쪽에서 오른쪽으로 긋는다
		for i in 2:
			var mid := c + dir * (exit - HALF_W * 0.5 - BOW * 0.5 - BEHIND * i)
			out.append({"a": mid - aim * LONG * 0.5, "aim": aim, "len": LONG, "w": HALF_W, "wall": true, "bow": BOW * 0.5, "late": 0.05 * i})
	elif kind == PilsalRange.Kind.CROSS:
		for i in 2:
			var aim := dir if i == 0 else dir.orthogonal()
			if aim.y < 0.0:
				aim = -aim
			out.append({"a": c - aim * SCYTHE * 0.5, "aim": aim, "len": SCYTHE, "w": exit * 2.0 * SCYTHE_W, "bow": 0.0, "late": NEXT * i})
	elif kind == PilsalRange.Kind.LANE:
		out.append({"a": c - dir * LONG * 0.5, "aim": dir, "len": LONG, "w": exit * 2.0 * 0.9, "wall": true, "bow": 0.0, "late": 0.0})
	elif kind == PilsalRange.Kind.POCKET:
		var at := c + dir * (exit + size)
		for i in POCKET_RAYS:
			var way := dir.rotated(TAU * (i + 0.5) / POCKET_RAYS)
			out.append({"a": at + way * (size + 12.0), "aim": way, "len": RAY_LEN, "w": RAY_W, "bow": 0.0, "late": 0.02 * (i % 3)})
	elif kind == PilsalRange.Kind.FAN:
		var tip := c + dir * exit
		var step := (TAU - deg_to_rad(size) * 2.0) / FAN_RAYS
		for i in FAN_RAYS:
			var way := (-dir).rotated(step * (i - (FAN_RAYS - 1) * 0.5))
			out.append({"a": tip + way * 45.0, "aim": way, "len": RAY_LEN, "w": RAY_W, "bow": 0.0, "late": 0.025 * absi(i - FAN_RAYS / 2)})
	return out


func _process(delta: float) -> void:
	_t += delta
	if _creep > 0.0:
		var e := _boss.get_ref() as Enemy
		if e == null or not PilsalRange.active(e):  # 치기 전에 접혔다
			queue_free()
			return
		_at = CREPT * clampf(_t / _creep, 0.0, 1.0)
	elif _slide != Vector2.ZERO:
		var k := clampf(_t / SLAM, 0.0, 1.0)
		_at = lerpf(_slam_from, 1.0, 1.0 - (1.0 - k) * (1.0 - k))
	position = _slide * (1.0 - _at)
	if _clods:
		_clods.queue_redraw()
	if get_child_count() <= int(_clods != null):  # 획이 다 말랐다
		queue_free()
