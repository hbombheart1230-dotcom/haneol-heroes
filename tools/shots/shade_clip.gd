extends SceneTree
## 순신 분신 영상 (32, 12-25): 되짚어 베기를 입고 명량에서 적 그림자·졸병 사이로 파도격을 두 번 쓴다. 60틀 고정, 영웅 둘레 560px.
## godot --path . --resolution 720x1280 --fixed-fps 60 -s res://tools/shots/shade_clip.gd -- <out 폴더> <카드 id=major_trail|major_tide> [무대=myeongnyang_1597]
## 카드 id: 변형(sign_storm major_whirl major_tide major_trail major_triple major_lance major_radial major_follow) 또는 짝패(pair_wave pair_dragon).
## 줄: times.txt ("<ms> ms draws N"), 프레임 f_000.png…

const CROP := 720
const SECS := 5.0
const CROP_PX := 720


func _initialize() -> void:
	_run()


func _spawn(spawner: EnemySpawner, player: Player, d: EnemyData, n: int, r: float, first: float) -> void:
	for i in n:
		var e := spawner.spawn_at(d, player.global_position + Vector2.from_angle(first + TAU * i / float(n)) * (r + 40.0 * (i % 2)))
		if e:
			e.health.max = 9999999
			e.health.current = 9999999
			e.health.current = 9999999
			e.process_mode = Node.PROCESS_MODE_DISABLED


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
	var card: StringName = StringName(a[1]) if a.size() > 1 else &"major_trail"
	var stage: StringName = StringName(a[2]) if a.size() > 2 else &"myeongnyang_1597"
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
	var nd := player.get_node_or_null("AutoAttack")
	if nd:
		nd.process_mode = Node.PROCESS_MODE_DISABLED
	var tc := main.get_node_or_null("TouchController")
	if tc:
		tc.process_mode = Node.PROCESS_MODE_DISABLED
	var st: StageTheme = load("res://data/stages/%s.tres" % stage)
	var soldier: EnemyData = load("res://data/enemies/waegun_soldier.tres")
	var shade: EnemyData = load("res://data/enemies/myeong_shadow.tres")
	for i in 240:
		await process_frame
	_clear()
	await process_frame
	_rows(b, &"dash", SkillRows.full(), SkillRows.full())
	b.apply(_card(b.hero.major_pool, card))
	var boss: EnemyData = load("res://data/enemies/boss_general.tres")
	_spawn(spawner, player, soldier, 8, 230.0, 0.3)
	_spawn(spawner, player, boss, 1, 330.0, -PI / 2.0)
	var shade_foe: EnemyData = load("res://data/enemies/myeong_shadow.tres")  # 나란히 비교: 명량 적 그림자 사본 (먹빛)
	var sf := spawner.spawn_at(shade_foe, player.global_position + Vector2(-150, -20))
	if sf:
		sf.health.max = 9999999
		sf.health.current = 9999999
	player.facing = Vector2.UP
	caster.aim.active = true
	caster.aim.dir = Vector2.UP
	var shots: Array[Image] = []
	var lines := PackedStringArray()
	var total := int(SECS * 60.0)
	for f in total:
		if f == 30 or f == 150:
			caster.aim.dir = Vector2.UP if f == 30 else Vector2.from_angle(-0.3)
			caster.reset_cooldown(SkillCaster.Slot.DASH)
			caster.cast(SkillCaster.Slot.DASH, 0.0)
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		var vk := img.get_width() / 720.0
		var at := root.get_canvas_transform() * (player.global_position + Vector2(0, -170)) * (img.get_width() / root.get_visible_rect().size.x)  # 앞쪽(위)을 가운데로: 분신이 달려가는 쪽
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
