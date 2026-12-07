class_name HeroKnockRun
extends RefCounted
## 영웅 날아감·뜸을 거는 곳과 매 프레임 판정 (HeroKnock 상태, HeroKnockData 수치): 우두머리 강타가 맞으면 시작,
## 날아가다 막히면 벽 박힘 → 튕김, 날아가는 길의 적은 한 번씩 영웅 공격으로 친다.


## 적 e의 공격 d가 영웅 p를 맞혔다 (피해는 이미 들어감, EnemyActions.control). 날리거나 띄웠으면 true (큰 한 방 밀림 대신).
static func try_start(e: Enemy, d: EnemyAttackData, p: Player, data: HeroKnockData = null) -> bool:
	if data == null:
		data = HeroKnockData.get_default()
	if p == null or p.is_dead() or p.health == null:
		return false
	var k := data.knock_for(d, e.data != null and e.data.is_boss, e.attack.is_big_hit())
	if k == HeroKnockData.Knock.NONE:
		return false
	var away := p.global_position - e.global_position
	if away.length_squared() < 1.0:
		away = -p.facing
	p._dash_time_left = 0.0  # 내닫기 중이었으면 끊는다 (맞았다는 것은 무적이 아니었다는 것)
	p._recoil_left = 0.0  # 맞는 순간 작은 밀림 대신 날아감
	p.cc_guard.stop_pull()
	p.knock.start(k, away, data)
	var tree := p.get_tree() if p.is_inside_tree() else null
	if data.stop > 0.0 and tree and SkillCaster.hit_stop_on_for(tree, p):
		GameTime.stop(tree, data.stop, data.stop_scale, 0.0, true)
	return true


## 매 물리 프레임 움직인 뒤 (Player._physics_process): moved = 실제로 간 거리, want = 가려던 거리.
static func after_move(p: Player, moved: Vector2, want: Vector2) -> void:
	if not p.knock.flying():
		return
	var d := HeroKnockData.get_default()
	var len := want.length()
	if len > 1.0 and moved.dot(want / len) < len * d.wall_block and p.knock.wall_hit():
		var tree := p.get_tree() if p.is_inside_tree() else null
		if d.wall_stop > 0.0 and tree and SkillCaster.hit_stop_on_for(tree, p):
			GameTime.stop(tree, d.wall_stop, d.stop_scale)
		Feedback.shake(d.wall_shake)
	if p.is_inside_tree():
		path_hits(p, p.get_tree().get_nodes_in_group(Enemy.GROUP), d)


## 날아가는 길에 닿은 적을 한 번씩 친다: 영웅 평타 피해 × path_damage_mult, 날아가는 쪽 옆으로 밀침. 반환: 이번에 친 수.
static func path_hits(p: Player, enemies: Array, d: HeroKnockData) -> int:
	var aa := p.get_node_or_null("AutoAttack") as AutoAttack
	var stats: BasicAttackData = aa.stats() if aa else null
	var dmg := maxi(roundi((stats.melee_damage if stats else 12) * d.path_damage_mult), 1)
	var fly := p.knock.dir()
	var n := 0
	for e in enemies:
		var en := e as Enemy
		if en == null or not is_instance_valid(en) or en.health == null or en.health.is_dead():
			continue
		var id := en.get_instance_id()
		if p.knock.hit_ids.has(id):
			continue
		var off := en.global_position - p.global_position
		if off.length() > p.body_radius + en.body_radius * en.size_mult + d.path_pad:
			continue
		p.knock.hit_ids[id] = true
		en.hit_power = HitReaction.Power.HEAVY
		en.health.damage(dmg)
		en.hit_power = HitReaction.Power.LIGHT
		var side := fly.orthogonal()
		if off.dot(side) < 0.0:
			side = -side
		en.apply_knockback((side * 0.8 + fly * 0.4).normalized() * d.path_knock)
		if stats:
			HitImpact.on_enemy(en, p.global_position, 3, stats.swing_color)
		n += 1
	return n
