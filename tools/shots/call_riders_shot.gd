extends SceneTree
## 부르기 기술 전/후: <출력> <무대> <영웅> <중장> <부르기 자료> <전에 부르던 적> → old.mp4, new.mp4
var p: Player
var main: Node
var home := Vector2.ZERO


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d_%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]
	seed(5)
	VfxRng.seed_for_test(5)
	for t in TipList.get_default().tips:
		GameSettings.mark_tip_seen(t.id)
	SkillGrowthData.mode = 0
	main = await ShotStage.open(self, StringName(a[1]), StringName(a[2]))
	for i in 240:
		await _tick()
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	p = main.get_node("Player") as Player
	p.health.max = 999999
	sp.active = false
	sp.difficulty_mode = 1
	p.set_physics_process(false)
	for n in ["AutoAttack", "SkillCaster"]:
		var c := p.get_node_or_null(n)
		if c:
			c.process_mode = Node.PROCESS_MODE_DISABLED
	var empty: Array[StageHazardData] = []
	for h in get_nodes_in_group(StageHazards.GROUP):
		(h as StageHazards).setup(empty)
	home = p.global_position
	var modes := (a[6] if a.size() > 6 else "0-1-2").split("-")
	for tag: String in (["old1"] if a[5] != "-" else []) + Array(modes).map(func(m: String) -> String: return "new" + m):
		var mode := int(tag.right(1))
		sp.difficulty_mode = mode
		sp.difficulty_level = [0, 3, 4][mode]
		var q := (load("res://data/enemies/draw/%s.tres" % a[4]) as EnemyAttackData).duplicate() as EnemyAttackData
		if tag.begins_with("old"):
			q.spawn_on_strike = load("res://data/enemies/%s.tres" % a[5])
		var d := (load("res://data/enemies/%s.tres" % a[3]) as EnemyData).duplicate() as EnemyData
		d.xp = 0
		var e := sp.spawn_at(d, home + Vector2(90, -260), Callable(), true)
		e.health.max = 999999
		e.health.current = 999999
		for i in 60:
			e.attack.hold(0.3)
			await _tick()
		e.attack.cancel()
		var was := e.attack.data
		e.attack.data = q
		e.attack.hold_left = 0.0
		e.attack.state = EnemyAttack.State.READY
		e.attack.begin_windup(e.global_position, p)
		EnemyActions.on_windup(e)
		var dir := "%s/%s" % [a[0], tag]
		DirAccess.make_dir_recursive_absolute(dir)
		var seen := {}
		var least := 2.0
		var most := 0
		for i in 690:
			await _tick()
			if e.attack.data == q and e.attack.state == EnemyAttack.State.READY:
				e.attack.data = was
			var hot: Array = []
			var called := 0
			for c in sp.get_children():
				var o := c as Enemy
				if o == null:
					continue
				var name := "중장" if o == e else "%s#%d" % [o.data.id, o.get_index()]
				if o != e and not o.has_meta(EnemyDeathPose.META):
					called += 1
				var at := o.attack
				var st := "떠남" if o.has_meta(EnemyDeathPose.META) else "달림" if o.is_charging() else str(at.state)
				if at.state == EnemyAttack.State.WINDUP and TellShowData.get_default().floor_visible(at, at.tell_level):
					st += "바닥"
				var key := o.get_instance_id()
				if seen.get(key, "") != st:
					seen[key] = st
					print("[call] %s %d %s %s 남은 %.2f %s 종류%d %s" % [tag, i, name, st, minf(at.strike_left(), 9.0), Vector2i(o.global_position - home), at.data.kind, at.data.move_name + at.data.draw_name])
				if (at.state == EnemyAttack.State.WINDUP and at.strike_left() < 0.4) or o.is_charging():
					hot.append(o)
			most = maxi(most, called)
			if hot.size() >= 2 and hot.has(e):
				var f := _free(hot)
				if f < least:
					least = f
					print("[겹침] %s %d 빈 자리 %.2f (%d)" % [tag, i, f, hot.size()])
			if i % 3 == 0:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_jpg("%s/f_%03d.jpg" % [dir, i / 3], 0.92)
		print("[부름] %s 가장 많을 때 %d, 겹친 때 가장 좁은 빈 자리 %.2f" % [tag, most, least])
		OS.execute("ffmpeg", ["-v", "error", "-y", "-framerate", "20", "-i", dir + "/f_%03d.jpg", "-c:v", "libx264", "-crf", "17", "-pix_fmt", "yuv420p", "%s/%s.mp4" % [a[0], tag]])
		for f in DirAccess.get_files_at(dir):
			DirAccess.remove_absolute(dir + "/" + f)
		DirAccess.remove_absolute(dir)
		for o in sp.get_children():
			if o is Enemy or o is Lifetime:
				o.queue_free()
		for i in 60:
			await _tick()
	quit()


func _tick() -> void:
	if main.is_choosing():
		main.seal_choice.pick(0)
		paused = false
	if p:
		p.global_position = home
		p.health.current = p.health.max
	await process_frame


## 한 번 내닫기 거리(230px) 안에서 뜨거운 예고 어디에도 안 드는 자리의 몫.
func _free(hot: Array) -> float:
	var ok := 0
	var n := 0
	for r: float in [40.0, 90.0, 140.0, 190.0, 230.0]:
		for k in 24:
			n += 1
			var at := home + Vector2.from_angle(TAU * k / 24.0) * r
			ok += 0 if hot.any(func(o: Enemy) -> bool: return _hits(o, at)) else 1
	return float(ok) / n


func _hits(o: Enemy, at: Vector2) -> bool:
	var t := o.attack
	var d := t.data
	var body := 14.0
	match d.kind:
		EnemyAttackData.Kind.CHARGE, EnemyAttackData.Kind.THRUST, EnemyAttackData.Kind.PULL:
			var c := Geometry2D.get_closest_point_to_segment(at, t.aim_origin, t.aim_origin + t.aim_dir * d.length)
			return c.distance_to(at) <= d.width * 0.5 + body
		EnemyAttackData.Kind.CONE:
			var off := at - o.global_position
			return off.length() <= d.radius + body and absf(rad_to_deg(off.angle_to(t.aim_dir))) <= d.angle_degrees * 0.5
		EnemyAttackData.Kind.SLAM:
			return at.distance_to(t.target_point) <= d.radius + body
	return at.distance_to(o.global_position) <= d.radius + body
