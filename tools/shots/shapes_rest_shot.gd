extends SceneTree
## 영웅 효과가 아닌 전투 화면 도형 바꾸기 (2026-12-02) 전후 비교: 효과마다 따로 띄워 화면을 찍고 그리는 양(최대 draw call·도형·물체)을 적는다.
## godot --path . --resolution 720x1280 -s res://tools/shots/shapes_rest_shot.gd -- <출력 폴더 절대 경로> [효과 이름...]
## 출력: <폴더>/<효과>.png, 로그 줄 "[shapes] <효과> draw=.. prim=.. obj=.." (capture.yml 아티팩트의 godot.log)

const CASES := ["finale", "paper", "reward", "potion", "cover", "chevrons", "stamp", "status"]

var out_dir := ""


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	await process_frame
	var base := ColorRect.new()  # 어두운 바닥 (먹·붓 대비를 보려고 실제 바닥 색에 가깝게)
	base.color = Color(0.36, 0.30, 0.22)
	base.size = Vector2(720, 1280)
	root.add_child(base)
	var list: Array = CASES if args.size() < 2 else args.slice(1)
	for c in list:
		var holder := Node2D.new()
		root.add_child(holder)
		var empty := await _measure(1)
		_make(String(c), holder)
		var peak := await _measure(24)
		var stamp := holder.find_children("*", "FinaleStamp", true, false)
		if not stamp.is_empty():  # 승리 글자·밑줄이 나온 뒤에 찍는다 (러너가 느려 프레임 수가 아니라 시각으로)
			var f: FinaleStamp = stamp[0]
			while is_instance_valid(f) and f.elapsed() < f.data.delay + f.data.stamp_time + 0.15:
				var more := await _measure(1)
				for k in more:
					peak[k] = maxi(peak[k], more[k])
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [out_dir, c])
		print("[shapes] %s draw=%d prim=%d obj=%d (바닥만 draw=%d prim=%d obj=%d)" % [c, peak.draw, peak.prim, peak.obj, empty.draw, empty.prim, empty.obj])
		holder.queue_free()
		await process_frame
	quit()


## n프레임 동안 그리는 양의 최댓값.
func _measure(n: int) -> Dictionary:
	var p := {"draw": 0, "prim": 0, "obj": 0}
	for i in n:
		await process_frame
		await RenderingServer.frame_post_draw
		p.draw = maxi(p.draw, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		p.prim = maxi(p.prim, int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
		p.obj = maxi(p.obj, int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)))
	return p


## 그 노드의 _draw 뒤에 f를 그린다.
func _painter(holder: Node, f: Callable) -> Node2D:
	var n := Node2D.new()
	holder.add_child(n)
	n.draw.connect(func() -> void: f.call(n))
	n.queue_redraw()
	return n


func _make(c: String, holder: Node2D) -> void:
	var mid := Vector2(360, 640)
	match c:
		"finale":
			var layer := CanvasLayer.new()
			holder.add_child(layer)
			var s := FinaleStamp.new()
			s.ink_at = mid
			s.set_anchors_preset(Control.PRESET_FULL_RECT)
			layer.add_child(s)
		"paper":
			var k := KillFx.new(null)
			holder.add_child(k)
			for i in 6:
				k.death_burst(mid + Vector2(i * 30 - 75, 0), &"paper")
		"reward":
			var r := RewardFx.new()
			holder.add_child(r)
			r.pickup(mid + Vector2(0, -120), Color(0.45, 0.85, 0.45), "보상", "시험", &"")
			r.land(mid + Vector2(0, 240), Color(0.45, 0.85, 0.45))
		"potion":
			var fl := BreakableField.new()
			holder.add_child(fl)
			fl.setup(load("res://data/breakables/hansan_1592.tres"), Rect2(60, 200, 600, 900), 3)
			fl.set_physics_process(false)
			for i in 3:
				fl.potions.append({"pos": mid + Vector2(i * 150 - 150, 0), "age": 0.0})
			fl.queue_redraw()
		"cover":
			var feel: ZoneHopFeel = load("res://data/stages/zones/manchuria_hop_feel.tres")
			_painter(holder, func(n: Node2D) -> void:
				ZoneHopCover.draw(n, Rect2(0, 0, 720, 1280), 0.55, Vector2.UP, feel, 1.0))
		"chevrons":
			var feel: ZoneHopFeel = load("res://data/stages/zones/manchuria_hop_feel.tres")
			var v := ZoneHopView.new()
			holder.add_child(v)
			v.show_arrow(true, mid, Vector2.UP, "넘어간다", feel)
		"stamp":
			var st := TelegraphStyleData.default()
			_painter(holder, func(n: Node2D) -> void:
				for i in 4:
					TelegraphPaint._stamp(n, mid + Vector2(i * 90 - 135, 0), st, 1.0, i % 2 == 0))
		"status":
			for i in 3:
				var e: Enemy = load("res://scenes/enemy.tscn").instantiate()
				e.data = load("res://data/enemies/waegun_soldier.tres")
				holder.add_child(e)
				e.position = mid + Vector2(i * 180 - 180, 0)
				e.set_physics_process(false)
				if e.attack:
					e.attack.state = EnemyAttack.State.RECOVER
				e.draw.connect(func() -> void:
					EnemyStatusArt.draw(e, true, false, 0.9, 0.7)
					EnemyArt._opening(e))
				e.queue_redraw()
