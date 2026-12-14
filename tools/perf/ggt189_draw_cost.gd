extends SceneTree
## 광개토 18.9 손맛 그리기 호출 전후 (규칙 12-02, 사용자 12-14 '쓰는 맛이 확 떨어졌다'): 만주에서 적 무리 가운데 1번(tap)·2번(dash)·
## 3번(counter)을 차례로 내고, 낸 뒤 프레임마다 그리기 호출·도형 수를 잰다. 전·후는 따로 돌린다:
## hh_env HH_AP_GGT_OFF=skills_look (GgtTankOff → 시험 스위치 끔 = 지금 20.1 값) / 없음 (18.9 값). 렌더러가 있어야 함 (headless면 0).
## godot --path . --resolution 720x1280 -s res://tools/perf/ggt189_draw_cost.gd [-- 적수=16 반복=3]
## 결과 줄: GGT189COST <now|189> <tap|dash|counter> base <n> draws_avg <n> draws_max <n> prims_avg <n>

const ENEMIES := ["res://data/enemies/yodong_soldier.tres", "res://data/enemies/jurchen_horn.tres"]
const WINDOW := 120  # 낸 뒤 물리 프레임 (뛰기·끌어모으기·쿵-쾅·컷인·그림 사라짐)
const SLOTS := {"tap": SkillCaster.Slot.TAP, "dash": SkillCaster.Slot.DASH, "counter": SkillCaster.Slot.COUNTER}

var main: Node
var player: Player
var caster: SkillCaster
var spawner: EnemySpawner


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var count := int(args[0]) if args.size() > 0 else 16
	var reps := int(args[1]) if args.size() > 1 else 3
	var mode := "now" if GgtTankOff.parts().has("skills") else "189"
	GameSettings.settings_path = OS.get_user_data_dir() + "/ggt189_cost_settings.cfg"
	GameSettings.hero_stages = {}
	ShotStage.skip_menus(&"manchuria_395", &"gwanggaeto")
	GgtTankOff.apply_if_asked()
	GameSettings.save_settings(GameSettings.settings_path)
	main = await ShotStage.open(self, &"manchuria_395", &"gwanggaeto")
	player = main.get_node("Player") as Player
	player.grant_invulnerability(99999.0)
	caster = player.get_node("SkillCaster") as SkillCaster
	spawner = main.get_node("EnemySpawner") as EnemySpawner
	spawner.max_alive = 999
	spawner.waves.phase = WaveRunner.Phase.BOSS
	await _physics(180)
	var spot := ShotStage.brazier_spot(main) + Vector2(0, 200)
	for slot_name: String in SLOTS:
		var slot: SkillCaster.Slot = SLOTS[slot_name]
		for r in reps:
			ShotStage.move_hero(main, spot)
			_crowd(spot, count)
			await _physics(48)
			var base := _draws()
			caster.reset_cooldown(slot)
			caster.cast(slot, 0.0)
			var d := 0
			var dmax := 0
			var p := 0
			for f in WINDOW:
				await physics_frame
				var n := _draws()
				d += n
				dmax = maxi(dmax, n)
				p += int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
			print("GGT189COST %s %s base %d draws_avg %.1f draws_max %d prims_avg %d" % [mode, slot_name, base,
				float(d) / WINDOW, dmax, p / WINDOW])
			GameTime.reset()
			for c in spawner.get_children():
				if c is Enemy:
					c.queue_free()
			await _physics(120)
	quit()


func _draws() -> int:
	return int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))


func _crowd(spot: Vector2, count: int) -> void:
	for i in count:
		var d := load(ENEMIES[i % ENEMIES.size()]).duplicate() as EnemyData
		d.xp = 0  # 경지 오름 창이 끼지 않게
		var e := spawner.spawn_at(d, spot + Vector2.RIGHT.rotated(TAU * i / float(count)) * (110.0 + (i % 4) * 55.0))
		e.target = null
		e.attack = null
		e.health.max = 999999
		e.health.current = 999999


func _physics(n: int) -> void:
	for i in n:
		await physics_frame
