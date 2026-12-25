class_name LogPrune
extends RefCounted
## 시험판 기록 폴더(framelog·hitlog·touchlog) 정리: 오래된 파일부터 지워 KEEP개 안, 크기 합 MAX_BYTES 안으로 (12-25 사용자의 보통 세 판이
## 열 판 한도에 지워졌다). 이 기록들은 디버그(시험) 빌드에서만 쓰이므로 출시판 동작은 그대로다. 가장 새 파일은 크기와 상관없이 남긴다.

const KEEP := 40
const MAX_BYTES := 10 * 1024 * 1024  # 폴더마다 (셋이면 30MB쯤)


## dir 안 run_*.csv를 이름 차례(날짜시각)로 훑어 오래된 것부터 지운다. 지운 파일 수.
static func prune(dir: String, keep: int = KEEP, max_bytes: int = MAX_BYTES) -> int:
	var files: Array = Array(DirAccess.get_files_at(dir)).filter(
		func(n: String) -> bool: return n.begins_with("run_") and n.ends_with(".csv"))
	files.sort()
	var sizes := {}
	var total := 0
	for n: String in files:
		var f := FileAccess.open(dir.path_join(n), FileAccess.READ)
		sizes[n] = f.get_length() if f else 0
		total += int(sizes[n])
	var removed := 0
	while files.size() > 1 and (files.size() > keep or total > max_bytes):
		var n: String = files.pop_front()
		total -= int(sizes[n])
		DirAccess.remove_absolute(dir.path_join(n))
		removed += 1
	return removed
