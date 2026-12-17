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
		var crack := PackedVector2Array([Vector2(-0.24, -0.45), Vector2(-0.12, -0.2), Vector2(-0.12, -0.2), Vector2(-0.2, 0.0),
			Vector2(-0.2, 0.0), Vector2(-0.08, 0.22), Vector2(-0.12, -0.2), Vector2(-0.02, -0.3), Vector2(-0.2, 0.0), Vector2(-0.32, 0.08)])  # 세 갈래, 왼쪽 반 (오른쪽은 남은 타 획)
		for i in range(0, crack.size(), 2):
			Ink.stroke(e, crack[i] * side, crack[i + 1] * side, side * 0.12, glow)
		for i in range(0, crack.size(), 2):
			Ink.stroke(e, crack[i] * side, crack[i + 1] * side, side * 0.06, Color(0.05, 0.03, 0.02, 0.95))
		var spark := 1.0 + 0.3 * sin(t * 22.0)
		InkPaint.stamp(e, InkPaint.DOT, Vector2(side * 0.08, -side * 0.6), 0.0, Vector2.ONE * side * 0.32 * spark, Color(1.0, 0.62, 0.18, 0.85))
		InkPaint.stamp(e, InkPaint.DOT, Vector2(side * 0.08, -side * 0.6), 0.0, Vector2.ONE * side * 0.16 * spark, Color(1.0, 0.9, 0.55, 0.95))
	_tally(e, side)
	e.draw_set_transform(Vector2.ZERO)
	_pips(e, r, t)


## 타가 둘 이상인 통 (지옥): 화살 곁에 남은 타 점 — 남은 것은 한지빛, 친 것은 먹빛 빈 점 (Codex 12-18 '반 남음이 안 읽힘').
static func _pips(e: Enemy, r: float, t: float) -> void:
	var n := int(e.get_meta(PilsalTargetRules.HITS_MAX, 0))
	if n < 2:
		return
	var left := int(e.get_meta(PilsalTargetRules.HITS, n))
	var y := -r * 0.6 - MARK.answer_near_lift - 10.0 * sin(t * TAU * 1.4)  # 화살 높이, 화살 오른쪽 (위는 위 띠에 가림, 12-18 영상)
	for i in n:
		var at := Vector2(MARK.answer_near_arrow * 0.85 + i * 46.0, y)
		InkPaint.stamp(e, InkPaint.DOT, at, 0.0, Vector2.ONE * 46.0, Color(0.05, 0.03, 0.02, 0.8))
		if i < left:
			InkPaint.stamp(e, InkPaint.DOT, at, 0.0, Vector2.ONE * 30.0, MARK.answer_color)


## 타가 둘 이상인 통 (지옥): 통 몸 오른쪽에 남은 타 수만큼 세로 붓 빗금 — 남은 것은 한지빛, 친 것은 먹빛으로 꺼짐
## (12-18 메인: 화살 곁 점과 같은 규칙, 숫자 대신 획). 통 그림 좌표 (draw_set_transform 안).
static func _tally(e: Enemy, side: float) -> void:
	var n := int(e.get_meta(PilsalTargetRules.HITS_MAX, 0))
	if n < 2:
		return
	var left := int(e.get_meta(PilsalTargetRules.HITS, n))
	for i in n:
		var x := (0.08 + i * 0.17) * side
		var a := Vector2(x + side * 0.04, -side * 0.4)
		var b := Vector2(x - side * 0.04, side * 0.3)  # 통 키 거의 전부 (Codex '작아 묻힘')
		Ink.stroke(e, a, b, side * 0.17, Color(0.05, 0.03, 0.02, 0.92))  # 먹 바탕 (밝은 획이 통 나무 위에서 떠 보이게)
		if i < left:
			Ink.stroke(e, a, b, side * 0.11, MARK.answer_color)
