extends SceneTree
## 광개토 1번 4타 뇌진격 그리기 호출 전후 (규칙 12-02, 사용자 12-13 '범위랑 이펙트 좀 키워'): 만주에서 적 무리 가운데
## 같은 판에서 예전 값(반경 180·금 굵기 48·튀김 크기 ×1)과 지금 값을 번갈아 내고, 낸 뒤 프레임마다 그리기 호출을 잰다.
## 모습 단계 0과 꼭대기(9) 둘 다. 렌더러가 있어야 함 (headless면 0).
## godot --path . --resolution 720x1280 -s res://tools/perf/quake_draw_cost.gd [-- 적수=16 반복=3]
## 결과 줄: QUAKECOST <old|new> lv <n> base <n> draws_avg <n> draws_max <n> prims_avg <n>

const ENEMIES := ["res://data/enemies/yodong_soldier.tres", "res://data/enemies/jurchen_horn.tres"]
const WINDOW := 90  # 낸 뒤 물리 프레임 (뛰기 + 쿵-쾅 + 금 사라짐)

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
	GameSettings.settings_path = OS.get_user_data_dir() + "/quake_cost_settings.cfg"
	GameSettings.hero_stages = {}
	ShotStage.skip_menus(&"manchuria_395", &"gwanggaeto")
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
	var q := caster.def_of(SkillCaster.Slot.TAP) as QuakeSkill
	var now := _snapshot(q)
	var old := _old_of(q)
	SkillGrowthData.top_open = true
	for lv in [0, 9]:
		for r in reps:
			for mode in ["old", "new"]:
				_apply(q, old if mode == "old" else now)
				q.vfx_level = lv
				ShotStage.move_hero(main, spot)
				_crowd(spot, count)
				await _physics(48)
				var base := _draws()
				caster.reset_cooldown(SkillCaster.Slot.TAP)
				caster.cast(SkillCaster.Slot.TAP, 0.0)
				var d := 0
				var dmax := 0
				var p := 0
				for f in WINDOW:
					await physics_frame
					var n := _draws()
					d += n
					dmax = maxi(dmax, n)
					p += int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
				print("QUAKECOST %s lv %d base %d draws_avg %.1f draws_max %d prims_avg %d" % [mode, lv, base,
					float(d) / WINDOW, dmax, p / WINDOW])
				GameTime.reset()
				for c in spawner.get_children():
					if c is Enemy:
						c.queue_free()
				await _physics(90)
	quit()


## 지금 값 (반경·흔들림·금·튀김 자료).
func _snapshot(q: QuakeSkill) -> Dictionary:
	return {"radius": q.radius, "shake_mult": q.shake_mult, "fan": q.fan, "vfx_impact": q.vfx_impact}


## 12-13 바꾸기 전 값 (feat/ggt-skill1-big-1213 앞, db935f7f).
func _old_of(q: QuakeSkill) -> Dictionary:
	var fan := q.fan.duplicate() as FanWaveData
	fan.crest_size = Vector2(0, 48)
	fan.ink_under = Color(0.08, 0.05, 0.04, 0.85)
	fan.ink_width = 1.5
	var v := q.vfx_impact.duplicate() as SkillVfxData
	v.speed = Vector2(260, 560)
	v.spawn_radius = 60.0
	v.size = Vector2(14.4, 24)
	v.glow = 0.5
	return {"radius": 180.0, "shake_mult": 1.0, "fan": fan, "vfx_impact": v}


func _apply(q: QuakeSkill, vals: Dictionary) -> void:
	for k in vals:
		q.set(k, vals[k])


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
