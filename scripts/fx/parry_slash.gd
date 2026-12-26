class_name ParrySlash
extends Node2D
## 반격 한칼 칼자국: 가늘고 긴 흰 칼날 모양 (뾰족한 두 끝, 가운데가 굵음). 사라지는 시간은 실제 시간
## (히트스톱 중에도 같은 속도). 폭발 그림(결·고리·섬광, 절대 z 20 이하)보다 위, 적 위험 예고 고리(telegraph_rim_z)보다
## 한 칸 아래에 놓아 큰 연출에 안 가리고 붉은 예고도 안 가린다 (사용자 원칙: 북적여도 예고만은 읽혀야).

## 한꺼번에 떠 있을 수 있는 수. 넘으면 가장 오래된 것부터 지운다.
const MAX_LIVE := 4
## 한 틀에 흐를 수 있는 가장 긴 시간(초): 멈칫이 걸리는 틀은 delta가 아직 여느 빠르기라, 배율로 나누면 한꺼번에 0.3초가 흘러 짧은 획이 안 보였다.
const MAX_STEP := 1.0 / 30.0

static var _live: Array[ParrySlash] = []

var a: Vector2
var b: Vector2
var width: float = 60.0
var life: float = 0.5
var color: Color = Color.WHITE
var _t: float = 0.0
var _pts := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])  # 네 칸을 제자리에서 고쳐 쓴다 (매 그리기 할당 없음)


static func spawn(parent: Node, from: Vector2, to: Vector2, w: float, time: float, col: Color) -> ParrySlash:
	_live = _live.filter(func(s: ParrySlash) -> bool: return is_instance_valid(s) and not s.is_queued_for_deletion())
	while _live.size() >= MAX_LIVE:
		var old: ParrySlash = _live.pop_front()
		old.queue_free()
	var s := ParrySlash.new()
	s.a = from
	s.b = to
	s.width = w
	s.life = maxf(time, 0.05)
	s.color = col
	s.z_as_relative = false
	s.z_index = z_for_slash()
	parent.add_child(s)
	_live.append(s)
	return s


## 절대 z: 예고 고리 바로 아래 (Enemy.ai_data().telegraph_rim_z - 1).
static func z_for_slash() -> int:
	return Enemy.ai_data().telegraph_rim_z - 1


## 처음 15%는 확 펼쳐지고(0→1), 그 뒤로 옅어진다(1→0).
static func grow_at(k: float) -> float:
	return clampf(k / 0.15, 0.0, 1.0)


static func fade_at(k: float) -> float:
	return 1.0 - clampf((k - 0.15) / 0.85, 0.0, 1.0)


func _process(delta: float) -> void:
	_t += minf(delta / maxf(Engine.time_scale, 0.05), MAX_STEP)
	if _t >= life:
		queue_free()
		return
	queue_redraw()


func _exit_tree() -> void:
	_live.erase(self)


## 칼날 꼭짓점 네 칸을 pts에 제자리로 쓴다 (뾰족한 두 끝, 가운데가 굵음). 그려도 되면 true.
## 폭이 0에 가깝거나 두 끝이 같은 점이면 한 줄로 겹쳐 다각형이 안 만들어지고 (draw_colored_polygon "triangulation failed"),
## 값이 NaN·무한이어도 마찬가지라 false로 건너뛴다 — 처음 그리는 프레임(펼침 0)·적이 영웅과 같은 자리.
static func fill_blade(pts: PackedVector2Array, a: Vector2, b: Vector2, w: float) -> bool:
	if not (is_finite(w) and a.is_finite() and b.is_finite()):
		return false
	if w < 0.5 or a.distance_squared_to(b) < 1.0:
		return false
	var n := (b - a).orthogonal().normalized()
	var mid := a.lerp(b, 0.5)
	pts[0] = a
	pts[1] = mid + n * w
	pts[2] = b
	pts[3] = mid - n * w
	return true


func _draw() -> void:
	var k := _t / life
	var fade := fade_at(k)
	var w := width * 0.5 * grow_at(k) * (0.4 + 0.6 * fade)
	if fill_blade(_pts, a, b, w):  # 붓 칼날 그림 + 흰 붓 심 (다각형·곧은 선 없음; _pts 칼날 꼴은 시험이 본다)
		InkPaint.along(self, InkPaint.STROKE, a, b, w * 2.6, Color(color, color.a * fade))
	InkPaint.along(self, InkPaint.STREAK, a, b, maxf(w * 0.5, 6.0), Color(1, 1, 1, fade))
