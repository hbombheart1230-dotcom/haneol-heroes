class_name HintRule
extends RefCounted
## 난이도마다 안내를 얼마나 보일지 정하는 한 곳 (사용자 12-24, 수치 HintRuleData): 디버프의 글·화살촉, 필살의 답 글.
## 난이도(그 판의 Enemy.difficulty_mode) · 이 기기에서 처음 보는 기술인가 · 걸린 뒤 흐른 초만 본다. 겉모습만 (판정·시간·횟수는 안 바뀜).
## 본 기술은 GameSettings.hints_seen에 남고 다음 저장 때 (판 끝·메뉴) 함께 쓰인다: 싸움 중에 파일을 쓰지 않는다.

const DATA: HintRuleData = preload("res://data/feel/hint_rule.tres")
const SEP := "/"

var mode := 0
var first := true


func _init(level: int = 0, first_time: bool = true) -> void:
	mode = level
	first = first_time


## 이 대장의 이 기술(what = 디버프·필살 답의 종류 이름)을 만났다: 처음인지 보고 본 것으로 적는다 (teaches = 알려 줄 글이 있다). 시뮬은 적지 않는다.
static func meet(e: Enemy, what: String, teaches: bool = true) -> HintRule:
	var id := id_of(e, what)
	var rule := HintRule.new(e.difficulty_mode, not GameSettings.hints_seen.has(id))
	if rule.first and teaches and not GameTime.clock.is_valid():
		GameSettings.mark_hint_seen(id)
	return rule


static func id_of(e: Enemy, what: String) -> String:
	return (String(e.data.id) if e.data else "") + SEP + what


static func debuff_id(b: BossDebuffData) -> String:
	return str(BossDebuffData.Kind.find_key(b.kind))


static func answer_id(d: PilsalAnswerData) -> String:
	return "PILSAL_" + str(PilsalAnswerData.Kind.find_key(d.kind))


## 디버프에서 벗어나는 법 한마디를 띄우나.
func word() -> bool:
	return first or mode < DATA.word_first_from


## 필살의 답 글을 띄우나 (아니면 남은 수 같은 상태만).
func answer() -> bool:
	return first or mode < DATA.answer_first_from


## 걸린 뒤 held초의 화살촉 진하기 (0 = 안 보임).
func arrow(held: float) -> float:
	var wait := BossDebuffData.at(DATA.arrow_wait, mode)
	if wait < 0.0:
		return 1.0 if first else 0.0
	return 1.0 if wait == 0.0 else clampf((held - wait) / DATA.arrow_in, 0.0, 1.0)


## 지금 도는 필살 답 창에서 푸는 법을 말해도 되나 (창을 열 때 meet로 정한 것을 이어 쓴다).
static func tells(e: Enemy) -> bool:
	return HintRule.new(e.difficulty_mode, e.has_meta(BossPilsalAnswer.HINT_NOW)).answer()


## 답 물체 w를 세운 대장의 답 창에서 푸는 법을 말해도 되나 ('가까이서' 글). 도는 창이 없으면 된다.
static func tells_by(w: Enemy) -> bool:
	for n in w.get_parent().get_children() if w.get_parent() else []:
		if n is Enemy and BossPilsalAnswer.answering(n as Enemy):
			return tells(n as Enemy)
	return true
