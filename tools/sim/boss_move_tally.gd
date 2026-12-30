class_name BossMoveTally
extends RefCounted
## 대장 기술별 셈 (메인 12-14): 판 끝에 한 줄 — [boss-moves] <누구> <우두머리> name=<기술> starts=<쓰기 시작> hits=<쓰기 마침> chained=<같은 수 연속> blows=<모든 타> land=<맞힌 쓰기> | ...
## 이어치기(follow_up 사슬, 예: 부채바람 세 자락)는 한 번 쓴 것: 첫 타 예고만 starts·hits·chained에 들고, 뒤따르는 타는 blows에만.
##   starts  첫 타 예고(WINDUP)를 시작한 횟수 (예고 중 다른 수로 바뀐 것도 새 시작). 이어치기 여부는 예고 시작 때 a.is_chain_hit()로 적어 둔다
##   hits    첫 타 예고를 끝까지 마치고 친 횟수 (EnemyAttack.strikes가 는 틱, 친 수 = last_struck) — 끊긴 예고는 안 셈
##   chained 친 수(첫 타)가 바로 앞에 쓴 수와 같은 기술이었던 횟수 (우두머리가 같은 수를 두 번 연달아 고름)
##   blows   이어치기 타까지 모든 친 횟수
##   land    영웅에게 피해를 준 쓰기 횟수 (한 번 쓴 수가 여러 번 맞혀도 1, 12-14 기술별 적중률 = land / starts).
##           tick에 영웅을 넘길 때만 센다. 영웅 체력이 준 틱의 HitLog(까닭·친 적)로 가른다:
##           attack = 우두머리가 이번 틱에 친 수 · mark = 우두머리가 깐 표시(BossMark.source, 처음 본 때의 쓰기) ·
##           arrow = 우두머리가 마지막으로 쏜 수 · 그 밖의 우두머리 피해(따라붙는 내닫기 등)는 '_other'.
## 읽기만 한다. 우두머리가 바뀌면 셈은 이어 가고 기준만 다시 잡는다. 열쇠: move_name → 데이터 파일 이름 → Kind.

var moves: Dictionary = {}  # 열쇠 → [starts, hits, chained, blows, land]
var boss_name := ""
var _e: Enemy
var _st := EnemyAttack.State.READY
var _wd: EnemyAttackData
var _n := 0
var _last := ""
var _cur_follow := false  # 지금(마지막) 예고가 이어치기 타인지 — 예고 시작 때 적는다
var _use := 0  # 쓰기 번호 (첫 타 예고마다 +1) — 맞힘은 쓰기마다 한 번
var _use_key := ""
var _landed := {}  # 쓰기 번호 → true (이미 land에 셈)
const MARK_WINDOW := 3.0
var _marks := {}  # 본 BossMark 인스턴스 id → true
var _mark_use := []  # 마지막으로 표시를 깐 쓰기 [열쇠, 쓰기 번호]
var _mark_age := 99.0  # 그 뒤 지난 초 (틱 1/60)
var _shot := []  # 마지막으로 쏜 수 [열쇠, 쓰기 번호]
var _hp := -1
## 영웅을 쓰러뜨린 한 방 (12-16 한산 점검): 우두머리 수 열쇠 / _other:<까닭> / add:<친 적>:<까닭>. 우두머리 판에서만.
var killer := ""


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


func tick(e: Enemy, p: Player = null) -> void:
	if e == null or not is_instance_valid(e) or e.attack == null:
		return
	var a := e.attack
	if e != _e:  # 무리의 다음 우두머리: 셈은 잇고 기준만 다시
		_e = e
		_st = EnemyAttack.State.READY
		_wd = null
		_cur_follow = false
		_n = a.strikes
		if boss_name == "" and e.data:
			boss_name = e.data.resource_path.get_file().get_basename() if e.data.resource_path != "" else String(e.data.id)
	# 친 것을 먼저: 같은 틱에 치고 다음 예고가 시작돼도 그 예고의 이어치기 표시가 친 것의 분류를 덮지 않게
	var struck := a.strikes > _n  # 앞 예고가 끝나 쳤다 → 지금 WINDUP이면 새 예고 (같은 틱에 이어 시작해도)
	if struck:
		var k := key_of(a.last_struck if a.last_struck else a.data)
		var row := _row(k)
		row[3] += 1
		if not _cur_follow:
			row[1] += 1
			if k == _last:
				row[2] += 1
			_last = k
		if (a.last_struck if a.last_struck else a.data).kind == EnemyAttackData.Kind.SHOOT:
			_shot = [_use_key, _use]
	if a.state == EnemyAttack.State.WINDUP and (struck or _st != EnemyAttack.State.WINDUP or a.data != _wd):
		_cur_follow = a.is_chain_hit()
		if not _cur_follow:
			var srow := _row(key_of(a.data))
			srow[0] += 1
			_use += 1
			_use_key = key_of(a.data)
	if p != null and is_instance_valid(p):
		_watch_marks(e)
		_check_land(e, p, struck)
	_n = a.strikes
	_st = a.state
	_wd = a.data if a.state == EnemyAttack.State.WINDUP else null


func _row(k: String) -> Array:
	if not moves.has(k):
		moves[k] = [0, 0, 0, 0, 0]
	return moves[k]


## 우두머리가 깐 표시(형제 노드 BossMark, source = 우두머리)를 처음 본 때의 쓰기에 묶어 둔다.
## 표시는 터진 틱에 지워져 hit 칸을 못 볼 수 있어, 영웅이 '표시'로 맞은 틱에 가장 최근 표시 쓰기로 센다 (3초 안).
func _watch_marks(e: Enemy) -> void:
	_mark_age += 1.0 / 60.0
	var parent := e.get_parent()
	if parent == null:
		return
	if _marks.size() > 256:  # 본 표시 id (지워진 것은 가끔 비움 — 지워진 노드를 들고 있지 않게 id만)
		for id: int in _marks.keys():
			if not is_instance_id_valid(id):
				_marks.erase(id)
	for c in parent.get_children():
		var m := c as BossMark
		if m == null or m.is_queued_for_deletion() or not is_instance_valid(m.source) or m.source != e:
			continue
		var id := m.get_instance_id()
		if not _marks.has(id):
			_marks[id] = true
			BotMarkOwner.seen(m, e.attack)
			_mark_use = [_use_key, _use]
			_mark_age = 0.0


## 영웅 체력이 준 틱: 무엇이 쳤는지 HitLog로 보고 그 쓰기에 land 하나 (쓰기마다 한 번).
func _check_land(e: Enemy, p: Player, struck: bool) -> void:
	var hp := p.health.current if p.health else -1
	var dropped := _hp >= 0 and hp < _hp
	_hp = hp
	if not dropped or p.hit_log == null:
		return
	var cause := p.hit_log.last
	if hp <= 0 and killer == "":
		killer = _killer_of(e, p, cause, struck)
	if cause == &"mark":
		if not _mark_use.is_empty() and _mark_age <= MARK_WINDOW:
			_land(_mark_use)
		return
	if p.hit_log.src != e:
		return
	if cause == &"attack" and struck:
		_land([_use_key, _use])
	elif cause == &"arrow" and not _shot.is_empty():
		_land(_shot)
	else:
		_land(["_other", -1])


func _killer_of(e: Enemy, p: Player, cause: StringName, struck: bool) -> String:
	if cause == &"mark" and not _mark_use.is_empty() and _mark_age <= MARK_WINDOW:
		return String(_mark_use[0])
	var src := p.hit_log.src
	if src == e:
		if cause == &"attack" and struck:
			return _use_key
		if cause == &"arrow" and not _shot.is_empty():
			return String(_shot[0])
		return "_other:%s" % cause
	var en := MetaRef.valid(src) as Enemy  # 마지막에 친 적이 이미 풀렸을 수 있다 (38 재기 대마도 354)
	return "add:%s:%s" % [String(en.data.id) if en and is_instance_valid(en) and en.data else "-", cause]


func _dead_after_tick(p: Player) -> String:
	var cause := p.hit_log.final_cause
	if p.hit_log.src == _e and cause == &"attack" and _e.attack:
		return key_of(_e.attack.last_struck if _e.attack.last_struck else _e.attack.data)
	return _killer_of(_e, p, cause, false)


func _land(by: Array) -> void:
	var k: String = by[0]
	var use: int = by[1]
	if k == "":
		return
	if use >= 0:
		if _landed.has(use):
			return
		_landed[use] = true
	_row(k)[4] += 1


func line(who: String, p: Player = null) -> String:
	if moves.is_empty():
		return ""
	if killer == "" and p != null and is_instance_valid(p) and p.is_dead() and p.hit_log and is_instance_valid(_e):
		killer = _dead_after_tick(p)  # 쓰러진 틱은 시뮬 틱(물리 앞)이 못 봄 — 끝에서 HitLog로
	var parts: Array[String] = []
	var keys := moves.keys()
	keys.sort()
	for k: String in keys:
		var r: Array = moves[k]
		parts.append("name=%s starts=%d hits=%d chained=%d blows=%d land=%d" % [k, r[0], r[1], r[2], r[3], r[4]])
	return "[boss-moves] %s %s %s%s" % [who if who != "" else "-", boss_name if boss_name != "" else "-", " | ".join(parts), " killer=%s" % killer if killer != "" else ""]
