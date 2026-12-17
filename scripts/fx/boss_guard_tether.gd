class_name BossGuardTether
extends RefCounted
## 막는 상태 원인 보이기 (Codex 12-09 "군기 막힘의 원인이 바로 안 읽힘"): 우두머리가 세운 것(군기)이 살아 막는 동안,
## 세운 것에서 우두머리까지 먹 획 한 줄을 0.3초마다 짧게 긋는다 (FxLayer slash, 붓 그림). 빨강 없음. 시뮬(GameTime.clock)에선 안 그림.

const EVERY := 0.3
const INK := Color(0.06, 0.06, 0.09, 0.8)
const WIDTH := 11.0
const NEXT := &"guard_tether_next"


static func tick(e: Enemy) -> void:
	if GameTime.clock.is_valid() or e == null or not e.has_meta(BossFrame.PLANTS):
		return
	var fb := Feedback.instance
	if fb == null or fb.fx == null:
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now < float(e.get_meta(NEXT, 0.0)):
		return
	e.set_meta(NEXT, now + EVERY)
	for w: WeakRef in e.get_meta(BossFrame.PLANTS):
		var p := w.get_ref() as Enemy
		if p and is_instance_valid(p) and p.health and not p.health.is_dead():
			if GuardIcon.shows(e):  # 머리 위 방패 (12-17): 군기 → 방패 가는 한지빛 줄, 몸은 안 지나감
				var d := GuardIconData.get_default()
				if d.tether_width > 0.0:
					fb.fx.add_slash(p.global_position, GuardIcon.global_at(e), d.tether_width, EVERY * 1.4, d.tether_color)
			else:
				fb.fx.add_slash(p.global_position, e.global_position, WIDTH, EVERY * 1.4, INK)
