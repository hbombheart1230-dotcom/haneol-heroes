class_name FrameLogBook
extends RefCounted
## 느린 프레임 기록 (순수 로직, 파일 형식): SLOW_MS 넘는 프레임마다 slow 줄 하나, WINDOW_S초마다 sum 줄 하나.
## sum 줄은 느린 프레임이 없던 때의 평균도 남겨, 시간이 갈수록 느려지는지(발열) 볼 수 있게 한다.
## 세는 일과 파일 쓰기는 FrameLog.

const SLOW_MS := 50.0
const WINDOW_S := 10.0
## 파일이 끝없이 커지지 않게. 넘는 느린 줄은 버리고 수만 센다.
const MAX_SLOW := 3000
## 앞 칸 차례는 그대로, 뒤에 FrameLogExtra.COLUMNS (12-28).
const SLOW_COLUMNS := "slow,t_s,ms,wave,boss,alive,spawned,died,draws,fx,impacts,kill_fx,node_add,node_del,physics_steps,time_scale,choosing,paused," + FrameLogExtra.COLUMNS
const SUM_COLUMNS := "sum,t_s,avg_ms,max_ms,frames,slow,kill_fx_avg"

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


func is_empty() -> bool:
	return _frames == 0 and lines.is_empty()


## 파일 내용. 아직 안 닫힌 마지막 구간도 sum 줄로 붙인다 (상태는 바꾸지 않아 여러 번 불러도 같다).
func text(header: PackedStringArray) -> String:
	var out := PackedStringArray()
	for h in header:
		out.append("# " + h)
	out.append("# " + SLOW_COLUMNS)
	out.append("# " + SUM_COLUMNS)
	out.append("# slow=%d dropped=%d seconds=%.1f" % [slow_count, dropped, t])
	out.append_array(lines)
	if _frames > 0:
		out.append(_sum_line())
	return "\n".join(out) + "\n"


func _sum_line() -> String:
	return "sum,%.2f,%.1f,%.1f,%d,%d,%.1f" % [t, _sum / maxi(_frames, 1), _max, _frames, _slow_in, float(_kfx_sum) / maxi(_frames, 1)]


func _close_window() -> void:
	lines.append(_sum_line())
	_frames = 0
	_sum = 0.0
	_max = 0.0
	_slow_in = 0
	_kfx_sum = 0
	_window = 0.0
