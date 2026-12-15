extends "res://tools/sim/game_autopilot.gd"
## 한가한 프레임 측정 (2026-12-03, build/plan/idle_frame_12-03.md): 진짜 판을 봇이 실제 속도(K=1)로 하고,
## 한가할 때(판 진행 중·고르기 아님·살아 있는 적 ≤ IDLE_MAX)만 엔진 스크립트 프로파일러("scripts")를 켠다.
## 켠 구간이 끝나면 지역 디버거가 그 구간 누적 표(함수별 self·total·호출 수)를 찍는다 → tools/bench/idle_probe_report.py가 모은다.
## -d 없이 돌리면 프로파일러는 꺼진 채, 한가한 틀의 엔진 처리 시간(_process+그리기 / 물리)만 [idle-sum]으로 (깨끗한 ms 전후 비교용).
## 돌리기 (지역 디버거 -d 필요): godot --headless -d --path . -s res://tools/bench/idle_probe.gd
## env: HH_AP_STAGE, HH_AP_SEEDS, HH_AP_LIMIT (초). miss 0.

const IDLE_MAX := 5

var _idle := false
var _idle_frames := 0
var _idle_usec := 0
var _all_frames := 0
var _last := 0
var _proc_s := 0.0  # 한가한 틀의 Performance.TIME_PROCESS 합 (그리기 포함)
var _phys_s := 0.0  # 한가한 틀 동안의 물리 틱 시간 합
var _sum_frames := 0


func plan() -> Dictionary:
	return {"speed": 1, "miss": [0.0]}


func _initialize() -> void:
	process_frame.connect(_watch)
	physics_frame.connect(_on_physics)
	super._initialize()
	Engine.max_fps = 60  # 폰처럼 60틀 (autopilot은 0 = 제한 없음)


func _watch() -> void:
	var now := Time.get_ticks_usec()
	var dt := now - _last if _last > 0 else 0
	_last = now
	var m := current_scene
	var on: bool = m != null and ("state" in m) and m.state != null and m.player != null and is_instance_valid(m.player) \
		and m.state.is_playing() and not m.is_choosing() and not m.waiting_pick and not paused \
		and m.spawner != null and m.spawner.alive_count() <= IDLE_MAX
	if on:
		_all_frames += 1
		if _idle:
			_idle_frames += 1
			_idle_usec += dt
			_sum_frames += 1
			_proc_s += Performance.get_monitor(Performance.TIME_PROCESS)
	if on != _idle:
		_idle = on
		if on:
			print("[idle] on")
		else:
			print("[idle] off frames=%d usec=%d" % [_idle_frames, _idle_usec])
			print("[idle-sum] frames=%d proc_ms=%.3f phys_ms=%.3f" % [_sum_frames, _proc_s * 1000.0 / maxi(_sum_frames, 1),
				_phys_s * 1000.0 / maxi(_sum_frames, 1)])
			_idle_frames = 0
			_idle_usec = 0
		EngineDebugger.profiler_enable("scripts", on)


func _on_physics() -> void:
	if _idle:
		_phys_s += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)  # 지난 물리 틱 시간
