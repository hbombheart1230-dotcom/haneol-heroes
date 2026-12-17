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
	if int(e.get_meta(PilsalTargetRules.HITS, 0)) == 1:  # 지옥 첫 타 뒤: 먹빛 금만 (금빛·심지 불은 '곧 터짐'으로 읽혀 뺌, 12-18 메인 — 불은 터지는 순간 그림에만)
		var crack := PackedVector2Array([Vector2(-0.3, -0.42), Vector2(-0.2, -0.2), Vector2(-0.2, -0.2), Vector2(-0.27, 0.0),
			Vector2(-0.27, 0.0), Vector2(-0.18, 0.2), Vector2(-0.2, -0.2), Vector2(-0.12, -0.3)])  # 왼쪽 가 (가운데는 남은 빗금)
		for j in range(0, crack.size(), 2):
			Ink.stroke(e, crack[j] * side, crack[j + 1] * side, side * 0.06, Color(0.05, 0.03, 0.02, 0.95))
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
	for i in n:  # 남은 것은 가운데에 모아 (하나 남으면 통 한가운데 크게), 친 것은 오른쪽 가에 먹빛으로 (12-18 메인)
		var spent := i >= left
		var x := ((i - (left - 1) * 0.5) * 0.2 if not spent else 0.3 + (i - left) * 0.1) * side
		var w := 1.25 if left == 1 and not spent else 1.0
		var a := Vector2(x + side * 0.04, -side * 0.42 * w)
		var b := Vector2(x - side * 0.04, side * 0.3 * w)
		Ink.stroke(e, a, b, side * 0.17 * (w if not spent else 0.7), Color(0.05, 0.03, 0.02, 0.92))  # 먹 바탕 (친 것은 이것만 = 꺼진 획)
		if not spent:
			Ink.stroke(e, a, b, side * 0.11 * w, MARK.answer_color)
