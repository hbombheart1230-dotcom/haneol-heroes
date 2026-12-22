extends SceneTree
## 구루시마 필살 태풍 막이 클립 (12-22): 명량에 구루시마를 세우고 첫 큰 필살을 게임 길 그대로 시작시켜, 답 창 열림부터 WINDOW초를
## 매 STEP 프레임(60fps)마다 한 장. 영웅(무적, 평타 끔 — 사슬이 안 끊겨 창 전체가 보이게)은 갈고리가 물면 사슬 쪽으로 걷고,
## dash=1이면 둘째 돌풍 시작 0.1초 뒤 옆으로 한 번 내닫는다 (어려움에서 바람이 따라 도는 것 보이기). 태풍이 없는 가지에서 돌리면 '지금' 그림.
## godot --path . --resolution 330x587 --fixed-fps 60 -s res://tools/shots/typhoon_clip.gd -- <out> <mode 0|1|2> <dash 0|1> [영웅 id] [평타 0|1]
## 줄: TYPH t <초> phase <n> dist <영웅-사슬 px> draws <n> (매 장) · TYPH_SUM draws_avg <n> draws_max <n> shots <n> answer <열림 여부>

const WINDOW := 5.0
const STEP := 2
const SPOT := Vector2(0, 230)


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var mode := int(a[1]) if a.size() > 1 else 0
	var do_dash := a.size() > 2 and a[2] == "1"
	var hero := StringName(a[3]) if a.size() > 3 else &"yi_sun_sin"
	var keep_aa := a.size() > 4 and a[4] == "1"  # 평타 켬: 사슬을 실제로 끊는지 (세종 12-22)
	var stand := a.size() > 5 and a[5] == "stand"  # 걷지 않음: 밀려 사슬이 화면 밖이 되면 평타가 겨누는지 (세종 12-22 추정 확인)
	DirAccess.make_dir_recursive_absolute(out)
	SkillGrowthData.mode = mode
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d_%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]
	seed(5)
	var main: Node = await ShotStage.open(self, &"myeongnyang_1597", hero)
	for i in 240:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	for c in sp.get_children():
		if c is Enemy:
			c.free()
	sp.boss_data = load("res://data/enemies/myeongnyang_kurushima.tres") as EnemyData
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	var e := sp.spawn_boss()
	e.difficulty_mode = mode
	e.attack.hold(9999.0)
	for i in 150:
		await process_frame
	sp.active = false
	for c in sp.get_children():
		if c is Enemy and c != e:
			c.free()
	var aa := player.get_node_or_null("AutoAttack")
	if aa and not keep_aa:
		aa.process_mode = Node.PROCESS_MODE_DISABLED
	var at: Vector2 = e.global_position + SPOT
	var bn := main.get_node_or_null("HUD/BossBanner") as BossBanner
	for i in 420:
		if bn == null or (bn.mood <= 0.0 and bn._pulse_t >= bn.pulse_time and not bn.banner_visible()):
			break
		player.global_position = at
		await process_frame
	var bb := BossBigBeat.of(e)
	if bb == null or bb.clock == null:
		print("TYPH 큰 박자 없음")
		quit()
		return
	bb.clock.pending = true
	bb.left = 0.0
	e.attack.hold_left = 0.0
	var f := 0
	var opened := -1
	var dashed := false
	var n := 0
	var s := 0.0
	var m := 0
	while f < 60 * 14:
		await RenderingServer.frame_post_draw
		if opened < 0:
			player.global_position = at
			player.move_input = Vector2.ZERO
			if BossPilsalAnswer.answering(e):
				opened = f
		if opened >= 0:
			var t := float(f - opened) / 60.0
			if t > WINDOW or (keep_aa and not BossPilsalAnswer.answering(e) and t > 0.2):
				break
			var chain: Variant = PilsalHookAnswer.strike_point(PilsalHookAnswer.mouth(e), e.get_meta(PilsalHookAnswer.AIM), 0.05) if e.has_meta(PilsalHookAnswer.AIM) else null  # 태풍 없는 가지에서도 돌게 (사슬 칠 자리)
			var dist := -1.0
			if chain != null:
				dist = player.global_position.distance_to(chain)
				if stand:
					player.move_input = Vector2.ZERO
				elif dist > 40.0:
					player.move_input = (chain - player.global_position).normalized()
				else:
					player.move_input = Vector2.ZERO
			if (f - opened) % 6 == 0 and aa:
				var tg: Array = e.get_meta(BossPilsalAnswer.TARGETS, [])
				var ch: Node2D = tg[0] if not tg.is_empty() and is_instance_valid(tg[0]) else null
				if ch:
					var view := AimView.rect(player, (aa as AutoAttack).stats().aim_on_screen_margin)
					var pick := RangedAim.target(aa as AutoAttack, (aa as AutoAttack).enemies())
					print("TYPH_AIM t %.2f onscreen %s picked_chain %s chain_hp %d dist %.0f view %s" % [t, AimView.allows(view, ch.global_position), pick == ch, (ch as Enemy).health.current, player.global_position.distance_to(ch.global_position), view])
			if f - opened == 120 and e.has_meta(&"pilsal_hinder_view"):  # 2.0초 그림 점검 (12-22 줄이 안 보여서)
				var vv: Variant = e.get_meta(&"pilsal_hinder_view")
				if is_instance_valid(vv):
					var n2 := vv as Node2D
					print("TYPH_VIEW vis %s z %d top %s pos %s a %.2f tex %s parent %s ci %s" % [n2.is_visible_in_tree(), n2.z_index, n2.top_level, n2.global_position, float(n2.get("_a")), n2.get("_h").streak != null if n2.get("_h") else "nul", n2.get_parent().get_path(), n2.get_canvas()])
			elif f - opened == 120:
				print("TYPH_VIEW none")
			if do_dash and not dashed and t >= 2.95:
				dashed = true
				var side := player.move_input.orthogonal() if player.move_input != Vector2.ZERO else Vector2.RIGHT
				player.request_dash(side)
			var draws := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
			s += draws
			m = maxi(m, draws)
			if (f - opened) % STEP == 0:
				root.get_texture().get_image().save_png("%s/f%03d.png" % [out, n])
				print("TYPH t %.2f dist %.0f walk %.0f draws %d" % [t, dist, player.walk_velocity().length(), draws])
				n += 1
		f += 1
	var k := maxi(f - opened, 1)
	print("TYPH_SUM draws_avg %.1f draws_max %d shots %d answer %s ok %d fail %d t_end %.2f" % [s / k, m, n, opened >= 0, int(e.get_meta(BossPilsalAnswer.OK, 0)), int(e.get_meta(BossPilsalAnswer.FAIL, 0)), float(f - opened) / 60.0])
	quit()
