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
var _air: Array = []  # 튕겨 오른 몸 [instance id, 지난 시간, 옆으로 가는 쪽(px), 예전 z, 높이, 시간]


func _init(owner_event: BattleEvent, data: SetPieceSweepData) -> void:
	ev = owner_event
	d = data


## 예고 동안: 닿는 때가 지난 졸병을 쓰러뜨린다.
func tick(u: float) -> void:
	var view := ev.host.view_rect()
	_ram(u, view)
	for pair in SetPieceReact.targets(ev):
		var en := MetaRef.valid(pair[0]) as Enemy  # 앞 졸병이 쓰러지며 함께 사라졌을 수 있다
		if en and pair[1] >= 1.0 and view.has_point(en.global_position) and u >= d.land_u(en.global_position - view.position, view.size):
			_fell(en)


## 밀고 들어오는 뱃머리의 길에 선 적 (AllyBowsData.ram): 졸병은 받혀 배 앞으로 날아가 쓰러지고, 못 쓰러지는 졸병과 정예·중장은 배 앞으로 밀린다. 우두머리는 그대로.
func _ram(u: float, view: Rect2) -> void:
	var scene := ev.data.show.scene if ev.data.show else null
	var b := scene.get(&"bows") as AllyBowsData if scene else null
	if b == null or b.ram.x <= 0.0 or ev.show_node == null or ev.show_node.u == INF:
		return
	var bows := ev.show_node._ships.get(&"bows") as AllyBowsGround
	bows.follow(view)  # 그리지 않는 틱에도 배가 땅에 자리 잡게
	var warn := ev.data.warn_time
	var small := b.right_fit(ev.get_viewport_rect().size.y).x  # 큰 단추 설정: 오른쪽 배는 묶음째 줄어 있다 (AllyBowsGround._stand)
	for i in b.count():
		if u >= bows._left[i]:
			continue  # 물러나는 배
		var fit := small if b.side[i] > 0 else 1.0
		var tip := bows.frame(i, u, 0.0).origin
		var high := bows.size_at(i).y * fit
		var side := float(b.side[i])
		var coming := u < b.late[i] + b.push_time - warn + 0.05
		for pair in SetPieceReact.targets(ev):
			var en := MetaRef.valid(pair[0]) as Enemy
			if en == null or not view.has_point(en.global_position):
				continue
			var at := en.global_position
			var deep := (at.x - tip.x) * side + b.ram.z  # 뱃머리 앞에서 배 쪽으로 들어온 거리
			if deep < 0.0 or (not coming and (deep > 90.0 or pair[1] < 1.0)) or absf(at.y - tip.y) > high * 0.5 + 8.0:
				continue
			var stop := bows._stand(i, b.leave.x, 0.0).origin.x - side * (70.0 + 24.0 * (felled % 4))
			if pair[1] < 1.0 or not _fell(en, Vector2(-side, -0.12), Vector3(stop - at.x, b.ram.x, b.ram.y)):
				_shove(en, tip.x - side * (b.ram.z + 1.0))


## 배 앞으로 민다. 걸어 둔 예고는 몸을 따라오고(TellDrift), 자리가 박힌 예고·돌진 중인 적은 밀지 않는다.
func _shove(en: Enemy, x: float) -> void:
	var a := en.attack
	if en._charge_tw != null or a and a.state == EnemyAttack.State.WINDUP and not TellDrift.follows(en, a.data):
		return
	var was := en.global_position
	en.global_position.x = x
	TellDrift.note(en, en.global_position - was)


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
			_mark_plain(en, true)  # 이 몫에 쓰러지는 정예도 같은 모습
			en.health.damage(maxi(roundi(ev.data.enemy_damage * pair[1]), 1))
			_mark_plain(en, false)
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


## 튕겨 오른 몸을 띄웠다 제 높이로 내린다 (쓰러지는 동작이 남는 몸만). delta = 실제 시간: 쓰러지는 동작(EnemyDeathPose)도 실제 시간이라 느린 시간에도 녹기 전에 내린다.
## INF = 바로 내린다 (장면이 치워질 때).
func fly(delta: float) -> void:
	for k in range(_air.size() - 1, -1, -1):
		var one: Array = _air[k]
		var en := instance_from_id(one[0]) as Enemy
		var was := minf(one[1] / one[5], 1.0)
		one[1] += delta
		var now := minf(one[1] / one[5], 1.0)
		if en and en.is_inside_tree():
			en.global_position += Vector2(one[2] * (now - was), -4.0 * one[4] * (now * (1.0 - now) - was * (1.0 - was)))
			en.z_index = one[3] if now >= 1.0 else _air_z(one[3])
		if en == null or now >= 1.0:
			_air.remove_at(k)


## 뜬 몸의 층: 솟은 그림 바로 위. 우두머리 필살 예고 동안은 제 층 (예고를 덮지 않게).
func _air_z(own: int) -> int:
	return ev.show_node.z_index + 1 if is_instance_valid(ev.show_node) and not ev.show_node.reds_big() else own


## 이번 타 동안만 붙는 표시: 쓰러져도 영웅의 속성 모습(물)을 내지 않는다 (fell_plain).
func _mark_plain(en: Variant, on: bool) -> void:
	if not d.fell_plain or not is_instance_valid(en):
		return
	if on:
		(en as Enemy).set_meta(EnemyDamage.PLAIN, true)
	elif (en as Enemy).has_meta(EnemyDamage.PLAIN):
		(en as Enemy).remove_meta(EnemyDamage.PLAIN)


## 졸병 하나를 쓰러뜨린다. 뛰어올라 숨은 몸은 건너뛰고 (내려오면 다음 틱에 다시), 방패·일어나는 중의 배율은 거치지 않는다.
## push·toss: 뱃머리에 받혀 가는 쪽, 날아가는 (옆 px, 높이, 시간). 0이면 획과 fell_toss대로.
func _fell(en: Enemy, push: Vector2 = Vector2.ZERO, toss: Vector3 = Vector3.ZERO) -> bool:
	if not en.health.damageable or not en.health.killable or en.phase_invuln > 0.0:
		return false
	var bows := ev.show_node._ships.get(&"bows") as AllyBows if ev.show_node and ev.show_node._ships else null
	if bows:
		bows.let_go(en)
	var view := ev.host.view_rect()
	var blow := push if push != Vector2.ZERO else d.blow(en.global_position - view.position, view.size)
	if toss == Vector3.ZERO:
		toss = Vector3(d.fell_toss.x * (0.2 if felled % 2 == 0 else -0.2), d.fell_toss.x, d.fell_toss.y)
	if blow != Vector2.ZERO:
		en.set_meta(EnemyDamage.BLOW, blow)
	_mark_plain(en, true)
	if en.damage_mult() > 0.0:  # 맞는 소리·숫자는 한 번
		en.health.damage(en.health.current)
	if en.health.is_alive():
		en.health.kill()
	if is_instance_valid(en) and en.has_meta(EnemyDamage.BLOW):
		en.remove_meta(EnemyDamage.BLOW)
	_mark_plain(en, false)
	if toss.y > 0.0 and is_instance_valid(en) and en.has_meta(EnemyDeathPose.META):
		_air.append([en.get_instance_id(), 0.0, toss.x, en.z_index, toss.y, toss.z])
		if ev.show_node:  # 뜬 몸이 솟은 그림에 묻히지 않게 (붉은 예고 테보다는 아래)
			en.z_index = _air_z(en.z_index)
	felled += 1
	ev.enemy_hits_total += 1
	return true
