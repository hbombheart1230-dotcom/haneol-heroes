class_name PerfMark
extends RefCounted
## 끊김 찾기용 구간 시간 (2026-12-01): enabled(도구가 켠다)일 때만 구간이 min_ms를 넘으면 "PERFMARK 이름 ms"를 찍는다.
## 꺼져 있으면 t()가 0을 돌려주고 end()는 바로 나간다 (게임 속도에 영향 없음).

static var enabled: bool = false
static var min_ms: float = 1.0
static var log: PackedStringArray = PackedStringArray()


static func t() -> int:
	return Time.get_ticks_usec() if enabled else 0


static func end(label: String, t0: int) -> void:
	if not enabled or t0 == 0:
		return
	var ms := float(Time.get_ticks_usec() - t0) / 1000.0
	if ms >= min_ms:
		log.append("PERFMARK %s %.1fms at %.2fs" % [label, ms, Time.get_ticks_msec() / 1000.0])
