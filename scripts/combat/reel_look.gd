class_name ReelLook
extends RefCounted
## 휘청 (틀 밖 무력화) 새 모습 (12-16 연구, data/combat/reel_look.tres, 시험 스위치 '휘청 모습').
## BossFrame.open_break → plain_time(), BreakSlump.opened → opened(), BreakSlump.pose_at → depth(), EnemyStatusArt.draw → draw_ring().
## 그로기(체크 안 깸·기세)는 건드리지 않는다: 금빛 '기세를 꺾었다!'·3.2초 주저앉음 그대로.

const PATH := "res://data/combat/reel_look.tres"
const META := &"reel_look_secs"

static var _data: ReelLookData


static func data() -> ReelLookData:
	if _data == null:
		_data = load(PATH) as ReelLookData
		if _data == null:
			_data = ReelLookData.new()
			_data.enabled = false
	return _data


static func on() -> bool:
	return data().enabled


## 휘청 길이: 켜면 plain_time, 끄면 틀 값.
static func plain_time(f: BossFrameData) -> float:
	return data().plain_time if on() else f.plain_break_time


## 휘청 몸 꺾임 깊이 (BreakSlump.pose_at).
static func depth(fallback: float) -> float:
	return data().depth if on() else fallback


## 휘청이 열렸다 (BreakSlump.opened, 그로기 아님): 켜져 있으면 새 모습을 걸고 true (옛 글은 건너뜀).
static func opened(e: Enemy, secs: float) -> bool:
	if not on():
		e.remove_meta(META)
		return false
	var d := data()
	e.set_meta(META, secs)
	if d.step_back > 0.0:
		var p := e.target if e.target and is_instance_valid(e.target) else null
		var away := (e.global_position - p.global_position).normalized() if p else Vector2.UP
		e.knockback += away * d.step_back  # 대장은 넉백 배율이 0이라 apply_knockback을 거치지 않고 이 순간만 (비틀 물러남)
	if GameTime.clock.is_valid():  # 시뮬: 그림·소리 없음
		return true
	if d.word:
		ReelWord.spawn(e, secs, d)
	return true


## 지금 국악 대신 낼 소리 (BossBreak.open). 빈 값이면 지금 소리.
static func sound(e: Enemy) -> StringName:
	return data().sound if on() and e.has_meta(META) and not e.has_meta(BossFrame.GROGGY) else &""


## 휘청 중이면 발밑 금빛 붓 고리 (남은 시간만큼) + 깨진 순간 먹 번짐. 그렸으면 true (머리 위 기절 호 대신).
static func draw_ring(e: Enemy) -> bool:
	if not on() or not e.has_meta(META) or e.has_meta(BossFrame.GROGGY) or not BossBreak.broken(e):
		return false
	var d := data()
	var secs := float(e.get_meta(META))
	var left := float(e.get_meta(BossBreak.UNTIL)) - EnemyAttack.now_sec()
	var k := clampf(left / maxf(secs, 0.01), 0.0, 1.0)
	var r := e.body_radius * EnemySprite.look(e) * d.ring_scale
	var foot := Vector2(0, e.body_radius * 0.7)
	var age := secs - left
	if age < d.ring_wash_time:
		e.draw_set_transform(foot, 0.0, Vector2(1.0, 0.6))
		InkPaint.wash(e, Vector2.ZERO, r * (1.1 + 0.3 * age / d.ring_wash_time), Color(0.02, 0.02, 0.04, d.ring_wash_alpha * (1.0 - age / d.ring_wash_time)))
		e.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	EnemyStatusArt._floor_arc(e, foot, r, 1.0, Color(d.track_color, d.track_color.a), d.ring_width * 0.8)  # 빈 길 (먹): 남은 시간 칸으로 읽히게 (Codex 12-16 FIX)
	EnemyStatusArt._floor_arc(e, foot, r, k, d.ring_color, d.ring_width)
	var a := -PI * 0.5 + TAU * k  # 줄어드는 끝: 금빛 붓 방울 (어디로 줄어드는지)
	InkPaint.wash(e, foot + Vector2(cos(a) * r, sin(a) * r * 0.6), d.ring_width * d.head_scale, d.ring_color)
	return true
