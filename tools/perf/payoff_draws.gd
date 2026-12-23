extends SceneTree
## 기꺾 당위성 그림 하나가 늘리는 그리기 호출 (규칙 12-02 전/후): 빈 화면에 그 그림만 띄워 굴리며 잰다.
## godot --path . --resolution 540x960 -s res://tools/perf/payoff_draws.gd
## 줄: PAYOFFDRAWS <이름> 빈 화면 <n> 최대 <n> 평균 <n> 늘어남 <최대 - 빈 화면>


func _initialize() -> void:
	_run()


func _calls() -> int:
	return int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))


func _run() -> void:
	var host := Node2D.new()
	root.add_child(host)
	for i in 10:
		await process_frame
	var empty := _calls()
	var n := PilsalBambooFall.new()
	n.base = Vector2(250, 520)
	n.aim = Vector2(0.6, -0.8)
	n.over = Vector2(330, 420)
	host.add_child(n)
	var top := 0
	var sum := 0.0
	var k := 0
	while is_instance_valid(n) and not n.is_queued_for_deletion() and k < 200:
		await RenderingServer.frame_post_draw
		top = maxi(top, _calls())
		sum += _calls()
		k += 1
		await process_frame
	print("PAYOFFDRAWS bamboo 빈 화면 %d 최대 %d 평균 %.1f 늘어남 %d (%d틀)" % [empty, top, sum / maxi(k, 1), top - empty, k])
	quit()
