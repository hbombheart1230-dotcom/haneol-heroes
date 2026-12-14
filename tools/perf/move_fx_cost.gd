extends SceneTree
## 공용 기술 그림 그리기 비용 (규칙 12-02: 전후 그리기 호출·도형 수). 한산 무대에 한산 셋(무사 대장·조총 명수·북잡이)을 세우고
## 영웅(무적)이 셋 둘레 260px를 천천히 돌게 해 기술을 쓰게 한 뒤, 15초 동안 프레임마다 잰다.
## 전 = 시험 스위치 '모양별'(MoveVfxTable.by_move 거짓, 군대 벌 꼴 칸), 후 = '기술별'(서랍 그림).
## godot --path . --resolution 330x587 -s res://tools/perf/move_fx_cost.gd -- <shape|move> [씨앗] [장면 폴더]
## 장면 폴더를 주면 그림이 뜬 프레임을 1초 넘게 띄워 8장까지 <폴더>/<mode>_<프레임>.png로 남긴다 (전후 그림용).
## 결과 줄: MOVECOST <shape|move> frames <n> draws_avg <n> draws_max <n> prims_avg <n> prims_max <n> fx_frames <n>

const TRIO := ["waegun_elite", "waegun_gunner_captain", "waegun_drummer"]

var table: MoveVfxTable


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var mode := a[0] if a.size() > 0 else "move"
	seed(int(a[1]) if a.size() > 1 else 5)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	table = load(MoveVfxTable.PATH) as MoveVfxTable  # 붙잡아 둔다 (안 쥐면 풀려서 다음 load가 파일 값으로)
	table.by_move = mode == "move"
	var main: Node = await ShotStage.open(self, &"hansan_1592", &"yi_sun_sin")
	for i in 120:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	sp.active = false
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	var centre := player.global_position
	var foes: Array[Enemy] = []
	for i in TRIO.size():
		var d := load("res://data/enemies/%s.tres" % TRIO[i]) as EnemyData
		foes.append(sp.spawn_at(d, centre + Vector2.from_angle(TAU * i / TRIO.size()) * 180.0))
	var rows: Array = []
	var fx_frames := 0
	var shots := a[2] if a.size() > 2 else ""
	var last_shot := -999
	var shot_n := 0
	for i in 1200:
		await RenderingServer.frame_post_draw
		player.global_position = centre + Vector2.from_angle(i / 60.0 * 0.7) * 260.0
		if i < 300:  # 앞 5초는 기술이 돌게 두고, 뒤 15초를 잰다
			continue
		rows.append([RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
		var dec := EnemyAttackFx.layer()
		if dec and (dec.count() > 0 or dec.strip_count() > 0):
			fx_frames += 1
			if shots != "" and shot_n < 8 and i - last_shot > 60:
				root.get_viewport().get_texture().get_image().save_png("%s/%s_%04d.png" % [shots, mode, i])
				last_shot = i
				shot_n += 1
	var dsum := 0
	var dmax := 0
	var psum := 0
	var pmax := 0
	for r in rows:
		dsum += int(r[0])
		dmax = maxi(dmax, int(r[0]))
		psum += int(r[1])
		pmax = maxi(pmax, int(r[1]))
	print("MOVECOST %s frames %d draws_avg %.1f draws_max %d prims_avg %.0f prims_max %d fx_frames %d alive %d" % [mode, rows.size(),
		float(dsum) / maxi(rows.size(), 1), dmax, float(psum) / maxi(rows.size(), 1), pmax, fx_frames,
		foes.filter(func(e: Enemy) -> bool: return is_instance_valid(e)).size()])
	quit()
