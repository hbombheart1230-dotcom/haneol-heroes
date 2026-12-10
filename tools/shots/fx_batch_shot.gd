extends SceneTree
## 타격 효과 층·효과 층의 그리는 법을 바꿀 때 전후 모양 비교: 같은 난수·같은 시각으로 두 층만 어두운/밝은 바탕에 그려 png 한 장.
## (게임 판 촬영은 판마다 장면이 달라 픽셀로 비교할 수 없다.) 두 가지에서 같은 파일로 돌려 픽셀 차이를 본다.
## godot --path . --resolution 720x1280 -s res://tools/shots/fx_batch_shot.gd -- <출력 폴더>  (f_000.png… + times.txt)
## 칸: 윗줄부터 영웅 모양 다섯(먹·물·번개·금·꽃) × 타 1·2·3·불꽃, 아랫쪽은 겹친 충격 떼와 효과 층(획 → 띠 → 고리, 튐, 숫자).


func _initialize() -> void:
	_run()


func _run() -> void:
	var out := OS.get_cmdline_user_args()[0]
	await process_frame  # 장면이 선 뒤에 붙여야 set_process(false)가 남는다 (아니면 첫 프레임에 충격이 다 만료)
	VfxRng.seed_for_test(7)
	var bg := ColorRect.new()
	bg.color = Color(0.16, 0.36, 0.42)
	bg.size = Vector2(720, 1280)
	root.add_child(bg)
	var light := ColorRect.new()
	light.color = Color(0.78, 0.72, 0.6)
	light.position = Vector2(360, 0)
	light.size = Vector2(360, 1280)
	root.add_child(light)
	var data := load("res://data/feel/hit_impact.tres") as HitImpactData
	var layers: Array[HitImpactLayer] = []
	for row in 5:  # 충격 하나씩: 떼 간단화가 끼지 않게 줄마다 층 하나
		var l := HitImpactLayer.new(data)
		root.add_child(l)
		layers.append(l)
		for col in 3:
			l.add(Vector2(80 + col * 230, 80 + row * 130), Vector2.from_angle(-0.5 + col * 0.4), col + 1,
				Color(0.35, 0.68, 1.0), row)
		l.add_spark(Vector2(660, 140 + row * 130))
	var crowd := HitImpactLayer.new(data)
	root.add_child(crowd)
	layers.append(crowd)
	for i in 18:  # 겹친 떼 (오래된 것은 간단한 모양)
		crowd.add(Vector2(140 + (i % 6) * 40, 770 + (i / 6) * 40), Vector2.from_angle(i * 0.7), 1 + i % 3,
			Color(0.35, 0.68, 1.0), HitImpactLayer.Style.WATER)
	var fx := FxLayer.new()
	root.add_child(fx)
	fx.add_slash(Vector2(420, 760), Vector2(680, 900), 40.0, 0.5, Color(0.1, 0.12, 0.2, 0.35))  # 밑칠 → 띠 → 고리 (만든 차례)
	fx.add_ribbon(PackedVector2Array([Vector2(420, 760), Vector2(520, 800), Vector2(600, 870), Vector2(680, 900)]), 24.0, 0.5,
		Color(0.35, 0.68, 1.0))
	fx.add_ring(Vector2(680, 900), 18.0, 0.5, Color.WHITE)
	fx.add_slash(Vector2(420, 900), Vector2(680, 760), 16.0, 0.5, Color(0.95, 0.8, 0.4))
	for i in 8:
		var p := Vector2(90 + i * 80, 1040 + (i % 2) * 24)
		fx.add_spark(p, Color(0.35, 0.68, 1.0))
		fx.add_number(p, 10 + i * 13, i % 3)
		fx.add_label(p + Vector2(0, 110), "뒤치기!", Color(0.2, 0.2, 0.5))
	for l in layers:
		l.set_process(false)
	fx.set_process(false)
	DirAccess.make_dir_recursive_absolute(out)
	var times: PackedStringArray = []
	for frame in 12:  # 0.02초씩: 첫 장 0.02초 … 끝 장 0.24초
		for l in layers:
			l._process(0.02)
		fx._process(0.02 if frame > 0 else 0.06)
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/f_%03d.png" % [out, frame])
		times.append(str(frame * 20))
		if frame == 1:  # 0.04초: 모두 떠 있는 때의 호출 수
			_report(layers, fx)
	var f := FileAccess.open("%s/times.txt" % out, FileAccess.WRITE)
	f.store_string("\n".join(times) + "\n")
	quit()


func _report(layers: Array[HitImpactLayer], fx: FxLayer) -> void:
	print("[fxshot] draws=%d impacts=%d records=%d" % [int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		layers.reduce(func(n: int, l: HitImpactLayer) -> int: return n + l.active_count(), 0), fx.record_count()])
