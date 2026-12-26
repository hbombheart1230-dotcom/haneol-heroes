class_name BotFloorSee
extends RefCounted
## 손 봇의 바닥 눈 (봇 3판, 12-23 메인 결정): 피하는 손 모두(mash 빼고)에게 빠져 있던 두 가지 — 값은 손 표 그대로 (react·miss), 대장별 값 없음.
##  1) 광폭 고리 (FrenzyRing): 고리는 퍼지는 물결이 아니라 대장 둘레에 0.6초마다 다시 찍히는 '띠' (바깥 반지름 r의 band_in~band_out).
##     옛 봇은 띠 안쪽(안전)에서도 바깥으로 걸어 나갔다가 곧 대장 쪽으로 되돌아와 띠 가장자리에서 스쳤다 (소다 판당 18 피해, 맞은 자리 대장에서 360~400px).
##     이제: 띠 안이면 가까운 안전한 쪽(안·밖)으로 나가고, 띠 밖에 있으면 고리가 타는 동안 띠로 들어가지 않는다 (걷는 손).
##     안 걷는 손(sloppy·dashfirst)은 내닫기가 있으면 내닫아 띠를 건넌다 (없으면 걷는 손처럼).
##  2) 불 예고 (GrassFire): 떨어질 불씨 고리(1.5초)·옮겨붙기 전 연기(1초)가 발밑이면 다른 예고처럼 본 뒤 비킨다 (옛 봇은 불이 붙은 뒤에만 나감).
##  3) 보이는 바닥으로 걸어 들어가지 않는다 (safe_dir): 옛 봇은 장판·타는 칸에서 나온 뒤 0.5초 만에 대장 쪽으로 곧장 되들어갔다 (갈로한 불길에 맞은 자리가 대장에서 380px
##     = 대장에게 가는 길의 불). 이제 대장에 붙으러 걷는 한 걸음 앞이 장판·타는 칸·고리 띠면 옆으로 돌고, 돌 곳도 없으면 선다.
##  4) 바닥을 피해 걷는 동안은 치지 않는다 (moving): 한 손가락은 끌기와 두드리기를 같이 못 하고, 연타는 걸음을 늦추고 앞으로 내딛게 해 띠 안에 남게 했다
##     (모용희·갈로한·묵포공: 고리에 맞은 자리가 대장 바로 곁 64~187px, 한 외침에 3번 넘게).
## 1·2는 '일'마다 한 번 굴린다: 놓침 = 손의 miss (놓치면 그 일은 못 본 것 — 옛 고리 피하기도 안 함), 알아채는 시간 = 손의 react 범위.
## 나머지 장치(포격 줄·사건·화약통·도화선·보이는 장판)는 예전 그대로 (StageSim._dodge_hazard).
## 12-23 메인 결정: 세 번 돌려도 미리 적은 기대(소다 human 바닥 피해 10 이하)에 못 미쳐 기본은 끈다 = '봇 2판 + 바닥 셈' (ver=2). HH_BOT_FLOOR=1에서만 켠다 (ver=3).
## 광폭 고리 피해는 봇이 실제 사람보다 많이 맞는 '알려진 부풀림'으로 표에 적는다 (문서 18절).
static var ON: bool = OS.get_environment("HH_BOT_FLOOR") == "1"
static var VER: int = (12 if OS.get_environment("HH_BOT").trim_prefix("v13").begins_with("persona") else 11) + (100 if ON else 0)  # 12 = 봇 12 (집단의 한 사람, BotPersona — 이름 붙은 손은 11 그대로). 바닥 눈을 켜면 +100 (12-24부터; 앞에서는 +1이었다). 아래는 옛 풀이: 11 = 10 + 처음 보는 수는 잘 못 읽음 (BotFirstSight) · 디버프에서 빠져나옴 (BotDebuffOut) · 도토리를 봄 · 시마즈 참았다 반격 (BotCounterHold), 12-24. 12 = 11 + 바닥 눈. 10 = 9 + 묵포공 덩굴 긋기 답 (BotVineTrace, 12-23), 11 = 10 + 바닥 눈. 9 = 7 + 필살의 그려진 범위(빌드 25 새 모양)를 읽고 살 곳으로 나감 (BotPilsalOut, 12-23), 10 = 9 + 바닥 눈. (8 = 7 + 바닥 눈이었다.) 7 = 6 + 광폭 고리를 사람처럼 비킴 (BotRingLeave: human·reader·dashsave·good, 12-23), 8 = 7 + 바닥 눈 (HH_BOT_FLOOR=1). 6 = 5 + astra 3차 (답 물체·군기로 걷는 동안 내닫아 치기 없음 — 아는 손만 달라짐). 5 = astra 1차·2차 (걷는 동안만 한 엄지, 읽는 손 1초 뒤 앎). 4 = astra 1차만, 2·3 = 그 앞 봇
const MARGIN := 25.0  ## 띠에서 이만큼 더 떨어져 선다 [짐작]
const THROUGH_MIN := 40.0  ## 띠 안쪽 안전한 곳의 반지름이 이보다 작으면 안쪽은 없다고 본다 [짐작]

const AHEAD := 60.0  ## 걸어갈 쪽으로 이만큼 앞을 본다 [짐작: 몸 반지름 + 한 걸음]
static var moving := false  ## 이 틱: 고리·불 예고 때문에 걷는 중 (BotDecision이 평타를 쉰다)
static var _side := 0.0
## 고리 진단 (맞은 순간의 상태를 센다): 마지막 틱의 계획·대장 자리.
static var _st := ""
static var _boss_at := Vector2.INF
static var keep_out := false  ## 이 틱: 고리 밖에서 기다리는 중 (BotDecision이 대장에 붙기·내닫아 치기를 쉰다)
static var c := {}
static var _ring_on := false
static var _ring_see := INF
static var _ring_miss := false
static var _fire_on := false
static var _fire_see := INF
static var _fire_miss := false


static func reset() -> void:
	c = {"ring": 0, "ring_miss": 0, "ring_dash": 0, "ring_wait": 0.0, "fire": 0, "fire_miss": 0, "around": 0.0, "stood": 0.0,
		"ring_s": 0.0, "boss_move": 0.0, "hit_at": {}}
	_st = ""
	_boss_at = Vector2.INF
	moving = false
	_side = 0.0
	keep_out = false
	_ring_on = false
	_fire_on = false
	BotRingLeave.reset()
	BotPilsalOut.reset()


## 매 틱 (BotDecision, 피하는 손만): 바닥 때문에 움직였으면 true.
static func tick(bot: StageSim, boss: Enemy, now: float) -> bool:
	keep_out = false
	moving = false
	if BotRingLeave.on():  # 7판: 배운 손은 외침 고리를 통째로 비킨다 (예전 flee_dir·띠 피하기 대신)
		bot.ring_by_bot = true
		moving = BotRingLeave.tick(bot, boss, now)
		keep_out = BotRingLeave.out
		if moving:
			return true
	if not ON:
		return bot._extra_dodge()
	if c.is_empty():
		reset()
	bot.ring_by_bot = true
	moving = (not BotRingLeave.on() and _ring(bot, boss, now)) or _fire(bot, now)
	if moving:
		return true
	var hz := bot._extra_dodge()
	moving = hz and bot.floor_bot.target != null  # 보이는 장판에서 걸어 나가는 중
	return hz


## 대장에 붙으러 걸을 방향 dir을 바닥을 보고 고친다: 한 걸음 앞이 보이는 장판·타는 칸·고리 띠면 옆으로 (50도·90도, 한 번 고른 쪽 유지), 없으면 ZERO (선다).
## 지금 이미 바닥 위면 그대로 (나가는 것은 SimFloor·위의 일).
static func safe_dir(p: Player, dir: Vector2) -> Vector2:
	if not ON or dir == Vector2.ZERO or not p.is_inside_tree() or c.is_empty():
		return dir
	var tree := p.get_tree()
	var pos := p.global_position
	if SimFloor.danger(tree, pos, p.body_radius) or not SimFloor.danger(tree, pos + dir * AHEAD, p.body_radius):
		_side = 0.0
		return dir
	var sides := [_side] if _side != 0.0 else [1.0, -1.0]
	for deg: float in [50.0, 90.0]:
		for s: float in sides:
			var d2 := dir.rotated(deg_to_rad(deg) * s)
			var q := pos + d2 * AHEAD
			if not SimFloor.danger(tree, q, p.body_radius) and SimFloor.walkable(p, q):
				_side = s
				c["around"] += 1.0 / 60.0
				return d2
	_side = 0.0
	c["stood"] += 1.0 / 60.0
	return Vector2.ZERO


static func _begin(kind: StringName, n: int) -> Array:
	var re: Array = BotHands.P["react"]
	return [BotRng.f(StringName(String(kind) + "_miss"), [n]) < BotHands.f("miss"), BotRng.range_f(StringName(String(kind) + "_react"), [n], float(re[0]), float(re[1]))]


## 고리에 맞은 순간 (BotMetrics._hurt): 그때의 상태별 수 — off 고리 없음(늦은 판정) · miss 놓친 외침 · unseen 알아채기 전 · dashing · in/out/go_in/go_out.
static func on_ring_hit() -> void:
	if c.is_empty():
		return
	var h: Dictionary = c["hit_at"]
	h[_st] = int(h.get(_st, 0)) + 1


## 순수: 고리 띠와 영웅 거리 d로 할 일 — "in" 띠 안쪽 안전, "out" 띠 밖, "go_in"/"go_out" 띠 안이라 그쪽으로.
static func ring_plan(d: float, inn: float, out: float) -> String:
	if d <= inn:
		return "in"
	if d >= out:
		return "out"
	return "go_in" if inn > THROUGH_MIN and d - inn <= out - d else "go_out"


static func _ring(bot: StageSim, boss: Enemy, now: float) -> bool:
	var p := bot.player
	var ring: FrenzyRing = null
	if boss != null and is_instance_valid(boss) and boss.has_meta(FrenzyRing.META):
		var m: Variant = boss.get_meta(FrenzyRing.META)
		ring = m as FrenzyRing if is_instance_valid(m) else null
	var on := ring != null and is_instance_valid(ring) and ring.data.enabled and (BossFrenzyRoar.roaring(boss) or not ring.pulses.is_empty())
	if on and not _ring_on:
		c["ring"] += 1
		var b := _begin(&"ring", int(c["ring"]))
		_ring_miss = b[0]
		_ring_see = now + float(b[1])
		c["ring_miss"] += 1 if _ring_miss else 0
	_ring_on = on
	_st = "off" if not on else ("miss" if _ring_miss else ("unseen" if now < _ring_see else ("dashing" if p.is_dashing() else "")))
	if on:
		c["ring_s"] += 1.0 / 60.0
		c["boss_move"] += boss.global_position.distance_to(_boss_at) if _boss_at != Vector2.INF else 0.0
		_boss_at = boss.global_position
	else:
		_boss_at = Vector2.INF
	if _st != "":
		return false
	var r := boss.body_radius * EnemySprite.look(boss) * ring.data.scale
	var inn := r * ring.data.band_in - p.body_radius - MARGIN
	if inn < boss.body_radius * EnemySprite.look(boss) + p.body_radius + 10.0:
		inn = 0.0  # 띠 안쪽이 대장 몸에 막혀 설 자리가 없다 (보통 몸집 대장) → 늘 밖으로
	var out := r * ring.data.band_out + p.body_radius + MARGIN
	var to := p.global_position - boss.global_position
	var d := to.length()
	var dir := to.normalized() if d > 1.0 else Vector2.DOWN
	var dasher := not BotHands.b("walk")
	var plan := ring_plan(d, inn, out)
	_st = plan
	if plan == "in":
		return false
	if plan == "out":
		if dasher and inn > THROUGH_MIN and p.dash_distance >= d - inn and p.dash.can_consume() and BotLift.dash(p, -dir):
			c["ring_dash"] += 1  # 내닫아 띠를 건넘
			return true
		keep_out = true
		c["ring_wait"] += 1.0 / 60.0
		return false
	var go := -dir if plan == "go_in" else dir
	if plan == "go_out" and not SimFloor.walkable(p, boss.global_position + dir * out) and inn > THROUGH_MIN:
		go = -dir  # 바깥이 전장 밖이면 안쪽으로
	if dasher and p.dash.can_consume():
		BotLift.dash(p, go)
	p.set_move_input(go)
	return true


static func _fire(bot: StageSim, now: float) -> bool:
	var p := bot.player
	if bot.hazards == null:
		return false
	var pos := p.global_position
	for hz in bot.hazards.get_children():
		var g := hz as GrassFire
		if g == null or not _warned(g, pos, p.body_radius):
			continue
		if not _fire_on:
			_fire_on = true
			c["fire"] += 1
			var b := _begin(&"fire", int(c["fire"]))
			_fire_miss = b[0]
			_fire_see = now + float(b[1])
			c["fire_miss"] += 1 if _fire_miss else 0
		if _fire_miss or now < _fire_see or p.is_dashing():
			return false
		var dir := _way_out(g, p, pos)
		if dir == Vector2.ZERO:
			return false
		if not BotHands.b("walk") and p.dash.can_consume():
			BotLift.dash(p, dir)
		p.set_move_input(dir)
		return true
	_fire_on = false
	return false


## 발밑이 곧 불붙을 자리인가: 예고 중인 불씨 둘레, 또는 연기 나는 마른 칸.
static func _warned(g: GrassFire, pos: Vector2, rad: float) -> bool:
	if g.armed_danger_at(pos, rad):
		return true
	var i := g.grid.cell_at(pos)
	return i >= 0 and g.grid.smoking(i)


## 가장 가까운 안 타고·예고 없는 걸을 수 있는 자리 쪽 (16방향 × 40px 걸음, 320px까지). 없으면 ZERO.
static func _way_out(g: GrassFire, p: Player, pos: Vector2) -> Vector2:
	var d := 40.0
	while d <= 320.0:
		for k in 16:
			var dir := Vector2.RIGHT.rotated(TAU * k / 16.0)
			var q := pos + dir * d
			if not _warned(g, q, p.body_radius) and not g.grid.burning_at(q) and SimFloor.walkable(p, q):
				return dir
		d += 40.0
	return Vector2.ZERO
