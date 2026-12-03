extends SceneTree
## 명량 적 확인 장면: 실제 main 장면에 명량 무대를 입혀 졸개 · 중간 우두머리 셋 · 우두머리를 세우고 찍는다.
## 우두머리 그림은 데이터에 아직 안 이어져 있어(타격감 세션 몫) 여기서만 구운 그림을 갈아 끼운다.
## godot --path . --resolution 720x1280 -s res://tools/shots/myeong_enemies_shot.gd -- <출력 폴더>

const STAGE := "res://data/stages/myeongnyang_1597.tres"
const BOSS_SHEET := "res://assets/sprites/myeong_kurushima/myeong_kurushima.tres"
const TRASH := ["myeong_ashigaru", "myeong_skull_ninja", "myeong_dark_ninja"]
const MIDS := ["myeong_inferno", "myeong_shadow", "myeong_ronin"]

var _out := ""
var _main: Node
var _spawner: EnemySpawner
var _player: Player


func _initialize() -> void:
	_run()


func _run() -> void:
	_out = OS.get_cmdline_user_args()[0]
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings.cfg"
	await _scene(_trash, ["trash_walk", "trash_attack"])
	await _scene(_mids, ["mids_walk", "mids_attack"])
	await _scene(_boss, ["boss_walk", "boss_attack"])
	quit()


## 장면을 새로 열고 적을 세운 뒤 걷는 때와 붙은 뒤 두 번 찍는다.
func _scene(place: Callable, names: Array) -> void:
	_main = await ShotStage.open(self)
	StageApply.stage(_main, load(STAGE) as StageTheme)
	_spawner = _main.get_node("EnemySpawner") as EnemySpawner
	_spawner.active = false
	_player = _main.get_node("Player") as Player
	_player.grant_invulnerability(999.0)
	await _wait(3.2)
	place.call()
	await _wait(0.9)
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
		_spawner.spawn_at(_data(TRASH[i % 3]), _at(TAU * i / 12.0 - PI / 2.0, 250.0 + 45.0 * (i % 2)))


func _mids() -> void:
	for i in 3:
		_spawner.spawn_elite(_at(TAU * i / 3.0 - PI / 2.0, 260.0), _data(MIDS[i]))


func _boss() -> void:
	var boss := _data("myeongnyang_kurushima").duplicate() as EnemyData
	boss.sprite_sheet = load(BOSS_SHEET) as SpriteSheetSet
	_spawner.spawn_at(boss, _at(-PI / 2.0, 260.0))
	for i in 4:
		_spawner.spawn_at(_data(TRASH[i % 3]), _at(PI * 0.15 + PI * 0.23 * i, 280.0))


func _wait(sec: float) -> void:
	await create_timer(sec, true, false, true).timeout


func _save(name: String) -> void:
	var path := "%s/%s.png" % [_out, name]
	root.get_texture().get_image().save_png(path)
	print("[myeong-shot] ", path)
