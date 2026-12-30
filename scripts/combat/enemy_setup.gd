class_name EnemySetup
extends RefCounted
## 적이 나무에 들어올 때(Enemy._ready) 데이터(EnemyData)로 몸을 갖춘다: 수치·체력·예고 공격·움직임 판단·그림,
## 맞는 반응·무게 등급. 모든 적 공통 (종류별 차이는 데이터와 EnemyBehaviourData가 가른다).
## enemy.gd에서 나눔 (400줄, 동작 같음).


static func apply(e: Enemy) -> void:
	var data := e.data
	if data:
		e.move_speed = data.move_speed
		e.contact_damage = data.contact_damage
		e.body_radius = data.body_radius
		if data.blocks_hero:
			e.collision_layer |= 16  # 장애물 층: 영웅 몸(mask 16)이 막힌다 (목책, 독립 검토: 막아 두기인데 영웅이 지나가던 것)
		var duel := BossDuelData.of_data(data)  # 맞서는 장수: 영웅만 한 몸 (와키자카)
		e.size_mult *= duel.size_mult if duel else (Enemy.ai_data().boss_size_mult if data.is_boss else (Enemy.ai_data().mid_boss_size_mult if data.boss_feel else 1.0))  # 우두머리 크게
		e.art_mult = CommanderSize.look(data)  # 크기 기준표: 그림만 (판정 그대로)
		e.move_speed *= e.speed_mult * (e.affix.speed_mult if e.affix else 1.0)
		e.health.max = maxi(roundi(data.max_hp * e.hp_mult * (e.affix.hp_mult if e.affix else 1.0)), 1)
		e.health.current = e.health.max
		FrenzyRoll.setup(e)  # 우두머리 광폭 시작 뽑기: 총량 고정 체력·문턱 멈춤 (12-22)
		_attack(e, data)
		var melee := data.preferred_range <= 0.0 and not data.is_boss and not data.is_elite
		e.brain = EnemyBrain.new(Enemy.AI, data.behaviour, e._seed_id(), melee)
		if e.has_meta(&"sweep"):  # 휩쓸기 무리: 한쪽으로 곧장 지나간다
			e.brain.sweep_dir = e.get_meta(&"sweep")
			e.brain.sweep_left = Enemy.AI.wall_time
		if data.blocks_enemy_shots:
			e.add_to_group(ShotCover.GROUP)  # 적 탄을 막는 엄폐물
		if data.is_boss or data.boss_feel:  # 중간 보스도 화면 위 체력 띠
			e.add_to_group(Enemy.BOSS_GROUP)
		if data.sprite_sheet:
			e.sprite = EnemySprite.setup(e)
		EnemyClones.setup(e)  # 분신 (진짜·가짜)
		EnemyDashCopy.setup(e)  # 내닫기 따라 하기
		GroupCharge.setup(e)  # 떼 함성 돌격
	e.reaction = HitReaction.new(Feedback.feel_data().reaction_data(), HitReaction.tier_of(data, e.affix != null, e.hp_mult))
	e.reaction.weight = data.hit_weight if data else null
	e.reaction.stagger_override = data.stagger_time if data else -1.0
	e.poise = EnemyPoise.new(e.reaction.tier, e.health.max, Enemy.AI)


## 예고 공격: 무리 동작(behaviour)의 패턴이 있으면 그것, 없으면 데이터 패턴, 한 가지면 첫 공격 시점을 흩어 둔다.
static func _attack(e: Enemy, data: EnemyData) -> void:
	var beh := data.behaviour
	var pats: Array[EnemyAttackData] = beh.patterns if beh and not beh.patterns.is_empty() else data.patterns
	var atk: EnemyAttackData = beh.attack if beh and beh.attack else data.attack
	if not pats.is_empty():
		var shoots := pats[0].kind == EnemyAttackData.Kind.SHOOT  # 원거리 대장: 나오자마자 (값 EnemyAIData.ranged_first_wait_*)
		e.attack = EnemyAttack.new(pats[0], FirstWait.of(e.ai_seed, Enemy.AI, true) if shoots else 1.0)
		e.attack.area_mult = data.attack_area
		e.attack.set_patterns(pats)
	elif atk:
		# 첫 공격 시점을 흩어 놓아 한꺼번에 예고하지 않게 한다.
		e.attack = EnemyAttack.new(atk, FirstWait.of(e.ai_seed, Enemy.AI, atk.kind == EnemyAttackData.Kind.SHOOT))
		e.attack.first_shot_free = Enemy.AI.volley_first_free and atk.volley
	if e.attack:
		e.attack.ai = Enemy.AI
		e.attack.tell_level = e.difficulty_mode  # 고른 난이도의 예고 보이기 (스포너가 _ready 전에 넣는다, 첫 예고부터)
		e.attack.shot_gate = PocketGuard.shot_ok.bind(e)  # 주머니·화면 밖에서는 쏘지 않음 (우두머리급은 shot_ok가 통과)
	CommanderBasic.attach(e)  # 표에 있는 대장: 기술 사이 칼질 (12-22 시마즈 시안)
	CommanderKit.apply(e)  # 정예·중간 우두머리: 빠른 작은 공격 + 느린 큰 공격, 피한 자리 이어치기 (CommanderThreatData)
	if e.attack and BigHit.applies_to(e):  # 큰 한 방: 예고 있는 큰 공격은 영웅 최대 체력 대비 (BigHitData), 보스 틀이면 필살 사슬만
		e.attack.hit_damage = func(d: EnemyAttackData, p: Player) -> int: return BossFrame.hit_damage(e, d, p)
	if e.attack and data.is_boss:  # 다른 적 예고가 떠 있으면 큰 한 방 예고를 잠깐 미룸 (BossHushData.defer_max, 안 '가')
		e.attack.big_defer = func() -> bool: return FoeHuntControl.defers(e) or BossDebuff.defers(e) or BossHush.defer(e) or BossFairGate.unread_held(e) or TellTurn.boss_waits(e)  # + 끌어온 뒤 못 읽는 수 잠깐 없음 (틀만)
	if e.attack and not data.is_boss:  # 졸병·정예·중장 돌진은 몸이 닿을 때 친다 (ChargeRun, 대장은 예고 끝)
		e.attack.set_meta(ChargeRun.ON, true)
	if e.attack and not data.is_boss:  # 우두머리 큰 한 방 동안 새 공격 멈춤 (BossHushData)
		e.attack.hush_hold = func() -> bool: return BossHush.gate(e) or CommanderSpacing.holds(e) or (e.brain and e.brain.squad_holds()) or TellTurn.holds(e)  # 졸병 무리의 차례 (GruntSquads) + 적장끼리 같은 순간 치지 않게 (12-10)
		e.attack.fire_hold = func() -> bool: return BossFairGate.fire_held(e)  # 틀 우두머리 큰 수 예고 동안 쏘지 않고 기다림 (12-13)
	if e.attack and data.fire_on_beat:  # 북잡이가 치는 동안은 마지막 박자에만 (DrumVolley.strike가 겨눔을 시작)
		e.attack.beat_hold = func() -> bool: return DrumVolley.drumming_near(e)
	BufferMark.attach(e)  # 버퍼(북·나팔·방울·징)는 머리 위 표시 (TroopLinkData.marks)
	if data.drum_volley and e.get_node_or_null("DrumVolley") == null:
		DrumVolley.attach(e, data.drum_volley)
	if data.mirror_copy and e.get_node_or_null(NodePath(String(ShadowMirror.NODE))) == null:
		ShadowMirror.attach(e, data.mirror_copy)
