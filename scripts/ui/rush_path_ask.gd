class_name RushPathAsk
extends LessonAsk
## 대장 바로: 싸움 전에 패의 길을 묻는 한 화면 (시험판 전용, RushPath). 단추 자리·누름·멈춤은 판 시작 물음(LessonAsk) 그대로.

const HEAD := "대장과 바로 싸운다"
const QUESTION := "어떤 패로 싸울까?"
const NOTE := "전장 고르기의 단추로 바꿀 수 있다"

var hero: HeroData
var ways: Array[StringName] = []
var row: Dictionary = {}


func ask(h: HeroData, p_row: Dictionary = {}) -> void:
	hero = h
	row = p_row
	ways = RushPath.ways(h)
	open(ways.size() - 1)


func label_of(i: int) -> String:
	return RushPath.title(hero, ways[i], row)


func _draw_head(vp: Vector2, k: float) -> void:
	_draw_lines(vp, k, HEAD, QUESTION, NOTE)
