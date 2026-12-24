class_name PilsalKegArt
extends RefCounted
## 필살 답 화약통 그림 (소다, 12-17): Codex image_gen 통 한 장, 심지 불이 깜박이듯 살짝 부풀고 맞으면 흰빛 번쩍 (그리기 호출 하나).
## 맞을 때마다 조금 기울어 흔들리고, 치는 시간이 60% 아래로 남으면 (PilsalChainGauge) 금이 간다. 고리·화살·몸 테는 공용 AnswerMark가 그린다.

const TEX := preload("res://assets/vfx/soda_keg.png")
const SIZE := 5.2  # 몸 반지름 배 (12-18 영상: 4.2는 작아 위 띠에 묻힘)
const PULSE := 0.04
const CRACK_AT: Array[float] = [0.8, 0.55, 0.3]  # 치는 시간이 이만큼(0~1) 이하로 남을 때마다 금 한 묶음
const CRACKS: Array[Vector2] = [Vector2(-0.3, -0.42), Vector2(-0.2, -0.2), Vector2(-0.2, -0.2), Vector2(-0.27, 0.0),  # 왼쪽 가
	Vector2(-0.27, 0.0), Vector2(-0.18, 0.2), Vector2(-0.2, -0.2), Vector2(-0.12, -0.3),
	Vector2(0.22, -0.4), Vector2(0.14, -0.18), Vector2(0.14, -0.18), Vector2(0.24, 0.02),  # 오른쪽
	Vector2(0.24, 0.02), Vector2(0.15, 0.22), Vector2(0.14, -0.18), Vector2(0.05, -0.1),
	Vector2(-0.05, -0.3), Vector2(0.02, -0.05), Vector2(0.02, -0.05), Vector2(-0.06, 0.15),  # 가운데
	Vector2(-0.06, 0.15), Vector2(0.03, 0.3), Vector2(0.02, -0.05), Vector2(0.1, 0.05)]


## 순수: 남은 정도(1 → 0) → 금 묶음 수 0~3.
static func cracks(left: float) -> int:
	var n := 0
	for at in CRACK_AT:
		n += int(left <= at)
	return n


static func draw(e: Enemy, r: float) -> void:
	var t := EnemyAttack.now_sec()
	var k := 1.0 + sin(t * 8.0) * PULSE
	var side := r * SIZE * k
	var c := Color(1.6, 1.6, 1.6) if e.flash_left() > 0.0 else StageLook.light_now()  # 전장 빛으로 물들임 (12-24)
	PropShadow.blot(e, Vector2(side * 0.02, r * 0.12), side * 0.36)  # 발밑 그림자
	var tilt := 0.12 * sin(t * 30.0) if e.flash_left() > 0.0 else 0.0
	e.draw_set_transform(Vector2(0, -r * 0.6), tilt, Vector2.ONE)
	e.draw_texture_rect(TEX, Rect2(Vector2(-side * 0.5, -side * 0.6), Vector2(side, side)), false, c)
	# 맞을 때마다 눈에 띄게 (12-23 '겁나 안터져'): 깎인 만큼 먹빛 금이 세 단계로 는다 (금빛·심지 불은 '곧 터짐'으로 읽혀 뺌, 12-18 메인 — 불은 터지는 순간 그림에만)
	var n := cracks(PilsalChainGauge.left(e)) * 8
	for j in range(0, n, 2):
		Ink.stroke(e, CRACKS[j] * side, CRACKS[j + 1] * side, side * 0.06, Color(0.05, 0.03, 0.02, 0.95))
	e.draw_set_transform(Vector2.ZERO)
