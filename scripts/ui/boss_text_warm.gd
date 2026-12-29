class_name BossTextWarm
extends RefCounted
## 대장 싸움 글의 글자 예열 (TextWarm이 부른다): 필살 이름·답 글·셈·휘청·군기 알림. 싸우는 중 처음 뜨면 한 틀 6ms (한산 '깃발을 꺾어라', 12-23).
## 글은 여기 옮겨 적지 않고 전장의 대장 자료에서 읽는다 — 자료의 글이 바뀌면 예열도 따라간다. 크기·테두리는 띄우는 쪽(BigBeatCueView·BossFlagPrompt)과 같다.

const EDGE := 12  # BigBeatCueView 셈 밖 글의 테두리
const COUNTS := "0123456789/ ·"


static func texts(bosses: Array) -> Array:
	var out: Array = []
	if bosses.is_empty():
		return out
	var seen := {}
	var todo: Array = []
	todo.append_array(bosses)
	while not todo.is_empty():
		var v: Variant = todo.pop_back()
		if v is Array:
			todo.append_array(v)
			continue
		if v is Dictionary:
			todo.append_array((v as Dictionary).values())
			continue
		if not (v is Resource) or v is Texture or v is PackedScene or v is Script or v is Mesh or v is AudioStream or seen.has(v):
			continue
		seen[v] = true
		_of(v, out)
		for p in (v as Object).get_property_list():
			if p["usage"] & PROPERTY_USAGE_STORAGE and p["type"] in [TYPE_OBJECT, TYPE_ARRAY, TYPE_DICTIONARY]:
				todo.append((v as Object).get(p["name"]))
	var slump := BreakSlump.DATA
	_put(out, slump.plain_word, slump.plain_word_px)
	_put(out, slump.cut_word, slump.cut_word_px)
	_put(out, "광폭 · 무적", 80, BossFrenzyMark.RIM)
	_put(out, "기세를 꺾었다!", BigBeatCueView.DONE_PX, 10)
	_put(out, "피했다", int(BigBeatCueView.DONE_PX * 0.95), 10)
	_put(out, PilsalTell.DATA.break_word, PilsalTell.DATA.word_px)
	_put(out, PilsalTell.DATA.dodge_word, PilsalTell.DATA.word_px)
	_put(out, "삼이일", 110)  # 범위가 떨어지기까지 (PilsalRange)
	for px in [56, 84]:
		_put(out, "123456789", px, 8)  # 남은 초
	return out


## 자료 하나가 띄우는 글.
static func _of(v: Resource, out: Array) -> void:
	if v is BigBeatData:
		_put(out, (v as BigBeatData).label, BigBeatCueView.LINE_PX, 10)
	elif v is PilsalAnswerData:
		var d := v as PilsalAnswerData
		_put(out, d.hint, d.hint_px)
		if d.count_text != "":
			_put(out, d.count_text + COUNTS, d.hint_px)
		_put(out, d.open_text, PilsalCounterAnswer.open_px(d.open_text))
		if d.kind == PilsalAnswerData.Kind.COUNTER:
			_put(out, d.hint, 60)
		_put(out, d.missed_text, 96)
		_put(out, d.why_text, PilsalWhy.PX, Feedback.feel_data().impact_data().number_outline)
		_put(out, d.why_text_2, PilsalWhy.PX, Feedback.feel_data().impact_data().number_outline)
		if d.kind == PilsalAnswerData.Kind.REFLECT:
			_put(out, "되받아쳐라" + COUNTS, PilsalReflectAnswer.COUNT_PX)
			_put(out, COUNTS, PilsalReflectAnswer.MARK_PX, Feedback.feel_data().impact_data().number_outline)
			_put(out, "되받아쳐라" + COUNTS, d.hint_px)
			_put(out, "되받아쳐라" + COUNTS, 76)
			_put(out, "내달려라", PilsalReflectAnswer.LATE_PX)  # 셀 수 없게 된 뒤
		_put(out, d.finish_text, 70)
		_put(out, d.cut_text, 92)
		if d.hasty_sec > 0.0:
			_put(out, d.hasty_text, PilsalCounterAnswer.LONG_PX)
			_put(out, d.hint, PilsalCounterAnswer.LONG_PX)
			_put(out, d.fooled_text, 72)
			_put(out, d.dodged_text, BigBeatCueView.TIP_PX, 10)
	elif v is BossDebuffData:
		_put(out, (v as BossDebuffData).word, (v as BossDebuffData).word_px)
		_put(out, (v as BossDebuffData).win_word, (v as BossDebuffData).word_px)
	elif v is BossFlagData:
		_flag(out, v as BossFlagData, (v as BossFlagData).prompt_text)
	elif v is BossFrameData:
		var f := v as BossFrameData
		if f.flag and f.flag_powers_pilsal:
			_flag(out, f.flag, f.flag_hint)
		var lock := f.pilsal_lock_text if f.pilsal_lock_text != "" else "내달려라"
		_put(out, Loc.t(lock) + Loc.t("일") + " ·", 84 if lock.length() < 6 else PilsalCounterAnswer.LONG_PX)
		_put(out, Loc.t(lock) + Loc.t("일") + " ·", PilsalCounterAnswer.LONG_PX)


## 군기 알림: 처음 톡 커졌다 가라앉는 두 크기씩 (BossFlagPrompt._draw).
static func _flag(out: Array, d: BossFlagData, text: String) -> void:
	for px in [d.prompt_px, d.prompt_px + d.prompt_pop_step_px]:
		_put(out, text, px, d.prompt_outline)
	for px in [d.prompt_short_px, d.prompt_short_px + d.prompt_pop_step_px]:
		_put(out, text, px, d.prompt_outline_short)


static func _put(out: Array, text: String, px: int, edge: int = EDGE) -> void:
	if text != "" and px > 0:
		var shown := Loc.t(text)
		out.append([UiStyle.TITLE_FONT, shown, px, edge])
		var small := BigBeatCueView.fit_line(shown, px, 720.0)  # 좁은 화면의 영어 띠 글은 줄여 그린다
		if small != px:
			out.append([UiStyle.TITLE_FONT, shown, small, edge])
