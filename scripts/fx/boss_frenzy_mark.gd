class_name BossFrenzyMark
extends RefCounted
## 광폭 표시 (Codex 12-10 "광폭이 보통 위험과 구별 안 됨"): 틀 우두머리가 광폭 외침(7초 무적) 동안 몸 둘레에 짙은 먹 고리를
## 퍼뜨린다 — 12-17부터 고리는 FrenzyRing (판 시간, 닿으면 피해), 여기는 처음 한 번 '광폭 · 무적' 글만. 시뮬(GameTime.clock)에선 안 그림.

const EVERY := 0.6
const INK := Color(0.04, 0.04, 0.07, 0.85)
## 글이 떠 있는 가장 긴 초 · 외침이 끝나기 이만큼(초) 전에는 걷는다.
const HOLD := 3.0
const CLEAR := 0.2
## 글의 먹 테두리 (px, 판 시작 예열 BossTextWarm도 같은 값).
const RIM := 16
## 이 글의 이름표 (떠 있는 동안 "경지 오름"이 기다린다).
const TAG := &"frenzy_word"
const NEXT := &"frenzy_mark_next"
const SAID := &"frenzy_mark_said"


static func word_up() -> bool:
	var fb := Feedback.instance
	return fb != null and is_instance_valid(fb.fx) and fb.fx.has_tag(TAG)


static func tick(e: Enemy) -> void:
	if GameTime.clock.is_valid() or e == null or not BossFrenzyRoar.roaring(e):
		return
	var fb := Feedback.instance
	if fb == null or fb.fx == null:
		return
	if not e.has_meta(SAID) and fb.fx:  # 처음 한 번: '광폭 · 무적' 붓글씨 (무적이라는 걸 바로 읽게, Codex 12-10)
		e.set_meta(SAID, true)
		var f := BossFrame.of(e)
		var secs := minf(HOLD, f.frenzy_invuln - CLEAR) if f else HOLD  # 외침이 짧은 대장(와키 2초)은 포효 뒤 첫 기술 이름과 겹치지 않게 먼저 걷는다 (12-23)
		var at := e.global_position + Vector2(0, -e.body_radius * EnemySprite.look(e) * 1.2)
		# 글 뒤 먹 받침은 뺐다 (12-28): 글만 떠오르고 받침은 바닥에 남아 검은 네모 띠로 보였다. 글은 제 먹 테두리를 굵게 해 흰 종이 위에서도 읽힌다.
		fb.fx.add_label(at, "광폭 · 무적", Color(1.0, 1.0, 1.0), 80, secs / maxf(Feedback.feel_data().impact_data().number_time * 1.3, 0.01), RIM, TAG)
		FrenzyWord.lift(fb.fx, TAG)
	# 먹 고리는 FrenzyRing이 판 시간으로 퍼뜨린다 (그림과 닿으면 피해가 같은 고리, 12-17). 여기는 글만.
