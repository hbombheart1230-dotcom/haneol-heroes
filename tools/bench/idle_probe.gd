extends "res://tools/sim/game_autopilot.gd"
## 한가한 프레임 측정 (2026-12-03, build/plan/idle_frame_12-03.md): 진짜 판을 봇이 실제 속도(K=1)로 하고,
## 한가할 때(판 진행 중·고르기 아님·살아 있는 적 ≤ IDLE_MAX)만 엔진 스크립트 프로파일러("scripts")를 켠다.
## 켠 구간이 끝나면 지역 디버거가 그 구간 누적 표(함수별 self·total·호출 수)를 찍는다 → tools/bench/idle_probe_report.py가 모은다.
## 돌리기 (지역 디버거 -d 필요): godot --headless -d --path . -s res://tools/bench/idle_probe.gd
## env: HH_AP_STAGE, HH_AP_SEEDS, HH_AP_LIMIT (초). miss 0.

const IDLE_MAX := 5

var _idle := false
var _idle_frames := 0
var _idle_usec := 0
var _all_frames := 0
var _last := 0


func plan() -> Dictionary:
	return {"speed": 1, "miss": [0.0]}


func _initialize() -> void:
	process_frame.connect(_watch)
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
	if on != _idle:
		_idle = on
		if on:
			print("[idle] on")
		else:
			print("[idle] off frames=%d usec=%d" % [_idle_frames, _idle_usec])
			_idle_frames = 0
			_idle_usec = 0
		EngineDebugger.profiler_enable("scripts", on)
