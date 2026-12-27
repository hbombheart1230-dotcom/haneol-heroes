class_name SetPieceSweep
extends RefCounted
## 화면을 쓰는 역사 장면의 판정 (SetPieceSweepData, 33): BattleEvent가 예고 동안 매 틱 tick(u), 큰 타에 strike()를 부른다.
## 화면 밖 적은 안 맞는다. 몫은 SetPieceTrigger.share (우두머리 0, 정예·중장 commander_scale — 큰 타에 한 번만).

var ev: BattleEvent
var d: SetPieceSweepData
## 쓰러뜨린 졸병 수 (이번 장면, 시험·도구).
var felled: int = 0
## 큰 타 때 일어나는 중·뛰어오른 중이라 못 쓰러뜨린 졸병 (instance id): 내려오면 쓰러뜨린다. OWE초까지만, 큰 타 뒤에 새로 온 적은 아님.
const OWE := 1.5
var _owed := PackedInt64Array()
var _owe_left := 0.0


func _init(owner_event: BattleEvent, data: SetPieceSweepData) -> void:
	ev = owner_event
	d = data


## 예고 동안: 닿는 때가 지난 졸병을 쓰러뜨린다.
func tick(u: float) -> void:
	var view := ev.host.view_rect()
	for pair in SetPieceReact.targets(ev):
		var en := MetaRef.valid(pair[0]) as Enemy  # 앞 졸병이 쓰러지며 함께 사라졌을 수 있다
		if en and pair[1] >= 1.0 and view.has_point(en.global_position) and u >= d.land_u(en.global_position - view.position, view.size):
			_fell(en)


## 큰 타: 화면에 남은 졸병 모두, 정예·중장은 제 몫. 맞은 수.
func strike() -> int:
	var n := 0
	_owed.clear()
	_owe_left = OWE
	var view := ev.host.view_rect()
	for pair in SetPieceReact.targets(ev):
		var en := MetaRef.valid(pair[0]) as Enemy
		if en == null or not view.has_point(en.global_position):
			continue
		n += 1
		if pair[1] >= 1.0:
			if not _fell(en):
				_owed.append(en.get_instance_id())
		elif ev.data.enemy_damage > 0:
			en.health.damage(maxi(roundi(ev.data.enemy_damage * pair[1]), 1))
			ev.enemy_hits_total += 1
	return n


## 큰 타 뒤: 그때 못 쓰러뜨린 졸병을 맞을 수 있게 되는 대로.
func late(delta: float) -> void:
	if _owed.is_empty():
		return
	_owe_left -= delta
	var left := PackedInt64Array()
	for id in _owed:
		var en := instance_from_id(id) as Enemy
		if en and en.health and en.health.is_alive() and not _fell(en):
			left.append(id)
	_owed = left if _owe_left > 0.0 else PackedInt64Array()


## 졸병 하나를 쓰러뜨린다. 뛰어올라 숨은 몸은 건너뛰고 (내려오면 다음 틱에 다시), 방패·일어나는 중의 배율은 거치지 않는다.
func _fell(en: Enemy) -> bool:
	if not en.health.damageable or not en.health.killable or en.phase_invuln > 0.0:
		return false
	var view := ev.host.view_rect()
	var blow := d.blow(en.global_position - view.position, view.size)
	if blow != Vector2.ZERO:
		en.set_meta(EnemyDamage.BLOW, blow)
	if en.damage_mult() > 0.0:  # 맞는 소리·숫자는 한 번
		en.health.damage(en.health.current)
	if en.health.is_alive():
		en.health.kill()
	if is_instance_valid(en) and en.has_meta(EnemyDamage.BLOW):
		en.remove_meta(EnemyDamage.BLOW)
	felled += 1
	ev.enemy_hits_total += 1
	return true
