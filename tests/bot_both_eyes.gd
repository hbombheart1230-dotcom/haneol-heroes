class_name BotBothEyes
extends RefCounted
## 재는 도구의 고장 고치기 (12-28, player_panel.md 42절): 앞 봇은 바닥 위험(불·장판·고리·포격 줄)을 비키는 틱에 적의 예고를 피할지 아예 판단하지 않았다.
## 켜면 그 틱에도 평소와 같은 눈·같은 솜씨(BotDecision._dodge)로 예고를 보고, 둘 가운데 더 아픈 것을 피한다.
##  알아채는 때·놓침·걷기·내닫기 규칙과 사람마다 다른 값은 그대로다. 난수를 새로 쓰지 않는다 (주사위는 예고 번호로 굴려 차례가 안 밀린다).
## HH_BOT_BOTH=1에서만. 비면 앞 봇 그대로.

static var ON: bool = BotVersion.ask("HH_BOT_BOTH") == "1"
## look 바닥을 비키다 예고도 본 틱 · tell 예고 쪽을 고른 틱 · floor 바닥이 더 아파 바닥만 본 틱
static var c := {"look": 0, "tell": 0, "floor": 0}


static func reset() -> void:
	c = {"look": 0, "tell": 0, "floor": 0}


## 바닥을 비키는 틱: 예고를 피하러 움직였으면 "walk"·"dash", 바닥을 계속 비키면 "". 끝 무렵에 내닫으려 기다리는 동안("hold")도 바닥은 계속 비킨다.
static func tick(bot: StageSim, boss: Enemy, seen: Array, now: float) -> String:
	if not ON or seen.is_empty():
		return ""
	if tell_pain(seen, bot.player) <= floor_pain(bot, boss):
		c["floor"] += 1
		return ""
	c["look"] += 1
	var act := BotDecision._dodge(bot, seen, now)
	if not act in ["walk", "dash"]:
		return ""
	c["tell"] += 1
	return act


## 알아챈 예고 가운데 가장 아픈 것 (맞으면 깎일 체력). 맞을 자리인지는 _dodge가 봇의 눈으로 본다.
static func tell_pain(seen: Array, p: Player) -> float:
	var most := 0.0
	for inf: Dictionary in seen:
		most = maxf(most, float((inf["a"] as EnemyAttack).damage_for(p)))
	return most


## 지금 비키는 바닥 가운데 가장 아픈 것.
static func floor_pain(bot: StageSim, boss: Enemy) -> float:
	var p := bot.player
	var at := p.global_position
	var most := 0.0
	if boss != null and is_instance_valid(boss) and boss.has_meta(FrenzyRing.META):
		var ring: Variant = boss.get_meta(FrenzyRing.META)
		if is_instance_valid(ring) and ring is FrenzyRing:
			most = float((ring as FrenzyRing).data.hero_damage)
	for hz in bot.hazards.get_children() if bot.hazards else []:
		if hz is FrenzyRing:
			continue
		if hz is LaneStrike:
			most = maxf(most, float((hz as LaneStrike).data.hero_damage) if in_lane(hz as LaneStrike, at, p.body_radius) else 0.0)
		elif hz is GrassFire or (hz.has_method(&"flee_dir") and hz.call(&"flee_dir", at, p.body_radius) != Vector2.ZERO):
			most = maxf(most, float((hz.get(&"data") as StageHazardData).hero_damage))
	if not p.is_inside_tree():
		return most
	for n in p.get_tree().get_nodes_in_group(GroundPatch.GROUP):
		var g := n as GroundPatch
		if g and g.data and at.distance_to(g.global_position) <= g.data.radius:  # 참자리: 보이는 바닥 장판 (안 움직인다)
			most = maxf(most, g.data.hurt_frac * p.health.max)
	for n in p.get_tree().get_nodes_in_group(FuseBlast.GROUP):
		if n.call(&"flee_dir", at, p.body_radius) != Vector2.ZERO:
			most = maxf(most, float((n as FuseBlast).data.hit.damage))
	return most


## 예고 중인 포격 줄 안인가 (StageSim._dodge_hazard와 같은 셈).
static func in_lane(ls: LaneStrike, at: Vector2, rad: float) -> bool:
	return ls.clock.warning() and ls.row >= 0 and LanePlan.in_lane(ls.data.rows[ls.row], ls.data.half_width + 30.0, at, rad)
