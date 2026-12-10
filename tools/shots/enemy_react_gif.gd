extends SceneTree
## 적 맞고 날아가고 쓰러지는 반응 재기·gif (feel_program 5-1·6·6-1). 한산, 오른쪽 왜군 병사.
## godot --path . --resolution 720x1280 -s res://tools/shots/enemy_react_gif.gd -- <영웅 id> <출력 폴더> <안 이름> [measure|swarm] [초=1.6]
## 안 이름 = data/feel/enemy_react/<이름>.tres (EnemyReactData: 지금 = base).
## measure: 병사 하나(체력 큼)를 때려 타마다 밀린 거리를, 마지막엔 체력 1로 죽여 시체가 날아간 거리·높이·시간을 "MEASURE ..." 줄로 낸다.
## swarm: 병사 8명(체력 작음)을 연타로 쓸며 <출력 폴더>/f_000.png… 와 times.txt (frames_to_gif.py가 gif로). 표시: h = 피해, k = 처치.

const CROP := Vector2i(380, 380)
const ENEMY := "res://data/enemies/waegun_soldier.tres"

var _hits := 0
var _kills := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[1]
	var react := load("res://data/feel/enemy_react/%s.tres" % args[2]) as EnemyReactData
	var mode := args[3] if args.size() > 3 else "swarm"
	var seconds := float(args[4]) if args.size() > 4 else 1.6
	DirAccess.make_dir_recursive_absolute(out)
	var main: Node = await ShotStage.open(self, &"hansan_1592", StringName(args[0]))
	for m in react.apply_to(Feedback.feel_data()):
		print("MISSING ", m)
	Enemy.react = react
	react.apply_to_enemy(load(ENEMY))
	await _wait(6.0)  # 물결 알림 띠가 지나간 뒤
	if mode == "measure":
		await _measure(main, args[0])
	else:
		await _swarm(main, out, seconds)
	quit()


func _setup(main: Node) -> Array:
	var player := main.get_node("Player") as Player
	var caster := player.get_node("SkillCaster") as SkillCaster
	var spot := ShotStage.brazier_spot(main) + Vector2(0, 200)
	ShotStage.move_hero(main, spot)
	return [player, caster, spot, main.get_node("EnemySpawner") as EnemySpawner]


func _spawn(spawner: EnemySpawner, at: Vector2, hp: int) -> Enemy:
	var e := spawner.spawn_at(load(ENEMY), at)
	e.health.max = hp
	e.health.current = hp
	e.attack = null
	e.target = null  # 쫓아오지 않는다 (반응만 보인다)
	e.killed.connect(func(_en: Enemy) -> void: _kills += 1)
	e.health.damaged.connect(func(_en: Node, _ty: int, _amount: int, _i: int, _m: float, _a: int) -> void: _hits += 1)
	return e


func _measure(main: Node, hero: String) -> void:
	var s := _setup(main)
	var caster: SkillCaster = s[1]
	var atk := caster.auto_attack()
	var reach := atk.stats().melee_range * 0.6 if atk.stats().use_melee else 200.0
	var e := _spawn(s[3], s[2] + Vector2(reach, 0), 999999)
	await _wait(0.5)
	var start := e.global_position
	var last_hits := 0
	var hit_at: Array[Vector2] = []
	var peak := 0.0
	var tap_next := Time.get_ticks_msec()
	var end := Time.get_ticks_msec() + 2000
	while Time.get_ticks_msec() < end:
		if Time.get_ticks_msec() >= tap_next:
			tap_next += 50
			caster.combo_tap()
		if _hits != last_hits:
			last_hits = _hits
			hit_at.append(e.global_position)
		peak = maxf(peak, (e.global_position - start).length())
		await process_frame
	var settle := Time.get_ticks_msec() + 1200
	while Time.get_ticks_msec() < settle:  # 연타를 멈추고 미끄러짐이 끝나게
		await process_frame
	print("MEASURE hero=%s hits=%d total_push_px=%.1f peak_px=%.1f" % [hero, _hits, (e.global_position - start).length(), peak])
	for i in hit_at.size():
		var from := hit_at[i - 1] if i > 0 else start
		print("MEASURE   hit %d pos_before_next_hit_push=%.1f" % [i + 1, (hit_at[i] - from).length()])
	e.global_position = s[2] + Vector2(reach, 0)
	e.health.max = 1
	e.health.current = 1
	await _kill_probe(e, caster)


func _kill_probe(e: Enemy, caster: SkillCaster) -> void:
	var fx: KillFx = Feedback.instance.kill_fx
	var t0 := Time.get_ticks_msec()
	var best_lift := 0.0
	var seen := false
	var tap_next := t0
	var flight: CorpseFlight
	var dur := 0
	while Time.get_ticks_msec() < t0 + 3000:
		if not seen and Time.get_ticks_msec() >= tap_next:
			tap_next += 50
			caster.combo_tap()
		if fx.corpse_count() > 0:
			if not seen:
				seen = true
				flight = fx._corpses[0]["flight"]
				dur = Time.get_ticks_msec()
			best_lift = maxf(best_lift, flight.lift(float(fx._corpses[0]["t"])) if fx.corpse_count() > 0 else 0.0)
		elif seen:
			break
		await process_frame
	if flight:
		print("MEASURE kill_flight dist_px=%.1f height_px=%.1f time_s=%.2f spins=%.2f real_ms=%d" % [
			flight.from.distance_to(flight.to), best_lift, flight.duration, flight.spins, Time.get_ticks_msec() - dur])
	else:
		print("MEASURE kill_flight none (사라짐·쓰러짐으로 처리)")


func _swarm(main: Node, out: String, seconds: float) -> void:
	var s := _setup(main)
	var player: Player = s[0]
	var caster: SkillCaster = s[1]
	var spot: Vector2 = s[2]
	var atk := caster.auto_attack()
	var reach := atk.stats().melee_range * 0.6 if atk.stats().use_melee else 200.0
	var foes: Array[Enemy] = []
	for i in 8:
		var a := deg_to_rad(-70.0 + i * 20.0)
		var e := _spawn(s[3], spot + Vector2.RIGHT.rotated(a) * (reach + 10.0 + (i % 3) * 25.0), 14)
		foes.append(e)
	await _wait(0.5)
	var lines: PackedStringArray = []
	var shots: Array[Image] = []
	var t0 := Time.get_ticks_msec()
	var tap_next := t0
	_hits = 0
	var fx_kills := 0
	while Time.get_ticks_msec() - t0 < int(seconds * 1000.0):
		if Time.get_ticks_msec() >= tap_next:
			tap_next += 50
			caster.combo_tap()
		await RenderingServer.frame_post_draw
		shots.append(_grab(player))
		var killed := _kills
		lines.append("%d %s%s" % [Time.get_ticks_msec() - t0, "h" if _hits > 0 else "", "k" if killed > fx_kills else ""])
		fx_kills = killed
		_hits = 0
		await process_frame
	for i in shots.size():
		shots[i].save_png("%s/f_%03d.png" % [out, i])
	var f := FileAccess.open("%s/times.txt" % out, FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
	print("SWARM frames=%d kills=%d" % [shots.size(), fx_kills])


func _grab(player: Player) -> Image:
	var img := root.get_texture().get_image()
	var c := (img.get_size() / 2 - CROP / 2 + Vector2i(60, -60)).clamp(Vector2i.ZERO, img.get_size() - CROP)
	var r := img.get_region(Rect2i(c, CROP))
	r.convert(Image.FORMAT_RGBA8)
	return r


func _wait(sec: float) -> void:
	var end := Time.get_ticks_msec() + int(sec * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
