class_name HeroKnockRun
extends RefCounted
## 영웅 날아감·뜸을 거는 곳과 매 프레임 판정 (HeroKnock 상태, HeroKnockData 수치): 우두머리 강타가 맞으면 시작,
## 날아가다 막히면 벽 박힘 → 튕김, 날아가는 길의 적은 한 번씩 영웅 공격으로 친다.

## 영웅 표시: 지금 밀치기가 막히면 튕긴다 (arm_push → after_move).
const PUSH_BOUNCE := &"push_wall_bounce"


## 적 e의 공격 d가 영웅 p를 맞혔다 (피해는 이미 들어감, EnemyActions.control). 날리거나 띄웠으면 true (큰 한 방 밀림 대신).
static func try_start(e: Enemy, d: EnemyAttackData, p: Player, data: HeroKnockData = null) -> bool:
	if data == null:
		data = HeroKnockData.get_default()
	if p == null or p.is_dead() or p.health == null:
		return false
	if p.cc_guard.active() or p.swing_braced():  # 제어 뒤 버팀 중·광개토 버티기는 날지 않는다 (큰 한 방 밀림 규칙 그대로, 독립 검토)
		return false
	var k := data.knock_for(d, e.data != null and e.data.is_boss, e.attack.is_big_hit())
	if PilsalResult.take_fling(e) and k == HeroKnockData.Knock.SLAM:  # 필살 마지막 타: 눌려 눕지 않고 날아간다 (12-24)
		k = HeroKnockData.Knock.FLY
	if k == HeroKnockData.Knock.NONE:
		return false
	var away := p.global_position - e.global_position
	if away.length_squared() < 1.0:
		away = -p.facing
	p._recoil_left = 0.0  # 맞는 순간 작은 밀림 대신 날아감
	p._glide_left = 0.0  # 걷기 쪽 남은 움직임도 (날기 동안 PlayerMove가 안 돌아 일어난 뒤 이어지지 않게, 독립 검토)
	p._swing_left = 0.0
	p._walk_vel = Vector2.ZERO
	p._since_dash_end = 99.0
	p.cc_guard.stop_pull()
	p.hinder.blast.stop()  # 필살 큰 밀기·기억한 내닫기도 (일어난 뒤 이어지지 않게)
	var to := away if k == HeroKnockData.Knock.EDGE else HeroBlow.dir_for(d, away, e.attack.aim_dir, data)  # 칼·돌진·찌르기가 가는 쪽 (12-23)
	p.knock.start(k, to, data, edge_px(p, away, data) if k == HeroKnockData.Knock.EDGE else -1.0)
	p.knock.turn = HeroBlow.turn_for(d, k)
	p.knock.turn_sign = float(-d.sweep_side) if HeroBlow.sweeps(d) else 1.0
	p.knock.hit_ids[e.get_instance_id()] = true  # 친 우두머리는 날아가는 길에서 안 맞는다 (독립 검토)
	var tree := p.get_tree() if p.is_inside_tree() else null
	if data.stop > 0.0 and tree and SkillCaster.hit_stop_on_for(tree, p):
		GameTime.stop_world(tree, data.stop, data.stop_scale, 0.0, true, 0.0, &"hero_knock")
	return true


## 매 물리 프레임 움직인 뒤 (Player._physics_process): moved = 실제로 간 거리, want = 가려던 거리.
static func after_move(p: Player, moved: Vector2, want: Vector2) -> void:
	if p.has_meta(PUSH_BOUNCE):
		push_blocked(p, moved, want)
	if not p.knock.flying():
		return
	var d := HeroKnockData.get_default()
	var len := want.length()
	if len > 1.0 and moved.dot(want / len) < len * d.wall_block:
		p.knock.wall_hit()  # 전장 끝·장애물 (화면 끝 밀침은 끝에 닿으면 HeroKnock.step이 스스로)
	if p.knock.take_wall():
		_wall_feel(p, d)
	if p.is_inside_tree():
		path_hits(p, p.get_tree().get_nodes_in_group(Enemy.GROUP), d)


## 대장 밀치기에 벽 튕김을 건다 (EnemyActions.control 밀치기가 걸린 뒤): 광폭 밀기(BossFrenzyShove가 표시)·버티기 털기·셈 시작 밀치기.
## 만주 밀어내기(wall_slam_root)는 제 벽꽝이 있어 뺀다. 메인 12-14 결정 — 막혔을 때만, 화면 끝까지 밀지는 않음.
static func arm_push(e: Enemy, d: EnemyAttackData, p: Player) -> void:
	if push_bounces(e, d):
		p.set_meta(PUSH_BOUNCE, true)


## 이 밀치기가 벽 튕김을 받나.
static func push_bounces(e: Enemy, d: EnemyAttackData) -> bool:
	if d == null or d.push_distance <= 0.0 or d.wall_slam_root > 0.0:
		return false
	if d.has_meta(PUSH_BOUNCE):
		return true
	var f := BossFrame.of(e)
	return f != null and ((f.brace != null and d == f.brace.attack) or d == f.check_shove_attack)


## 밀리는 동안 매 프레임: 밀리는 쪽으로 가려던 만큼의 wall_block 비율도 못 갔으면 (벽·장애물·전장 끝) 밀림을 끊고 튕긴다.
static func push_blocked(p: Player, moved: Vector2, want: Vector2) -> void:
	var pd := p.cc_guard.pull_dir()
	if pd == Vector2.ZERO or p.knock.active():
		p.remove_meta(PUSH_BOUNCE)
		return
	var d := HeroKnockData.get_default()
	var along := want.dot(pd)
	if along > 1.0 and moved.dot(pd) < along * d.wall_block:
		p.remove_meta(PUSH_BOUNCE)
		p.cc_guard.stop_pull()
		p.knock.bounce_off(pd, d)


## 벽 박힘 느낌: 멈춤·흔들림 (화면 끝 밀침이면 더 세게 + 화면을 벽 쪽으로 차고 꽝 소리).
static func _wall_feel(p: Player, d: HeroKnockData) -> void:
	var edge := p.knock.kind == HeroKnockData.Knock.EDGE
	var stop := d.edge_wall_stop if edge else d.wall_stop
	var tree := p.get_tree() if p.is_inside_tree() else null
	if stop > 0.0 and tree and SkillCaster.hit_stop_on_for(tree, p):
		GameTime.stop_world(tree, stop, d.stop_scale, 0.0, false, 0.0, &"hero_knock_land")
	var fb := Feedback.instance
	if not edge:
		Feedback.shake(d.wall_shake)
		if fb:
			for sfx in d.edge_sfx:
				fb.play(sfx, 0.0)  # 강타 날아감 전장 끝도 같은 꽝 소리 (메인 12-14)
		return
	if fb == null:
		return
	var into := -p.knock.dir()  # 튕겨 나오는 쪽의 반대 = 벽
	Feedback.vfx_burst(d.edge_vfx, p.global_position + into * p.body_radius, -into)  # 먹 터짐 (벽에서 되튀는 쪽으로)
	fb.add_trauma(d.edge_shake, into)
	fb.kick(into, d.edge_kick_px)
	for sfx in d.edge_sfx:
		fb.play(sfx, 0.0)


## 화면 끝까지 거리 (EDGE): 흔들림 뺀 지금 화면에서 가장자리 여백·몸 반지름·HUD 몫을 뺀 안쪽 사각형까지 dir로. 카메라가 없으면 -1.
static func edge_px(p: Player, dir: Vector2, d: HeroKnockData) -> float:
	var inner := inner_view(p, d)
	return ray_to_edge(p.global_position, dir, inner) if inner.has_area() else -1.0


## 흔들림 뺀 지금 화면에서 가장자리 여백·몸 반지름·HUD 몫을 뺀 안쪽 사각형. 카메라가 없으면 빈 사각.
static func inner_view(p: Player, d: HeroKnockData) -> Rect2:
	var vp := p.get_viewport() if p.is_inside_tree() else null
	var r := CameraView.rect(vp)
	if r.size.x <= 0.0:
		return Rect2()
	var f := Feedback.feel_data()
	var top := f.hud_top_px / 1280.0 * r.size.y if f else 0.0  # HUD 몫 (720x1280 기준 화면 px → 지금 화면 비율)
	var bottom := f.hud_bottom_px / 1280.0 * r.size.y if f else 0.0
	var pad := d.edge_margin + p.body_radius
	return Rect2(r.position + Vector2(pad, pad + top), r.size - Vector2(pad * 2.0, pad * 2.0 + top + bottom))


## 순수 계산: from에서 dir로 사각형 rect 가장자리까지 거리 (from이 밖이거나 dir이 0이면 0).
static func ray_to_edge(from: Vector2, dir: Vector2, rect: Rect2) -> float:
	if dir.length_squared() < 0.0001 or rect.size.x <= 0.0 or rect.size.y <= 0.0 or not rect.has_point(from):
		return 0.0
	var n := dir.normalized()
	var t := INF
	if n.x > 0.0001:
		t = minf(t, (rect.end.x - from.x) / n.x)
	elif n.x < -0.0001:
		t = minf(t, (rect.position.x - from.x) / n.x)
	if n.y > 0.0001:
		t = minf(t, (rect.end.y - from.y) / n.y)
	elif n.y < -0.0001:
		t = minf(t, (rect.position.y - from.y) / n.y)
	return maxf(t, 0.0)


## 날아가는 길에 닿은 적을 한 번씩 친다: 영웅 평타 피해 × path_damage_mult, 날아가는 쪽 옆으로 밀침. 반환: 이번에 친 수.
static func path_hits(p: Player, enemies: Array, d: HeroKnockData) -> int:
	var aa := p.get_node_or_null("AutoAttack") as AutoAttack
	var stats: BasicAttackData = aa.stats() if aa else null
	var dmg := maxi(roundi((stats.melee_damage if stats else 12) * d.path_damage_mult), 1)
	var fly := p.knock.dir()
	var n := 0
	for e in enemies:
		var en := e as Enemy
		if en == null or not is_instance_valid(en) or en.health == null or en.health.is_dead() or EnemyLeap.is_hidden(en):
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
