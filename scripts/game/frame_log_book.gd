class_name FrameLogBook
extends RefCounted
## 느린 프레임 기록 (순수 로직, 파일 형식): SLOW_MS 넘는 프레임마다 slow 줄 하나, WINDOW_S초마다 sum 줄과 state 줄 하나씩.
## state 줄: 그 구간에 영웅이 평타로 느린·적에게 느려진·묶이거나 끌린 게임 시간(초). 맞은 기록의 swing·slow·rooted 몫과 견주려고 (12-29).
## sum 줄은 느린 프레임이 없던 때의 평균도 남겨, 시간이 갈수록 느려지는지(발열) 볼 수 있게 한다.
## 세는 일과 파일 쓰기는 FrameLog.

const SLOW_MS := 50.0
const WINDOW_S := 10.0
## 파일이 끝없이 커지지 않게. 넘는 느린 줄은 버리고 수만 센다.
const MAX_SLOW := 3000
## 앞 칸 차례는 그대로, 뒤에 FrameLogExtra.COLUMNS (12-28).
const SLOW_COLUMNS := "slow,t_s,ms,wave,boss,alive,spawned,died,draws,fx,impacts,kill_fx,node_add,node_del,physics_steps,time_scale,choosing,paused," + FrameLogExtra.COLUMNS
const SUM_COLUMNS := "sum,t_s,avg_ms,max_ms,frames,slow,kill_fx_avg"
## game_s = 그 구간의 게임 시간 (멈춤 뺌, 느린 장면은 느린 만큼).
const STATE_COLUMNS := "state,t_s,game_s,swing_s,slowed_s,bound_s"
enum HeroState { SWING = 1, SLOWED = 2, BOUND = 4 }

var slow_ms: float = SLOW_MS
## 기록한 시간 (실제 초, 느린 장면 배율과 무관).
var t: float = 0.0
var lines := PackedStringArray()
var slow_count: int = 0
var dropped: int = 0
var _frames: int = 0
var _sum: float = 0.0
var _max: float = 0.0
var _slow_in: int = 0
var _window: float = 0.0
var _kfx_sum: int = 0
var _state := PackedFloat64Array([0, 0, 0, 0])  # 이번 구간 [게임 시간, 평타, 느려짐, 묶임]
var states := PackedStringArray()
var state_all := PackedFloat64Array([0, 0, 0, 0])  # 판 전체


## 프레임 하나. info는 느린 프레임일 때만 불러 slow 줄의 ms 뒤 칸들을 받는다 (평소 프레임엔 세는 비용 없음).
func add(ms: float, info: Callable, kill_fx: int = 0) -> void:
	t += ms / 1000.0
	_window += ms / 1000.0
	_frames += 1
	_kfx_sum += kill_fx
	_sum += ms
	_max = maxf(_max, ms)
	if ms > slow_ms:
		_slow_in += 1
		slow_count += 1
		if slow_count > MAX_SLOW:
			dropped += 1
		else:
			var row := PackedStringArray(["slow", "%.2f" % t, "%.1f" % ms])
			for v in info.call():
				row.append(str(v))
			lines.append(",".join(row))
	if _window >= WINDOW_S:
		_close_window()


## 이 프레임의 게임 시간(느린 장면만큼 줄고 멈춤은 0)과 영웅 상태 (HeroState 합).
func note_state(game_sec: float, flags: int) -> void:
	for i in 4:
		if i == 0 or flags & (1 << (i - 1)):
			_state[i] += game_sec
			state_all[i] += game_sec


func is_empty() -> bool:
	return _frames == 0 and lines.is_empty()


## 파일 내용. 아직 안 닫힌 마지막 구간도 sum 줄로 붙인다 (상태는 바꾸지 않아 여러 번 불러도 같다).
func text(header: PackedStringArray) -> String:
	var out := PackedStringArray()
	for h in header:
		out.append("# " + h)
	out.append("# " + SLOW_COLUMNS)
	out.append("# " + SUM_COLUMNS)
	out.append("# " + STATE_COLUMNS)
	out.append("# hero_state game=%.1fs swing=%.1f%% slowed=%.1f%% bound=%.1f%%" % [state_all[0], _pct(1), _pct(2), _pct(3)])
	out.append("# slow=%d dropped=%d seconds=%.1f" % [slow_count, dropped, t])
	out.append_array(lines)
	if _frames > 0:
		out.append(_sum_line())
	out.append_array(states)
	if _frames > 0:
		out.append(_state_line())
	return "\n".join(out) + "\n"


func _sum_line() -> String:
	return "sum,%.2f,%.1f,%.1f,%d,%d,%.1f" % [t, _sum / maxi(_frames, 1), _max, _frames, _slow_in, float(_kfx_sum) / maxi(_frames, 1)]


func _state_line() -> String:
	return "state,%.2f,%.2f,%.2f,%.2f,%.2f" % [t, _state[0], _state[1], _state[2], _state[3]]


func _pct(i: int) -> float:
	return 100.0 * state_all[i] / maxf(state_all[0], 0.001)


func _close_window() -> void:
	lines.append(_sum_line())
	states.append(_state_line())
	_state.fill(0.0)
	_frames = 0
	_sum = 0.0
	_max = 0.0
	_slow_in = 0
	_kfx_sum = 0
	_window = 0.0
