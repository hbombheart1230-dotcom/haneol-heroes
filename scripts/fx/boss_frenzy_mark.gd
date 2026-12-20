class_name BossFrenzyMark
extends RefCounted
## 광폭 표시 (Codex 12-10 "광폭이 보통 위험과 구별 안 됨"): 틀 우두머리가 광폭 외침(7초 무적) 동안 몸 둘레에 짙은 먹 고리를
## 퍼뜨린다 — 12-17부터 고리는 FrenzyRing (판 시간, 닿으면 피해), 여기는 처음 한 번 '광폭 · 무적' 글만. 시뮬(GameTime.clock)에선 안 그림.

const EVERY := 0.6
const INK := Color(0.04, 0.04, 0.07, 0.85)
const NEXT := &"frenzy_mark_next"
const SAID := &"frenzy_mark_said"
const WASH := preload("res://assets/vfx/ink_wash_rect.png")


static func tick(e: Enemy) -> void:
	if GameTime.clock.is_valid() or e == null or not BossFrenzyRoar.roaring(e):
		return
	var fb := Feedback.instance
	if fb == null or fb.fx == null:
		return
	if not e.has_meta(SAID) and fb.fx:  # 처음 한 번: '광폭 · 무적' 붓글씨 (무적이라는 걸 바로 읽게, Codex 12-10)
		e.set_meta(SAID, true)
		var at := e.global_position + Vector2(0, -e.body_radius * EnemySprite.look(e) * 1.2)
		fb.fx.add_fall(WASH, at + Vector2(0, -40), at + Vector2(0, -40), 2.6, 360.0, 0.0, Color(0.01, 0.01, 0.03, 0.9))  # 글 뒤 먹 번짐 (메인 12-10)
		fb.fx.add_label(at, "광폭 · 무적", Color(1.0, 1.0, 1.0), 80, 2.6)
	# 먹 고리는 FrenzyRing이 판 시간으로 퍼뜨린다 (그림과 닿으면 피해가 같은 고리, 12-17). 여기는 글만.
