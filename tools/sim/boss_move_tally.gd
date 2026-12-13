class_name BossMoveTally
extends RefCounted
## 대장 기술별 셈 (메인 12-14): 판 끝에 한 줄 — [boss-moves] <누구> <우두머리> name=<기술> starts=<예고 시작> hits=<친 수> chained=<같은 수 연속> | ...
##   starts  예고(WINDUP)를 시작한 횟수 (예고 중 다른 수로 바뀐 것도 새 시작)
##   hits    예고를 끝까지 마치고 친 횟수 (EnemyAttack.strikes가 는 틱, 친 수 = last_struck) — 끊긴 예고는 안 셈
##   chained 친 수가 바로 앞에 친 수와 같은 기술이었던 횟수 (같은 수 연속)
## 읽기만 한다. 우두머리가 바뀌면 셈은 이어 가고 기준만 다시 잡는다. 열쇠: move_name → 데이터 파일 이름 → Kind.

var moves: Dictionary = {}  # 열쇠 → [starts, hits, chained]
var boss_name := ""
var _e: Enemy
var _st := EnemyAttack.State.READY
var _wd: EnemyAttackData
var _n := 0
var _last := ""


static func key_of(d: EnemyAttackData) -> String:
	if d == null:
		return "?"
	if d.move_name != "":
		return d.move_name.replace(" ", "_")
	var kind: String = EnemyAttackData.Kind.keys()[d.kind]
	if d.resource_path.contains("::"):  # 우두머리 .tres 안에 박힌 수: 파일 이름은 모든 수가 같아 Kind + 속 id로 가른다
		return "%s_%s" % [kind, d.resource_path.get_slice("::", 1)]
	if d.resource_path != "":
		return d.resource_path.get_file().get_basename()
	return kind


func tick(e: Enemy) -> void:
	if e == null or not is_instance_valid(e) or e.attack == null:
		return
	var a := e.attack
	if e != _e:  # 무리의 다음 우두머리: 셈은 잇고 기준만 다시
		_e = e
		_st = EnemyAttack.State.READY
		_wd = null
		_n = a.strikes
		if boss_name == "" and e.data:
			boss_name = e.data.resource_path.get_file().get_basename() if e.data.resource_path != "" else String(e.data.id)
	if a.state == EnemyAttack.State.WINDUP and (_st != EnemyAttack.State.WINDUP or a.data != _wd):
		var srow := _row(key_of(a.data))
		srow[0] += 1
	if a.strikes > _n:
		var k := key_of(a.last_struck if a.last_struck else a.data)
		var row := _row(k)
		row[1] += 1
		if k == _last:
			row[2] += 1
		_last = k
	_n = a.strikes
	_st = a.state
	_wd = a.data if a.state == EnemyAttack.State.WINDUP else null


func _row(k: String) -> Array:
	if not moves.has(k):
		moves[k] = [0, 0, 0]
	return moves[k]


func line(who: String) -> String:
	if moves.is_empty():
		return ""
	var parts: Array[String] = []
	var keys := moves.keys()
	keys.sort()
	for k: String in keys:
		var r: Array = moves[k]
		parts.append("name=%s starts=%d hits=%d chained=%d" % [k, r[0], r[1], r[2]])
	return "[boss-moves] %s %s %s" % [who if who != "" else "-", boss_name if boss_name != "" else "-", " | ".join(parts)]
