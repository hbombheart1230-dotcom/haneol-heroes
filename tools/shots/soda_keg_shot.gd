extends SceneTree
## 소다 통 사진 (사용자 12-23 "통은 도는 건데 짊어지는 게 아니고"): 광폭 전 앞·뒷모습 → 광폭의 외침 순간 → 광폭 뒤 (도는 통 여러 자리) → 뒤 뒷모습.
## 등짐 통·끈이 남지 않았나, 광폭부터 통이 도나를 본다. 영웅은 무적·제자리, 대장 공격은 붙잡아 둔다.
## godot --path . --resolution 720x1280 -s res://tools/shots/soda_keg_shot.gd -- <out 폴더> [간격 px]

var _e: Enemy
var _p: Player
var _gap := 300.0
var _out := ""


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	_out = a[0]
	_gap = float(a[1]) if a.size() > 1 else 300.0
	DirAccess.make_dir_recursive_absolute(_out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(5)
	var main: Node = await ShotStage.open(self, &"tsushima_1419", &"sejong")
	for i in 240:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	_p = main.get_node("Player") as Player
	_p.grant_invulnerability(9999.0)
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	_e = sp.spawn_boss()
	for c in sp.breather.get_connections():  # 단계 문턱에서 강화 고르기 화면이 뜨지 않게 (캡처만)
		sp.breather.disconnect(c["callable"])
	await _hold(200, 1.0)  # 이름 띠가 지나갈 때까지
	await _snap("01_before_front")
	await _hold(50, -1.0)  # 대장이 영웅 아래: 등이 보인다
	await _snap("02_before_back")
	await _hold(30, 1.0)
	_e.health.current = int(_e.health.max * 0.1)
	_e.health.damage(1)
	print("[soda-keg] frenzy %s blast %s art %s data %s sim_clock %s" % [BossFrenzy.on(_e), FuseBlast.of(_e) != null,
		_e.has_meta(FuseArt.META), FuseBlast.data_of(_e) != null, GameTime.clock.is_valid()])
	for i in 900:  # 광폭의 외침이 실제로 시작될 때까지 (필살·예고 중이면 미뤄진다)
		if FuseBlast.of(_e) != null:
			break
		await _hold(1, 1.0)
	await _hold(10, 1.0)
	await _snap("03_roar")
	await _hold(260, 1.0)  # 외침·무적이 지나고
	for i in 4:
		await _snap("04_after_%d" % i)
		await _hold(22, 1.0)
	await _hold(50, -1.0)
	await _snap("05_after_back")
	var art := MetaRef.live(_e, FuseArt.META) as FuseArt
	var fb := FuseBlast.of(_e)
	print("[soda-keg] end blast %s lit %s paused %s art %s bones %s keg_at %s sprite %s" % [fb != null, fb.state().lit if fb else "-", fb.paused() if fb else "-",
		art != null, art.bones.ids if art else "-", art.keg_at if art else "-", _e.sprite.visible])
	quit()


## n장 동안 자리를 붙잡는다 (side 1 = 대장이 영웅 위: 앞모습, -1 = 아래: 뒷모습).
func _hold(n: int, side: float) -> void:
	for i in n:
		await process_frame
		if not is_instance_valid(_e):
			return
		if _e.attack:
			_e.attack.hold_left = 9.0
		_p.global_position = Vector2(0, _gap * 0.5 * side)
		_e.global_position = Vector2(0, -_gap * 0.5 * side)


func _snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [_out, name])
