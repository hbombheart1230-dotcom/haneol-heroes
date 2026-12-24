class_name TellSound
extends RefCounted
## 예고 소리의 세기를 친 적의 급으로 (소리 점검 12-24): 졸병·정예·대장이 같은 예고음을 같은 크기로 내서 대장의 큰 수가 떼 속에 묻혔다.
## 소리 종류(예고음 하나 규칙·지옥의 종류별 소리)는 그대로 — 급이 높을수록 크고 낮게, 떼 소리에 밀리지 않게만.
## 대장의 큰 한 방(BigHit)은 떼 소리도 잠깐 낮춘다. 값은 TellShowData.

## 정예·대장 예고음을 마지막으로 낸 때 (실제 초): 심장 소리가 비켜 준다.
static var last_tell := -INF

enum Rank { TROOP, ELITE, BOSS }


static func rank(e: Enemy) -> Rank:
	match CommanderMoves.tier_of(e):
		CommanderMoves.Tier.BOSS:
			return Rank.BOSS
		CommanderMoves.Tier.NONE:
			return Rank.TROOP
	return Rank.ELITE


## 지금 중요한 소리(정예·대장 예고, 필살·크게 맞음 같은 큰 순간)가 나는 중인가.
static func speaking(within: float) -> bool:
	return Time.get_ticks_msec() / 1000.0 - last_tell < within or SfxFocus.left > 0.0


## 치는 순간: 졸병은 예전 그대로 (대형은 한 묶음 소리), 정예·대장의 칼과 내려침은 떼 위로.
static func strike(e: Enemy, d: EnemyAttackData) -> void:
	var r := rank(e)
	var kind := EnemyActions.sfx_for(d, false)
	if r == Rank.TROOP:
		EnemyActions.play_sfx(d, false, e != null and e.formation != null)
	elif Feedback.instance and kind != &"":
		var s := TellShowData.get_default()
		var boss := r == Rank.BOSS
		FeedbackAudio.play(Feedback.instance, kind, 0.06, 0.88 if boss else 0.95, 0.0, s.boss_strike_db if boss else s.elite_strike_db, true)


static func play(e: Enemy, kind: StringName) -> void:
	var fb := Feedback.instance
	if fb == null or kind == &"":
		return
	var d := TellShowData.get_default()
	var r := rank(e)
	if r == Rank.TROOP:
		fb.play(kind, 0.06)
		return
	var boss := r == Rank.BOSS
	last_tell = Time.get_ticks_msec() / 1000.0
	FeedbackAudio.play(fb, kind, 0.06, d.boss_pitch if boss else d.elite_pitch, 0.0, d.boss_db if boss else d.elite_db, true)
	if boss:
		var fx := e.data.attack_fx
		var el := fx.element_set() if fx else null
		if el:
			SoundSlots.play_key(StringName(d.element_tell.get(el.element, &"")))
	if boss and e.attack and BigHit.is_big(e.attack.data):
		SfxFocus.hold(d.boss_focus_db, d.boss_focus_time)
