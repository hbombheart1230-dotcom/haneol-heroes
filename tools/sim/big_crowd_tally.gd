class_name BigCrowdTally
extends RefCounted
## 큰 몸(적장 + 무사·중장·방패)의 뭉침과 모든 예고의 겹침 재기 (사용자 12-28 세 번째 "아직도 중장들 너무 뭉치고 공격이 겹쳐"). 게임은 읽기만.
## 큰 몸 = 대장·정예·중간 우두머리 또는 super_armor (규칙이 누구를 받는지와 상관없이 늘 같은 잣대). FoeSpaceTally는 적장만 보아 무사가 빠졌다.
## 한 판에 때(w1~w5 물결 · boss 대장 있음)마다 [big-crowd] 한 줄 (JSON):
##   t 초 · big 화면 안 큰 몸 평균 · bigmax · t2 큰 몸 둘 이상인 초 · cover t2 동안 그림 네모 겹친 넓이 ÷ 큰 몸 넓이 합 · pile t2 가운데 한 쌍이라도 작은 쪽의 25% 넘게 겹친 몫
##   tells 화면 안 예고 수 평균 (대형 일제는 하나로) · bt2/bt3 큰 몸 예고가 둘·셋 이상인 초의 몫
##   in1 예고 안에 영웅이 있던 초 · in2/in3 그 가운데 둘·셋 이상 겹친 몫 (사격은 겨눔 줄 안)
##   d1 예고 안에서 내닫은 수 · d2/d3 그 가운데 둘·셋 이상 (폰 기록 insides 칸과 같은 셈) · dx2 대형·표시를 뺀 둘 이상
##   hit 친 수 (분당) · bhit 큰 몸 · ghit 떠돌이 졸병 · near6 다른 적이 친 지 0.6초 안에 이어 친 몫 · bb6 큰 몸끼리 0.6초 안 · gg3 졸병끼리 0.3초 안 · clash 0.12초 안 (한순간)
##   dmg 영웅이 받은 피해 · died 여기서 졌나
##   lull 가까운(420) 적이 셋 이상인데 1초 넘게 예고도 침도 없던 초 · lulls 번 수

const EVERY := 3
const NEAR := 420.0

var _tree: SceneTree
var _p: Player
var _n := 0
var sits := {}
var _strikes := {}
var _last := []  # [시각, 적 번호, 큰 몸, 졸병]
var _quiet := 0.0
var _wave := 0
var _hurt := Callable()
var _dash := Callable()


static func begin(tree: SceneTree, p: Player) -> BigCrowdTally:
	var t := BigCrowdTally.new()
	t._tree = tree
	t._p = p
	tree.physics_frame.connect(t._tick)
	t._dash = func(_a: Variant = null, _b: Variant = null) -> void: t._on_dash()
	p.dash_started.connect(t._dash)
	t._hurt = func(n: int) -> void: t._sit()["dmg"] += n
	p.hurt.connect(t._hurt)
	p.light_hurt.connect(t._hurt)
	return t


static func is_big(e: Enemy) -> bool:
	return e.data != null and (e.data.is_boss or e.data.is_elite or e.data.boss_feel != null or e.data.super_armor)


static func _blank() -> Dictionary:
	return {"t": 0.0, "big": 0.0, "bigmax": 0, "t2": 0.0, "cover": 0.0, "pile": 0.0, "tells": 0.0, "bt2": 0.0, "bt3": 0.0, "in1": 0.0, "in2": 0.0, "in3": 0.0,
		"d1": 0, "d2": 0, "d3": 0, "dx2": 0, "hit": 0, "bhit": 0, "ghit": 0, "near6": 0, "bb": 0, "bb6": 0, "gg3": 0, "clash": 0, "lull": 0.0, "lulls": 0, "dmg": 0, "died": 0}


func _sit() -> Dictionary:
	var boss := false
	for x in EnemySteer.peers(_tree):
		if is_instance_valid(x) and x is Enemy and (x as Enemy).data and (x as Enemy).data.is_boss:
			boss = true
		elif is_instance_valid(x) and x is Enemy:
			_wave = maxi(_wave, (x as Enemy).wave_number)
	var k := "boss" if boss else "w%d" % _wave
	if not sits.has(k):
		sits[k] = _blank()
	return sits[k]


func _live(e: Enemy) -> bool:
	return is_instance_valid(e) and e.data != null and e.attack != null and e.health != null and not e.health.is_dead() \
		and not EnemyLeap.is_hidden(e) and not e.has_meta(SpawnEntry.RISE_META)


## 영웅이 이 예고 안인가: 사격은 겨눔 줄 (탄 반지름 + 영웅 몸), 그 밖은 바닥 도형.
func _inside(e: Enemy) -> bool:
	var a := e.attack
	if not a.is_shoot():
		return a.contains(_p.global_position)
	var off := _p.global_position - a.aim_origin
	var along := off.dot(a.aim_dir)
	return along > 0.0 and along < a.data.projectile_range and absf(off.dot(a.aim_dir.orthogonal())) < a.data.projectile_radius + _p.body_radius


func _on_dash() -> void:
	if not is_instance_valid(_p):
		return
	var s := _sit()
	var all := 0
	var solo := 0
	for c in HitRecordInside.cell(_p, EnemySteer.peers(_tree)).split("|", false):
		var f := c.split(":")
		all += 1
		solo += int(f[1] != "mark")
	for x in EnemySteer.peers(_tree):
		var e := x as Enemy
		if is_instance_valid(e) and e.formation and e.attack and e.attack.state == EnemyAttack.State.WINDUP:
			solo -= 1
	s["d1"] += int(all >= 1)
	s["d2"] += int(all >= 2)
	s["d3"] += int(all >= 3)
	s["dx2"] += int(solo >= 2)


func _tick() -> void:
	if not is_instance_valid(_p) or _tree.paused:
		return
	_n += 1
	_note_strikes()
	if _n % EVERY != 0:
		return
	var dt := EVERY / 60.0
	var s := _sit()
	var half := _half()
	var bigs: Array[Enemy] = []
	var tells := 0
	var btells := 0
	var inside := 0
	var near := 0
	var lines := {}  # 대형 하나의 일제 = 예고 하나
	for x in EnemySteer.peers(_tree):
		var e := x as Enemy
		if not is_instance_valid(e) or not _live(e):
			continue
		near += int(e.global_position.distance_to(_p.global_position) <= NEAR)
		var off := (e.global_position - _p.global_position).abs()
		var seen := off.x <= half.x and off.y <= half.y
		if seen and is_big(e):
			bigs.append(e)
		if e.attack.state != EnemyAttack.State.WINDUP or not seen:
			continue
		var hit := _inside(e)
		if e.formation:
			var id: int = e.formation.get_instance_id()
			if not lines.has(id):
				tells += 1
			lines[id] = bool(lines.get(id, false)) or hit
			continue
		tells += 1
		btells += int(is_big(e))
		inside += int(hit)
	for id: int in lines:
		inside += int(lines[id])
	s["t"] += dt
	s["big"] += bigs.size() * dt
	s["bigmax"] = maxi(s["bigmax"], bigs.size())
	s["tells"] += tells * dt
	s["bt2"] += dt if btells >= 2 else 0.0
	s["bt3"] += dt if btells >= 3 else 0.0
	s["in1"] += dt if inside >= 1 else 0.0
	s["in2"] += dt if inside >= 2 else 0.0
	s["in3"] += dt if inside >= 3 else 0.0
	if bigs.size() >= 2:
		s["t2"] += dt
		var c := cover_of(bigs.map(func(e: Enemy) -> Rect2: return FoeSpaceTally._rect(e)))
		s["cover"] += c[0] * dt
		s["pile"] += dt if c[1] > 0.25 else 0.0
	if tells > 0 or near < 3:
		_quiet = 0.0
	else:
		var was := _quiet
		_quiet += dt
		if _quiet > 1.0:
			s["lull"] += dt if was > 1.0 else _quiet
			s["lulls"] += int(was <= 1.0)


## 순수: [쌍마다 겹친 넓이 합 ÷ 넓이 합, 가장 많이 덮인 쌍에서 작은 쪽이 덮인 몫]
static func cover_of(rects: Array) -> Array:
	var area := 0.0
	var both := 0.0
	var worst := 0.0
	for i in rects.size():
		area += (rects[i] as Rect2).get_area()
		for j in range(i + 1, rects.size()):
			var x := (rects[i] as Rect2).intersection(rects[j]).get_area()
			both += x
			worst = maxf(worst, x / maxf(minf((rects[i] as Rect2).get_area(), (rects[j] as Rect2).get_area()), 1.0))
	return [both / maxf(area, 1.0), worst]


## 친 순간들 (틱마다). 대형의 일제는 한 번으로 친다.
func _note_strikes() -> void:
	var now := _n / 60.0
	for x in EnemySteer.peers(_tree):
		var e := x as Enemy
		if not is_instance_valid(e) or e.attack == null:
			continue
		var id := e.get_instance_id()
		var n := e.attack.strikes
		var was := int(_strikes.get(id, n))
		_strikes[id] = n
		if n <= was:
			continue
		_quiet = 0.0
		var who: int = e.formation.get_instance_id() if e.formation else id
		var big := is_big(e)
		var grunt: bool = not big and e.formation == null
		if e.formation and _last.any(func(l: Array) -> bool: return l[1] == who and now - float(l[0]) < 0.3):
			continue
		var s := _sit()
		s["hit"] += 1
		s["bhit"] += int(big)
		s["ghit"] += int(grunt)
		var others := _last.filter(func(l: Array) -> bool: return l[1] != who)
		s["near6"] += int(others.any(func(l: Array) -> bool: return now - float(l[0]) < 0.6))
		s["clash"] += int(others.any(func(l: Array) -> bool: return now - float(l[0]) < 0.12))
		s["bb6"] += int(big and others.any(func(l: Array) -> bool: return l[2] and now - float(l[0]) < 0.6))
		s["gg3"] += int(grunt and others.any(func(l: Array) -> bool: return l[3] and now - float(l[0]) < 0.3))
		_last.append([now, who, big, grunt])
		while _last.size() > 24:
			_last.pop_front()


func _half() -> Vector2:
	var cam := _p.get_viewport().get_camera_2d()
	return _p.get_viewport().get_visible_rect().size / cam.zoom * 0.5 if cam else Vector2(330, 587)


func finish(label: String, sd: int) -> void:
	if _tree.physics_frame.is_connected(_tick):
		_tree.physics_frame.disconnect(_tick)
	if label.ends_with("LOSE") and not sits.is_empty():
		(sits.values()[-1] if not sits.has("boss") else sits["boss"])["died"] += 1
	for k: String in sits:
		var s: Dictionary = sits[k]
		s.erase("bb")
		for x: String in s:
			s[x] = snappedf(float(s[x]), 0.01)
		print("[big-crowd] %s %s seed %d %s" % [label, k, sd, JSON.stringify(s)])  # 합 그대로 (몫은 표 도구가 나눔: 씨앗을 더할 수 있게)
