class_name TroopLink
extends RefCounted
## 합이 보이게 (TroopLinkData): 북 박자(DrumVolley)·북 맞춤 줄(FormationDrum)이 부르고, 그림은 TroopLinkLayer 한 층이 모아 그린다.
## 받을 적이 없으면 전해짐을 그리지 않는다. 우두머리 큰 한 방 동안(BossHush)은 신호·전해짐을 새로 시작하지 않는다.
## 끊김은 실제로 끊긴 것만: 북잡이 기절 = 박자만, 쓰러짐 = 빨라짐까지 (EnemyAura는 기절 중에도 돈다).

const PATH := "res://data/combat/troop_link.tres"
static var _data: TroopLinkData = null
## 시험·촬영용 단계 (음수 = 자료 값, HH_TROOP_LINK 환경 변수가 있으면 그것).
static var override := -1


static func data() -> TroopLinkData:
	if _data == null:
		_data = load(PATH) as TroopLinkData
		var env := OS.get_environment("HH_TROOP_LINK")
		if env != "" and override < 0:
			override = int(env)
	return _data


static func level() -> int:
	var d := data()
	return override if override >= 0 else int(d.level)


static func signs() -> bool:
	return level() >= TroopLinkData.Level.SIGNS


static func line_on_beat() -> bool:
	return level() >= TroopLinkData.Level.LINE_ON_BEAT


static func _layer(v: DrumVolley) -> TroopLinkLayer:
	return TroopLinkLayer.of(v.drummer.get_parent()) if is_instance_valid(v.drummer) else null


## 북 치는 몸짓 (공격 중·맞아 멈춤이면 그대로 둔다).
static func pose(e: Enemy) -> void:
	if e.is_frozen() or e.is_stunned() or BossHush.holds(e) or (e.attack and e.attack.state != EnemyAttack.State.READY):
		return
	EnemySprite.show_pose(e, data().pose, data().pose_time)


## 박자 하나: 북채에서 깃이 튐. 마지막 박자가 아니면 빨라진 아군에게 전해짐 (마지막은 received가 받는 적마다).
static func on_beat(v: DrumVolley, last: bool) -> void:
	var l := _layer(v)
	if l == null or BossHush.holds(v.drummer):
		return
	l.add(TroopLinkLayer.Kind.SIGNAL, v.drummer, v.drummer)
	if last:
		return
	for e in l.boosted_by(v.drummer):
		l.add(TroopLinkLayer.Kind.FLY, v.drummer, e)


## 마지막 박자에 겨눔을 시작한 적 하나 (fly = 깃이 날아감, link = 북이 끊기면 함께 끊김을 보임).
static func received(v: DrumVolley, e: Enemy, fly := true, link := true) -> void:
	var l := _layer(v)
	if l == null:
		return
	if link:
		v.linked.append(weakref(e))
	if fly:
		l.add(TroopLinkLayer.Kind.FLY, v.drummer, e)
	l.add(TroopLinkLayer.Kind.GET, v.drummer, e)


## 끊김: 버퍼와 박자를 받던 적의 깃이 흩어짐. dead면 빨라졌던 적도.
static func on_break(v: DrumVolley, dead: bool) -> void:
	var l := _layer(v)
	if l == null:
		return
	l.add(TroopLinkLayer.Kind.BREAK, v.drummer, v.drummer)
	var told: Array = []
	for r: WeakRef in v.linked:
		var e := r.get_ref() as Enemy
		if e and not e.health.is_dead() and not told.has(e):
			told.append(e)
	if dead:
		for e in l.boosted_by(v.drummer):
			if not told.has(e):
				told.append(e)
	v.linked.clear()
	for e: Enemy in told:
		l.add(TroopLinkLayer.Kind.BREAK, v.drummer, e)
