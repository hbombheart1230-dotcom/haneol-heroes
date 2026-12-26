class_name PilsalAnswerMiss
extends RefCounted
## 필살 답을 못 했을 때 (BossPilsalAnswer에서 나눔): 실패 → 마지막 칼 예고 → 반드시 맞는 타. 표시(meta)는 BossPilsalAnswer의 것.


## 답 실패 (답 창 끝 · 셈 실패): 마지막 칼이 반드시 맞는다 (틀이 허락할 때). 화면 어둠은 필살 하늘.
static func fail(e: Enemy, big_missed := false) -> void:
	var f := BossFrame.of(e)
	if f == null or not (f.pilsal_must_hit or BossPilsalAnswer.data_of(e) != null):
		return
	e.set_meta(BossPilsalAnswer.MUST_HIT, true)
	var d := BossPilsalAnswer.data_of(e)
	if big_missed and d and d.no_escape:  # 못 나가는 필살 (죽림공 12-23): 피할 범위를 안 띄운다 — 어디로 내달아도 맞는다
		e.set_meta(BossPilsalAnswer.SURE, true)
	else:
		PilsalRange.start(e)
	BossPilsalSky.rise(e)
	BigBeatCueView.fail(e)
	if big_missed and d and d.missed_text != "":  # 왜 못 풀었나 (12-24: 와키·묵포공도)
		BigBeatCueView.stagger(e, d.missed_text, 1.4, 96, 0.2)
	if big_missed and not PilsalCounterAnswer.on(e):  # 못 푼 필살도 셈은 늘 (12-24)
		PilsalRange.count(e, d != null and d.missed_text != "")


## 마지막 칼 예고 (BossPilsalDodge.on_windup): 실패했으면 이 타는 반드시 맞는다.
static func on_final_windup(e: Enemy) -> void:
	if e.has_meta(BossPilsalAnswer.MUST_HIT) and e.attack:
		e.attack.set_meta(BossPilsalAnswer.ATTACK_MUST, e.get_instance_id())  # 우두머리 id (EnemyAttack은 노드가 아니라 부모가 없음 — 범위 판정에 씀)
		PilsalRange.lock_before(e, e.attack._timer)


## 타격 (EnemyAttackHit.strike): 반드시 맞는 타면 내닫기·무적·영역 밖을 무시하고 맞힌다. 아니면 null (평소 판정).
static func forced(a: EnemyAttack, player: Player) -> Variant:
	if not a.has_meta(BossPilsalAnswer.ATTACK_MUST):
		return null
	var o: Object = instance_from_id(int(a.get_meta(BossPilsalAnswer.ATTACK_MUST)))
	a.remove_meta(BossPilsalAnswer.ATTACK_MUST)
	var e: Enemy = o if is_instance_valid(o) and o is Enemy else null
	var sure := e != null and e.has_meta(BossPilsalAnswer.SURE)
	if e:
		PilsalLateBlow.blow(e, player if sure else null)  # 제 그림 마지막 타 (맞든 피하든)
		PilsalRange.note_hit(e)
	if player == null or player.is_dead():
		return EnemyAttack.Result.MISSED
	if e and not sure and not PilsalRange.hits(e, player):  # 굳은 범위 밖으로 내달아 나갔다: 살기만 (12-17)
		PilsalResult.dodged(e, player)
		PilsalRange.clear(e)
		return EnemyAttack.Result.EVADED
	if e:
		PilsalRange.clear(e)
	return PilsalLateBlow.deal(e, player, a.damage_for(player))
