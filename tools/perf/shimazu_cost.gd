extends SceneTree
## 노량 시마즈 그리기 비용 (규칙 12-02: 전후 그리기 호출·도형 수). 한산 무대(명량 자리표시)에 우두머리를 세우고 영웅(무적)이
## 300px 둘레를 천천히 돌게 해 기술을 다 쓰게 한 뒤, 10초 동안 프레임마다 잰다.
## 전 = 한산 수군 장수 (v05 뼈대 자리표시), 후 = 시마즈. 단계: 0 바탕 · 3 셋째 국면 · hell 지옥 단계 + 뽑기 둘.
## godot --path . --resolution 330x587 -s res://tools/perf/shimazu_cost.gd -- <out(무시)> <hansan|shimazu|yodong|silla|mantis|squirrel|tsushima|four|galohan|gyeong|frog> <0|3|hell> [효과 등급 0|1|2 — 전후 비교, 비면 데이터 그대로]
## 결과 줄: KCOST <우두머리> <단계> frames <n> draws_avg <n> draws_max <n> prims_avg <n> prims_max <n> planks <n>

const PATHS := {"hansan": "res://data/enemies/waegun_commander.tres", "shimazu": "res://data/enemies/noryang_shimazu.tres",
	"yodong": "res://data/enemies/yodong_murongxi.tres", "silla": "res://data/enemies/silla_relief_chief.tres",
	"mantis": "res://data/enemies/chochungdo2_mantis.tres", "squirrel": "res://data/enemies/mukpodo_squirrel.tres",
	"tsushima": "res://data/enemies/tsushima_pirate_chief.tres", "four": "res://data/enemies/four_garrisons_chief.tres",
	"galohan": "res://data/enemies/boss_general.tres", "gyeong": "res://data/enemies/jurchen_chieftain.tres",
	"frog": "res://data/enemies/cc_frog.tres"}


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var who := a[1] if a.size() > 1 else "shimazu"
	var stage_mode := a[2] if a.size() > 2 else "0"
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(5)
	var main: Node = await ShotStage.open(self, &"hansan_1592", &"yi_sun_sin")
	for i in 120:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	var d := ResourceLoader.load(PATHS[who], "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData
	if a.size() > 3 and d.attack_fx:  # 효과 등급 전후 (지금·강하게·영웅급, 대장 영웅급 효과 12-14)
		d.attack_fx.grade = int(a[3]) as EnemyFxSet.Grade
	if stage_mode == "hell":
		d = BossDraw.apply(d, 7, 2, 2)
	sp.boss_data = d
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	var e := sp.spawn_boss()
	if stage_mode == "3":
		e.attack.patterns = d.phases[1].patterns.duplicate()
	elif stage_mode == "hell":
		var list: Array = d.boss_feel.extra_phase.patterns.duplicate() if d.boss_feel.extra_phase else []
		list.append_array(BossDraw.picks_of(d))
		e.attack.patterns = list
	var rows: Array = []
	var planks := 0
	for i in 900:
		await RenderingServer.frame_post_draw
		var t := i / 60.0
		player.global_position = e.global_position + Vector2.from_angle(t * 0.6) * 300.0 if is_instance_valid(e) else player.global_position
		if i < 300:  # 앞 5초는 기술이 한 바퀴 돌게 두고, 뒤 10초를 잰다
			continue
		rows.append([RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
		planks = maxi(planks, sp.get_children().filter(func(c: Node) -> bool: return c is Enemy and (c as Enemy).data.lifetime > 0.0).size())
	var dsum := 0.0
	var psum := 0.0
	var dm := 0
	var pm := 0
	for r in rows:
		dsum += r[0]
		psum += r[1]
		dm = maxi(dm, r[0])
		pm = maxi(pm, r[1])
	var n := maxi(rows.size(), 1)
	print("KCOST %s %s frames %d draws_avg %.1f draws_max %d prims_avg %.0f prims_max %d planks %d" % [who, stage_mode, rows.size(), dsum / n, dm, psum / n, pm, planks])
	quit()
