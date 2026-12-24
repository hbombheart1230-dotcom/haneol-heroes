class_name TellSound
extends RefCounted
## 예고 소리의 세기를 친 적의 급으로 (소리 점검 12-24): 졸병·정예·대장이 같은 예고음을 같은 크기로 내서 대장의 큰 수가 떼 속에 묻혔다.
## 소리 종류(예고음 하나 규칙·지옥의 종류별 소리)는 그대로 — 급이 높을수록 크고 낮게, 떼 소리에 밀리지 않게만.
## 대장의 큰 한 방(BigHit)은 떼 소리도 잠깐 낮춘다. 값은 TellShowData.

enum Rank { TROOP, ELITE, BOSS }


static func rank(e: Enemy) -> Rank:
	if e == null or e.data == null:
		return Rank.TROOP
	if e.data.is_boss:
		return Rank.BOSS
	return Rank.ELITE if e.data.is_elite or e.data.boss_feel != null else Rank.TROOP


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
	FeedbackAudio.play(fb, kind, 0.06, d.boss_pitch if boss else d.elite_pitch, 0.0, d.boss_db if boss else d.elite_db, true)
	if boss and e.attack and BigHit.is_big(e.attack.data):
		SfxFocus.hold(d.boss_focus_db, d.boss_focus_time)
