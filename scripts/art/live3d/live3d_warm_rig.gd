extends Node
## 3D 적 첫 등장 예열 (우두머리 등장 끊김, S20 72ms 12-08). 등장 프레임에 처음 하던 일을 판 시작(무대 제목 띠 동안)에 나눠 치른다:
##   1) 동작 묶음 (Live3DLibrary.step): 동작 하나씩 프레임마다 — 한꺼번에면 PC 50~68ms
##   2) 자기 3D 세계·화면(SubViewport) 첫 그리기, 동작 트리 첫 갱신: 보이지 않는 리그를 FRAMES프레임 그리고 지움
## 모델 뒤 읽기(ZonePreload)가 끝난 뒤에만 시작한다 (기다리느라 프레임을 막지 않는다). 주 스레드만 쓴다
## (일꾼 스레드는 기다리지 않은 일 때문에 종료 때 엔진이 멈춤). 3D를 끈 엔진에서는 만들지 않는다 (EnemySprite3D가 경로로).

const Library := preload("res://scripts/art/live3d/live3d_library.gd")
const RIG_SCRIPT := "res://scripts/art/live3d/live3d_rig.gd"
const FRAMES := 3
## 프레임마다 만들 동작 수.
const CLIPS_PER_FRAME := 1
## 이만큼 기다려도 모델을 못 읽으면 그 모델은 그만 (첫 등장 때 하던 대로 둔다).
const GIVE_UP_SEC := 30.0

## [[Live3DHeroData, durations], ...] — 모델마다 하나.
var jobs: Array = []
var _model: Node3D = null
var _rig: Node = null
var _left: int = 0
var _waited: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # 무대 제목 띠 동안 멈춤이어도


func _process(delta: float) -> void:
	if _rig:  # 2) 그리는 중
		_left -= 1
		if _left <= 0:
			_rig.queue_free()
			_rig = null
			jobs.pop_front()
		return
	if jobs.is_empty():
		queue_free()
		return
	var d: Live3DHeroData = jobs[0][0]
	if _model == null:
		if not model_loaded(d.model_path):
			_waited += delta
			if _waited >= GIVE_UP_SEC:
				jobs.pop_front()
				_waited = 0.0
			return
		_waited = 0.0
		_model = (load(RIG_SCRIPT) as GDScript).call("load_model", d.model_path)
		if _model == null:
			jobs.pop_front()
			return
	if not Library.step(d, _model, jobs[0][1], CLIPS_PER_FRAME):  # 1) 동작 묶음
		return
	_rig = (load(RIG_SCRIPT) as GDScript).new()
	_rig.name = "Live3DWarm"
	add_child(_rig)
	_rig.setup(d, jobs[0][1], _model)
	_model = null  # 리그가 가졌다 (리그와 함께 지워진다)
	_left = FRAMES


func _exit_tree() -> void:
	if _model and not _model.is_inside_tree():
		_model.free()  # 묶음 만드는 중 판이 끝남
		_model = null


## 모델을 다 읽었나 (뒤에서 읽기 끝, 또는 이미 캐시에).
static func model_loaded(path: String) -> bool:
	return ResourceLoader.has_cached(path) \
		or ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_LOADED
