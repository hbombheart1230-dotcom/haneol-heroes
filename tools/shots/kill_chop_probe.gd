extends SceneTree
## 와장창 처치가 끊기는 원인 재기: 병사 20명을 한꺼번에(burst) 또는 0.03초마다 하나씩(sweep) 처치하며
## 프레임마다 실제 간격(ms)·멈춤 여부·시체/조각/방울 수를 적고 "CHOP ..." 줄로 요약한다.
## godot --path . --resolution 720x1280 -s res://tools/shots/kill_chop_probe.gd -- <영웅 id> <burst|sweep> <base|oldgap|nofreeze|nofx> [수=20]
## nofreeze = 처치 멈춤 0, nofx = 멈춤 0 + 날림·방울 0 + KillFx 그리기 전부(연기·종이·자국 포함) 숨김 (그리기 비용만 빼 보기).

const ENEMY := "res://data/enemies/waegun_soldier.tres"


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var mode := args[1]
	var variant := args[2]
	var count := int(args[3]) if args.size() > 3 else 20
	var main: Node = await ShotStage.open(self, &"hansan_1592", StringName(args[0]))
	var feel := Feedback.feel_data()
	if variant == "oldgap":
		feel.kill_freeze_min_gap = 0.12
	elif variant != "base":
		feel.kill_freeze = 0.0
	if variant == "nofx":
		feel.kill_drops = 0
		feel.launch_base = 0.0
		feel.launch_per_damage = 0.0
		feel.launch_height = 0.0
		feel.kill_drops = 0
		feel.mark_time = 0.01
	await _wait(6.0)
	var player := main.get_node("Player") as Player
	var spot := ShotStage.brazier_spot(main) + Vector2(0, 200)
	ShotStage.move_hero(main, spot)
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	var foes: Array[Enemy] = []
	for i in count:
		var a := TAU * float(i) / float(count)
		var e := spawner.spawn_at(load(ENEMY), spot + Vector2.RIGHT.rotated(a) * (90.0 + (i % 4) * 25.0))
		e.attack = null
		e.target = null
		e.set_physics_process(false)
		foes.append(e)
	await _wait(0.6)
	var fx: KillFx = Feedback.instance.kill_fx
	if variant == "nofx":
		fx.visible = false  # 연기·종이·먹 자국(death_burst)·방울·시체 그리기를 통째로 뺀다 (조각 계산은 그대로)
	var t_kill := Time.get_ticks_usec()
	var last := t_kill
	var killed := 0
	var frames: Array[float] = []
	var stopped := 0
	var stop_ms := 0.0
	var stop_runs := 0
	var was_stopped := false
	var peak_bits := 0
	var peak_corpse := 0
	var end := t_kill + 2500000
	while Time.get_ticks_usec() < end:
		var now := Time.get_ticks_usec()
		var due := count if mode == "burst" else mini(count, int((now - t_kill) / 30000.0) + 1)
		while killed < due:
			if is_instance_valid(foes[killed]) and foes[killed].health.is_alive():
				foes[killed].health.damage(9999)
			killed += 1
		await process_frame
		now = Time.get_ticks_usec()
		var dt := (now - last) / 1000.0
		last = now
		frames.append(dt)
		var s := GameTime.is_stopped()
		if s:
			stopped += 1
			stop_ms += dt
			if not was_stopped:
				stop_runs += 1
		was_stopped = s
		peak_bits = maxi(peak_bits, fx.bit_count())
		peak_corpse = maxi(peak_corpse, fx.corpse_count())
	var sorted: Array = frames.duplicate()
	sorted.sort()
	var worst: float = sorted[sorted.size() - 1]
	var p95: float = sorted[int(sorted.size() * 0.95)]
	var avg := 0.0
	for f in frames:
		avg += f
	avg /= frames.size()
	print("CHOP hero=%s mode=%s variant=%s n=%d frames=%d stop_runs=%d stopped_frames=%d stopped_ms=%.0f avg_ms=%.1f p95_ms=%.1f worst_ms=%.1f peak_bits=%d peak_corpses=%d" % [
		args[0], mode, variant, count, frames.size(), stop_runs, stopped, stop_ms, avg, p95, worst, peak_bits, peak_corpse])
	quit()


func _wait(sec: float) -> void:
	var end := Time.get_ticks_msec() + int(sec * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
