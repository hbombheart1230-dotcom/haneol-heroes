class_name BossArmorFx
extends RefCounted
## 우두머리 막는 상태 보이기 (BossFrame.guard, 와키자카 군기가 살아 있는 동안): 맞을 때 한지빛 '막힘' 글자 + 불똥 (GAP초에 한 번)
## — 체력이 거의 안 깎인다는 표시, 군기부터 베라는 뜻. 붓 글자·불똥만 (새 도형 없음), 빨강 없음, 난수 없음 (시뮬 씨앗 그대로).

const GAP := 0.6
const BLOCK_COLOR := Color(0.95, 0.91, 0.82, 0.85)  # 바랜 한지빛 (UiStyle.PAPER, 어두운 바다 위에서 읽히게)

static var _last := -INF
static var _n := 0


## 막는 상태에서 맞음 (BossFrame.on_hit).
static func on_blocked_hit(e: Enemy) -> void:
	var fb := Feedback.instance
	if fb == null or fb.fx == null:
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last < GAP:
		return
	_last = now
	_n += 1
	var p := e.global_position + Vector2(float(_n % 3 - 1) * 30.0, -e.body_radius * EnemySprite.look(e) * 0.9)  # 난수 안 씀
	var f := BossFrame.of(e)
	var k := BossFrame.guard_strength(e, f) if f else 1.0  # 남은 군기가 적을수록 약하게 (12-22)
	var c := Color(BLOCK_COLOR, BLOCK_COLOR.a * (0.35 + 0.65 * k))
	fb.fx.add_label(p, Loc.t("막힘"), c, -1, 0.7)
	if k >= 0.5:
		fb.fx.add_spark(p + Vector2(0, -28), c)
