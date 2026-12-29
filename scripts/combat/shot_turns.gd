class_name ShotTurns
extends RefCounted
## 대형 밖에서 저 혼자 쏘는 졸병의 차례 (12-29, 어려움부터 · 37 보통도 둘까지): 명량 해골 자객이 어려움에서 제멋대로 맞은 58번 가운데 32번이었다.
## 까닭: 졸병 무리(GruntSquads)는 근접만 받고, 이 적은 대형 자료도 없어 저마다 쿨다운이 차는 대로 사방에서 쏘았다.
## 이제 같은 쪽에 선 셋까지 한순간에 함께 겨누고, 다음 묶음은 shot_gap초 뒤에 뜬다 (다른 쪽은 그때). 수·피해·예고 시간은 그대로.
## 새 묶음은 가장 오래 기다린 적이 연다 (세 방향에 서면 하나가 영영 못 쏘던 것, 독립 검토). 그가 다른 까닭으로 못 쏘면 OWN초 뒤엔 아무나.
## 묻는 함수(ask)는 아무것도 적지 않는다. 기다린 시각은 wait, 묶음은 예고가 정말 뜬 때(started)에 적는다.
## 차례 밖에서 시작한 쏘기 (되찌르기·북·적장과 함께 치기)와 긴 내닫기 끝을 노린 쏘기는 묶음에 들지도, 쉼을 다시 재지도 않는다.

enum Say { OPEN, JOIN, HOLD }
## 이 예고가 든 묶음: [예고 번호, 묶음 번호].
const META := &"shot_turn"
const OWN := 0.6
const KEEP := 16
const FORGET := 1.0

## 지금 차례 밖에서 쏘는 적 (긴 내닫기 끝 노림, GrowthCounters가 그 줄에서만 건다).
static var free: Enemy = null
static var _serial := 0
static var _at := -INF
static var _dir := Vector2.ZERO
static var _count := 0
static var _sizes := {}  # 묶음 번호 → 든 수
static var _waits := {}  # 적 번호 → [기다리기 시작한 시각, 마지막으로 물은 시각]


static func reset() -> void:
	_sizes = {}
	_waits = {}
	free = null
	_at = -INF
	_dir = Vector2.ZERO
	_count = 0


## 이 차례를 받는 적 (난이도 TellTurnData.shot_from부터): 대형에 들지 않은 쏘는 졸병. 정예·대장·큰 몸, 일제 사격(volley), 북 박자에 쏘는 적은 제 규칙대로.
static func takes(e: Enemy, d: TellTurnData) -> bool:
	return e.difficulty_mode >= d.shot_from and e.formation == null and e.attack.is_shoot() and not e.attack.data.volley \
			and not e.attack.beat_hold.is_valid() and e != free and not CommanderSpacing.is_big(e)


## 지금 쏘아도 되나: OPEN 새 묶음을 연다 · JOIN 막 뜬 묶음에 든다 · HOLD 다음 묶음까지 기다린다.
static func ask(e: Enemy, p: Player, d: TellTurnData, now: float) -> Say:
	var past := now - _at
	var gap := d.at(d.shot_gap, e.difficulty_mode)
	if past < 0.0 or past >= gap:
		return Say.HOLD if past >= 0.0 and past < gap + OWN and _older(e.get_instance_id(), now) else Say.OPEN
	if past <= d.shot_join and _count < d.shot_most[clampi(e.difficulty_mode, 0, d.shot_most.size() - 1)] and absf(_dir.angle_to(_from(e, p))) <= deg_to_rad(d.shot_side_deg):
		return Say.JOIN
	return Say.HOLD


## 기다린다고 적는다 (TellTurn.holds가 HOLD에).
static func wait(e: Enemy, now: float) -> void:
	var id := e.get_instance_id()
	var w: Array = _waits.get(id, [now, now])
	if now - float(w[1]) > FORGET or now < float(w[1]):  # 동시 예고 상한이 차 있는 동안은 묻지 않는다: 그새 차례를 잃지 않게 넉넉히
		w = [now, now]
	w[1] = now
	_waits[id] = w
	if _waits.size() > KEEP:  # 기다리다 쓰러진 적
		for k: int in _waits.keys():
			if now - float(_waits[k][1]) > FORGET or now < float(_waits[k][1]):
				_waits.erase(k)


static func waiting(e: Enemy, now: float) -> bool:
	var w: Array = _waits.get(e.get_instance_id(), [])
	return not w.is_empty() and now - float(w[1]) < 0.1 and now >= float(w[1])


## 나보다 오래 기다린 적이 있나 (지금도 묻고 있는).
static func _older(id: int, now: float) -> bool:
	var mine := float((_waits.get(id, [now, now]) as Array)[0])
	for k: int in _waits:
		var w: Array = _waits[k]
		if k != id and now - float(w[1]) < 0.1 and float(w[0]) < mine:
			return true
	return false


## 예고가 막 떴다 (TellTurn.started): 묶음을 열거나 든 것을 적는다. passed = 이 차례를 지나 떴다.
static func started(e: Enemy, passed: bool) -> void:
	var d := TellTurn.data()
	var p := MetaRef.valid(e.target) as Player
	if not d.on or p == null or e.attack == null or not takes(e, d):
		return
	var now := FightSense.now()
	var say := ask(e, p, d, now)
	if not passed or say == Say.HOLD:
		return
	_waits.erase(e.get_instance_id())
	if say == Say.JOIN:
		_count += 1
	else:
		_serial += 1
		_at = now
		_dir = _from(e, p)
		_count = 1
	_sizes[_serial] = _count
	if _sizes.size() > KEEP:
		_sizes.erase(_sizes.keys()[0])
	e.set_meta(META, [e.attack.windup_serial, _serial])


## 이 적의 지금 예고가 이 차례의 묶음인가.
static func grouped(e: Enemy) -> bool:
	var m: Array = e.get_meta(META, [])
	return not m.is_empty() and e.attack != null and int(m[0]) == e.attack.windup_serial


## 이 적의 지금 예고가 가장 최근 묶음에 든 것인가 (막 드는 쏘기가 간격을 안 따지는 짝).
static func mate(e: Enemy) -> bool:
	return grouped(e) and int((e.get_meta(META) as Array)[1]) == _serial


## 함께 쏜 묶음의 탄 열쇠 (VolleyBeat.key_for): 대형의 일제 사격처럼 한 묶음이 영웅을 맞히는 수에 상한. 혼자 쏜 것은 "".
static func key_for(e: Enemy) -> String:
	if not grouped(e):
		return ""
	var n := int((e.get_meta(META) as Array)[1])
	return "shot%d" % n if int(_sizes.get(n, 0)) >= 2 else ""


## 되날리기 상한의 열쇠 (ArrowDeflect): 이 묶음은 상한 없이 — 예전처럼 받아친 만큼 되날린다.
static func deflect_key(key: String) -> String:
	return "" if key.begins_with("shot") else key


static func _from(e: Enemy, p: Player) -> Vector2:
	return (e.global_position - p.global_position).normalized()
