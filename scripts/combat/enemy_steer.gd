class_name EnemySteer
extends RefCounted
## 적의 이동 (Enemy에서 나눔): 쫓기·거리 유지·서로 밀어내기, 공격 중 움직임, 장애물 돌아가기. 상태는 Enemy에 그대로.


## 거리 유지형의 여유 (preferred_range ± 이만큼은 멈춤, 안쪽이면 물러남). steps_in도 같은 값.
const RANGE_BAND := 40.0


## 이번 프레임 이동 속도. neighbors는 분리 계산용 주변 적 목록.
static func chase(e: Enemy, neighbors: Array) -> Vector2:
	if e.has_meta(BossDebuff.META) and BossDebuff.of(e) is BossCage:  # 제가 세운 방패 우리 안으로 걸어 들어가지 않는다 (29)
		return Vector2.ZERO
	if e.target == null or not is_instance_valid(e.target) or e.health.is_dead():
		return Vector2.ZERO
	var dash := BossChaseDash.velocity_of(e)  # 따라붙는 내닫기 중 (우두머리·중간 우두머리)
	if dash != Vector2.INF:
		return dash
	var step := BossFrameStep.velocity_of(e)  # 보스 틀: 회복 끝에 옆으로 비켜 섬
	if step != Vector2.INF:
		return step
	var pair := BossEscortWalk.velocity_of(e)  # 호위: 대장 곁으로 걸어와 섬 · 대장: 비켜선 자리에 섬
	if pair != Vector2.INF:
		return pair
	var march := ShieldMarch.velocity_of(e)  # 방패 무리: 앞장선 방패병과 뒤에 숨은 졸병·활
	if march != Vector2.INF:
		return march
	if e.formation:  # 대형 구성원: 자기 자리로 (줄 유지는 FormationBrain)
		return e.formation.steer(e)
	var gallop := GallopRun.velocity_of(e)  # 졸병 기마: 달려와 서고, 노려보다 돌진 (37)
	if gallop != Vector2.INF:
		return gallop
	var to_target := e.target.global_position - e.global_position
	var dir := to_target.normalized() if to_target.length_squared() > 1.0 else Vector2.ZERO
	var speed_k := 1.0
	var catchup := OffscreenCatchup.mult(e)  # 화면 밖에 오래 있으면 빨리 다가옴 (12-10)
	# 거리 유지형(궁수): 너무 가까우면 물러나고, 적당하면 멈춘다. 화면 밖이면 화면 안 사격 자리까지 그냥 다가온다.
	if e.data and e.data.preferred_range > 0.0 and catchup <= 1.0 and not steps_in(e, to_target.length()):
		var d := to_target.length()
		var keep := e.data.preferred_range + StageSmarts.ranged_keep_add()  # 전장 똑똑함: 활 진형 거리 지키기
		if d < keep - RANGE_BAND:
			dir = Vector2.ZERO if OffscreenCatchup.hold_edge(e, -dir) else -dir
		elif d <= maxf(keep + RANGE_BAND, PocketGuard.far_stand(e)):
			dir = Vector2.ZERO
	if e.brain:
		dir = e.brain.steer(dir, to_target.length())
		speed_k = e.brain.speed_k
		if e.brain.sweep_left <= 0.0 and Enemy.AI.stand_off_band > 0.0:
			var stop: float = e.body_radius * e.size_mult + ((MetaRef.valid(e.target) as Player).body_radius if MetaRef.valid(e.target) is Player else 22.0) \
				+ Enemy.AI.stand_off_margin + (e.data.reach_px if e.data else 0.0)
			stop = maxf(stop, BossHush.keep_dist(e))  # 우두머리 큰 한 방 동안 멈춘 적: 닿지 않는 거리에서 기다림
			stop = maxf(stop, outside_reach(e))  # 손 밖에서 드나들기 (명량 화염 무사)
			dir = EnemyBrain.stand_off(dir, to_target.normalized(), to_target.length(), stop, Enemy.AI.stand_off_band)
		var g := guard_goal(e)
		if g != Vector2.INF:  # 덩치로 막아서기 (묵포도도 괴물): 영웅과 지킬 아군 사이로
			var to_g := g - e.global_position
			dir = to_g.normalized() if to_g.length() > 24.0 else Vector2.ZERO
	dir = PocketGuard.way_in(e, dir)  # 쏘는 졸병: 화면 밖이면 걸어 들어온다 (12-29)
	var push := Vector2.ZERO
	var me := e.global_position  # 적마다 둘레 적 모두를 돈다 (무리²): 내 자리·반경은 한 번만 읽고, 먼 적은 제곱 거리로 먼저 거른다
	var r := maxf(e.separation_radius, e.brain.squads.body_gap) if e.brain and e.brain.in_squad() else e.separation_radius  # 떠돌이 졸병끼리 몸 하나 넘게 벌린다 (12-25)
	var gate := r * r * 1.0001  # 거름은 넉넉히 — 아래 원래 판정(d < r)이 그대로 정한다 (값 그대로, 끊김 12-07)
	for n in neighbors:
		if not is_instance_valid(n):  # 같이 쓰는 목록: 지워진 적은 형 바꾸기 전에 건너뜀
			continue
		var other := n as Node2D
		if other == null or other == e:
			continue
		var off := me - other.global_position
		if off.length_squared() >= gate:
			continue
		var d := off.length()
		if d > 0.001 and d < r:
			push += off / d * (1.0 - d / r)
	push = push * (e.brain.squads.body_push if e.brain and e.brain.on_ring else e.separation_strength) + CommanderSpacing.push(e)  # 적장끼리 몸 간격·영웅 둘레 각 (사용자 12-10 몰매)
	return (dir + push).limit_length(1.0) * e.move_speed * e.speed_scale() * speed_k * catchup


## 떠돌이 졸병을 작은 대형에 알린다 (Enemy._melee_context가 매 틱).
static func sense(e: Enemy) -> void:
	var b := e.brain
	b.hit_age = e.reaction.hurt_age if e.reaction else INF
	b.grunt = e.formation == null and (e.data == null or (not e.data.is_elite and e.data.boss_feel == null))
	b.me = e.global_position
	var t := MetaRef.valid(e.target) as Player  # 풀숲에 속아 헛자리를 쫓는 적은 무리에서 빠져 저 혼자 간다 (GrassHide)
	var sp := e.get_parent() as EnemySpawner
	# 막 맞아서 못 치는 것으로 치는 것은 들어온 졸병만: 줄에서 쏘이는 무리는 도리어 들어온다 (먼 데서 쏘는 세종, 4군)
	if e.attack and t and not ShieldMarch.bound(e) and b.in_squad() and b.sweep_left <= 0.0 and not (b.ready_in <= b.squads.lead and FarAnswers.rushing(e)):  # 휩쓸고 지나가거나, 먼 데서 맞고 내닫는 적은 제 길로
		if GruntSquads.quiet_for(EnemyAttack.now_sec()) > 0.5 and (TellUnderUi.banner_holding() or SetPieceHush.holding() or BossHush.holds(e)):  # 조용할 때만 묻는다 (싸게)
			GruntSquads.hush(EnemyAttack.now_sec())
		GruntSquads.report(b.id, b.squads, EnemyAttack.now_sec(), t.global_position, t.walk_area,
			b.me, b.ready_in if b.on_ring or b.hit_age >= b.squads.hit_stay else b.squads.beaten, e.attack.windup_serial, sp.formations if sp else [], e.difficulty_mode, e.attack, CommanderSpacing.is_big(e))
	else:
		if b.grunt and b.melee and e.attack and e.attack.state == EnemyAttack.State.WINDUP:  # 무리 밖의 졸병이 치는 것도 조용하지 않은 것
			GruntSquads.hush(EnemyAttack.now_sec())
		GruntSquads.forget(b.id)
		b.on_ring = false


## 거리 두는 우두머리가 지금 고른 공격이 그 거리에서 안 닿으면 칠 때만 다가선다 (참이면 거리 유지를 건너뜀).
## 4군 6진 이만주(preferred_range 340)가 근접 공격(닿는 거리 220)을 고른 채 화면 끝에서 물러나지도 다가서지도 못해
## 영웅이 220~300에 있으면 18초 안 치던 것 (세종 씨앗 11, fix/sejong-boss-stall-1213). 쉬는 동안은 그대로 거리를 둔다.
static func steps_in(e: Enemy, dist: float) -> bool:
	var a := e.attack
	if e.data == null or not e.data.is_boss or a == null or a.data == null or a.state != EnemyAttack.State.READY:
		return false
	if a.cooldown_left() > 0.0 or a.hold_left > 0.0 or (e.brain and e.brain.ready_in > 0.0):
		return false
	return a.data.trigger_range < dist and a.data.trigger_range < e.data.preferred_range - RANGE_BAND


## 손 밖에서 드나들기: 쉬는 동안 머물 거리 (영웅 중심에서). 꺼져 있거나 공격이 곧이면 0.
static func outside_reach(e: Enemy) -> float:
	var beh := e.brain.beh if e.brain else null
	if beh == null or beh.keep_outside_reach <= 0.0 or e.brain.ready_in <= beh.keep_outside_lead or not (MetaRef.valid(e.target) is Player):
		return 0.0
	var reach := PlayerReach.now(MetaRef.valid(e.target) as Player) if MoveTier.reads(e) else beh.keep_outside_fixed  # 보통: 영웅 손 길이를 안 보고 늘 같은 거리
	return reach + e.body_radius * e.size_mult + beh.keep_outside_reach


## 덩치로 막아서기: 쉬는 동안 영웅과 지킬 아군(무리의 다른 중간 우두머리 중 영웅에게 가장 가까운 것) 사이 guard_frac 자리.
## 꺼져 있거나 공격이 곧이거나 지킬 아군이 없으면 INF.
static func guard_goal(e: Enemy) -> Vector2:
	var beh := e.brain.beh if e.brain else null
	if beh == null or not beh.guard_ally or not MoveTier.allies(e) or e.brain.ready_in <= beh.keep_outside_lead or not (MetaRef.valid(e.target) is Player):
		return Vector2.INF  # 덩치로 막아서기 = 아군과 합 (지옥부터)
	var p := (MetaRef.valid(e.target) as Player).global_position
	var best: Enemy = null
	for n in e.get_tree().get_nodes_in_group(Enemy.GROUP):
		var o := n as Enemy
		if o and o != e and o.data and o.data.boss_feel and not o.data.is_boss and not o.health.is_dead() \
				and (best == null or o.global_position.distance_squared_to(p) < best.global_position.distance_squared_to(p)):
			best = o
	return p.lerp(best.global_position, beh.guard_frac) if best else Vector2.INF


## 공격 중 움직임 (물러나며 쏘기만, 나머지는 제자리).
static func busy(e: Enemy) -> Vector2:
	CommanderFormation.tick(e)
	if e.brain == null:
		return Vector2.ZERO
	var a := e.attack
	var drag := BossDragRun.riding(e)  # 올가미로 영웅을 끌고 달리는 중 (29)
	if drag:
		return drag.way * drag.speed()
	var back := BossCage.back_off(e)  # 방패 우리: 제 우리에 들지 않게 예고 앞머리에 뒤로 물러섬 (29)
	if back != Vector2.ZERO:
		return back
	var ride := RiderStance.busy_velocity(e) if e.data and e.data.stance else Vector2.INF  # 기마 중장: 돌진 예고는 제자리에서, 달린 뒤 버티고 돌아선다 (37)
	if ride != Vector2.INF:
		return ride
	var gallop := GallopRun.busy_velocity(e)  # 졸병 기마: 같은 짜임
	if gallop != Vector2.INF:
		return gallop
	if a and a.state == EnemyAttack.State.WINDUP and a.slam_leap and a.windup_left() <= Enemy.AI.slam_leap_time:
		return slam_leap(e, a)
	if a and a.state == EnemyAttack.State.WINDUP and a.walkup_px < 0.0:  # 물러나며 베기: 줄어든 예고라도 칠 때 그 자리에
		return Vector2.ZERO if a._holding else a.aim_dir * a.walkup_px / maxf(a._windup_total, 0.1)
	if a and a.state == EnemyAttack.State.WINDUP and a.walkup_px > 0.0:  # 접근 중 공격 준비: 예고 동안 도착 자리로 걷는다
		return a.aim_dir * a.walkup_px / maxf(a.data.windup, 0.1)
	var step := AttackTrack.step_velocity(e)  # 따라 겨눔: 굳기 전까지 내딛는다
	if step != Vector2.ZERO:
		return step
	return e.brain.busy_dir(e.attack, dir_to_target(e)) * e.move_speed * e.speed_scale() + CommanderFormation.settle(e)


## 내려치기 뛰어들기 (EnemyAIData.slam_leap): 남은 예고 동안 겨눈 원 가장자리(반지름 + gap)에 닿을 속도. 이미 그 안이면 서 있음.
## 영웅 지금 자리에서 slam_leap_keep 안으로는 안 들어간다 (영웅을 밀지 않게). 막히면 move_and_slide가 거기 세운다.
const LEAP_FROM := &"slam_leap_from"


static func shift_leap(e: Enemy, step: Vector2) -> void:  # 예고가 밀린 몸을 따라 옮겨 감 (TellDrift): 뛴 거리 셈은 이어진다
	var from: Array = e.get_meta(LEAP_FROM, [])
	if from.size() == 2:
		e.set_meta(LEAP_FROM, [from[0] + step, from[1] + step])


static func slam_leap(e: Enemy, a: EnemyAttack) -> Vector2:
	var ai := Enemy.AI
	var to := a.target_point - e.global_position
	var d := to.length()
	var step := d - (a.data.radius + ai.slam_leap_gap)
	if d < 1.0 or step <= 0.0:
		return Vector2.ZERO
	var dir := to / d
	var from: Array = e.get_meta(LEAP_FROM, [])
	if from.size() != 2 or from[1] != a.target_point:  # 이번 예고의 뛰기 시작 자리 (예고마다 겨눈 자리가 새로)
		from = [e.global_position, a.target_point]
		e.set_meta(LEAP_FROM, from)
	step = minf(step, maxf(ai.slam_leap_max_px - (from[0] as Vector2).distance_to(e.global_position), 0.0))  # 한 번 뛰기 합이 이만큼 (먼 내려치기는 거기서 휘두름)
	var p := MetaRef.valid(e.target) as Node2D
	if p:  # 뛰는 줄 위·곁의 영웅에게 keep 안으로 들어가지 않는다 (가운데 서 있어도 뚫고 지나가지 않게, 검토)
		var rel := p.global_position - e.global_position
		var along := rel.dot(dir)
		var side := absf(rel.cross(dir))
		if along > 0.0 and side < ai.slam_leap_keep:
			step = minf(step, maxf(along - sqrt(ai.slam_leap_keep * ai.slam_leap_keep - side * side), 0.0))
	if step <= 0.0:
		return Vector2.ZERO
	var speed := minf(step / maxf(a.windup_left(), 1.0 / 60.0), e.move_speed * ai.slam_leap_speed_mult)  # 밀려났다 돌아와도 한 틀에 날아오지 않게 (못 닿으면 그 자리에서 휘두름)
	return dir * speed


## 뛰기(HOP) 방향: 영웅 쪽 단위 벡터, hop_stop이 있으면 남은 거리 ÷ 한 번 뛰는 거리로 줄인다 (FormationBrain.hop_dir과 같은 약속).
static func hop_dir(e: Enemy) -> Vector2:
	var b := e.brain.beh if e.brain else null
	if b == null or b.hop_stop <= 0.0 or e.target == null or not is_instance_valid(e.target):
		return dir_to_target(e)
	var d := e.target.global_position - e.global_position
	return d.normalized() * clampf((d.length() - b.hop_stop) / maxf(b.hop_distance, 1.0), 0.0, 1.0) if d.length_squared() > 1.0 else Vector2.ZERO


static func dir_to_target(e: Enemy) -> Vector2:
	if e.target == null or not is_instance_valid(e.target):
		return Vector2.ZERO
	var d := e.target.global_position - e.global_position
	return d.normalized() if d.length_squared() > 1.0 else Vector2.ZERO


## 장애물에 부딪혔으면 잠시 가장자리를 따라 돈다 (길 찾기 없이 직진하는 적이 끼지 않게).
static func note_obstacle(e: Enemy) -> void:
	for i in e.get_slide_collision_count():
		var col := e.get_slide_collision(i)
		var body := col.get_collider() as Node
		if body and body.is_in_group(Obstacles.GROUP):
			e._detour_normal = col.get_normal()
			e._detour_left = 0.4
			return


## 모든 적 목록 (무리가 바뀔 때만 새로 만든다: 적마다 걸음마다 새 배열을 만들던 것, 2026-12-03 한가한 틀).
## roster는 Enemy가 무리에 들고(add_to_group)·죽고(remove_from_group)·나무에서 빠질 때 올린다 — 시뮬처럼 한 틀에 여러 걸음을
## 손으로 돌려도, 죽은 자리에 새 적이 나와 수가 같아도 맞게 (검토). 다른 나무(시험)면 새로.
static var roster := 0
static var _peers: Array[Node] = []
static var _peers_roster := -1
static var _peers_tree: SceneTree


static func peers(tree: SceneTree) -> Array[Node]:
	var n := tree.get_node_count_in_group(Enemy.GROUP)  # 적 스크립트 밖에서 무리를 바꾼 것(시험)도 잡게
	if roster != _peers_roster or tree != _peers_tree or n != _peers.size():
		_peers = tree.get_nodes_in_group(Enemy.GROUP)
		_peers_roster = roster
		_peers_tree = tree
	return _peers
