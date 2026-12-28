class_name ShotTurns
extends RefCounted
## 대형 밖에서 저 혼자 쏘는 졸병의 차례 (12-29, 어려움부터): 명량 해골 자객이 어려움에서 제멋대로 맞은 58번 가운데 32번이었다.
## 까닭: 졸병 무리(GruntSquads)는 근접만 받고, 이 적은 대형 자료도 없어 저마다 쿨다운이 차는 대로 사방에서 쏘았다.
## 이제 같은 쪽에 선 셋까지 한순간에 함께 겨누고, 다음 묶음은 shot_gap초 뒤에 뜬다 (다른 쪽은 그때). 수·피해·예고 시간은 그대로.
## 묻는 함수(ask)는 아무것도 적지 않는다. 적는 것은 예고가 정말 뜬 때(started)뿐.

enum Say { OPEN, JOIN, HOLD }
## 이 예고가 든 묶음: [예고 번호, 묶음 번호].
const META := &"shot_turn"

static var _serial := 0
static var _at := -INF
static var _dir := Vector2.ZERO
static var _count := 0


static func reset() -> void:
	_at = -INF
	_dir = Vector2.ZERO
	_count = 0


## 이 차례를 받는 적: 어려움부터, 대형에 들지 않은 쏘는 졸병. 정예·대장·큰 몸, 일제 사격(volley), 북 박자에 쏘는 적은 제 규칙대로.
static func takes(e: Enemy, d: TellTurnData) -> bool:
	return e.difficulty_mode >= d.shot_from and e.formation == null and e.attack.is_shoot() and not e.attack.data.volley \
			and not e.attack.beat_hold.is_valid() and not CommanderSpacing.is_big(e)


## 지금 쏘아도 되나: OPEN 새 묶음을 연다 · JOIN 막 뜬 묶음에 든다 · HOLD 다음 묶음까지 기다린다.
static func ask(e: Enemy, p: Player, d: TellTurnData, now: float) -> Say:
	var past := now - _at
	if past < 0.0 or past >= d.at(d.shot_gap, e.difficulty_mode):
		return Say.OPEN
	if past <= d.shot_join and _count < d.shot_most and absf(_dir.angle_to(_from(e, p))) <= deg_to_rad(d.shot_side_deg):
		return Say.JOIN
	return Say.HOLD


## 예고가 막 떴다 (TellTurn.started): 묶음을 열거나 든 것을 적는다.
static func started(e: Enemy) -> void:
	var d := TellTurn.data()
	var p := MetaRef.valid(e.target) as Player
	if not d.on or p == null or e.attack == null or not takes(e, d):
		return
	var now := FightSense.now()
	if ask(e, p, d, now) == Say.JOIN:
		_count += 1
	else:
		_serial += 1
		_at = now
		_dir = _from(e, p)
		_count = 1
	e.set_meta(META, [e.attack.windup_serial, _serial])


## 함께 쏜 묶음의 탄 열쇠 (VolleyBeat.key_for): 대형의 일제 사격처럼 한 묶음이 영웅을 맞히는 수에 상한. 혼자 쏜 것은 "".
static func key_for(e: Enemy) -> String:
	var m: Array = e.get_meta(META, [])
	if m.is_empty() or e.attack == null or int(m[0]) != e.attack.windup_serial or int(m[1]) != _serial or _count < 2:
		return ""
	return "s%d" % _serial


static func _from(e: Enemy, p: Player) -> Vector2:
	return (e.global_position - p.global_position).normalized()
