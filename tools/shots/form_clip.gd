extends SceneTree
## 순신 변형·짝패 영상 (32, 12-25): 카드 하나를 입고 졸병 열둘 앞에서 한 번, 대장 앞에서 한 번 쓴다. 60틀 고정, 영웅 둘레 560px.
## godot --path . --resolution 720x1280 --fixed-fps 60 -s res://tools/shots/form_clip.gd -- <out 폴더> <카드 id> [무대=hansan_1592]
## 카드 id: 변형(sign_storm major_whirl major_tide major_trail major_triple major_lance major_radial major_follow) 또는 짝패(pair_wave pair_dragon).
## 줄: times.txt ("<ms> ms draws N"), 프레임 f_000.png…

const CROP := 560
const SECS := 3.2


func _initialize() -> void:
	_run()


var _full := false


func _spawn(spawner: EnemySpawner, player: Player, d: EnemyData, n: int, r: float, first: float) -> void:
	for i in n:
		var e := spawner.spawn_at(d, player.global_position + Vector2.from_angle(first + TAU * i / float(n)) * (r + 40.0 * (i % 2)))
		if e:
			e.speed_mult = 0.0
			e.health.max = 9999999
			e.health.current = 9999999
			e.process_mode = Node.PROCESS_MODE_DISABLED  # 치는 순간에만 (세로 전체 촬영, _run) 졸병은 풀어 밀리는 것이 보이게


func _clear() -> void:
	for c in get_nodes_in_group(Enemy.GROUP):
		c.queue_free()


func _card(pool: UpgradePool, id: StringName) -> UpgradeDef:
	for u in pool.upgrades:
		if u.id == id:
			return u
	return null


func _rows(b: RunBuild, slot: StringName, wide: int, many: int) -> void:
	for row in [&"wide", &"many"]:
		var c := b.hero.upgrade_pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.row == row and u.weight > 0.0 and u.mods[0].target == slot)[0] as UpgradeDef
		for i in (wide if row == &"wide" else many):
			b.apply(c)


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var id := StringName(a[1])
	var stage: StringName = StringName(a[2]) if a.size() > 2 else &"hansan_1592"
	var full := a.size() > 3 and a[3] == "full"
	_full = full
	var crowd := int(a[4]) if a.size() > 4 else 5  # 다섯째 인자: 대장 장면 졸병 수 (짝패는 14)
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	GameSettings.tips_enabled = false
	var main: Node = await ShotStage.open(self, stage, &"yi_sun_sin")
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	var caster := player.get_node("SkillCaster") as SkillCaster
	var b: RunBuild = main.build
	spawner.active = false
	player.grant_invulnerability(9999.0)
	for n in ["AutoAttack"]:
		var nd := player.get_node_or_null(n)
		if nd:
			nd.process_mode = Node.PROCESS_MODE_DISABLED
	var tc := main.get_node_or_null("TouchController")
	if tc:
		tc.process_mode = Node.PROCESS_MODE_DISABLED
	var st: StageTheme = load("res://data/stages/%s.tres" % stage)
	var soldier: EnemyData = st.waves.waves[0].enemies[0] if st.waves else st.spawn_table[0]
	var boss: EnemyData = load("res://data/enemies/boss_general.tres")
	for i in 240:
		await process_frame
	var u: UpgradeDef = null
	var slot: StringName
	var plain := String(id).split(":")  # "zero:<칸>" = 장 0 (패 없음), "rows:<칸>" = 완성 두 줄만 (변형 없음) — 변형 견줌용 (12-28)
	if plain.size() == 2:
		slot = StringName(plain[1])
		if plain[0] == "rows":
			_rows(b, slot, SkillRows.full(), SkillRows.full())
	else:
		u = _card(b.hero.major_pool, id)
		slot = u.form_of if u.side != &"" else u.pair[0]
		_rows(b, slot, SkillRows.full(), SkillRows.full())  # 두 줄 다 채움 (완성)
		if u.pair.size() == 2:
			_rows(b, u.pair[1], 1, 0)  # 짝 기술에 점 하나
		b.apply(u)
	var slots := {&"tap": SkillCaster.Slot.TAP, &"dash": SkillCaster.Slot.DASH, &"charge": SkillCaster.Slot.CHARGE, &"counter": SkillCaster.Slot.COUNTER}
	player.facing = Vector2.UP
	caster.aim.active = true
	caster.aim.dir = Vector2.UP
	var shots: Array[Image] = []
	var lines := PackedStringArray()
	var total := int(SECS * 2.0 * 60.0)
	for f in total:
		if f == 0 or f == int(SECS * 60.0):
			_clear()
			await process_frame
			if f == 0:
				_spawn(spawner, player, soldier, 12, 150.0, 0.3)
			else:
				_spawn(spawner, player, boss, 1, 220.0 if full else 140.0, -PI / 4.0 if full else -PI / 2.0)
				_spawn(spawner, player, soldier, crowd, 170.0 if not full else 190.0, 1.0)
			caster.reset_cooldown(slots[slot])
		if f == 30 or f == int(SECS * 60.0) + 30:
			if full:
				for c in get_nodes_in_group(Enemy.GROUP):
					if c is Enemy and not c.data.is_boss:
						c.process_mode = Node.PROCESS_MODE_INHERIT  # 졸병은 치는 순간부터 밀려 날 수 있게 (전엔 영웅에 모여들었음)
			if slot == &"counter":
				caster.open_counter(1.0)
			caster.cast(slots[slot], 1.0 if slot == &"charge" else 0.0)
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		var vk := img.get_width() / 720.0
		var at := root.get_canvas_transform() * player.global_position * (img.get_width() / root.get_visible_rect().size.x)
		if full:  # 세로 화면 전체
			var im2 := img.duplicate() as Image
			im2.resize(360, int(360.0 * img.get_height() / img.get_width()))
			shots.append(im2)
		else:
			var side := int(CROP * vk)
			var o := Vector2i(clampi(int(at.x) - side / 2, 0, img.get_width() - side), clampi(int(at.y) - side / 2, 0, img.get_height() - side))
			shots.append(img.get_region(Rect2i(o, Vector2i(side, side))))
		lines.append("%d ms draws %d" % [int(f * 1000.0 / 60.0), int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))])
	for i in shots.size():
		shots[i].save_png("%s/f_%03d.png" % [out, i])
	var fl := FileAccess.open(out + "/times.txt", FileAccess.WRITE)
	fl.store_string("\n".join(lines))
	fl.close()
	quit()
