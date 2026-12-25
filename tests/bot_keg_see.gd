class_name BotKegSee
extends RefCounted
## 봇 23 후보 (12-26, HH_BOT_KEG=1): 붙은 화약통을 사람처럼 알아챈 뒤에야 비킨다.
## 그 전 봇: 심지가 붙은 그 틱에 바로 비켰다 (StageSim._dodge_hazard, 알아채는 시간 0) — 붙은 통 둘레에 34번 들어 4번만 데었다 (대마도 16판).
## 이제: 심지가 붙은 때(먹 고리가 뜬 때)부터 그 사람의 예고 반응(react)이 지나야 비킨다. 비키는 쪽·거리는 예전 그대로 (PowderKegs.flee_dir와 같은 셈). 새 숫자는 없다.

static var ON: bool = OS.get_environment("HH_BOT_KEG") == "1"
static var c := {}
static var _see := {}  # "장치/통 번호" → 알아채는 때


static func reset() -> void:
	c = {"lit": 0}
	_see = {}


static func flee(k: PowderKegs, p: Vector2, r: float, now: float) -> Vector2:
	if c.is_empty():
		reset()
	var out := Vector2.ZERO
	for i in k.plan.at.size():
		var key := "%d/%d" % [k.get_instance_id(), i]
		if not k.plan.lit(i):
			_see.erase(key)
			continue
		if not _see.has(key):
			c["lit"] += 1
			var re: Array = BotHands.P["react"]
			_see[key] = now + BotRng.range_f(&"keg_react", [int(c["lit"])], float(re[0]), float(re[1]))
		var v := p - k.plan.at[i]
		if out == Vector2.ZERO and now >= float(_see[key]) and v.length() <= k.data.blast_radius + r + 30.0:
			out = v.normalized() if v.length_squared() > 1.0 else Vector2.DOWN
	return out
