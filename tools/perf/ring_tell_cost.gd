extends SceneTree
## 칼바람 쓸기 속 빈 고리 예고 그리기 비용 (메인 12-13 결정 2 "그리기 호출 전후 보고"): 빈 화면 / 꽉 찬 충격파 원 r380 (예전 그림) /
## 속 빈 고리 140~380 (TelegraphRing) 을 같은 창에서 frames 프레임씩 그려 그리기 호출 수를 잰다. 채움(바닥)과 테를 함께.
## godot --path . --resolution 720x1280 -s res://tools/perf/ring_tell_cost.gd -- [frames]
## 결과 줄: RINGCOST none|circle|ring draws_avg <n> draws_max <n> prims_avg <n>


class Painter:
	extends Node2D
	var mode := "none"
	var k := 0.5

	func _draw() -> void:
		match mode:
			"circle":
				TelegraphPaint.circle(self, Vector2.ZERO, 380.0, k, false, true, true, 3.0)
			"ring":
				TelegraphRing.ring(self, Vector2.ZERO, 140.0, 380.0, k, false, true, true, 3.0)


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var n := int(a[0]) if a.size() > 0 else 120
	var p := Painter.new()
	p.position = Vector2(360, 640)
	root.add_child(p)
	for mode in ["none", "circle", "ring", "none"]:
		p.mode = mode
		for i in 20:
			p.k = float(i % 10) / 10.0
			p.queue_redraw()
			await process_frame
		var sd := 0.0
		var sp := 0.0
		var md := 0
		for i in n:
			p.k = float(i % 30) / 30.0  # 채움 번짐이 프레임마다 바뀜 (게임처럼)
			p.queue_redraw()
			await process_frame
			var d := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
			sd += d
			sp += int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
			md = maxi(md, d)
		print("RINGCOST %s draws_avg %.1f draws_max %d prims_avg %d" % [mode, sd / n, md, roundi(sp / n)])
	quit()
