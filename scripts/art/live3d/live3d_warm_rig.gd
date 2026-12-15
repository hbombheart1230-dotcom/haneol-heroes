extends Node
## 3D 적 첫 등장 예열 (우두머리 등장 끊김, S20 72ms 12-08). 등장 프레임에 처음 하던 일을 판 시작(무대 제목 띠 동안)에 나눠 치른다:
##   1) 동작 묶음 (Live3DLibrary.step): 동작 하나씩 프레임마다 — 한꺼번에면 PC 50~68ms
##   2) 자기 3D 세계·화면(SubViewport) 첫 그리기, 동작 트리 첫 갱신: 보이지 않는 리그를 FRAMES프레임 그린다
##   3) 그 리그를 지우지 않고 숨겨(park: 그리기·동작 트리·처리 끔) 설정마다 하나 둔다 → 등장 때 take로 그대로 씀.
##      S20: 1)·2)만으로는 첫 등장 72ms가 남음 (리그 만들기 자체, 12-08).
##   4) 설정마다 jobs의 셋째 값(없으면 1)만큼 만든다 (일반 정예 2: 같은 정예가 둘 함께 나와도).
##   5) 쓰러진 적의 리그는 지우지 않고 다시 숨겨 둔다 (give_back, 설정마다 KEEP까지): 같은 정예가 물결 내내 거듭 나와도
##      판 중간에 새로 만들지 않는다 (S20 12-15: 노량·명량 3D 정예 등장 프레임 170~315ms, 4군 0).
## 모델 뒤 읽기(ZonePreload)가 끝난 뒤에만 시작한다 (기다리느라 프레임을 막지 않는다). 주 스레드만 쓴다
## (일꾼 스레드는 기다리지 않은 일 때문에 종료 때 엔진이 멈춤). 3D를 끈 엔진에서는 만들지 않는다 (EnemySprite3D가 경로로).

const Library := preload("res://scripts/art/live3d/live3d_library.gd")
const RIG_SCRIPT := "res://scripts/art/live3d/live3d_rig.gd"
const FRAMES := 3
## 프레임마다 만들 동작 수.
const CLIPS_PER_FRAME := 1
## 설정마다 숨겨 둘 리그 최대 수 (쓰러진 적에게서 돌려받는 것 포함).
const KEEP := 3
## 이만큼 기다려도 모델을 못 읽으면 그 모델은 그만 (첫 등장 때 하던 대로 둔다).
const GIVE_UP_SEC := 30.0

## [[Live3DHeroData, durations, (만들 수)], ...] — 설정마다 하나.
var jobs: Array = []
## 숨겨 둔 리그: key(설정 경로 + 화면 배율) → [리그, ...] (이 노드의 자식). 판마다 새 예열 노드가 이전 것을 지운다.
static var _pool: Dictionary = {}
static var _current: Node = null
var _model: Node3D = null
## 묶음 만드는 동안 모델을 둘 곳 (숨김·처리 끔): 모델을 트리 밖에 쥐면 판을 바로 내린 시험에 고아 노드 4개로 잡혔다 (18.8).
var _hold: Node3D = null
var _rig: Node = null
var _left: int = 0
var _waited: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # 무대 제목 띠 동안 멈춤이어도
	if _current and is_instance_valid(_current) and _current != self:
		_current.queue_free()  # 지난 판의 숨긴 리그들
	_current = self


## 그 설정의 숨긴 리그를 꺼내 숨김을 푼다 (없으면 null → 부르는 쪽이 새로 만든다). 부모에서 떼어 준다.
static func take(d: Live3DHeroData) -> Node:
	var list: Array = _pool.get(key(d), [])
	while not list.is_empty():
		var r = list.pop_back()
		if not is_instance_valid(r) or r.is_queued_for_deletion():
			continue
		r.get_parent().remove_child(r)
		r.unpark()
		return r
	return null


## 쓰러져 지워지는 적에게서 뗀 리그를 받는다 (EnemySprite3D, 부모에서 뗀 채로): 이번 판 예열 노드가 살아 있고
## 그 설정 몫이 KEEP 아래면 처음대로 돌려 숨겨 두고, 아니면 바로 지운다 (트리 밖이라 free). 둘 곳에 두었으면 true.
static func give_back(r: Node) -> bool:
	var home := _current
	if home == null or not is_instance_valid(home) or not home.is_inside_tree() or home.is_queued_for_deletion() \
			or r.data == null or count(r.data) >= KEEP:
		r.free()
		return false
	r.reset_for_reuse()
	home.add_child(r)
	_list(key(r.data)).append(r)
	return true


## 그 설정의 숨긴 리그 수 (시험용).
static func count(d: Live3DHeroData) -> int:
	return count_key(key(d))


static func count_key(k: String) -> int:
	return (_pool.get(k, []) as Array).filter(func(r) -> bool: return is_instance_valid(r)).size()


static func _list(k: String) -> Array:
	if not _pool.has(k):
		_pool[k] = []
	return _pool[k]


## 지난 판의 예열 노드(숨긴 리그 포함)를 지운다 (3D 우두머리가 없는 판·3D 끔에서도 남지 않게).
static func clear_current() -> void:
	if _current and is_instance_valid(_current):
		_current.queue_free()
	_current = null
	_pool.clear()


## 숨긴 리그 열쇠: 설정 경로 + 화면 배율 (고해상 스위치가 바뀐 뒤 다른 크기로 만든 리그를 꺼내지 않게, 클라우드 검토 12-13).
static func key(d: Live3DHeroData) -> String:
	return "%s@%s" % [String(d.get_meta(&"live3d_src", d.resource_path)), d.render_scale]  # 고해상 사본은 원본 경로 (EnemySprite3D.SRC)


## 숨긴 리그가 하나라도 있는 열쇠들 (시험용).
static func pooled() -> Array:
	return _pool.keys().filter(func(k: String) -> bool: return count_key(k) > 0)


func _process(delta: float) -> void:
	if _rig:  # 2) 그리는 중
		_left -= 1
		if _left <= 0:
			var d0: Live3DHeroData = jobs[0][0]
			_rig.park()
			_list(key(d0)).append(_rig)
			_rig = null
			if count(d0) >= mini(int(jobs[0][2]) if jobs[0].size() > 2 else 1, KEEP):
				jobs.pop_front()  # 아니면 같은 설정을 하나 더 (동작 묶음은 만들어 두어 바로 리그로)
		return
	if jobs.is_empty():
		set_process(false)  # 숨긴 리그를 쥔 채 판 내내 남는다 (처리 0)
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
		_holder().add_child(_model)  # 판이 끝나면 이 노드와 함께 지워진다
	if not Library.step(d, _model, jobs[0][1], CLIPS_PER_FRAME):  # 1) 동작 묶음
		return
	_hold.remove_child(_model)  # 리그가 자기 화면 세계로 가져간다
	_rig = (load(RIG_SCRIPT) as GDScript).new()
	_rig.name = "Live3DWarm"
	add_child(_rig)
	_rig.setup(d, jobs[0][1], _model)
	_model = null  # 리그가 가졌다 (리그와 함께 지워진다)
	_left = FRAMES


func _exit_tree() -> void:
	for k in _pool.keys():  # 이 노드가 쥔 숨긴 리그는 함께 지워진다
		(_pool[k] as Array).assign((_pool[k] as Array).filter(func(r) -> bool: return is_instance_valid(r) and r.get_parent() != self))
		if (_pool[k] as Array).is_empty():
			_pool.erase(k)
	if _current == self:
		_current = null


## 모델 둘 곳: 숨긴 3D 노드 (부모 화면 세계에 그려지지 않고, 처리 끔이라 모델의 동작 재생기도 멈춤).
func _holder() -> Node3D:
	if _hold == null:
		_hold = Node3D.new()
		_hold.name = "ModelHold"
		_hold.visible = false
		_hold.process_mode = Node.PROCESS_MODE_DISABLED
		add_child(_hold)
	return _hold


## 모델을 다 읽었나 (뒤에서 읽기 끝, 또는 이미 캐시에).
static func model_loaded(path: String) -> bool:
	return ResourceLoader.has_cached(path) \
		or ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_LOADED
