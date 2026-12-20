extends SceneTree
## 성좌진(세종 기 모으기) 별 터짐 그리기 수 (12-20 '성좌진 코드 빛살' 새로로 접음 전후): 경복궁에 적 무리를 세우고
## 4단계 성좌진을 낸 뒤 물리 90 프레임 동안 그리기 호출을 매 프레임 적어 (낸 전 기준 대비) 평균·최대를 찍는다. 3번 되풀이.
## godot --path . --resolution 720x1280 -s res://tools/perf/star_ray_draws.gd [-- 적수=16]
## 줄: [star-draws] run=<n> base=<낸 전> mean=<평균 늘어남> max=<최대 늘어남> | 끝: [star-draws] all mean=.. max=..

const ENEMIES := ["res://data/enemies/waegun_soldier.tres", "res://data/enemies/waegun_gunner.tres"]
const RUNS := 3
const SPAN := 90

var main: Node
var caster: SkillCaster
var spawner: EnemySpawner


func _initialize() -> void:
	_run()


func _draws() -> int:
	return int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var count := int(args[0]) if args.size() > 0 else 16
	GameSettings.settings_path = OS.get_user_data_dir() + "/star_draws_settings.cfg"
	GameSettings.hero_stages = {}
	ShotStage.skip_menus(&"gyeongbokgung_1433", &"sejong")
	GameSettings.save_settings(GameSettings.settings_path)
	main = await ShotStage.open(self, &"gyeongbokgung_1433", &"sejong")
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(99999.0)
	caster = player.get_node("SkillCaster") as SkillCaster
	spawner = main.get_node("EnemySpawner") as EnemySpawner
	spawner.max_alive = 999
	spawner.waves.phase = WaveRunner.Phase.BOSS
	await _physics(180)
	var spot := ShotStage.brazier_spot(main) + Vector2(0, 200)
	ShotStage.move_hero(main, spot)
	var all_mean := 0.0
	var all_max := 0
	for run in RUNS:
		_crowd(spot, count)
		await _physics(48)
		var base := _draws()
		caster.reset_cooldown(SkillCaster.Slot.CHARGE)
		SkillGrowthData.top_open = true
		caster.def_of(SkillCaster.Slot.CHARGE).vfx_level = 9
		caster.cast(SkillCaster.Slot.CHARGE, 1.0)
		var sum := 0
		var top := 0
		for f in SPAN:
			await physics_frame
			await process_frame
			var gain := _draws() - base
			sum += gain
			top = maxi(top, gain)
		var mean := float(sum) / SPAN
		all_mean += mean / RUNS
		all_max = maxi(all_max, top)
		print("[star-draws] run=%d base=%d mean=%.1f max=%d" % [run, base, mean, top])
		GameTime.reset()
		for c in spawner.get_children():
			if c is Enemy:
				c.queue_free()
		await _physics(150)
		ShotStage.move_hero(main, spot)
	print("[star-draws] all mean=%.1f max=%d" % [all_mean, all_max])
	quit()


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
