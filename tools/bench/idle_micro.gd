extends SceneTree
## 한가한 틀 고친 것 하나씩 재기 (2026-12-03): 같은 그림 일을 여러 번 돌려 한 번당 ms. 판 전체 측정은 PC 부하에 흔들려서.
## godot --headless --path . -s res://tools/bench/idle_micro.gd  → [micro] 이름 ms_per_call

const N := 200


func _initialize() -> void:
	_run.call_deferred()


func _time(name: String, item: CanvasItem, f: Callable, n: int = N) -> void:
	f.call()  # 데우기 (미리 계산해 두는 것은 처음 한 번)
	RenderingServer.canvas_item_clear(item.get_canvas_item())
	var t0 := Time.get_ticks_usec()
	for i in n:
		f.call()
		RenderingServer.canvas_item_clear(item.get_canvas_item())
	print("[micro] %s %.4f" % [name, (Time.get_ticks_usec() - t0) / 1000.0 / n])


func _run() -> void:
	var host := Node2D.new()
	root.add_child(host)
	var b := InkBatch.new()
	_time("ink_batch_mix", host, func() -> void:
		for i in 300:
			b.blob(Vector2(i, i), 30.0, Color.BLACK, float(i % 50), 0.3, 0.6)
		for i in 1200:
			b.stroke(Vector2(i, 0), Vector2(i + 5, -30), 6.0, Color.BLACK)
		for i in 60:
			b.circle(Vector2(i, i), 5.0, Color.BLACK)
		b.flush(host))
	var fire := GrassFire.new(load("res://data/stages/hazards/manchuria_fire.tres") as FireData)
	root.add_child(fire)
	fire.set_physics_process(false)
	_time("grass_fire_draw_all_dry", fire, fire._draw, 50)
	var grass := GrassHide.new(load("res://data/stages/hazards/chochungdo_grass.tres") as GrassData)
	root.add_child(grass)
	grass.set_physics_process(false)
	_time("grass_hide_draw", grass, grass._draw, 100)
	var kill := KillFx.new(load("res://data/feel/combat_feel.tres") as CombatFeelData)
	root.add_child(kill)
	kill.set_process(false)
	for i in 6:
		kill.death_burst(Vector2(i * 80, 0), &"")
	for i in 120:  # 시체·방울이 다 끝나고 바닥 자국만 남을 때까지
		kill.step(1.0 / 60.0)
	print("[micro] kill_records_after_2s %d" % kill.record_count())
	_time("kill_fx_draw_marks", kill, kill._draw)
	for layer: CanvasItem in [SkillVfx.new(), DeathFx.new(), BrushFlickFx.new(BrushFlickData.new(), PlaceholderTexture2D.new()), KillFx.new()]:
		root.add_child(layer)
		layer.set_process(false)
		_time("empty_draw_" + layer.get_script().resource_path.get_file().get_basename(), layer, layer._draw, 2000)
	# 그리기 횟수(초당): 60틀 1초 동안 _process가 다시 그리기를 거는 수 (빈 층·자국만 남은 처치 층·불 없는 들불)
	print("[micro] done")
	quit(0)
