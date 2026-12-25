class_name HintRule
extends RefCounted
## 난이도마다 안내를 얼마나 보일지 정하는 한 곳 (사용자 12-24, 수치 HintRuleData): 디버프의 글·화살촉, 필살의 답 글.
## 난이도(그 판의 Enemy.difficulty_mode) · 이 기기에서 처음 보는 기술인가 · 걸린 뒤 흐른 초만 본다. 겉모습만 (판정·시간·횟수는 안 바뀜).
## 본 기술은 GameSettings.hints_seen에 남고 다음 저장 때 (판 끝·메뉴) 함께 쓰인다: 싸움 중에 파일을 쓰지 않는다.

const DATA: HintRuleData = preload("res://data/feel/hint_rule.tres")
const SEP := "/"
const PILSAL := "PILSAL_"
const DODGE := "PILSAL_DODGE"  # 문제 없는 필살 (PilsalMix)의 '피하라!'
const DONE := "/DONE"  # 풀었다는 표 (id 뒤에)

var mode := 0
var first := true
var secs := INF  # 묶이는 시간 (초)
var until := false  # 풀 때까지만 (HintRuleData.until_solved)
var done := false  # 이미 풀었다


func _init(level: int = 0, first_time: bool = true, held_for: float = INF) -> void:
	mode = level
	first = first_time
	secs = held_for


## 이 대장의 이 기술(what = 디버프·필살 답의 종류 이름)을 만났다: 처음인지 보고 본 것으로 적는다 (teaches = 알려 줄 글이 있다). 시뮬은 적지 않는다.
static func meet(e: Enemy, what: String, teaches: bool = true) -> HintRule:
	var id := id_of(e, what)
	var rule := HintRule.new(e.difficulty_mode, not GameSettings.hints_seen.has(id))
	rule.until = is_until(e)
	rule.done = GameSettings.hints_seen.has(id + DONE)
	if rule.first and teaches and not GameTime.clock.is_valid():
		GameSettings.mark_hint_seen(id)
	return rule


## 이 대장의 필살 글은 풀 때까지만인가.
static func is_until(e: Enemy) -> bool:
	return e.data != null and DATA.until_solved.has(String(e.data.id))


## 이 필살을 풀었다 (㉮ 답을 함 · ㉯ 피함): 그 글을 거둔다. 시뮬은 적지 않는다.
static func solve(e: Enemy, what: String) -> void:
	if is_until(e) and not GameTime.clock.is_valid():
		GameSettings.mark_hint_seen(id_of(e, what) + DONE)


static func id_of(e: Enemy, what: String) -> String:
	return (String(e.data.id) if e.data else "") + SEP + what


static func debuff_id(b: BossDebuffData) -> String:
	return str(BossDebuffData.Kind.find_key(b.kind))


static func answer_id(d: PilsalAnswerData) -> String:
	return PILSAL + str(PilsalAnswerData.Kind.find_key(d.kind))


## 디버프에서 벗어나는 법 한마디를 띄우나.
func word() -> bool:
	return first or mode < DATA.word_first_from


## 필살의 답 글을 띄우나 (아니면 남은 수 같은 상태만).
func answer() -> bool:
	if until and mode < DATA.answer_first_from:
		return not done
	return first or mode < DATA.answer_first_from


## 걸린 뒤 held초의 화살촉 진하기 (0 = 안 보임).
func arrow(held: float) -> float:
	var wait := BossDebuffData.at(DATA.arrow_wait, mode)
	if first or wait == 0.0:
		return 1.0
	if wait < 0.0:
		return 0.0
	wait = minf(wait, secs * DATA.arrow_wait_part)
	return clampf((held - wait) / DATA.arrow_in, 0.0, 1.0)


## 순수 (봇·시뮬이 화면 없이 묻는 길, 아무것도 적지 않는다): 난이도, id_of의 id, 전에 만난 수(0 = 처음), 걸린 뒤 초, 묶이는 시간(초)
## → {"word": 글이 뜨나 (필살 id면 푸는 법), "arrow": 화살촉 진하기 0~1}. 필살에는 화살촉이 없다. 화살촉이 있는 디버프인지는 DashCue.count 등 부르는 쪽이 안다.
## 풀 때까지만인 대장(until_solved)도 여기서는 예전 답 그대로: 한 번 푼 사람은 글이 없어도 아는 것으로 본다.
static func ask(level: int, id: String, met: int, held: float, held_for: float = INF) -> Dictionary:
	var r := HintRule.new(level, met <= 0, held_for)
	if id.get_slice(SEP, 1).begins_with(PILSAL):
		return {"word": r.answer(), "arrow": 0.0}
	return {"word": r.word(), "arrow": r.arrow(held)}


## 지금 도는 필살 답 창에서 푸는 법을 말해도 되나 (창을 열 때 meet로 정한 것을 이어 쓴다).
static func tells(e: Enemy) -> bool:
	if is_until(e):
		return e.has_meta(BossPilsalAnswer.HINT_NOW)
	return HintRule.new(e.difficulty_mode, e.has_meta(BossPilsalAnswer.HINT_NOW)).answer()


## 답 물체 w를 세운 대장의 답 창에서 푸는 법을 말해도 되나 ('가까이서' 글). 도는 창이 없으면 된다.
static func tells_by(w: Enemy) -> bool:
	for n in w.get_parent().get_children() if w.get_parent() else []:
		if n is Enemy and BossPilsalAnswer.answering(n as Enemy):
			return tells(n as Enemy)
	return true
