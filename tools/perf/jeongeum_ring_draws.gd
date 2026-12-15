extends SceneTree
## 정음진 글자 고리 하나의 그리기 수 (메인 12-15 '가+나' 전후): 빈 화면에 고리만 띄워 0.5~3.5초 평균을 잰다.
##   old = 예전 (자모 원판 glyphs.png 깔고 금빛, 글자 칸 0.96 — 글자는 잘려 안 그려짐: 원판 그림만 보였다)
##   new = 지금 (원판 없이 청록 얇은 고리 + 도는 글자 6개)
## 글자 칸 0.96은 지금 코드에 없으니 old의 글자는 '안 그려짐'을 glyphs = ""로 흉내 낸다.
## godot --path . --resolution 720x1280 -s res://tools/perf/jeongeum_ring_draws.gd

const ART := preload("res://assets/vfx/glyphs.png")


func _initialize() -> void:
	_run()


func _draws() -> int:
	return int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))


func _case(tag: String, rings: int, old: bool) -> void:
	var made: Array[OrbitGlyphs] = []
	for i in rings:
		var o := OrbitGlyphs.new()
		o.glyph_scale = 1.3
		o.duration = 4.0
		if old:
			o.art = ART
			o.glyphs = ""
		else:
			o.glyph_color = Color(0.8, 1, 0.95)
			o.ring_color = Color(0.36, 0.86, 0.8, 0.4)
		o.position = Vector2(220 + 280 * i, 640)
		root.add_child(o)
		made.append(o)
	var t0 := Time.get_ticks_msec() / 1000.0
	var sum := 0.0
	var n := 0
	while Time.get_ticks_msec() / 1000.0 - t0 < 3.5:
		await process_frame
		if Time.get_ticks_msec() / 1000.0 - t0 >= 0.5:
			sum += _draws()
			n += 1
	print("RINGDRAWS %s rings %d mean %.1f" % [tag, rings, sum / maxi(n, 1)])
	for o in made:
		if is_instance_valid(o):
			o.queue_free()
	for i in 30:
		await process_frame


func _run() -> void:
	for i in 30:
		await process_frame
	var base := 0.0
	for i in 60:
		await process_frame
		base += _draws()
	print("RINGDRAWS empty mean %.1f" % (base / 60.0))
	for rings in [1, 2]:
		await _case("old", rings, true)
		await _case("new", rings, false)
	quit()
