class_name SetPieceSweep
extends RefCounted
## 화면을 쓰는 역사 장면의 판정 (SetPieceSweepData, 33): BattleEvent가 예고 동안 매 틱 tick(u), 큰 타에 strike()를 부른다.
## 화면 밖 적은 안 맞는다. 몫은 SetPieceTrigger.share (우두머리 0, 정예·중장 commander_scale — 큰 타에 한 번만).

var ev: BattleEvent
var d: SetPieceSweepData
## 쓰러뜨린 졸병 수 (이번 장면, 시험·도구).
var felled: int = 0


func _init(owner_event: BattleEvent, data: SetPieceSweepData) -> void:
	ev = owner_event
	d = data


## 화면 폭 몫 x(0 = 왼쪽 끝, 1 = 오른쪽 끝)에 포탄이 닿는 때.
static func land_u(s: SetPieceSweepData, x: float) -> float:
	var mid := (s.first_u + s.last_u) * 0.5
	if x < s.side_part:
		return lerpf(s.first_u, mid, clampf(x / s.side_part, 0.0, 1.0))
	if x > 1.0 - s.side_part:
		return lerpf(mid, s.last_u, clampf((x - 1.0 + s.side_part) / s.side_part, 0.0, 1.0))
	return 0.0


## 예고 동안: 닿는 때가 지난 졸병을 쓰러뜨린다.
func tick(u: float) -> void:
	var view := ev.host.view_rect()
	for pair in SetPieceReact.targets(ev):
		var en := pair[0] as Enemy
		if pair[1] >= 1.0 and view.has_point(en.global_position) and u >= land_u(d, (en.global_position.x - view.position.x) / view.size.x):
			_fell(en)


## 큰 타: 화면에 남은 졸병 모두, 정예·중장은 제 몫. 맞은 수.
func strike() -> int:
	var n := 0
	var view := ev.host.view_rect()
	for pair in SetPieceReact.targets(ev):
		var en := pair[0] as Enemy
		if not view.has_point(en.global_position):
			continue
		n += 1
		if pair[1] >= 1.0:
			_fell(en)
		elif ev.data.enemy_damage > 0:
			en.health.damage(maxi(roundi(ev.data.enemy_damage * pair[1]), 1))
			ev.enemy_hits_total += 1
	return n


func _fell(en: Enemy) -> void:
	felled += 1
	ev.enemy_hits_total += 1
	en.health.damage(en.health.current)
