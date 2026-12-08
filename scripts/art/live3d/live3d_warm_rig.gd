extends Node
## 3D 적 첫 그리기 예열 (우두머리 등장 끊김 12-08): 등장 때 처음 하던 일 — 자기 3D 세계·화면(SubViewport) 첫 그리기,
## 동작 트리 첫 갱신 — 을 판 시작(무대 제목 띠 동안)에 한 번 치른다. 모델 읽기(ZonePreload)와 동작 묶음(Live3DPrebuild)이
## 끝난 뒤에만 만든다 (기다리느라 프레임을 막지 않는다). 화면에 보이지 않는 리그를 FRAMES프레임 그리고 지운다.
## PC 창 모드 첫 붙이기: 구운 그림보다 +30ms → 이것으로 둘째 붙이기 수준. 3D를 끈 엔진에서는 만들지 않는다 (EnemySprite3D가 경로로).

const Library := preload("res://scripts/art/live3d/live3d_library.gd")
const RIG_SCRIPT := "res://scripts/art/live3d/live3d_rig.gd"
const FRAMES := 3
## 이만큼 기다려도 안 끝나면 그만 (첫 등장 때 하던 대로 둔다).
const GIVE_UP_SEC := 30.0

## [[Live3DHeroData, durations], ...] — 모델마다 하나.
var jobs: Array = []
var _rig: Node = null
var _left: int = 0
var _waited: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # 무대 제목 띠 동안 멈춤이어도


func _process(delta: float) -> void:
	if _rig:
		_left -= 1
		if _left <= 0:
			_rig.queue_free()
			_rig = null
		return
	if jobs.is_empty():
		queue_free()
		return
	_waited += delta
	var d: Live3DHeroData = jobs[0][0]
	if not ready_to_build(d) and _waited < GIVE_UP_SEC:
		return
	var j: Array = jobs.pop_front()
	_waited = 0.0
	if not Library.has_built(d):  # 기다리다 그만둠: 등장 때 하던 대로
		return
	var rs := load(RIG_SCRIPT) as GDScript
	var model: Node3D = rs.call("load_model", d.model_path)
	if model == null:
		return
	_rig = rs.new()
	_rig.name = "Live3DWarm"
	add_child(_rig)
	_rig.setup(d, j[1], model)
	_left = FRAMES


## 모델을 다 읽었고(뒤에서) 동작 묶음도 다 만들어졌나.
static func ready_to_build(d: Live3DHeroData) -> bool:
	var loaded := ResourceLoader.has_cached(d.model_path) \
		or ResourceLoader.load_threaded_get_status(d.model_path) == ResourceLoader.THREAD_LOAD_LOADED
	return loaded and Library.has_built(d)
