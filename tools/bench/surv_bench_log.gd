extends Node
## 끝없는 싸움 재기 (BenchLoop, 측정 앱 전용): 판 동안 프레임마다 한 줄 — 프레임 길이·살아 있는 적·세운 수·세우기 시간(µs)·
## 되돌린 수·처치(줄에서 센 것)·줄에 되돌아가 기다리는 수·노드 수. 세우기·지우기 비용을 끊김과 맞대 보려고 (풀을 만들지 정함, 메인 12-22).
## 판이 끝나면 BenchLoop가 write(base)로 <base>_surv.csv를 쓴다. survival 없는 무대면 아무것도 적지 않는다.

const COLUMNS := "t_s,ms,alive,spawns,spawn_us,recalls,killed,back,nodes"

var rows := PackedStringArray()
var _last := 0
var _t := 0.0


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var m := get_tree().current_scene
	var sp: EnemySpawner = m.get("spawner") if m and "spawner" in m else null
	var q: SurvivalQueue = sp.survival if sp else null
	if q == null:
		_last = 0
		return
	if _last > 0:
		var ms := (now - _last) / 1000.0
		_t += ms / 1000.0
		rows.append("%.3f,%.2f,%d,%d,%d,%d,%d,%d,%d" % [_t, ms, sp.alive_count(), q.frame_spawns, q.frame_spawn_us,
			q.frame_recalls, q.killed, q.waiting_back(), int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))])
	q.next_frame()
	_last = now


func reset() -> void:
	rows.clear()
	_last = 0
	_t = 0.0


func write(base: String) -> void:
	if rows.is_empty():
		return
	var m := get_tree().current_scene
	var sp: EnemySpawner = m.get("spawner") if m and "spawner" in m else null
	var q: SurvivalQueue = sp.survival if sp else null
	if q:
		print("[bench-surv] %s cap %d recall %d frames %d spawned %d spawn_us avg %.0f max %d recalled %d killed %d" % [base.get_file(),
			SurvivalSpawn.bench_cap, SurvivalSpawn.bench_recall, rows.size(), q.spawned, float(q.spawn_us) / maxi(q.spawned, 1),
			q.spawn_us_max, q.recalled, q.killed])
	var f := FileAccess.open(base + "_surv.csv", FileAccess.WRITE)
	if f == null:
		return
	f.store_string("# surv cap=%d recall=%d\n# %s\n" % [SurvivalSpawn.bench_cap, SurvivalSpawn.bench_recall, COLUMNS])
	f.store_string("\n".join(rows) + "\n")
	f.close()
