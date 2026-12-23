extends SceneTree
## 효과를 가볍게 고친 앞뒤 견줌 (12-23): 같은 씨·흔들림 없이 기술을 한 번 내고 정한 틀마다 영웅 둘레를 잘라 한 줄로 붙인다.
## godot --path . --resolution 540x960 --fixed-fps 60 -s res://tools/shots/same_look_shot.gd -- <출력 폴더> <영웅:기술:틀-틀-틀-틀> [...]
## 기술: tap dash charge counter, hit = 평타, stroke = 대장 원소 붓획 (세 대장의 획을 둘레에 한꺼번에). 보기: gwanggaeto:charge:20-26-32-40 — 영웅은 한 번에 하나만 (첫 것).

const SLOTS := {"tap": SkillCaster.Slot.TAP, "dash": SkillCaster.Slot.DASH, "charge": SkillCaster.Slot.CHARGE, "counter": SkillCaster.Slot.COUNTER}
const STROKES := ["res://data/vfx/pilsal/kurushima_surge.tres", "res://data/vfx/pilsal/jungnim_scythes.tres", "res://data/vfx/pilsal/galohan_stampede.tres"]
const CROP := Vector2i(540, 560)


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var hero := StringName(args[1].split(":")[0])
	GameSettings.settings_path = OS.get_user_data_dir() + "/same_look_%d.cfg" % OS.get_process_id()
	seed(3)
	var main: Node = await ShotStage.open(self, &"gyeongbokgung_1433", hero)
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(99999.0)
	var caster := player.get_node("SkillCaster") as SkillCaster
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	spawner.max_alive = 999
	spawner.waves.phase = WaveRunner.Phase.BOSS
	var atk := player.get_node("AutoAttack") as AutoAttack
	for i in 200:
		await process_frame
	var spot := ShotStage.brazier_spot(main) + Vector2(0, 200)
	for spec in args.slice(1):
		var part := spec.split(":")
		ShotStage.move_hero(main, spot)
		atk.set_physics_process(part[1] == "hit")
		for i in 8:
			var d := load("res://data/enemies/waegun_soldier.tres").duplicate() as EnemyData
			d.xp = 0
			var e := spawner.spawn_at(d, spot + Vector2.RIGHT.rotated(TAU * i / 8.0) * (80.0 + (i % 3) * 40.0))
			e.target = null
			e.attack = null
			e.health.max = 9999999
			e.health.current = 9999999
		for i in 60:
			await process_frame
		VfxRng.seed_for_test(9)
		seed(9)
		SkillGrowthData.top_open = true
		if part[1] == "stroke":
			for k in STROKES.size():
				var at := spot + Vector2(-120 + 120 * k, -60 + 120 * (k % 2))
				ElementStrokeFx.cone(player.get_parent(), load(STROKES[k]), at, Vector2.RIGHT.rotated(k * 1.3), 170.0, 120.0, 1.0 if k % 2 == 0 else -1.0, 2)
		elif part[1] != "hit":
			var slot: int = SLOTS[part[1]]
			caster.def_of(slot).vfx_level = 9
			caster.reset_cooldown(slot)
			if slot == SkillCaster.Slot.COUNTER:
				caster.on_evade()
			caster.cast(slot, 1.0)
		var want := Array(part[2].split("-")).map(func(s: String) -> int: return int(s))
		var strip := Image.create(CROP.x * want.size(), CROP.y, false, Image.FORMAT_RGB8)
		for f in int(want.max()) + 1:
			Feedback.instance.trauma = 0.0
			await RenderingServer.frame_post_draw
			if want.has(f):
				var img := root.get_texture().get_image()
				img.convert(Image.FORMAT_RGB8)
				strip.blit_rect(img, Rect2i((img.get_size() - CROP) / 2, CROP), Vector2i(CROP.x * want.find(f), 0))
		strip.save_png("%s/%s_%s.png" % [args[0], hero, part[1]])
		for e in spawner.get_children():
			if e is Enemy:
				e.queue_free()
		for i in 120:
			await process_frame
	quit()
