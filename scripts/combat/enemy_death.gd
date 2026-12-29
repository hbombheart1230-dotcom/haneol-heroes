class_name EnemyDeath
extends RefCounted
## 적 한 마리가 쓰러질 때 일어나는 일 (Enemy._on_died, 체력이 died를 알릴 때 한 번). enemy.gd에서 나눔 (400줄, 동작 같음): 순서 그대로.


static func on_died(e: Enemy) -> void:
	if e.data and e.data.voice and not e.data.defeat_retreat:  # 우두머리 기합: 쓰러짐 (물러나는 장수는 죽는 소리 없음)
		e.data.voice.say(e, &"death")
	if e.attack:
		e.attack.cancel()
	e._stop_charge()  # 달리다 죽은 몸은 그 자리에 선다 (돌진 트윈이 시체를 띠 끝까지 끌고 가던 것) — 쓰러짐·날려감 전에
	if e.brain:
		e.brain.forget()
	e.remove_from_group(Enemy.GROUP)
	EnemySteer.roster += 1
	e.remove_from_group(Enemy.BOSS_GROUP)
	ReviveSwirl.on_died(e); TroopFlinch.on_died(e)  # 신라 무당 둘레면 넋 소용돌이 · 끊김이 보이게: 받던 힘을 거두고 둘레 졸병이 움찔
	AuraTricks.on_owner_died(e)  # 몰이꾼이면 흩어 둔 간격 되돌림
	e.launch.drop_lift(true); AirJuggle.on_died(e)  # 끌려·띄워져 뜬 채 죽으면 바로 내려앉는다 (죽은 몸은 물리가 멈춰 떨어지지 못함, Codex e4ada372)
	var posed := BossFall.start(e) or EnemyRetreat.begin(e) or EnemyFling.kill(e) or EnemyDeathPose.begin(e)  # 살아남은 장수는 물러나 흩어짐, 죽는 동작이 있으면 쓰러졌다 사라진다
	Feedback.enemy_died(e, e._last_hit_dir, e._last_damage, posed)
	e.killed.emit(e)
	if not posed:
		e.queue_free()
