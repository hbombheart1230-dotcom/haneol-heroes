class_name RushSwap
extends RefCounted
## 12-22 대장 바로에 물결 판 값을 하나씩 넣어 보기 (도구만). HH_AP_RUSH_SWAP = build / hp / build_hp (_ 로 묶음).
## 값은 rush_swap.json (같은 씨앗 물결 판 [rush-state] real 에서 뽑음, eaac2b1 실행 51012835176·51012889962):
##  build = 그 씨앗 물결 판이 우두머리를 만날 때의 경지·패 한 벌, hp = 그때 영웅 체력.

const PATH := "res://tools/sim/rush_swap.json"

static var _hp := -1
## 고친 표를 잡아 둔다 (load 캐시가 풀려 BossRush.table()이 새 사본을 읽지 않게).
static var _hold: BossRushTable


static func on(what: String) -> bool:
	return what in OS.get_environment("HH_AP_RUSH_SWAP").split("_")


static func _row(seed: int) -> Dictionary:
	var f := FileAccess.open(PATH, FileAccess.READ)
	var all: Variant = JSON.parse_string(f.get_as_text()) if f else null
	if not (all is Dictionary):
		push_error("[rush-swap] %s 못 읽음" % PATH)
		return {}
	return ((all as Dictionary).get(OS.get_environment("HH_AP_STAGE"), {}) as Dictionary).get(str(seed), {})


## 판 시작 전 (RushAp.apply_if_asked, 표를 잡은 뒤): build면 이 영웅의 모든 줄을 그 씨앗 물결 판 한 벌로 (메모리만).
static func apply(table: BossRushTable, seed: int) -> void:
	_hp = -1
	if OS.get_environment("HH_AP_RUSH_SWAP") == "":
		return
	var r := _row(seed)
	if r.is_empty():
		push_error("[rush-swap] seed %d 값 없음" % seed)
		return
	_hp = int(r.get("hp", -1)) if on("hp") else -1
	if on("build") and table:
		_hold = table
		var row := {"level": int(r["level"]), "stacks": r["stacks"]}
		for k in table.rows.keys():
			if String(k).begins_with("yi_sun_sin/"):
				table.rows[k] = row
	print("[rush-swap] seed %d: %s hp=%d" % [seed, OS.get_environment("HH_AP_RUSH_SWAP"), _hp])


## 우두머리가 나온 순간 (RushAp._maybe): hp면 그 씨앗 물결 판 체력으로.
static func on_meet(p: Player) -> void:
	if _hp > 0 and p and p.health:
		p.health.current = _hp
