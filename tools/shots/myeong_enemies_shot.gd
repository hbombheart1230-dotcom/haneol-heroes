extends SceneTree
## 명량 적 확인 장면: 실제 main 장면에 명량 무대를 입혀 졸개 · 중간 우두머리 셋 · 우두머리를 세우고 찍는다.
## 우두머리 그림은 데이터에 아직 안 이어져 있어(타격감 세션 몫) 여기서만 구운 그림을 갈아 끼운다.
## godot --path . --resolution 720x1280 -s res://tools/shots/myeong_enemies_shot.gd -- <출력 폴더> [noryang]
## noryang을 붙이면 노량 무대·적으로.
## HH_NOLOOK=1: 바닥 색 입힘(StageLook)을 끄고 찍는다.

const SETS := {
	"myeong": {"stage": &"myeongnyang_1597", "boss": "myeongnyang_kurushima", "sheet": "myeong_kurushima",
		"trash": ["myeong_ashigaru", "myeong_skull_ninja", "myeong_dark_ninja"], "mids": ["myeong_inferno", "myeong_shadow", "myeong_ronin"]},
	"noryang": {"stage": &"noryang_1598", "boss": "noryang_shimazu", "sheet": "noryang_shimazu",
		"trash": ["noryang_ashigaru", "noryang_assassin", "noryang_gunner"], "mids": ["noryang_ironclad", "noryang_ninja", "noryang_lantern"]},
}

var _set: Dictionary = SETS["myeong"]
var _out := ""
var _main: Node
var _spawner: EnemySpawner
var _player: Player


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0]
	if args.size() > 1:
		_set = SETS[args[1]]
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings.cfg"
	await _scene(_trash, ["trash_walk", "trash_attack"], 0.45)  # 공격 예고가 뜨기 전
	await _scene(_mids, ["mids_walk", "mids_attack"], 3.4)  # 정예 출현 알림 뒤
	await _scene(_boss, ["boss_walk", "boss_attack"], 2.4)
	quit()


## 장면을 새로 열고 적을 세운 뒤 걷는 때와 붙은 뒤 두 번 찍는다.
func _scene(place: Callable, names: Array, lead: float = 0.9) -> void:
	# 2·3장은 아직 main 장면의 무대 목록에 없다: 붙이기 전에 목록에 넣고 처음부터 그 판으로 연다
	ShotStage.skip_menus(_set.stage)
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	var stages: Array[StageTheme] = []
	stages.assign(_main.get("stages"))
	var st := load("res://data/stages/%s.tres" % _set.stage) as StageTheme
	if OS.get_environment("HH_NOLOOK") != "":  # 비교: 한산에서 빌린 색 입힘 없이
		st = st.duplicate() as StageTheme
		st.look = null
	stages.append(st)
	_main.set("stages", stages)
	root.add_child(_main)
	for i in 10:
		await process_frame
	print("[myeong-shot] stage=", _main.call("run_stage_id"))
	_spawner = _main.get_node("EnemySpawner") as EnemySpawner
	_spawner.active = false
	_player = _main.get_node("Player") as Player
	_player.grant_invulnerability(999.0)
	await _wait(4.5)  # 첫 물결 알림이 지나간 뒤
	place.call()
	await _wait(lead)
	_save(names[0])
	await _wait(1.3)
	_save(names[1])
	_main.queue_free()
	await _wait(0.5)


func _data(id: String) -> EnemyData:
	return load("res://data/enemies/%s.tres" % id) as EnemyData


func _at(angle: float, dist: float) -> Vector2:
	return _player.global_position + Vector2.from_angle(angle) * dist


func _trash() -> void:
	for i in 12:
		_spawner.spawn_at(_data(_set.trash[i % 3]), _at(TAU * i / 12.0 - PI / 2.0, 300.0 + 55.0 * (i % 2)))


func _mids() -> void:
	for i in 3:
		_spawner.spawn_elite(_at(PI * (0.5 + 2.0 * i / 3.0) + PI, 230.0), _data(_set.mids[i]))


func _boss() -> void:
	var boss := _data(_set.boss).duplicate() as EnemyData
	boss.sprite_sheet = load("res://assets/sprites/%s/%s.tres" % [_set.sheet, _set.sheet]) as SpriteSheetSet
	_spawner.spawn_at(boss, _at(-PI / 2.0, 260.0))
	for i in 4:
		_spawner.spawn_at(_data(_set.trash[i % 3]), _at(PI * 0.15 + PI * 0.23 * i, 280.0))


func _wait(sec: float) -> void:
	await create_timer(sec, true, false, true).timeout


func _save(name: String) -> void:
	print("[myeong-shot] %s draws=%d prims=%d" % [name, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	var path := "%s/%s.png" % [_out, name]
	root.get_texture().get_image().save_png(path)
	print("[myeong-shot] ", path)
