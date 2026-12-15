extends SceneTree
## [로컬 값 고르기 전용, 커밋 안 함] 구역마다 적 없는 바닥 한 장. 원래 설명 — 적 '읽힘' 점검: 전장마다 실제 main에서 둘째 구역의 물결(무리 싸움)과 셋째 구역의 우두머리를 돌려 몇 장씩 찍는다.
## 같은 순간의 적 없는 화면(<이름>_bg.png)도 같이 찍어 적과 바닥의 대비를 잴 수 있게 한다.
## godot --path . --resolution 720x1280 -s res://tools/shots/read_audit_shot.gd -- <출력 폴더> <전장:영웅> ...

const CROWD_WAVE := 3  # 둘째 구역의 둘째 물결 (0부터)
const CROWD_ZONE := 1
const BOSS_ZONE := 2
const CROWD_AT := [4.0, 6.0, 8.0, 10.5]

var _out := ""
var _main: Node
var _spawner: EnemySpawner
var _player: Player


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0]
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings.cfg"
	for i in range(1, args.size()):
		var pair := args[i].split(":")
		for z in 3:
			await _open(StringName(pair[0]), StringName(pair[1]), z)
			for n in get_nodes_in_group(Enemy.GROUP):
				(n as CanvasItem).visible = false
			await _wait(0.3)
			var img := root.get_texture().get_image()
			img.resize(img.get_width() / 2, img.get_height() / 2, Image.INTERPOLATE_BILINEAR)
			img.save_png("%s/%s_z%d.png" % [_out, pair[0], z])
			_main.queue_free()
			await _wait(0.4)
	quit()


func _open(stage: StringName, hero: StringName, zone: int) -> void:
	ShotStage.skip_menus(stage, hero)
	GameSettings.hero_stages = {hero: stage}
	GameSettings.save_settings()
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	var stages: Array[StageTheme] = []  # 2·3장은 아직 main 장면의 전장 목록에 없다: 붙이기 전에 넣는다
	stages.assign(_main.get("stages"))
	if HeroRoute.index_of(stages, stage) < 0:
		stages.append(load("res://data/stages/%s.tres" % stage) as StageTheme)
		_main.set("stages", stages)
	root.add_child(_main)
	for i in 10:
		await process_frame
	_spawner = _main.get_node("EnemySpawner") as EnemySpawner
	_spawner.active = false
	_player = _main.get_node("Player") as Player
	_player.grant_invulnerability(999.0)
	await _wait(1.0)
	var hop := _main.find_children("*", "Node", false, false).filter(func(n: Node) -> bool: return n is ZoneHop).front() as ZoneHop
	var shown := String(_main.call("run_stage_id"))
	if hop and hop.plan.active():
		hop.plan.current = zone
		hop._apply(hop.plan.zone(), true)
		_player.global_position = hop.plan.zone().entry.lerp(_centre(hop.plan.zone()), 0.65)
		var cam := _player.get_node_or_null("Camera2D") as Camera2D
		if cam:
			cam.reset_smoothing()
	print("[read] stage=%s hero=%s zone=%d" % [shown, hero, zone])
	await _wait(0.5)


func _centre(z: ZoneData) -> Vector2:
	var sum := Vector2.ZERO
	for p in z.walk_area:
		sum += p
	return sum / z.walk_area.size() if z.walk_area.size() >= 3 else z.entry




func _wait(sec: float) -> void:
	await create_timer(sec, true, false, true).timeout
