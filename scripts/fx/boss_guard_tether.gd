class_name BossGuardTether
extends RefCounted
## 막는 상태 원인 보이기 (Codex 12-09 "군기 막힘의 원인이 바로 안 읽힘"): 우두머리가 세운 것(군기)이 살아 막는 동안,
## 세운 것에서 우두머리까지 먹 획 한 줄을 0.3초마다 짧게 긋는다 (FxLayer slash, 붓 그림). 빨강 없음. 시뮬(GameTime.clock)에선 안 그림.

const EVERY := 0.3
const INK := Color(0.94, 0.9, 0.82, 0.8)  # 한지빛 먹: 어두운 바닥(노량)에서도 보이게 (Codex 12-10)
const WIDTH := 11.0
const NEXT := &"guard_tether_next"


## g = 지금 막고 있는 세운 것들 (BossFrame.guards — 거리 밖 널판엔 줄을 긋지 않는다).
static func tick(e: Enemy, g: Array[Enemy]) -> void:
	if GameTime.clock.is_valid() or e == null or g.is_empty():
		return
	var fb := Feedback.instance
	if fb == null or fb.fx == null:
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now < float(e.get_meta(NEXT, 0.0)):
		return
	e.set_meta(NEXT, now + EVERY)
	for p: Enemy in g:
		if is_instance_valid(p):
			fb.fx.add_slash(p.global_position, e.global_position, WIDTH, EVERY * 1.4, INK)
