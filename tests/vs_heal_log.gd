class_name VsHealLog
extends RefCounted
## 봇 판의 회복 한 건마다 한 줄 (12-24 메인): 사람 기록의 회복 줄 (HitRecordHeal, row=heal)과 같은 칸으로 견주기 위한 것.
## [t, 물결, 찬 양, 출처, 채운 뒤 체력, 최대 체력] — 출처는 HitRecordHeal.source 그대로 (potion·rally·plum·level·other).
## 읽기만 한다 (게임 동작 같음). VsTally가 붙인다. 표는 tools/sim/heal_compare.py.

var rows: Array = []
var _p: Player
var _main: Node
var _wait: Array = []
var _potion := false
var _lv := 0


## 영웅 위쪽에서 breakables·progress를 가진 마디 (Main)를 찾는다. 없으면 탕약·경지 출처는 other가 된다.
static func main_of(p: Node) -> Node:
	var n := p.get_parent() if p else null
	while n != null:
		if "breakables" in n and "progress" in n:
			return n
		n = n.get_parent()
	return null


func bind(p: Player) -> void:
	_p = p
	_main = main_of(p)
	_lv = _level()
	var br: Node = _main.get("breakables") if _main else null
	if br:
		br.potion_taken.connect(func(_pos: Vector2, _n: int) -> void: _potion = true)


func _level() -> int:
	var pr: Variant = _main.get("progress") if is_instance_valid(_main) else null
	return pr.level if pr else 0


## VsTally._on_healed가 부른다. 까닭 표시 (탕약·매화)는 채운 뒤에 붙으므로 프레임 끝에 가른다 (HitRecordHeal과 같은 순서).
func note(t: float, wave: String, applied: int) -> void:
	if applied <= 0 or not is_instance_valid(_p):
		return
	if _wait.is_empty():
		_flush.call_deferred()
	_wait.append([snappedf(t, 0.1), wave, applied, _p.hero != null and _p.hero.rally != null and MetaRef.valid(HeroRally.from) != null, _p.health.current, _p.health.max])


func _flush() -> void:
	if not is_instance_valid(_p):
		_wait.clear()
		return
	var plum := _p.has_meta(PlumBlossomSkill.HEALED_AT) and absf(EnemyAttack.now_sec() - float(_p.get_meta(PlumBlossomSkill.HEALED_AT))) < 0.05
	for w: Array in _wait:  # 영웅이 친 순간(from이 섬)에 적을 잡아 경지가 오르면 그 회복이 '되찾기'로 적혔다 (12-24) — 되찾기가 없는 영웅은 위에서, 광개토는 경지 몫과 같은 양이면 여기서 가른다
		if w[3] and _level() > _lv and w[2] == level_share(_p.health.max):
			w[3] = false
		rows.append(row(w, HitRecordHeal.source(w[3], _potion, plum, _level() > _lv)))
	_lv = _level()
	_potion = false
	_wait.clear()


## 경지 하나가 채우는 양 (RunLevels._heal과 같은 식).
func level_share(top: int) -> int:
	var pr: Variant = _main.get("progress") if is_instance_valid(_main) else null
	var r: LevelRules = pr.rules() if pr else null
	return maxi(roundi(top * r.level_heal), 1) if r else 0


## 기다리던 한 건 + 출처 → 내보낼 줄 (순수).
static func row(w: Array, src: String) -> Array:
	return [w[0], w[1], w[2], src, w[4], w[5]]


func line(kind: String, stage: String, miss: float, s: int) -> String:
	if not _wait.is_empty():
		_flush()
	return "[vs-heals] %s %s miss %d%% seed %d: %s" % [kind, stage, roundi(miss * 100.0), s, JSON.stringify(rows)]
