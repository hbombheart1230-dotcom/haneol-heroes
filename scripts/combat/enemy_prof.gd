class_name EnemyProf
## 재기 전용 (합치지 않음): Enemy._physics_process 구간별 시간.

static var sum: Dictionary = {}
static var calls: int = 0
static var off: int = 0


static func seen(e: Node2D) -> void:
	var vp := e.get_viewport()
	var at: Vector2 = e.get_global_transform_with_canvas().origin
	off += int(not vp.get_visible_rect().grow(80.0).has_point(at))
static var _last: int = 0
static var _next_print: int = 0


static func start() -> void:
	calls += 1
	_last = Time.get_ticks_usec()


static func mark(k: String) -> void:
	var now := Time.get_ticks_usec()
	sum[k] = int(sum.get(k, 0)) + now - _last
	_last = now


static func report(enemies: int) -> void:
	var now := Time.get_ticks_msec()
	if now < _next_print:
		return
	_next_print = now + 15000
	var total := 0
	for k in sum:
		total += sum[k]
	print("[prof] offscreen_share=%.3f view=%s" % [float(off) / maxi(calls, 1), (Engine.get_main_loop() as SceneTree).root.get_visible_rect().size])
	var line := "[prof] calls=%d enemies=%d total_us_per_call=%.1f |" % [calls, enemies, float(total) / maxi(calls, 1)]
	var keys := sum.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return sum[a] > sum[b])
	for k in keys:
		line += " %s=%.1f" % [k, float(sum[k]) / maxi(calls, 1)]
	print(line)
