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
	e.draw_set_transform(Vector2(0, -r * 0.6), tilt, Vector2.ONE)
	e.draw_texture_rect(TEX, Rect2(Vector2(-side * 0.5, -side * 0.6), Vector2(side, side)), false, c)
	e.draw_set_transform(Vector2.ZERO)
	BossFlagGuideLook.answer_mark(e, MARK, Vector2(0, -r * 0.6), t, 0.75 + 0.25 * sin(t * TAU * MARK.guide_pulse), true)
