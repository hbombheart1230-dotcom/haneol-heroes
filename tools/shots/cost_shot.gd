extends SceneTree
## 그리는 양 재기 (전후 같은 장면): 장면마다 빈 화면에 그 효과만 세우고 3프레임 뒤 RenderingServer 통계를 적는다.
## 장면: empty(바탕만) · fx(영웅 효과 9곳 판) · ldash(긴 내닫기 자국 + 걸음 꼬리) · tier(전장 칸 표시 여섯) · syn(짝패 표식 적 8마리).
## 클래스 이름을 직접 쓰지 않고 load()로 불러, 그 가지에 없는 장면은 "없음"으로 건너뛴다.
## godot --path <wt> --resolution 720x1280 -s <이 파일> -- <출력 폴더>

const MODES := ["empty", "fx", "ldash", "tier", "syn", "syn0"]


class Sheet extends Node2D:
	var kind := ""
	var aim: Object
	var d: Resource

	func _draw() -> void:
		var ca: Script = load("res://scripts/skills/charge_aim.gd")
		match kind:
			"line":
				aim.set("active", true)
				aim.set("dir", Vector2(1, -0.35).normalized())
				aim.call("draw", self, 260.0, 44.0, 0.8, d)
			"circle":
				ca.call("draw_circle_aim", self, Vector2(60, -40), 90.0, 0.8, d)
			"stars":
				ca.call("draw_polyline_aim", self, PackedVector2Array([Vector2(-80, 40), Vector2(0, -50), Vector2(90, 10), Vector2(170, -70)]), 30.0, 0.8, d)


class Tier extends Control:
	func _draw() -> void:
		var t: Script = load("res://scripts/ui/stage_card_tier.gd")
		for i in 6:
			t.call("draw_pips", self, Rect2(24, 100 + i * 200, 672, 180), 1 + i % 3, i < 3)


func _initialize() -> void:
	_run()


func _stats() -> Array:
	return [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
		Performance.get_monitor(Performance.OBJECT_NODE_COUNT)]


func _mode(m: String, host: Node) -> bool:
	match m:
		"empty":
			return true
		"fx":
			var d: Resource = load("res://data/heroes/charge/yi_sun_sin.tres")
			var y := 130.0
			for k in ["line", "circle", "stars"]:
				var p := Sheet.new()
				p.kind = k
				p.d = d
				p.aim = (load("res://scripts/skills/charge_aim.gd") as Script).new()
				p.position = Vector2(220, y)
				host.add_child(p)
				y += 210.0
			var fx: Node2D = (load("res://scripts/fx/fx_layer.gd") as Script).new()
			host.add_child(fx)
			fx.call("add_bolt", Vector2(470, 80), Vector2(620, 420), 14.0, 50.0, Color(0.75, 0.7, 1.0), 6, 26.0)
			fx.call("add_ribbon", PackedVector2Array([Vector2(440, 520), Vector2(520, 560), Vector2(600, 540), Vector2(680, 590)]), 40.0, 50.0, Color(0.55, 0.85, 1.0))
			var ps: Script = load("res://scripts/fx/parry_slash.gd")
			ps.call("spawn", host, Vector2(380, 820), Vector2(640, 720), 60.0, 50.0, Color(0.95, 0.9, 0.75))
			var proj: Node2D = load("res://scenes/projectile.tscn").instantiate()
			proj.set("wave_style", true)
			proj.set("lifetime", 99.0)
			host.add_child(proj)
			proj.global_position = Vector2(420, 1000)
			proj.set_process(false)
			proj.set_physics_process(false)
			return true
		"ldash":
			var path := "res://scripts/fx/long_dash_fx.gd"
			if not ResourceLoader.exists(path):
				return false
			var fx: Node2D = (load(path) as Script).new()
			fx.set("_walk", (load("res://scripts/player/walk_charge.gd") as Script).new())
			fx.set("_from", Vector2(120, 900))
			fx.set("_to", Vector2(600, 500))
			fx.set("_t", 0.05)
			fx.set_process(false)
			host.add_child(fx)
			return true
		"tier":
			if not ResourceLoader.exists("res://scripts/ui/stage_card_tier.gd"):
				return false
			var t := Tier.new()
			t.size = Vector2(720, 1280)
			host.add_child(t)
			return true
		"syn", "syn0":  # syn0 = 같은 적 8마리, 짝패 보이기 끔 (전 기준)
			var lp := "res://scripts/fx/synergy_mark_layer.gd"
			if not ResourceLoader.exists(lp):
				return false
			var fxl: Node2D = (load("res://scripts/fx/fx_layer.gd") as Script).new()
			host.add_child(fxl)
			var layer: Object = (load(lp) as Script).call("ensure", fxl)
			var eff: Resource = ((load("res://data/upgrades/synergies/yi_sun_sin_wet.tres") as Resource).get("effect") as Resource).duplicate()
			if m == "syn0":
				eff.set("show_drips", false)
				eff.set("show_splash", false)
			for i in 8:
				var e: Node2D = load("res://scenes/enemy.tscn").instantiate()
				e.set("data", load("res://data/enemies/waegun_soldier.tres"))
				host.add_child(e)
				e.set_physics_process(false)
				e.global_position = Vector2(120 + (i % 4) * 160, 400 + (i / 4) * 300)
				e.set_meta(eff.call("_key"), 1.0e12)
				layer.call("track", e, eff)
			return true
	return false


func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	var lines := PackedStringArray()
	for m in MODES:
		var bg := ColorRect.new()
		bg.color = Color(0.42, 0.37, 0.28)
		bg.size = Vector2(720, 1280)
		root.add_child(bg)
		var host := Node2D.new()
		root.add_child(host)
		var ok := _mode(m, host)
		for i in 4:
			await process_frame
			for c in host.get_children():
				if c is CanvasItem:
					(c as CanvasItem).queue_redraw()
		await RenderingServer.frame_post_draw
		var s := _stats()
		var line := "[cost] %s %s draw_calls %d primitives %d objects %d nodes %d" % [m, "ok" if ok else "없음", s[0], s[1], s[2], s[3]]
		print(line)
		lines.append(line)
		root.get_texture().get_image().save_png(out + "/%s.png" % m)
		host.queue_free()
		bg.queue_free()
		await process_frame
	var f := FileAccess.open(out + "/cost.txt", FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	quit()
