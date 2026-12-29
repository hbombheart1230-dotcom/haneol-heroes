extends SceneTree
## 사발로 빠른 공격 앞뒤 (12-28): 만주 바닥에서 [전: 꺾어 달리기 0.5초 · 뒤: 창 찌르기 0.5초 · 뒤: 꺾어 달리기 0.85초]의
## 예고 앞쪽 · 치기 직전 · 친 뒤를 한 장씩 찍는다. 이어서 열두 전장 중장·정예의 예고가 꾸러미에서 줄어든 공격을 적는다.
## godot --path . --resolution 720x1280 -s res://tools/shots/sabalo_quick_shot.gd -- <출력 폴더>

const SABALO := "res://data/enemies/elite_warrior.tres"


func _initialize() -> void:
	_run()


func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	_table()
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(3)
	var main: Node = await ShotStage.open(self, &"manchuria_395", &"gwanggaeto")
	for i in 240:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var p := main.get_node("Player") as Player
	p.grant_invulnerability(99999.0)
	p.process_mode = Node.PROCESS_MODE_DISABLED
	sp.active = false
	for c in sp.get_children():
		if c is Enemy:
			c.free()
	(main.get_node("HUD") as CanvasLayer).visible = false
	var now := load(SABALO) as EnemyData
	var old := now.duplicate() as EnemyData
	var pats: Array[EnemyAttackData] = []
	for a in now.patterns:
		if a.kit_role != CommanderKit.Role.QUICK:
			var c := a.duplicate() as EnemyAttackData
			c.kit_role = 0
			pats.append(c)
	old.patterns = pats
	for row: Array in [[old, "꺾어 달리기", "before_charge"], [now, "창 찌르기", "after_thrust"], [now, "꺾어 달리기", "after_charge"]]:
		await _shoot(sp, p, row[0], row[1], "%s/%s" % [out, row[2]])
	quit()


func _shoot(sp: EnemySpawner, p: Player, d: EnemyData, move: String, path: String) -> void:
	var home := p.global_position + Vector2(-20, -215)
	var e := sp.spawn_at(d, home)
	for i in 150:
		await process_frame
		e.attack.hold_left = 9.0
		e.global_position = home
	for q: EnemyAttackData in e.attack.patterns:
		if q.move_name == move:
			e.attack.data = q
	e.attack.hold_left = 0.0
	e.attack.state = EnemyAttack.State.READY
	var ok := e.attack.begin_windup(e.global_position, p)
	EnemyActions.on_windup(e)
	var full := e.attack.strike_left()
	print("[sabalo] %s ok %s 예고 %.2f초 작은 공격 %s" % [path.get_file(), ok, full, e.attack.data.has_meta(CommanderKit.SMALL)])
	var got := 0
	while e.attack.state == EnemyAttack.State.WINDUP:
		await RenderingServer.frame_post_draw
		if got < 2 and e.attack.strike_left() <= [full * 0.6, 0.06][got]:
			_save(p, "%s_%d.png" % [path, got])
			got += 1
	for i in 6:
		await RenderingServer.frame_post_draw
	_save(p, "%s_2.png" % path)
	e.free()
	for i in 90:
		await process_frame


func _save(p: Player, path: String) -> void:
	var img := root.get_texture().get_image()
	var c := p.get_global_transform_with_canvas().origin * (Vector2(img.get_size()) / Vector2(root.get_visible_rect().size))
	var r := Rect2i(int(c.x) - 260, int(c.y) - 460, 520, 720).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	img.get_region(r).save_png(path)


## 열두 전장의 중장 무리·정예: 꾸러미가 예고를 줄인 공격 모두 (고치지 않고 적기만).
func _table() -> void:
	var d := CommanderKit.data()
	for f in DirAccess.get_files_at("res://data/stages"):
		var st := load("res://data/stages/" + f) as StageTheme if f.ends_with(".tres") else null
		if st == null or st.waves == null or st.waves.waves.size() < 6:
			continue
		var seen := {}
		for w in st.waves.waves:
			for e: EnemyData in w.elite_group + w.enemies:
				if e.is_elite and not e.is_boss:
					seen[e] = true
		for e: EnemyData in seen:
			var t := CommanderKit.Tier.MID if e.boss_feel else CommanderKit.Tier.ELITE
			var lists := [["바탕", e.patterns if not e.patterns.is_empty() else [e.attack]]]
			for ph in e.phases:
				if ph and not ph.patterns.is_empty():
					lists.append(["체력 %d%%" % roundi(ph.hp_frac * 100), ph.patterns])
			for l: Array in lists:
				var src: Array = l[1]
				var got := CommanderKit.shape(src, t, d, 0)
				for i in src.size():
					var a := src[i] as EnemyAttackData
					var b: EnemyAttackData = got[i] if got.size() == src.size() else null
					if b == null:  # 큰 공격에서 만든 작은 공격이 끼었다
						for g: EnemyAttackData in got:
							if a and g.move_name == a.move_name and g.has_meta(CommanderKit.SMALL):
								b = g
					if a and b and b.windup < a.windup - 0.001:
						print("[kit] %s | %s | %s | %s | %s | %s | %.2f -> %.2f | len %d rad %d ride %.2f follow %s len %d" % [st.id, "중장" if t == CommanderKit.Tier.MID else "정예",
							e.display_name, l[0], a.move_name, EnemyAttackData.Kind.keys()[a.kind], a.windup, b.windup, a.length, a.radius, a.charge_time, a.follow_up != null, a.follow_up.length if a.follow_up else 0.0])
