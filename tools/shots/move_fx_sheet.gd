extends SceneTree
## 공용 기술 그림 전후 한 장 (메인 12-13): 한산 바닥에 한산 셋의 서랍 번호 달린 공격 일곱을 칸마다 놓고,
## 휘두름 자취·맞닿음 터짐을 실제 그리기(EnemyAttackFx.plan·play, 같은 셰이더·군대 색)로 한 번에 터뜨려 찍는다.
## godot --path . --resolution 720x1280 -s res://tools/shots/move_fx_sheet.gd -- <shape|move> <png 경로>
## [하나만 차례] [기다릴 프레임]: 하나만 화면 가운데에 (전후 칸 그림용).
## 줄 SHEETDRAWS <mode> <그리기 호출> = 찍은 프레임의 그리기 호출 수 (전후 비교).
## 한 칸이면 영웅(그 자리)을 겨누고 공격하는 적을 멈춰 세운다 (클라우드 그림 검사 12-13: 효과만 있으면 게임 장면이 아님).
## shape = 시험 스위치 '모양별'(군대 벌 꼴 칸), move = '기술별'(서랍 그림).

const PICKS := [["waegun_elite", "El_cone_combo"], ["waegun_elite", "El_charge_follow"], ["waegun_elite", "El_charge"],
	["waegun_elite", "El_leap"], ["waegun_gunner_captain", "Shot_1"], ["waegun_gunner_captain", "Ball_rain"],
	["waegun_drummer", "Drum_shove"]]

var table: MoveVfxTable


func _initialize() -> void:
	_run()


func _attack(id: String, sub: String) -> Array:
	var e := load("res://data/enemies/%s.tres" % id) as EnemyData
	var todo: Array = [e.attack] + e.patterns
	for ph in e.phases:
		todo.append_array(ph.patterns)
	while not todo.is_empty():
		var d: EnemyAttackData = todo.pop_back()
		if d == null:
			continue
		if d.resource_path.ends_with("::" + sub):
			return [e, d]
		todo.append(d.follow_up)
	return [e, null]


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var mode := a[0] if a.size() > 0 else "move"
	var out := a[1] if a.size() > 1 else "user://move_fx_%s.png" % mode
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	table = load(MoveVfxTable.PATH) as MoveVfxTable  # 붙잡아 둔다 (안 쥐면 풀려서 다음 load가 파일 값으로)
	table.by_move = mode == "move"
	var main: Node = await ShotStage.open(self, &"hansan_1592", &"yi_sun_sin")
	for i in 330:  # 첫째 물결 글이 지나간 뒤
		await process_frame
	(main.get_node("EnemySpawner") as EnemySpawner).active = false
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	player.visible = false
	var dec := EnemyAttackFx.layer()
	var to_layer := dec.get_global_transform_with_canvas().affine_inverse()  # 화면 → 이펙트 층 (층이 제 캔버스에 있음)
	var screen := root.get_visible_rect().size
	var only := int(a[2]) if a.size() > 2 else -1
	for i in PICKS.size():
		if only >= 0 and i != only:
			continue
		var pair := _attack(PICKS[i][0], PICKS[i][1])
		var e: EnemyData = pair[0]
		var d: EnemyAttackData = pair[1]
		if d == null:
			push_error("못 찾음 %s" % [PICKS[i]])
			continue
		var cell := to_layer * (screen * 0.5) + (Vector2.ZERO if only >= 0 else Vector2((i % 2 - 0.5) * 300.0, (floori(i / 2.0) - 1.5) * 230.0))
		var aim := Vector2.RIGHT if i % 2 == 0 or only >= 0 else Vector2.LEFT
		var hit_here := d.kind == EnemyAttackData.Kind.SLAM or d.kind == EnemyAttackData.Kind.SHOOT  # 터짐·총구가 칸 가운데
		var origin := cell if d.kind == EnemyAttackData.Kind.SHOOT else cell - aim * 120.0
		var target := cell if hit_here else cell + aim * 320.0  # 띠는 영웅 앞에서 멈춤 (STRIP_HERO_GAP)
		if only >= 0:  # 한 칸: 영웅(카메라가 따라가니 그 자리 그대로)을 겨누고, 공격하는 적(멈춤)을 함께 (게임 장면으로 보이게)
			player.visible = true
			target = player.global_position
			var back := {EnemyAttackData.Kind.SLAM: 120.0, EnemyAttackData.Kind.SHOOT: 220.0,
				EnemyAttackData.Kind.SHOCKWAVE: 150.0, EnemyAttackData.Kind.CONE: 150.0}
			origin = target - aim * float(back.get(d.kind, 360.0))
			var foe := (main.get_node("EnemySpawner") as EnemySpawner).spawn_at(e, origin - aim * 30.0)
			foe.process_mode = Node.PROCESS_MODE_DISABLED
		var fx := e.attack_fx
		var sc := fx.size_scale
		for slot in [EnemyFxSet.Slot.STRIKE, EnemyFxSet.Slot.IMPACT]:
			var v := EnemyAttackFx.pick(d, fx, slot)
			var p := EnemyAttackFx.plan(slot, d, origin, target, aim, sc)
			EnemyAttackFx.play(v, p, sc, false, fx.boost())
	print("SHEETDBG items=%d strips=%d" % [dec.count(), dec.strip_count()])
	for i in (int(a[3]) if a.size() > 3 else 9):  # 나타난 뒤 0.15초 (가장 또렷할 때)
		await process_frame
	await RenderingServer.frame_post_draw
	print("SHEETDRAWS %s %d" % [mode, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])  # 일곱이 함께 뜬 프레임의 그리기 호출
	root.get_viewport().get_texture().get_image().save_png(out)
	print("SHEET ", mode, " ", out)
	quit()
