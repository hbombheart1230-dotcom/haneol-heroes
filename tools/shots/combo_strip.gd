extends SceneTree
## 영웅 연타 한 바퀴 프레임 기록 (12-10 사용자 "광개토 연타 부자연스럽다" 진단): 만주 모래 위, 영웅 오른쪽에 무거운 적 하나(움직이지·치지 않음).
## 손 평타를 tap_gap마다 눌러 1~4타 + 4타 기술까지. 느린 시간(기준 0.25)으로 돌려 칸을 촘촘히 찍고, 칸마다 '보는 사람 시각'(실제 경과 × 0.25,
## 멈춤 동안도 흐름)을 적는다 → 30fps로 다시 뽑아 띠를 만든다 (combo_strip.py).
## godot --path . --resolution 720x1280 -s res://tools/shots/combo_strip.gd -- <출력 폴더> [영웅=gwanggaeto] [초=2.6]
## 출력: f_000.png… (영웅 둘레 300×340) + log.tsv (t, 동작, 칸, 멈춤, 시간배율, 몸 x·y, 그림 x·y, 바라봄, 연타, 사건)

const CROP := Vector2i(300, 340)
const SLOW := 0.25


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var hero := StringName(a[1] if a.size() > 1 else "gwanggaeto")
	var seconds := float(a[2]) if a.size() > 2 else 2.6
	DirAccess.make_dir_recursive_absolute(out)
	var main: Node = await ShotStage.open(self, &"manchuria_395", hero)
	await _wait(3.0)
	var player := main.get_node("Player") as Player
	var spot := ShotStage.brazier_spot(main)
	ShotStage.move_hero(main, spot)
	player.health.max = 99999
	player.health.current = 99999
	player.facing = Vector2.RIGHT
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	var foe := spawner.spawn_at(load("res://data/enemies/yodong_heavy.tres") as EnemyData, spot + Vector2(120, 0))
	foe.health.max = 9999999
	foe.health.current = 9999999
	if foe.attack:
		foe.attack.hold(999.0)
	foe.move_speed = 0.0
	await _wait(0.6)
	var view := player.get_node("PlayerView") as PlayerView
	var caster := player.get_node("SkillCaster") as SkillCaster
	var atk := caster.auto_attack()
	var events := [""]
	atk.melee_swung.connect(func(_d: Vector2, h: int) -> void: events[0] += "swing%d " % h)
	caster.skill_started.connect(func(_s: int, d: SkillDef) -> void: events[0] += "skill:%s " % d.display_name.replace(" ", ""))
	GameTime.set_base(SLOW)
	var lines: PackedStringArray = ["t\tanim\tframe\toneshot\thitstop\ttscale\tpx\tpy\tsx\tsy\tfacex\tchain\tev"]
	var shots: Array[Image] = []
	var t_eq := 0.0
	var last_us := Time.get_ticks_usec()
	var next_tap := 0.0
	var taps := 0
	while t_eq < seconds:
		var now_us := Time.get_ticks_usec()
		t_eq += float(now_us - last_us) / 1000000.0 * SLOW  # 보는 사람 시각 (멈춤 동안도 흐름)
		last_us = now_us
		if t_eq >= next_tap and taps < 6:
			caster.combo_tap()
			events[0] += "tap "
			taps += 1
			next_tap = t_eq + maxf(caster.tap_gap(), 0.05)
		await RenderingServer.frame_post_draw
		var s := view._sprite
		var sp := s.global_position if s else player.global_position
		lines.append("%.4f\t%s\t%d\t%s\t%.3f\t%.3f\t%.1f\t%.1f\t%.1f\t%.1f\t%.2f\t%d\t%s" % [t_eq, String(s.animation) if s else "",
			s.frame if s else -1, view._oneshot, view._hitstop_left, Engine.time_scale, player.global_position.x, player.global_position.y,
			sp.x, sp.y, player.facing.x, atk.chain_step, events[0].strip_edges()])
		events[0] = ""
		var img := root.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		var at := main.get_viewport().get_canvas_transform() * player.global_position
		var c := (Vector2i(at) - CROP / 2 + Vector2i(30, -40)).clamp(Vector2i.ZERO, img.get_size() - CROP)
		shots.append(img.get_region(Rect2i(c, CROP)))
		await process_frame
	GameTime.set_base(1.0)
	for i in shots.size():
		shots[i].save_png("%s/f_%03d.png" % [out, i])
	var f := FileAccess.open("%s/log.tsv" % out, FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
	print("COMBO frames=%d taps=%d" % [shots.size(), taps])
	quit()


func _wait(sec: float) -> void:
	var end := Time.get_ticks_msec() + int(sec * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
