class_name BossArmorFx
extends RefCounted
## 우두머리 막는 상태 보이기 (BossFrame.guard, 와키자카 군기가 살아 있는 동안): 맞을 때 한지빛 '막힘' 글자 + 불똥 (GAP초에 한 번)
## — 체력이 거의 안 깎인다는 표시, 군기부터 베라는 뜻. 붓 글자·불똥만 (새 도형 없음), 빨강 없음, 난수 없음 (시뮬 씨앗 그대로).

const GAP := 0.6
const FLAG_PATH := "res://data/combat/boss_flag.tres"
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
	var fd := read_data()
	if fd:
		_readable(fb, e, fd)
		return
	var p := e.global_position + Vector2(float(_n % 3 - 1) * 30.0, -e.body_radius * EnemySprite.look(e) * 0.9)  # 난수 안 씀
	fb.fx.add_label(p, Loc.t("막힘"), BLOCK_COLOR, -1, 0.7)
	fb.fx.add_spark(p + Vector2(0, -28), BLOCK_COLOR)


## 막힘 읽기 (BossFlagData.block_read, 12-16): 켜져 있으면 그 자료, 아니면 null (예전 불똥).
static func read_data() -> BossFlagData:
	var d := load(FLAG_PATH) as BossFlagData if ResourceLoader.exists(FLAG_PATH) else null
	return d if d and d.block_read else null


## 몸 옆 '막힘' 글자 (번갈아 좌우, 몸은 안 덮음) + 가슴에서 살아 있는 깃발까지 한지빛 줄 + 깃발 번쩍.
static func _readable(fb: Feedback, e: Enemy, d: BossFlagData) -> void:
	var r := e.body_radius * EnemySprite.look(e)
	var side := 1.0 if _n % 2 == 0 else -1.0
	var chest := e.global_position + Vector2(0, -r * 0.6)
	fb.fx.add_label(e.global_position + Vector2(side * (r * d.block_side_k + d.block_side_px), -r * 1.1), Loc.t("막힘"), BLOCK_COLOR, -1, 0.7)
	for w: WeakRef in e.get_meta(BossFrame.PLANTS, []):
		var f := w.get_ref() as Enemy
		if f == null or not is_instance_valid(f) or f.health == null or f.health.is_dead():
			continue
		var to := f.global_position + Vector2(0, -f.body_radius * EnemySprite.look(f) * 0.6)
		var dir := (to - chest).normalized()
		Feedback.vfx_stroke(chest + dir * r * 0.7, to - dir * f.body_radius * 0.5, d.tether_width, d.tether_life, d.tether_color)
		if d.flag_pulse > 0.0:
			BossFlash.hit(f, d.flag_pulse)
