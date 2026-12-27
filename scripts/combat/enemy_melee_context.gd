class_name EnemyMeleeContext
extends RefCounted
## 근접 똑똑하게 (EnemyAIData ㉮㉯㉰): 난이도·남은 쿨다운·영웅 속도를 두뇌·공격에 알린다. 매 물리 틱 Enemy._physics_process가 부른다.
## enemy.gd에서 나눔 (400줄, 동작 같음): 값은 Enemy 그대로, 여기는 그 계산만.


static func apply(e: Enemy) -> void:
	var p := MetaRef.valid(e.target) as Player
	if e.brain:
		e.brain.level = e.difficulty_level
		e.brain.ready_in = e.attack.cooldown_left() if e.attack else 0.0
		e.brain.hero_vel = p.velocity if p else Vector2.ZERO
		EnemySteer.sense(e)
	if e.attack:
		e.attack.tell_level = e.difficulty_mode
		var light := e.plain_melee() and (e.data == null or e.data.max_hp <= Enemy.AI.lead_aim_max_hp)  # 가벼운 근접 잡몹 (앞질러 조준·접근 중 공격 준비 대상)
		var ts := TellShowData.get_default()
		var on := EnemyAIData.on(Enemy.AI.lead_aim_level, e.difficulty_level) and light and not (ts.no_lead_aim and ts.no_floor(e.difficulty_mode))  # ① 가에선 앞질러 겨누지 않음
		e.attack.lead_k = Enemy.AI.lead_aim_k if on else 0.0
		e.attack.walkup_slam = Enemy.AI.walkup_slam
		e.attack.slam_leap = Enemy.AI.slam_leap and e.attack.data.kind == EnemyAttackData.Kind.SLAM and e.plain_melee() \
			and not (e.data and (e.data.is_elite or e.data.is_boss))  # 내려치기 졸병: 예고 끝에 원 가장자리로 뛰어듦 (EnemySteer.slam_leap)
		e.attack.walkup_bonus = Enemy.AI.walkup_bonus if EnemyAIData.on(Enemy.AI.walkup_level, e.difficulty_level) and light else 0.0
		e.attack.lead_max = Enemy.AI.lead_aim_max
		e.attack.lead_min_windup = Enemy.AI.lead_aim_min_windup
