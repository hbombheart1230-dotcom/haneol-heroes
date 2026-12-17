extends SceneTree
## 대장 기술 효과 대비 재기 (12-16 "적장 스킬 이펙트 너무 안보여", boss_fx_board.gd에서): 기술마다 예고 직전 맨 바닥 한 장(m<n>_base),
## 예고 가운데 한 장(m<n>_w), 친 뒤 TIMES마다 한 장. 영웅·화면 글(CanvasLayer)은 숨긴다 — 바뀐 화소 = 대장 몸 움직임 + 효과.
## (아래는 원래 도구 설명) 그 무대에 대장을 세우고 영웅(무적, 멈춤)을
## 앞에 둔 채 이름난 기술(+큰 박자)을 한 번씩 시켜, 친 순간부터 TIMES초마다 한 장씩 찍고 친 뒤 1.8초 동안 그리기 호출·도형 수를 잰다.
## 난이도 mode (0 보통 · 1 어려움 · 2 지옥): 효과 등급(SkillGrowthData.mode → BossFxFrame.tier)과, 어려움·지옥이면 그 판의 뽑기 기술.
## godot --path . --resolution 540x960 --fixed-fps 60 -s res://tools/shots/boss_fx_board.gd -- <out> <무대 id> <대장 .tres> [mode] [fx 경로]
## 결과: <out>/m<n>.png (n = 기술 차례·TIMES 차례: m<기술>_<칸>), moves.txt (기술 이름), 줄: BOSSFX <기술> draws_avg <n> draws_max <n> ...
## fx 경로를 주면 그 벌(EnemyFxSet)을 걸어 찍는다 (전후 비교: 옛 벌을 임시 경로에 두고).

const TIMES := [0.05, 0.2, 0.4, 0.7, 1.0]
const COST_FRAMES := 108
const MAX_MOVES := 5
## 영웅 자리 (우두머리 기준): 대부분 기술이 닿는 앞.
const SPOT := Vector2(0, 200)


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var stage := StringName(a[1])
	var boss_path: String = a[2]
	var mode := int(a[3]) if a.size() > 3 else 0
	DirAccess.make_dir_recursive_absolute(out)
	SkillGrowthData.mode = mode
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d_%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]  # 처음 보는 이름: 같은 번호로 남은 옛 설정이 무대·영웅을 덮지 않게 (12-15)
	seed(5)
	var main: Node = await ShotStage.open(self, stage, &"yi_sun_sin")
	for i in 240:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	for c in sp.get_children():
		if c is Enemy:
			c.free()
	var d := load(boss_path) as EnemyData
	if a.size() > 4:
		d.attack_fx = load(a[4]) as EnemyFxSet
	if mode > 0:  # 그 난이도 판의 뽑기 기술·간판 기술 단계 (stage_apply와 같은 길)
		d = BossLevels.apply(BossDraw.apply(d, 7, -1, mode, mode), mode)
	sp.boss_data = d
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	var e := sp.spawn_boss()
	e.attack.hold(9999.0)
	for i in 150:
		await process_frame
	sp.active = false  # 부하 없이 (같은 장면 짝)
	for c in sp.get_children():
		if c is Enemy and c != e:
			c.free()
	player.set_physics_process(false)
	var aa := player.get_node_or_null("AutoAttack")
	if aa:
		aa.process_mode = Node.PROCESS_MODE_DISABLED  # 영웅 평타 그림이 섞이지 않게 (와키 그림만)
	player.visible = false
	for n in main.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false
	FxLayer.numbers_hidden = true
	var at: Vector2 = e.global_position + SPOT
	var idle: Array = []
	for i in 60:
		player.global_position = at
		await RenderingServer.frame_post_draw
		idle.append(_calls())
	_print("idle", idle)
	var moves := _moves(e, d)
	var names := PackedStringArray()
	for m in moves:
		names.append(m[0])
	var fl := FileAccess.open(out.path_join("moves.txt"), FileAccess.WRITE)
	fl.store_string("\n".join(names))
	fl.close()
	var mi := -1
	for m in moves:
		mi += 1
		if m[1] == null:
			print("SKIP ", m[0])
			continue
		for i in 60:
			player.global_position = at
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/m%d_base.png" % [out, mi])
		AttackSwap.to(e.attack, m[1])
		e.attack.hold_left = 0.0
		e.attack.state = EnemyAttack.State.READY
		e.attack.begin_windup(e.global_position, player)
		EnemyActions.on_windup(e)
		var cap := int((m[1] as EnemyAttackData).windup * 60.0) + 240
		var half := int((m[1] as EnemyAttackData).windup * 30.0)
		var wf := 0
		while e.attack.state == EnemyAttack.State.WINDUP and cap > 0:
			cap -= 1
			wf += 1
			if wf == maxi(half, 1):
				await RenderingServer.frame_post_draw
				await _pair("%s/m%d_w" % [out, mi])
			player.global_position = at
			await process_frame
		var rows: Array = []
		var shot := 0
		for f in COST_FRAMES:
			player.global_position = at
			await RenderingServer.frame_post_draw
			rows.append(_calls())
			if shot < TIMES.size() and f >= int(round(float(TIMES[shot]) * 60.0)):
				await _pair("%s/m%d_%d" % [out, mi, shot])
				shot += 1
		_print(m[0], rows)
		e.attack.hold(9999.0)
		for i in 90:
			player.global_position = at
			await process_frame
		e.global_position = at - SPOT  # 갈고리·돌진으로 밀린 자리 되돌림
	quit()


## 같은 순간 두 장: 그대로(<p>.png)와 효과 층만 끈 것(<p>_nofx.png). 멈춘 채 한 번 더 그려 카메라·몸이 같다 → 두 장 차이 = 효과 화소.
## 끄는 것: Feedback.fx (영웅·적 기술 그림 층 전부), 필살 하늘, 그림 탄·바닥 웅덩이(SkillArtLayer.lowers).
func _pair(p: String) -> void:
	root.get_texture().get_image().save_png(p + ".png")
	paused = true
	var hid: Array[CanvasItem] = []
	var fb := Feedback.instance
	if fb and fb.fx and fb.fx.visible:
		hid.append(fb.fx)
	for n in root.find_children("*", "", true, false):
		if n is CanvasItem and (n as CanvasItem).visible and (SkillArtLayer.lowers(n) or (n.get_script() != null and String(n.get_script().get_global_name()) == "BossPilsalSky")):
			hid.append(n)
	for n in hid:
		n.visible = false
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(p + "_nofx.png")
	for n in hid:
		n.visible = true
	paused = false


## 이름난 기술 (같은 이름은 한 번) + 큰 박자 — 앞에서 MAX_MOVES개.
func _moves(e: Enemy, d: EnemyData) -> Array:
	var out: Array = []
	var seen := {}
	for p: EnemyAttackData in e.attack.patterns:
		if p == null:
			continue
		var n := p.move_name if p.move_name != "" else String(p.resource_name)
		if n == "" or seen.has(n):
			continue
		seen[n] = true
		out.append([n, p])
	if d.boss_feel and d.boss_feel.big_beat and d.boss_feel.big_beat.attack:
		out.append([d.boss_feel.big_beat.label if d.boss_feel.big_beat.label != "" else "큰 박자", d.boss_feel.big_beat.attack])
	return out.slice(0, MAX_MOVES)


func _calls() -> Vector2:
	return Vector2(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))


func _print(tag: String, rows: Array) -> void:
	var s := 0.0
	var m := 0.0
	var p := 0.0
	for r: Vector2 in rows:
		s += r.x
		m = maxf(m, r.x)
		p += r.y
	var n := maxf(rows.size(), 1.0)
	print("BOSSFX %s draws_avg %.1f draws_max %d prims_avg %.0f frames %d" % [tag, s / n, int(m), p / n, rows.size()])
