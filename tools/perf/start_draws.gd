extends "res://tools/sim/ap/hunt_run.gd"
## 판 시작의 그리기 횟수 (12-24, 끝없는 싸움 첫 틀 ≈ 2,800): 본편·끝없는 싸움·적장 사냥을 열어 첫 FRAMES 그리기 틀의 횟수를 적는다.
## 예열 그리기 (FxWarmupLayer)를 켠 판과 끈 판을 나란히 → 차이가 예열의 몫. 화면 있는 판에서만 (capture.yml: script=이 파일).
## 줄: [start-draws] 판 warm|nowarm frames n | 틀:횟수(예열 층 있음=*) … — 횟수 많은 틀 여덟, 그리고 뒤 100틀의 가운데값.

const FRAMES := 300
const CASES := ["hansan_1592", "survival_field", "hunt"]
var _rows: Array = []
var _scene := 0
var _old := 0


func _run() -> void:
	_limit = 12.0
	RenderingServer.frame_post_draw.connect(_count)
	for c: String in CASES:
		for skip in [false, true]:
			FxWarmup.skip = PackedStringArray(["draw"]) if skip else PackedStringArray()
			_rows = []
			_scene = 0
			_old = current_scene.get_instance_id() if current_scene else 0  # 앞 판의 장면은 세지 않는다
			var hero := "res://data/heroes/yi_sun_sin.tres"
			if c == "hunt":
				await _hunt(hero, 11, 0.2)
				FoeHunt.stop()
				SideMode.stop()
			else:
				_stage = c
				await _one(load("res://data/stages/%s.tres" % c) as StageTheme, hero, 11, 0.2)
			_report(c, skip)
	print("[start-draws] done")
	if current_scene:  # 장면을 내리고 정적 시계의 람다를 푼 뒤 끝낸다 (남긴 채 quit하면 종료코드 134, game_autopilot._run과 같게)
		current_scene.queue_free()
	await _wait(5)
	BossSim.reset_globals()
	quit(0)


func _count() -> void:
	var m := current_scene
	if m == null or m.get_instance_id() == _old or m.get("spawner") == null or _rows.size() >= FRAMES:
		return
	if _scene == 0:
		_scene = m.get_instance_id()
	if _scene != m.get_instance_id():
		return
	var on := m.get_children().any(func(n: Node) -> bool: return n is FxWarmupLayer)
	_rows.append([int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)), on])


func _report(c: String, skip: bool) -> void:
	var idx := range(_rows.size())
	idx.sort_custom(func(a: int, b: int) -> bool: return _rows[a][0] > _rows[b][0])
	var out := PackedStringArray()
	for i in idx.slice(0, 8):
		out.append("%d:%d%s" % [i, _rows[i][0], "*" if _rows[i][1] else ""])
	var tail: Array = _rows.slice(maxi(_rows.size() - 100, 0)).map(func(r: Array) -> int: return r[0])
	tail.sort()
	print("[start-draws] %s %s frames %d | %s | tail_mid %d | %s" % [c, "nowarm" if skip else "warm", _rows.size(), " ".join(out),
		tail[tail.size() / 2] if not tail.is_empty() else 0, FxWarmup.last_counts])
