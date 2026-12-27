class_name TroopLink
extends RefCounted
## 합이 보이게 (TroopLinkData): 북 박자(DrumVolley)와 북 맞춤 줄(FormationDrum)이 부르는 보이는 말.
## 누가 버퍼인지 = 머리 위 표시 (BufferMark, 울리면 커짐, 끊기면 두 동강). 누가 받는지 = 줄 전체가 같은 순간 겨누고 쏨.

const PATH := "res://data/combat/troop_link.tres"
static var _data: TroopLinkData = null


static func data() -> TroopLinkData:
	if _data == null:
		_data = load(PATH) as TroopLinkData
	return _data


## 북 치는 몸짓 (공격 중·맞아 멈춤이면 그대로 둔다).
static func pose(e: Enemy) -> void:
	if not data().pose_ids.has(String(e.data.id)) or e.is_frozen() or e.is_stunned() or BossHush.holds(e) or (e.attack and e.attack.state != EnemyAttack.State.READY):
		return
	EnemySprite.show_pose(e, data().pose, data().pose_time)


## 부르는 북이 한 번 울린 순간 (BeatBuff): 머리 위 표시가 커지고, 북을 멘 적은 제 북소리.
static func strike(e: Enemy, nth: int) -> void:
	BufferMark.beat(e)
	var v := e.get_node_or_null(^"DrumVolley") as DrumVolley
	var fb := Feedback.instance
	if fb and v and v.data:
		fb.play(v.data.sfx, 0.0, 1.0 + 0.08 * nth)


## 북에서 줄 가운데로 굵은 한 획 (첫 박 한 번).
static func stroke(from: Vector2, to: Vector2) -> void:
	var fb := Feedback.instance
	var d := data()
	if fb == null or fb.fx == null or d.stroke_time <= 0.0 or from.distance_squared_to(to) < 100.0:
		return
	fb.fx.add_slash(from, to, d.stroke_width, d.stroke_time, Ink.PAPER)
	fb.fx.add_slash(from.lerp(to, 0.04), from.lerp(to, 0.94), d.stroke_width * 0.55, d.stroke_time, Ink.INK)
