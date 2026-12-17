class_name PilsalKegArt
extends RefCounted
## 필살 답 화약통 그림 (소다, 12-17): Codex image_gen 통 한 장, 심지 불이 깜박이듯 살짝 부풀고 맞으면 흰빛 번쩍 (그리기 호출 하나).
## 남은 타가 둘 이상이면 (지옥) 맞을 때마다 조금 기울어 흔들린다.

const TEX := preload("res://assets/vfx/soda_keg.png")
const SIZE := 5.2  # 몸 반지름 배 (12-18 영상: 4.2는 작아 위 띠에 묻힘)
const PULSE := 0.04
const MARK := preload("res://data/combat/boss_flag.tres")  # 답 표식 = 와키 군기와 같은 한지빛 고리 + 위 화살 (12-18 Codex '칠 대상임이 약함')


static func draw(e: Enemy, r: float) -> void:
	var t := EnemyAttack.now_sec()
	var k := 1.0 + sin(t * 8.0) * PULSE
	var side := r * SIZE * k
	var c := Color(1.6, 1.6, 1.6) if e.flash_left() > 0.0 else Color.WHITE
	var tilt := 0.12 * sin(t * 30.0) if e.flash_left() > 0.0 else 0.0
	BossFlagGuideLook.answer_mark(e, MARK, Vector2(0, -r * 0.6), t, 0.75 + 0.25 * sin(t * TAU * MARK.guide_pulse), true)  # 고리는 통 뒤 (먼저 그림)
	e.draw_set_transform(Vector2(0, -r * 0.6), tilt, Vector2.ONE)
	e.draw_texture_rect(TEX, Rect2(Vector2(-side * 0.5, -side * 0.6), Vector2(side, side)), false, c)
	if int(e.get_meta(PilsalTargetRules.HITS, 0)) == 1:  # 지옥 첫 타 뒤: 금 간 붓 획 + 심지에 붙은 불 (반 남음, Codex v2)
		var glow := Color(1.0, 0.68, 0.22, 0.75 + 0.2 * sin(t * 14.0))  # 금 사이로 새는 불빛 (금 아래 깔림)
		var crack: Array[Vector2] = [Vector2(-0.22, -0.45), Vector2(-0.02, -0.18), Vector2(-0.1, 0.02), Vector2(0.14, 0.24)]
		for i in crack.size() - 1:
			Ink.stroke(e, crack[i] * side, crack[i + 1] * side, side * 0.11, glow)
		for i in crack.size() - 1:
			Ink.stroke(e, crack[i] * side, crack[i + 1] * side, side * 0.055, Color(0.05, 0.03, 0.02, 0.95))
		var spark := 1.0 + 0.3 * sin(t * 22.0)
		InkPaint.stamp(e, InkPaint.DOT, Vector2(side * 0.08, -side * 0.6), 0.0, Vector2.ONE * side * 0.32 * spark, Color(1.0, 0.62, 0.18, 0.85))
		InkPaint.stamp(e, InkPaint.DOT, Vector2(side * 0.08, -side * 0.6), 0.0, Vector2.ONE * side * 0.16 * spark, Color(1.0, 0.9, 0.55, 0.95))
	e.draw_set_transform(Vector2.ZERO)
