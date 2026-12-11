class_name BossReel
extends RefCounted
## 휘청 게이지와 상관없이 우두머리를 seconds초 휘청이게 한다 (명량: 돌아선 물살에 들어감·대장기가 부서짐).
## 게이지 휘청(EnemyHits.on_poise)과 같은 모습·소리이고, 게이지와 다음 게이지 크기는 건드리지 않는다.
## 광폭 외침 중·단계 전환 무적(phase_invuln) 중·죽은 뒤에는 걸리지 않는다. 걸렸으면 true.
## 격노 단계의 게이지 휘청 면역(poise.immune_left)은 일부러 무시한다: 이 휘청은 영웅이 만든 상(물살로 끌어냄·깃발 꺾기)이라
## 받은 피해로 쌓이는 게이지 휘청과 다르다 (설계 kurushima_boss_12-03.md 3·4장).


static func reel(e: Enemy, seconds: float) -> bool:
	if e == null or not is_instance_valid(e) or e.health.is_dead() or seconds <= 0.0 or BossFrenzyRoar.roaring(e) 			or e.phase_invuln > 0.0:
		return false
	if SwingThrough.defers(e):  # 틀 우두머리 예고 중: 친 뒤에 휘청 (끝까지 휘두름)
		SwingThrough.later(e, &"reel", func() -> void: reel(e, seconds))
		return true
	var fb := Feedback.instance
	if fb and fb.feel.impact_data().stagger_gugak != &"":
		fb.play(fb.feel.impact_data().stagger_gugak, 0.0)
	e._stun_left = maxf(e._stun_left, seconds)
	if e.attack:
		e.attack.cancel()
	e._stop_charge()
	if e.reaction and e.sprite:
		e.reaction.anim_left = e.reaction.data.hit_anim_time
		EnemySprite.start_hit(e)
	Feedback.poise_broken(e.global_position, false)
	return true
