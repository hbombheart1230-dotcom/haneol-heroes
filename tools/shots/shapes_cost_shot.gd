extends SceneTree
## 도형 → 붓 그림 덩어리별 전후 그리는 양 (최대 draw call·도형·물체)과 화면 (2026-12-02). shapes_rest_shot.gd에서 빠진 덩어리:
## 승리 찍힘(finale_ink·finale), 구역 넘기 쓸기 결(wipe)·꺾쇠(chevron), 포격선 예고·화면 밖 화살표(lanearrow)·번쩍(laneflash),
## 적 빈틈 소용돌이(opening), 광폭 몸 기운(aura)·체력 막대 눈금·테(bar).
## godot --path . --resolution 720x1280 -s res://tools/shots/shapes_cost_shot.gd -- <출력 폴더 절대 경로> [이름...]
## 로그 줄 "[cost] <이름> draw=.. prim=.. obj=.." (바닥만 있을 때를 뺀 값이 아니라 그대로; 바닥만은 draw=1 prim=2 obj=1)

const CASES := ["finale_ink", "finale", "wipe", "chevron", "lanearrow", "laneflash", "opening", "aura", "bar"]

var out_dir := ""


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	await process_frame
	var base := ColorRect.new()
	base.color = Color(0.36, 0.30, 0.22)
	base.size = Vector2(720, 1280)
	root.add_child(base)
	var list: Array = CASES if args.size() < 2 else args.slice(1)
	for c in list:
		var holder := Node2D.new()
		root.add_child(holder)
		var keep: Callable = _make(String(c), holder)
		var peak := {"draw": 0, "prim": 0, "obj": 0}
		for i in 8:
			if keep.is_valid():
				keep.call()
			await process_frame
			await RenderingServer.frame_post_draw
			peak.draw = maxi(peak.draw, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
			peak.prim = maxi(peak.prim, int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
			peak.obj = maxi(peak.obj, int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)))
		root.get_texture().get_image().save_png("%s/%s.png" % [out_dir, c])
		print("[cost] %s draw=%d prim=%d obj=%d" % [c, peak.draw, peak.prim, peak.obj])
		holder.queue_free()
		await process_frame
	quit()


func _painter(holder: Node, f: Callable) -> Node2D:
	var n := Node2D.new()
	holder.add_child(n)
	n.draw.connect(func() -> void: f.call(n))
	n.queue_redraw()
	return n


## 시험용 적 (몸 그림은 숨겨 덧그림만 보이게).
func _enemy(holder: Node, data: String, at: Vector2, show_body: bool) -> Enemy:
	var e: Enemy = load("res://scenes/enemy.tscn").instantiate()
	e.data = load(data)
	holder.add_child(e)
	e.position = at
	e.set_physics_process(false)
	e.set_process(false)
	if not show_body:
		for ch in e.get_children():
			if ch is CanvasItem:
				(ch as CanvasItem).visible = false
	return e


## 덩어리 하나를 holder에 만든다. 돌려주는 Callable은 매 프레임 상태를 다시 맞춘다 (없으면 빈 것).
func _make(c: String, holder: Node2D) -> Callable:
	var mid := Vector2(360, 640)
	match c:
		"finale_ink", "finale":
			var layer := CanvasLayer.new()
			holder.add_child(layer)
			var s := FinaleStamp.new()
			s.ink_at = mid + Vector2(0, -250)
			s.set_anchors_preset(Control.PRESET_FULL_RECT)
			layer.add_child(s)
			s.set_process(false)
			var t: float = s.data.delay + (0.08 if c == "finale_ink" else s.data.stamp_time + 0.15)
			return func() -> void:
				s._t0_ms = Time.get_ticks_msec() - int(t * 1000.0)
				s.queue_redraw()
		"wipe":
			var feel: ZoneHopFeel = load("res://data/stages/zones/zone_hop_feel.tres")
			_painter(holder, func(n: Node2D) -> void:
				ZoneHopCover.draw(n, Rect2(0, 0, 720, 1280), 0.5, Vector2.UP, feel, 1.0))
		"chevron":
			var v := ZoneHopView.new()
			holder.add_child(v)
			v.set_process(false)
			v.draw.connect(func() -> void:
				v._chevrons(mid, Vector2.UP, Vector2.RIGHT, 70.0, 0.7))
			v.queue_redraw()
		"lanearrow", "laneflash":
			var d: LaneStrikeData = load("res://data/stages/hazards/hansan_cannon.tres")
			var s := LaneStrike.new(d)
			holder.add_child(s)
			s.set_physics_process(false)
			var h := StageHazards.new()
			s.host = h
			s.position = mid
			if c == "lanearrow":
				s.row = 0
				s.clock.warn = d.warn_time * 0.5
				s.rim.queue_redraw()
			else:
				s.row = 3
				s._flash = d.flash_time * 0.8
			s.queue_redraw()
		"opening":
			for i in 3:
				var e := _enemy(holder, "res://data/enemies/waegun_soldier.tres", mid + Vector2(i * 160 - 160, 0), false)
				if e.attack:
					e.attack.state = EnemyAttack.State.RECOVER
				e.draw.connect(func() -> void: EnemyArt._opening(e))
				e.queue_redraw()
		"aura":
			var e := _enemy(holder, "res://data/enemies/boss_general.tres", mid, false)
			var a := BossFrenzyAura.attach(e, load("res://data/combat/boss_frenzy.tres"))
			if a:
				a.visible = true
				a.queue_redraw()
		"bar":
			var e := _enemy(holder, "res://data/enemies/boss_general.tres", mid + Vector2(0, 500), false)
			e.set_meta(BossFrenzy.META, true)
			_painter(holder, func(n: Node2D) -> void:
				BossBarDrawer._frenzy(n, Rect2(80, 300, 560, 40), e, 0.2, Color(0.7, 0.2, 0.15)))
	return Callable()
