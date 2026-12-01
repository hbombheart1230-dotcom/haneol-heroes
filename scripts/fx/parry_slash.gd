class_name ParrySlash
extends Node2D
## 반격 한칼 칼자국: 가늘고 긴 흰 칼날 모양 (뾰족한 두 끝, 가운데가 굵음). 사라지는 시간은 실제 시간
## (히트스톱 중에도 같은 속도). 폭발 그림(결·고리·섬광, 절대 z 20 이하)보다 위, 적 위험 예고 고리(telegraph_rim_z)보다
## 한 칸 아래에 놓아 큰 연출에 안 가리고 붉은 예고도 안 가린다 (사용자 원칙: 북적여도 예고만은 읽혀야).

## 한꺼번에 떠 있을 수 있는 수. 넘으면 가장 오래된 것부터 지운다.
const MAX_LIVE := 4

static var _live: Array[ParrySlash] = []

var a: Vector2
var b: Vector2
var width: float = 60.0
var life: float = 0.5
var color: Color = Color.WHITE
var _t: float = 0.0
var _pts := PackedVector2Array()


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
	_t += delta / maxf(Engine.time_scale, 0.05)
	if _t >= life:
		queue_free()
		return
	queue_redraw()


func _exit_tree() -> void:
	_live.erase(self)


## 칼날 꼭짓점 (뾰족한 두 끝, 가운데가 굵음). 폭이 0에 가깝거나 두 끝이 같은 점이면 한 줄로 겹쳐 다각형이 안 만들어지므로
## (draw_colored_polygon "triangulation failed") 빈 배열을 돌려 칼날은 건너뛴다 — 처음 그리는 프레임(펼침 0)·적이 영웅과 같은 자리.
static func blade_points(a: Vector2, b: Vector2, w: float) -> PackedVector2Array:
	if w < 0.5 or a.distance_squared_to(b) < 1.0:
		return PackedVector2Array()
	var n := (b - a).orthogonal().normalized()
	var mid := a.lerp(b, 0.5)
	return PackedVector2Array([a, mid + n * w, b, mid - n * w])


func _draw() -> void:
	var k := _t / life
	var fade := fade_at(k)
	var w := width * 0.5 * grow_at(k) * (0.4 + 0.6 * fade)
	_pts = blade_points(a, b, w)
	if not _pts.is_empty():
		draw_colored_polygon(_pts, Color(color, color.a * fade))
	draw_line(a, b, Color(1, 1, 1, fade), maxf(w * 0.18, 2.0))
