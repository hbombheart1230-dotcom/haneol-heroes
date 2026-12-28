class_name PilsalWhy
extends RefCounted
## 필살 답을 하다 어긋난 그 순간의 까닭 한 줄 (PilsalAnswerData.why_text, 메인 12-24): 너무 일러! · 더 멀리 돌아라 · 걸어야 그어진다 · 더 물러나라.
## 글은 자료에만 있고 글자 예열(BossTextWarm)도 거기서 읽는다. 시뮬에서는 없음.

const PX := 70
const BELOW := Vector2(0, 170)  ## 영웅·자리 아래 빈 땅에 (대장 몸 앞에서 묻히지 않게)
const SIDE := 150.0
const COLOR := Color(0.98, 0.95, 0.86)
const TAG := &"pilsal_answer"  ## 필살 답을 하는 동안 전장에 뜨는 글의 자리: 늘 하나 (12-29: "더 멀리 돌아라"가 대여섯 겹 쌓여 못 읽었다)


## text가 비면 why_text. 푸는 법을 말하지 않는 창(지옥, HintRule)에선 까닭도 없다.
static func say(e: Enemy, d: PilsalAnswerData, at: Vector2, text: String = "") -> void:
	var fb := Feedback.instance
	if d == null or (d.why_text == "" and text == "") or fb == null or fb.fx == null or GameTime.clock.is_valid() or (is_instance_valid(e) and not HintRule.tells(e)):
		return
	var view := AnswerView.rect()
	if view.size.x > SIDE * 2.0:
		at.x = clampf(at.x, view.position.x + SIDE, view.end.x - SIDE)  # 화면 옆에서 잘리지 않게
	word(fb.fx, at, text if text != "" else d.why_text, COLOR, PX, 1.6)


## 필살 답 글 하나: 떠 있던 답 글은 바로 거둔다. 같은 글이면 그 글이 새로 시작하는 셈이고, 다른 글이면 새 글만 남는다.
static func word(fx: FxLayer, at: Vector2, text: String, color: Color, px: int = -1, dur_mult: float = 1.0) -> void:
	fx.add_label(at, text, color, px, dur_mult, -1, TAG)
