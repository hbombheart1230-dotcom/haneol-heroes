extends SceneTree
## 기술 한 번의 화면 멈춤 표 (12-18 맞은 적만 멈춤): 기술을 허공 / 적 10 / 20마리에 쓰고, 그 기술 동안 느린 시간(실제 ms)과
## 멈춤을 출처(tag)별로 센다 — 건 것(ms/번), 안 건 것(까닭: enemy_only 맞은 적만 · once_per_cast 한 번 넘김 · merged).
## godot --path . --resolution 720x1280 -s res://tools/perf/cast_stop_probe.gd -- hero=sejong [slots=tap4,dash,charge,counter] [counts=0,10,20] [reps=2]
## 줄: PROBE <영웅> <기술> n=<적> rep=<r> slowed_ms=.. longest_ms=.. casts=.. kills=.. | <tag>=<건 ms>/<번> ... | dropped <tag>:<까닭>=<번> ...

const STAGES := {"yi_sun_sin": &"hansan_1592", "gwanggaeto": &"manchuria_395", "sejong": &"gyeongbokgung_1433", "shin_saimdang": &"chochungdo"}
const ENEMY := "res://data/enemies/yodong_soldier.tres"
const SLOTS := {"tap4": SkillCaster.Slot.TAP, "dash": SkillCaster.Slot.DASH, "charge": SkillCaster.Slot.CHARGE, "counter": SkillCaster.Slot.COUNTER}
const WINDOW_MS := 2500

var main: Node
var player: Player
var caster: SkillCaster
var spawner: EnemySpawner


func _initialize() -> void:
	_run()


func _run() -> void:
	var cfg := {"hero": "sejong", "modes": "", "reps": "2", "counts": "0,10,20", "slots": "tap4"}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		if kv.size() == 2:
			cfg[kv[0]] = kv[1]
	var hero := StringName(cfg["hero"])
	GameSettings.settings_path = OS.get_user_data_dir() + "/freeze_cast_settings.cfg"
	GameSettings.hero_stages = {}
	main = await ShotStage.open(self, STAGES[String(hero)], hero)
	player = main.get_node("Player") as Player
	player.grant_invulnerability(99999.0)
	caster = player.get_node("SkillCaster") as SkillCaster
	spawner = main.get_node("EnemySpawner") as EnemySpawner
	spawner.max_alive = 999
	await _physics(60)
	var spot := ShotStage.brazier_spot(main)
	for m_s in (String(cfg["modes"]).split(",") if cfg["modes"] != "" else PackedStringArray(["-1"])):
		if int(m_s) >= 0:
			TestToggles.force(&"hit_stop_budget", int(m_s))
		for slot_name in String(cfg["slots"]).split(","):
			for n_s in String(cfg["counts"]).split(","):
				for rep in int(cfg["reps"]):
					await _one(hero, slot_name, int(n_s), int(m_s), rep, spot)
	TestToggles.restore_all()
	main.queue_free()
	await _physics(5)
	quit()


func _one(hero: StringName, slot_name: String, n: int, _mode: int, rep: int, spot: Vector2) -> void:
	_clear()
	await _physics(20)
	GameTime.reset()
	ShotStage.move_hero(main, spot)
	player.facing = Vector2.RIGHT
	var foes: Array = []
	for i in n:
		var d := load(ENEMY).duplicate() as EnemyData
		d.xp = 0
		var row := i % 5
		var col := i / 5
		foes.append(spawner.spawn_at(d, spot + Vector2(90.0 + col * 55.0, (row - 2) * 48.0)))
	await _physics(3)
	var slot: int = SLOTS[slot_name]
	caster.reset_cooldown(slot)
	player.facing = Vector2.RIGHT
	GameTime.trace.clear()
	GameTime.tracing = true
	var dmg0 := _hp(foes)
	var t0 := Time.get_ticks_msec()
	caster.cast(slot, 1.0 if slot == SkillCaster.Slot.CHARGE else 0.0)
	var slowed := 0
	var longest := 0
	var run := 0
	var last := Time.get_ticks_usec()
	while Time.get_ticks_msec() - t0 < WINDOW_MS:
		await process_frame
		var now := Time.get_ticks_usec()
		var dt := int((now - last) / 1000)
		last = now
		if Engine.time_scale < 0.999:
			slowed += dt
			run += dt
			longest = maxi(longest, run)
		else:
			run = 0
	GameTime.tracing = false
	var kills := 0
	for f in foes:
		if not is_instance_valid(f) or (f as Enemy).health.is_dead():
			kills += 1
	var applied := {}
	var dropped := {}
	var casts := {}
	for e in GameTime.trace:
		var tag := String(e[5]) if e.size() > 5 and String(e[5]) != "" else String(e[3])
		if e.size() > 6 and int(e[6]) > 0:
			casts[int(e[6])] = true
		if e.size() > 8 and String(e[8]) != "" and String(e[8]) != "merged":
			var k := "%s:%s" % [tag, e[8]]
			dropped[k] = int(dropped.get(k, 0)) + 1
		else:
			var row: Array = applied.get(tag, [0, 0])
			row[0] += int(float(e[1]) * 1000.0)
			row[1] += 1
			applied[tag] = row
	var a_parts := PackedStringArray()
	for k in applied:
		a_parts.append("%s=%d/%d" % [k, applied[k][0], applied[k][1]])
	var d_parts := PackedStringArray()
	for k in dropped:
		d_parts.append("%s=%d" % [k, dropped[k]])
	print("PROBE %s %s n=%d rep=%d slowed_ms=%d longest_ms=%d casts=%d kills=%d dmg=%d | %s | dropped %s" % [hero, slot_name, n, rep,
		slowed, longest, casts.size(), kills, dmg0 - _hp(foes), " ".join(a_parts), " ".join(d_parts)])


func _hp(foes: Array) -> int:
	var s := 0
	for f in foes:
		if is_instance_valid(f):
			s += maxi((f as Enemy).health.current, 0)
	return s


func _clear() -> void:
	for c in spawner.get_children():
		if c is Enemy:
			c.queue_free()
	for c in main.get_children():
		if c is Projectile:
			c.queue_free()


func _physics(k: int) -> void:
	for i in k:
		await physics_frame
