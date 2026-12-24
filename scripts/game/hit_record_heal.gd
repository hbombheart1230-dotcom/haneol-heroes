class_name HitRecordHeal
extends RefCounted
## 맞은 기록의 회복·막기 줄 (12-24 메인: 받은 피해만 있고 회복이 없어 '왜 안 아픈가'를 거꾸로 짐작해야 했다). HitRecordLog가 붙인다.
## 맞음 줄과 같은 파일·같은 칸, row 칸으로 가른다. 읽기만 한다 (게임 동작 같음). 개인정보 없음.
##  - row=heal: 체력이 실제로 찬 한 건. dmg = 찬 양, tag = 어디서: potion 탕약 · rally 되찾기 · level 경지 오름 · plum 매화 · other.
##  - row=guard: 막기가 먹은 한 건. tag = left_남은 막기, enemy = 친 적 (모르면 빈 칸). 막은 피해는 셈이 없어 비워 둔다.

var _add: Callable
var _p: Player
var _main: Node
var _wait: Array = []  # [찬 양, 되찾기인가] — 까닭 표시(매화·탕약)가 채운 뒤에 붙어 프레임 끝에 가른다
var _potion := false
var _lv := 0
var _guard := 0


## add(row: Dictionary) = 로그에 한 줄 넣기.
func _init(m: Node, p: Player, add: Callable) -> void:
	_main = m
	_p = p
	_add = add
	_lv = _level()
	_guard = _left()
	p.health.healed.connect(_on_healed)
	var br: Node = m.get("breakables")
	if br:
		br.potion_taken.connect(func(_pos: Vector2, _n: int) -> void: _potion = true)


func _level() -> int:
	return _main.progress.level if _main.progress else 0


func _left() -> int:
	var g := _p.get_node_or_null(PlayerGuard.NODE_NAME) as PlayerGuard
	return g.remaining() if g else 0


func _on_healed(_e: Node, _t: int, _amount: int, _inc: int, _mult: float, applied: int) -> void:
	if applied <= 0:
		return
	if _wait.is_empty():
		_flush.call_deferred()
	_wait.append([applied, MetaRef.valid(HeroRally.from) != null])


func _flush() -> void:
	if not is_instance_valid(_p) or not is_instance_valid(_main):
		_wait.clear()
		return
	var plum := _p.has_meta(PlumBlossomSkill.HEALED_AT) and absf(EnemyAttack.now_sec() - float(_p.get_meta(PlumBlossomSkill.HEALED_AT))) < 0.05
	for w: Array in _wait:
		_add.call({"row": "heal", "dmg": w[0], "tag": source(w[1], _potion, plum, _level() > _lv)})
	_lv = _level()
	_potion = false
	_wait.clear()


## 어디서 찼나 (순수).
static func source(rally: bool, potion: bool, plum: bool, level_up: bool) -> String:
	if rally:
		return "rally"
	if potion:
		return "potion"
	if plum:
		return "plum"
	return "level" if level_up else "other"


## 매 프레임: 막기가 줄었으면 한 줄.
func poll() -> void:
	if not is_instance_valid(_p):
		return
	var n := _left()
	if n < _guard:
		var src := MetaRef.valid(HitLog.cur) as Enemy
		_add.call({"row": "guard", "tag": "left_%d" % n, "enemy": String(src.data.id) if src and src.data else ""})
	_guard = n
