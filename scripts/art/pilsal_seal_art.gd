class_name PilsalSealArt
extends RefCounted
## 필살 답 약점 도장 그림 (모용희 얼음 '燕', 12-17): Codex image_gen 붓 도장 한 장을 몸 위에 띄워 숨 쉬듯 부풀린다 (그리기 호출 하나).
## 맞으면 흰빛으로 번쩍 (flash). 도형 없이 그림만.

const TEX := preload("res://assets/vfx/pilsal_ice_seal.png")
const SIZE := 4.0  # 몸 반지름 배 (12-17 영상: 2.9는 거대 모용희 곁에서 작음)
const PULSE := 0.08


const THICK := 0.13  ## 도장 두께 (그림 크기의 몫)
static func draw(e: Enemy, r: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	var k := 1.0 + sin(t * 6.0 + float(e.get_instance_id() % 7)) * PULSE
	var side := r * SIZE * k
	var lit := StageLook.light_now()
	var c := Color(1.6, 1.6, 1.6) if e.flash_left() > 0.0 else lit
	# 12-24 '진짜 물건': 납작한 원 → 두께 있는 돌 도장. 같은 그림을 어둡게 한 옆면을 아래로 겹치고 (THICK), 발밑에 그림자.
	var at := Vector2(-side * 0.5, -r * 1.1 - side * 0.5)
	PropShadow.blot(e, Vector2(side * 0.04, at.y + side * (0.86 + THICK)), side * 0.46)
	var dark := StageLook.shade_now().lerp(lit, 0.38)
	e.draw_texture_rect(TEX, Rect2(at + Vector2(0, side * THICK), Vector2(side, side)), false, Color(dark.r, dark.g, dark.b, 1.0))
	e.draw_texture_rect(TEX, Rect2(at, Vector2(side, side)), false, c)
