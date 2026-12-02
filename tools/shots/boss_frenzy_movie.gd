extends SceneTree
## 우두머리 광폭 영상 (소리 포함, 사용자 시험판 11 "광폭 하나도 안 보여"): boss_frenzy_gif.gd와 같은 장면을 프레임 수로 굴린다
## (--write-movie는 고정 프레임이라 실제 시간으로 기다리면 길이가 틀어진다). 끝나면 quit.
## godot --path . --resolution 720x1280 --write-movie <out.avi> --fixed-fps 60 -s res://tools/shots/boss_frenzy_movie.gd -- [무대 id] [간격 px]


func _initialize() -> void:
	_run()


func _frames(n: int, each: Callable = Callable()) -> void:
	for i in n:
		await process_frame
		if each.is_valid():
			each.call()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(5)
	var main: Node = await ShotStage.open(self, StringName(a[0] if a.size() > 0 else "hansan_1592"), &"yi_sun_sin")
	var gap := float(a[1]) if a.size() > 1 else 260.0
	await _frames(120)
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	var e := sp.spawn_boss()
	var home := Vector2(0, -gap * 0.5)
	var hold := func() -> void:
		if is_instance_valid(e):
			e.global_position = home
		player.global_position = Vector2(0, gap * 0.5)
	e.global_position = home
	await _frames(150, func() -> void:
		hold.call()
		if is_instance_valid(e) and e.attack:
			e.attack.hold_left = 9.0)
	for c in sp.breather.get_connections():  # 단계 문턱에서 강화 고르기 화면이 뜨지 않게 (영상만)
		sp.breather.disconnect(c["callable"])
	e.health.current = int(e.health.max * 0.34)
	e.health.damage(int(e.health.max * 0.02))  # 마지막 단계로
	await _frames(150, hold)
	var f := BossFrenzy.data_of(e)
	e.health.current = int(e.health.max * ((f.hp_frac if f else 0.25) + 0.02))
	e.health.damage(int(e.health.max * 0.03))  # 문턱 아래로: 광폭 (외침·포효·채우기)
	if e.attack:
		e.attack.hold_left = 0.0
	await _frames(330, hold)  # 약 5.5초
	quit()
