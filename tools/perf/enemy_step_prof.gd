class_name EnemyStepProf
extends RefCounted
## 측정 전용 (끊김 b, 12-13): 적 _physics_process 구간별 시간 (usec). enemy.gd에 임시로 add()를 끼워 쓴다 (커밋하지 않음).

static var _sum := {}
static var _n := {}
static var _frame := -1
static var _frame_us := 0
static var _frame_enemies := 0
static var _frames := 0
static var _tot_us := 0
static var _tot_en := 0
static var _max_us := 0
static var _max_en := 0


static func add(key: StringName, us: int) -> void:
	_sum[key] = int(_sum.get(key, 0)) + us
	_n[key] = int(_n.get(key, 0)) + 1


## 적 한 마리 한 걸음 끝: 프레임 합계.
static func step(us: int) -> void:
	var f := Engine.get_physics_frames()
	if f != _frame:
		if _frame >= 0:
			_frames += 1
			_tot_us += _frame_us
			_tot_en += _frame_enemies
			if _frame_us > _max_us:
				_max_us = _frame_us
				_max_en = _frame_enemies
		_frame = f
		_frame_us = 0
		_frame_enemies = 0
		if _frames > 0 and _frames % 600 == 0:
			dump()
	_frame_us += us
	_frame_enemies += 1


static func dump() -> void:
	var parts: PackedStringArray = []
	var keys := _sum.keys()
	keys.sort()
	for k in keys:
		parts.append("%s %.1f" % [k, float(_sum[k]) / maxf(float(_n[k]), 1.0)])
	print("[enemyprof] frames %d avg_en %.1f avg_us/step %.0f max_us %d (en %d) | per-enemy us: %s" % [_frames,
		float(_tot_en) / maxf(_frames, 1), float(_tot_us) / maxf(_frames, 1), _max_us, _max_en, " ".join(parts)])
	_sum.clear()
	_n.clear()
	_frames = 0
	_tot_us = 0
	_tot_en = 0
	_max_us = 0
