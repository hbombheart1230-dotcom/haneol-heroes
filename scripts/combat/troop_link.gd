class_name TroopLink
extends RefCounted
## 합이 보이게 (TroopLinkData): 북 박자(DrumVolley)와 북 맞춤 줄(FormationDrum)이 부르는 보이는 말.
## 누가 버퍼인지 = 머리 위 표시 (BufferMark, 울리면 커짐, 끊기면 두 동강). 누가 받는지 = 줄 전체가 같은 순간 겨누고 쏨.

const PATH := "res://data/combat/troop_link.tres"
static var _data: TroopLinkData = null
## 시험·촬영용 단계 (음수 = 자료 값, HH_TROOP_LINK 환경 변수가 있으면 그것).
static var override := -1


static func data() -> TroopLinkData:
	if _data == null:
		_data = load(PATH) as TroopLinkData
		var env := OS.get_environment("HH_TROOP_LINK")
		if env != "" and override < 0:
			override = int(env)
	return _data


static func on() -> bool:
	var d := data()
	return (override if override >= 0 else int(d.level)) >= TroopLinkData.Level.NEW


## 북 치는 몸짓 (공격 중·맞아 멈춤이면 그대로 둔다).
static func pose(e: Enemy) -> void:
	if e.is_frozen() or e.is_stunned() or BossHush.holds(e) or (e.attack and e.attack.state != EnemyAttack.State.READY):
		return
	EnemySprite.show_pose(e, data().pose, data().pose_time)


## 북에서 줄 가운데로 굵은 한 획 (첫 박 한 번).
static func stroke(from: Vector2, to: Vector2) -> void:
	var fb := Feedback.instance
	var d := data()
	if fb == null or fb.fx == null or d.stroke_time <= 0.0 or from.distance_squared_to(to) < 100.0:
		return
	fb.fx.add_slash(from, to, d.stroke_width, d.stroke_time, Ink.PAPER)
	fb.fx.add_slash(from.lerp(to, 0.04), from.lerp(to, 0.94), d.stroke_width * 0.55, d.stroke_time, Ink.INK)
