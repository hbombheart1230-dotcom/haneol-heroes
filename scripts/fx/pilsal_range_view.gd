class_name PilsalRangeView
extends Node2D
## 필살 범위 예고 그림 (PilsalRange): 붓 그림만 (12-02 도형 금지) — 원은 붓 고리 + 먹 번짐, 띠는 양쪽 끝 붓 획 둘 + 번짐 사각.
## 빨강은 예고라 됨. 굳기 전엔 옅게 숨 쉬고 영웅을 따라가며, 굳으면 진하게 한 번 번쩍한 뒤 진한 채로 남는다.
## 필살 어둠 동안에도 이것만은 보인다 (다른 예고는 숨김). 그리기 2~3장.

const COLOR := Color(0.78, 0.14, 0.1, 0.72)
const LOCKED := Color(0.86, 0.12, 0.08, 0.9)
const WASH := Color(0.55, 0.06, 0.04, 0.08)  # 속은 옅게, 테는 진하게 (12-17 검토: 영웅·사슬이 묻힘)
const LONG := 2400.0
const ARROW_T := 1.4  # 0.9는 짧아 못 봄 (Codex v4)
const FLASH_T := 0.35  # 굳는 순간 테 한 번 한지빛 번쩍
const ARROW_COL := Color(0.97, 0.94, 0.86)  # 띠 길이 (화면 밖까지)

var boss: WeakRef
var _t := 0.0
var _lock_t := -1.0


static func make(e: Enemy) -> PilsalRangeView:
	if e.get_parent() == null:
		return null
	var v := PilsalRangeView.new()
	v.boss = weakref(e)
	v.z_index = 2
	e.get_parent().add_child(v)
	v.global_position = Vector2.ZERO
	return v


func lock() -> void:
	_lock_t = 0.0


func _process(delta: float) -> void:
	_t += delta
	if _lock_t >= 0.0:
		_lock_t += delta
	var e := boss.get_ref() as Enemy if boss else null
	if e == null or not is_instance_valid(e) or not PilsalRange.active(e):
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var e := boss.get_ref() as Enemy if boss else null
	if e == null or not is_instance_valid(e) or not PilsalRange.active(e):
		return
	var exit := PilsalRange.exit_of(e)
	var c: Vector2 = e.get_meta(PilsalRange.CENTER)
	var dir: Vector2 = e.get_meta(PilsalRange.DIR)
	var col := COLOR
	var wash := WASH
	if _lock_t >= 0.0:
		var flash := clampf(1.0 - _lock_t / 0.25, 0.0, 1.0)
		col = LOCKED.lerp(Color(1.0, 0.9, 0.85, 1.0), flash * 0.6)
		wash = Color(WASH, WASH.a * (1.6 + flash))
	else:
		col = Color(col, col.a * (0.75 + 0.25 * sin(_t * TAU * 1.5)))
	match PilsalRange.kind_of(e):
		PilsalRange.Kind.CIRCLE:
			InkPaint.wash(self, c, exit, wash)
			_rim(c, exit, col)
			if _lock_t >= 0.0 and _lock_t < FLASH_T:  # 굳음: 테 위로 넓은 한지빛 획이 한 번 번쩍 (빨강 테는 그대로)
				_rim(c, exit, Color(ARROW_COL, 0.9 * (1.0 - _lock_t / FLASH_T)), 2.2)
			for i in 4:
				_out_arrow(c, Vector2.from_angle(TAU * i / 4.0 + PI * 0.25), exit)
		PilsalRange.Kind.CHARGE:
			_band(c, dir, dir.orthogonal(), exit, col, wash)
		PilsalRange.Kind.SWEEP:
			_band(c, dir.orthogonal(), dir, exit, col, wash)
		_:
			if PilsalShape.made(PilsalRange.kind_of(e)):
				_shape(PilsalRange.kind_of(e), c, dir, exit, PilsalRange.size_of(e), e.get_meta(PilsalRange.OUTS, PackedVector2Array()), col, wash)


## 새 모양 (PilsalShape.zones = 판정과 같은 다각형): 속은 옅게, 하나로 합친 둘레만 붓 획. 화살은 트인 살 곳만 가리킨다.
func _shape(kind: int, c: Vector2, dir: Vector2, exit: float, size: float, outs: PackedVector2Array, col: Color, wash: Color) -> void:
	var fill := Color(wash, wash.a * 2.4)
	if kind == PilsalRange.Kind.POCKET or kind == PilsalRange.Kind.FAN:
		_wash_around(kind, c, dir, exit, size, fill)
	elif kind == PilsalRange.Kind.PAIR:
		_wash_pair(c, dir, exit, size, fill)
	else:
		for z in PilsalShape.zones(kind, c, dir, exit, PilsalShape.VIEW):
			var along := z[1] - z[0]
			draw_set_transform((z[0] + z[2]) * 0.5, along.angle(), Vector2.ONE)
			var box := Vector2(along.length(), z[1].distance_to(z[2]))
			InkPaint.wash_rect(self, Rect2(-box * 0.5, box), fill)
		draw_set_transform(Vector2.ZERO)
	var w := 18.0 if _lock_t >= 0.0 else 13.0
	if kind == PilsalRange.Kind.TWICE and not _fell():  # 살 곳 쪽에도 먼저 떨어진다: 떨어지고 나면 걷힌다
		draw_set_transform(c + dir * (exit + PilsalShape.VIEW) * 0.5, dir.angle(), Vector2.ONE)
		var ahead := Vector2(PilsalShape.VIEW - exit, PilsalShape.VIEW * 2.0)
		InkPaint.wash_rect(self, Rect2(-ahead * 0.5, ahead), fill)
		draw_set_transform(Vector2.ZERO)
	if kind == PilsalRange.Kind.POCKET or kind == PilsalRange.Kind.PAIR:  # 둥근 붉은 테는 '맞는 원'으로 읽힌다: 살 곳은 한지빛 테로
		col = Color(ARROW_COL, col.a)
	var flash := _lock_t >= 0.0 and _lock_t < FLASH_T
	for k in (3 if flash else 2):
		var ink: Color = [Color(0.02, 0.01, 0.02, 0.55 * col.a), col, Color(ARROW_COL, 0.9 * (1.0 - _lock_t / FLASH_T))][k]
		for line in PilsalShape.edges(kind, c, dir, exit, size):
			for i in line.size() - 1:
				_hand_line(line[i], line[i + 1], w * [1.9, 1.0, 2.2][k], ink)
	if kind == PilsalRange.Kind.TWICE and not _fell():
		return  # 아직 갈 때가 아니다: 먼저 떨어진 뒤에 화살
	for o in outs:
		_out_arrow(c, o.normalized(), o.length())


## 두 번 떨어지는 필살 (11): 살 곳 쪽에 먼저 떨어졌나.
func _fell() -> bool:
	var e := boss.get_ref() as Enemy if boss else null
	return e != null and e.has_meta(PilsalRange.FELL)


## 살 곳 둘 (9): 가운데 줄에서 반씩, 저마다 제 살 곳 둘레에서 바깥으로.
func _wash_pair(c: Vector2, dir: Vector2, exit: float, size: float, fill: Color) -> void:
	var b := InkBatch.new()
	var clear := Color(fill, 0.0)
	for a: Vector2 in [dir, -dir]:
		var at := c + a * (exit + size)
		for i in 48:
			var u := a.rotated(TAU * i / 48.0)
			var w := a.rotated(TAU * (i + 1) / 48.0)
			var m := b.points.size()
			var ru := _to_mid(u, a, exit + size)
			var rw := _to_mid(w, a, exit + size)
			b.points.append_array([at + u * size, at + w * size, at + w * minf(size + 60.0, rw), at + u * minf(size + 60.0, ru), at + w * rw, at + u * ru])
			b.colors.append_array([clear, clear, fill, fill, fill, fill])
			b.indices.append_array([m, m + 1, m + 2, m, m + 2, m + 3, m + 3, m + 2, m + 4, m + 3, m + 4, m + 5])
	b.flush(self)


## 살 곳 가운데에서 u 쪽으로 가운데 줄까지의 거리 (뒤로 가지 않으면 화면 끝까지).
static func _to_mid(u: Vector2, a: Vector2, gap: float) -> float:
	var back := -u.dot(a)
	return minf(gap / back, PilsalShape.VIEW * 1.5) if back > 0.01 else PilsalShape.VIEW * 1.5


## 살 곳을 도려낸 온 화면 바탕 (7·8): 살 곳 둘레에서 바깥으로 부채 조각을 이어 깐다. 살 곳 쪽 가장자리는 옅게 번진다. 그리기 하나.
func _wash_around(kind: int, c: Vector2, dir: Vector2, exit: float, size: float, fill: Color) -> void:
	var pocket := kind == PilsalRange.Kind.POCKET
	var at := c + dir * (exit + size if pocket else exit)
	var half := PI if pocket else PI - deg_to_rad(size)
	var b := InkBatch.new()
	var clear := Color(fill, 0.0)
	var r0 := size if pocket else 0.0
	var rings: Array[PackedVector2Array] = []
	for r: float in [r0, r0 + 70.0, PilsalShape.VIEW * 1.5]:
		rings.append(PilsalShape.arc(at, dir if pocket else -dir, half, r))
	for k in 2:
		for i in rings[0].size() - 1:
			var n := b.points.size()
			b.points.append_array([rings[k][i], rings[k][i + 1], rings[k + 1][i + 1], rings[k + 1][i]])
			b.colors.append_array([clear if k == 0 else fill, clear if k == 0 else fill, fill, fill])
			b.indices.append_array([n, n + 1, n + 2, n, n + 2, n + 3])
	b.flush(self)


## 긴 축 along, 나가는 축 out, 반폭 exit.
func _band(c: Vector2, along: Vector2, out: Vector2, exit: float, col: Color, wash: Color) -> void:
	var w := 18.0 if _lock_t >= 0.0 else 13.0  # 가는 선은 '레이저' 같았음 (12-17 v3 검토) → 굵은 붓 + 먹 그림자
	draw_set_transform(c, along.angle(), Vector2.ONE)
	InkPaint.wash_rect(self, Rect2(-LONG * 0.5, -exit, LONG, exit * 2.0), wash)
	draw_set_transform(Vector2.ZERO)
	for s: float in [1.0, -1.0]:
		var o: Vector2 = c + out * exit * s
		InkPaint.along(self, InkPaint.STROKE, o - along * LONG * 0.5, o + along * LONG * 0.5, w * 1.9, Color(0.02, 0.01, 0.02, 0.55 * col.a))
		InkPaint.along(self, InkPaint.STROKE, o - along * LONG * 0.5, o + along * LONG * 0.5, w, col)
		if _lock_t >= 0.0 and _lock_t < FLASH_T:  # 굳음: 테 한 번 한지빛 번쩍
			InkPaint.along(self, InkPaint.STROKE, o - along * LONG * 0.5, o + along * LONG * 0.5, w * 2.2, Color(ARROW_COL, 0.9 * (1.0 - _lock_t / FLASH_T)))
		_out_arrow(c, out * s, exit)


## 손으로 그은 줄: 짧은 획을 조금씩 어긋나고 굵기를 달리해 잇는다 (곧은 선 한 장은 자로 댄 듯 보였다, 그림 검사 12-23).
## 어긋남은 6px까지라 판정 줄에서 눈에 띄게 벗어나지 않는다. 자리마다 늘 같은 모양 (떨지 않게).
func _hand_line(a: Vector2, b: Vector2, w: float, col: Color) -> void:
	var n := maxi(roundi(a.distance_to(b) / 170.0), 1)
	var out := (b - a).normalized().orthogonal()
	for i in n:
		var r := absf(fposmod(sin(i * 12.9898 + n) * 43758.5453, 1.0))
		var p := a.lerp(b, maxf((i - 0.18) / n, 0.0)) + out * lerpf(-6.0, 6.0, r)
		var q := a.lerp(b, minf((i + 1.18) / n, 1.0)) + out * lerpf(5.0, -5.0, r)
		InkPaint.along(self, InkPaint.STROKE, p, q, w * lerpf(0.8, 1.35, r), col)


## 원 테: 짧은 붓 획을 둘레에 이어 또렷한 선 (먹 그림자 위). 붓 고리 한 장은 테가 넓게 번져 속까지 붉게 보였음 (12-17 v3).
## 같은 붓 그림이라 한 번에 그려진다 (그리기 +1 그림자 +1).
func _rim(c: Vector2, r: float, col: Color, wk: float = 1.0) -> void:
	var w := (16.0 if _lock_t >= 0.0 else 11.0) * wk
	var n := 28
	for k in [0, 1]:
		var ink := Color(0.02, 0.01, 0.02, 0.55 * col.a) if k == 0 else col
		var ww := w * 1.9 if k == 0 else w
		for i in n:
			var a0 := TAU * float(i) / n + _t * 0.15
			var a1 := a0 + TAU / n * 1.08  # 조금 겹쳐 이음매 없이
			InkPaint.along(self, InkPaint.STROKE, c + Vector2.from_angle(a0) * r, c + Vector2.from_angle(a1) * r, ww, ink)


## 굳는 순간 '밖으로 내달려라' 붓 화살 (한지빛 + 먹 그림자, 빨강·금 아님): 테 바로 밖에서 바깥을 가리킨다, 0.9초.
## 세 검토 모두 '내닫아 나가면 산다'가 안 보인다고 함 (12-17 v3). 같은 붓 그림 → 한 번에 그려짐.
func _out_arrow(c: Vector2, out: Vector2, exit: float) -> void:
	if _lock_t < 0.0 or _lock_t > ARROW_T:
		return
	var a := clampf(minf(_lock_t / 0.08, (ARROW_T - _lock_t) / 0.2), 0.0, 1.0)
	var push := 18.0 * sin(_lock_t * TAU * 2.2)
	var base := c + out * (exit - 40.0 + push)
	var tip := c + out * (exit + 60.0 + push)
	InkPaint.along(self, InkPaint.STROKE, base, tip, 22.0, Color(0.02, 0.01, 0.02, 0.6 * a))
	InkPaint.along(self, InkPaint.STROKE, base, tip, 12.0, Color(ARROW_COL, a))
	InkPaint.stamp(self, InkPaint.ARROW_HEAD, tip, out.angle(), Vector2(52, 42) * 1.25, Color(0.02, 0.01, 0.02, 0.6 * a))
	InkPaint.stamp(self, InkPaint.ARROW_HEAD, tip, out.angle(), Vector2(52, 42), Color(ARROW_COL, a))
