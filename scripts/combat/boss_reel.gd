class_name BossReel
extends RefCounted
## 휘청 게이지와 상관없이 우두머리를 seconds초 휘청이게 한다 (명량: 돌아선 물살에 들어감·대장기가 부서짐).
## 게이지 휘청(EnemyHits.on_poise)과 같은 모습·소리이고, 게이지와 다음 게이지 크기는 건드리지 않는다.
## 광폭 외침 중·죽은 뒤에는 걸리지 않는다. 걸렸으면 true.


static func reel(e: Enemy, seconds: float) -> bool:
	if e == null or not is_instance_valid(e) or e.health.is_dead() or seconds <= 0.0 or BossFrenzyRoar.roaring(e):
		return false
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
