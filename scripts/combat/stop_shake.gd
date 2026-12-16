class_name StopShake
extends RefCounted
## 맞은 쪽 떨림 (큰 순간 시험판, 연구 12-17 4번 '샌드백 대책'): 대장·정예가 큰 타(3·4타·센 기술)를 맞으면
## 멈춤 동안 몸 그림(sprite.offset)만 ±stop_shake_px에서 0으로 줄며 좌우로 떤다. 판정·자리·화면은 그대로.
## 판 전체 멈춤(GameTime) 동안은 물리 틱이 거의 안 돌아 그리는 틱(process_frame)으로 움직인다.
## 시뮬(GameTime.clock)이면 아무것도 안 한다.

static var _list: Array = []  # [weakref(Enemy), 시작 ms (실제 시각), 길이 ms]
static var _tree: SceneTree


static func on_hit(e: Enemy) -> void:
	var d := BigMomentData.get_default()
	if not d.on or d.stop_shake_px <= 0.0 or GameTime.clock.is_valid() or e.sprite == null or not e.is_inside_tree():
		return
	if not (e.heavy_pending or e.hit_power == HitReaction.Power.BIG):
		return
	if not (CritterSwat.is_boss_tier(e) or Brace.elite(e)):
		return
	for it: Array in _list:
		if (it[0] as WeakRef).get_ref() == e:
			it[1] = Time.get_ticks_msec()
			return
	_list.append([weakref(e), Time.get_ticks_msec(), d.stop_shake_ms])
	if _tree != e.get_tree():
		_tree = e.get_tree()
	if not _tree.process_frame.is_connected(_on_frame):
		_tree.process_frame.connect(_on_frame)


## t ms 지남, 길이 dur ms, 떨림 px → 이번 칸 밀림 (부호는 칸마다 바뀜). 순수 계산.
static func offset_at(t: int, dur: int, px: float, frame: int) -> float:
	if t >= dur or dur <= 0:
		return 0.0
	return px * (1.0 - float(t) / dur) * (1.0 if frame % 2 == 0 else -1.0)


static func _on_frame() -> void:
	var now := Time.get_ticks_msec()
	var px := BigMomentData.get_default().stop_shake_px
	var keep: Array = []
	for it: Array in _list:
		var e := (it[0] as WeakRef).get_ref() as Enemy
		if e == null or not is_instance_valid(e) or e.sprite == null:
			continue
		var x := offset_at(now - int(it[1]), int(it[2]), px, Engine.get_process_frames())
		var sx := absf(e.sprite.scale.x) if absf(e.sprite.scale.x) > 0.001 else 1.0
		e.sprite.offset.x = x / sx
		if x != 0.0:
			keep.append(it)
	_list = keep
	if _list.is_empty() and _tree and _tree.process_frame.is_connected(_on_frame):
		_tree.process_frame.disconnect(_on_frame)


static func reset() -> void:
	_list.clear()
