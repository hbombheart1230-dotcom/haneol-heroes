class_name BossArmorFx
extends RefCounted
## 우두머리 갑옷 보이기 (레이드 1안 시험 12-09, BossBreakData.armor_mult < 1일 때만 — 1이면 아무것도 안 함):
##   무력화 아님: 맞을 때 먹빛 '막힘' 글자 + 불똥 (gap초에 한 번) — 체력은 덜 깎이고 게이지가 깎인다는 표시.
##   무력화 열림: 카메라가 무력화 동안 당겨 들어감 (ImpactFx와 같은 base_zoom 메타) + 금빛 '갑옷이 깨졌다!'.
## 붓 글자·불똥만 (새 도형 없음), 빨강 없음.

const GAP := 0.6
const BLOCK_COLOR := Color(0.95, 0.91, 0.82, 0.85)  # 바랜 한지빛 (UiStyle.PAPER, 어두운 바다 위에서 읽히게)
const BREAK_PX := 46
const PUSH := 1.12

static var _last := -INF
static var _n := 0


## 갑옷에 맞음 (EnemyDamage, 우두머리가 무력화 아닐 때).
static func on_blocked_hit(e: Enemy) -> void:
	var fb := Feedback.instance
	if fb == null or fb.fx == null or BossBreak.armor(e) >= 1.0:
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last < GAP:
		return
	_last = now
	_n += 1
	var p := e.global_position + Vector2(float(_n % 3 - 1) * 30.0, -e.body_radius * e.size_mult * 0.9)  # 난수 안 씀 (시뮬 씨앗 그대로)
	fb.fx.add_label(p, "막힘", BLOCK_COLOR, -1, 0.7)
	fb.fx.add_spark(p + Vector2(0, -28), BLOCK_COLOR)


## 무력화가 열렸다 (BossBreak.open).
static func on_break(e: Enemy, seconds: float) -> void:
	var fb := Feedback.instance
	if fb == null or BossBreak.armor(e) >= 1.0:
		return
	if fb.fx:
		fb.fx.add_label(e.global_position + Vector2(0, -e.body_radius * e.size_mult * 1.1), "갑옷이 깨졌다!", UiStyle.GOLD, BREAK_PX, 1.8)
	var cam := fb.camera
	if cam == null:
		return
	var base: Vector2 = cam.get_meta(&"base_zoom", cam.zoom)
	cam.set_meta(&"base_zoom", base)
	var old: Tween = cam.get_meta(&"zoom_tween") if cam.has_meta(&"zoom_tween") else null
	if old and old.is_valid():
		old.kill()
	var tw := cam.create_tween().set_ignore_time_scale(true)
	tw.tween_property(cam, "zoom", base * PUSH, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_interval(maxf(seconds - 0.45, 0.0))
	tw.tween_property(cam, "zoom", base, 0.33).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	cam.set_meta(&"zoom_tween", tw)
