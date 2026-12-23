extends SceneTree
## 대장 싸움에서 스크립트가 어디서 시간을 쓰나 (12-23, 영웅 기술판 skill_script_cost.gd의 대장판): 무대마다 대장만 세워
## 영웅은 안 치고 대장이 제 기술을 다 쓰게 두고, 엔진 스크립트 재개(-d)로 함수마다 가른다. 무대마다 새 판(자식 실행).
## godot --path . --resolution 540x960 --fixed-fps 60 -s res://tools/perf/boss_script_cost.gd -- <무대 id> [무대 id ...]
## 정리: python tools/perf/skill_script_report.py <godot.log> 12 peak

const SPAN := 1500


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := Array(OS.get_cmdline_user_args())
	if not args.has("prof"):
		for stage: String in args:
			var out: Array = []
			OS.execute(OS.get_executable_path(), ["-d", "--path", ProjectSettings.globalize_path("res://"), "--rendering-driver", "opengl3",
				"--resolution", "540x960", "--fixed-fps", "60", "-s", "res://tools/perf/boss_script_cost.gd", "--", stage, "prof"], out, true)
			print("".join(out))
		quit()
		return
	var stage := StringName(args[0])
	GameSettings.settings_path = OS.get_user_data_dir() + "/boss_cost_%d.cfg" % OS.get_process_id()
	seed(5)
	var main: Node = await ShotStage.open(self, stage, &"yi_sun_sin")
	await _frames(120)
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	sp.active = true
	sp.waves.phase = WaveRunner.Phase.BOSS  # 물결은 멈추고 대장만
	var e := sp.spawn_boss()
	e.health.max = 9999999
	e.health.current = 9999999
	(player.get_node("AutoAttack") as AutoAttack).set_physics_process(false)
	await _frames(240)
	print("[prof] %s 대장" % stage)
	EngineDebugger.profiler_enable("scripts", true)
	for i in SPAN:
		await process_frame
		if i % 240 == 0:  # 붙어서 한 번, 떨어져서 한 번 (가까운 기술·먼 기술)
			player.global_position = e.global_position + Vector2(0, 110.0 if i % 480 == 0 else 330.0)
	EngineDebugger.profiler_enable("scripts", false)
	print("[prof-end]")
	quit()


func _frames(n: int) -> void:
	for i in n:
		await process_frame
