extends SceneTree
## 명량 구루시마 기술이 뱃전(갑판) 위에서 보이나 (12-14 사용자 "영웅이 갑판 위에 올라가면 기술이 안 보임"): 같은 장면 짝.
## 명량 무대에 구루시마를 세우고 영웅(무적, 멈춤)을 갑판 위(deck) / 갑판 아래 바닥(floor)에 두고 기술 넷을 한 번씩 —
## 예고 한가운데(w) 한 장, 친 직후(s) 한 장.
## godot --path . --resolution 540x960 -s res://tools/shots/kurushima_deck_shot.gd -- <out 폴더> <deck|floor> [nodeck]
## 결과: <out>/<자리>_<기술>_<w|s>_<new|old>.png (기술: cone · cannon · hook · beat)
## 같은 프레임 짝: 멈춘 채로 지금 층(new, 무대 바닥 층)을 찍고, 뱃전을 예전 자리(우두머리 몸 뒤, old)로 옮겨 한 장 더.

const BOSS := "res://data/enemies/myeongnyang_kurushima.tres"
## 영웅 자리 (우두머리 기준): 갑판 위 = 뱃전 그림 안 (몸 옆), 바닥 = 뱃전 그림 아래 바깥.
const SPOTS := {"deck": Vector2(250, 120), "floor": Vector2(250, 520)}


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0] if a.size() > 0 else "user://kuru_deck"
	var spot: String = a[1] if a.size() > 1 else "deck"
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(5)
	var main: Node = await ShotStage.open(self, &"myeongnyang_1597", &"yi_sun_sin")
	for i in 240:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	for c in sp.get_children():
		if c is Enemy:
			c.free()
	var d := load(BOSS) as EnemyData
	sp.boss_data = d
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	var e := sp.spawn_boss()
	e.attack.hold(9999.0)
	for i in 150:
		await process_frame
	sp.active = false  # 부하 부르기 없이 (같은 장면 짝)
	for c in sp.get_children():
		if c is Enemy and c != e:
			c.free()
	player.set_physics_process(false)
	if a.size() > 2 and a[2] == "nodeck":  # 진단: 뱃전 그림을 숨기면 예고가 보이나
		_deck(e).visible = false
	var at: Vector2 = e.global_position + SPOTS[spot]
	var list := {}
	for p: EnemyAttackData in e.attack.patterns:
		list[String(p.resource_name) if p.resource_name != "" else p.move_name] = p
	var moves := [["cone", _find(e, EnemyAttackData.Kind.CONE)], ["cannon", list.get("cannon")],
		["hook", list.get("hook")], ["beat", d.boss_feel.big_beat.attack if d.boss_feel and d.boss_feel.big_beat else null]]
	for m in moves:
		if m[1] == null:
			print("SKIP ", m[0])
			continue
		for i in 40:
			player.global_position = at
			await process_frame
		AttackSwap.to(e.attack, m[1])
		e.attack.hold_left = 0.0
		e.attack.state = EnemyAttack.State.READY
		e.attack.begin_windup(e.global_position, player)
		EnemyActions.on_windup(e)  # 표시(BossMark)·예고 꾸밈 — enemy.gd가 READY→WINDUP에서 부르는 길 그대로
		var half := int((m[1] as EnemyAttackData).windup * 60.0 * 0.6)
		for i in half:
			player.global_position = at
			await process_frame
		await _pair(e, "%s/%s_%s_w" % [out, spot, m[0]])
		var cap := int((m[1] as EnemyAttackData).windup * 60.0) + 240
		while e.attack.state == EnemyAttack.State.WINDUP and cap > 0:
			cap -= 1
			player.global_position = at
			await process_frame
		print("STATE ", m[0], " ", e.attack.state, " cap ", cap)
		for i in 4:
			await process_frame
		await _pair(e, "%s/%s_%s_s" % [out, spot, m[0]])
		for i in 90:
			player.global_position = at
			await process_frame
		e.attack.hold(9999.0)
	quit()


func _find(e: Enemy, k: int) -> EnemyAttackData:
	for p: EnemyAttackData in e.attack.patterns:
		if p.kind == k:
			return p
	return null


## 지금 층 한 장 → 뱃전을 우두머리 몸 뒤로 (예전) 한 장 → 되돌림. 그동안 멈춤.
func _pair(e: Enemy, base: String) -> void:
	paused = true
	await _shot(base + "_new.png")
	var deck := _deck(e)
	if deck and deck.on_floor:
		var arena := deck.get_parent()
		var idx := deck.get_index()
		arena.remove_child(deck)
		deck.show_behind_parent = true
		e.add_child(deck)
		e.move_child(deck, 0)
		deck.position = deck.position - e.global_position + (arena as Node2D).global_position
		await process_frame
		await _shot(base + "_old.png")
		e.remove_child(deck)
		deck.show_behind_parent = false
		arena.add_child(deck)
		arena.move_child(deck, idx)
		deck.position = deck.position + e.global_position - (arena as Node2D).global_position
	paused = false


func _deck(e: Enemy) -> GiantDeck:
	var arena := e.get_parent().get_parent().get_node_or_null(^"Arena")
	for c in arena.get_children() if arena else []:
		if c is GiantDeck:
			return c
	return e.get_node_or_null(^"GiantDeck") as GiantDeck


func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
	print("SHOT ", path)
