extends RefCounted
## 3D 적 동작 묶음 미리 만들기 (우두머리 등장 끊김 12-08): 모델은 판 시작에 뒤에서 읽었지만 동작 묶음
## (Live3DLibrary: 동작 16개 자르기·늘이기)은 첫 등장 프레임에 만들어 S20에서 그 한 프레임이 72ms였다 (PC 68ms).
## 판 시작(EnemySprite3D.warm)에 일꾼 스레드에서 모델을 따로 하나 만들어 묶음만 만들고 버린다. 트리에 넣지 않는 노드라 스레드에서 괜찮다.
## 3D 클래스를 쓰므로 EnemySprite3D는 경로로만 부른다 (3D를 끈 엔진).

const Library := preload("res://scripts/art/live3d/live3d_library.gd")

static var _tasks: Array[int] = []


## jobs: [[Live3DHeroData, durations 사전], ...]. 이미 만들어 둔 것은 건너뛴다.
static func start(jobs: Array) -> void:
	finish()
	for j in jobs:
		var d: Live3DHeroData = j[0]
		if Library.has_built(d):
			continue
		_tasks.append(WorkerThreadPool.add_task(_build.bind(d, j[1]), false, "live3d prebuild"))


## 남은 일을 끝까지 기다린다 (다음 판 시작·시험 정리). 판 시작이라 기다려도 싸움 중 멈칫은 아니다.
static func finish() -> void:
	for t in _tasks:
		WorkerThreadPool.wait_for_task_completion(t)
	_tasks.clear()


static func _build(d: Live3DHeroData, durations: Dictionary) -> void:
	var ps := load(d.model_path) as PackedScene
	var model := ps.instantiate() if ps and ps.can_instantiate() else null
	if model == null:
		return
	Library.get_or_build(d, model, durations)
	model.free()
