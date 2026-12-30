class_name RunKind
extends RefCounted
## 기록 파일 머리줄의 판 종류 (12-30): framelog·hitlog·touchlog 머리줄 끝에 "kind=본편|대장바로|적장사냥|무한" 한 칸.
## 대장 바로는 입은 패도: "cards=표대로|손으로|갈래:<갈래 id>" (RushPath의 길. 아직 안 골랐거나 표에 패가 없으면 -).
## 판이 설 때 판(Main)에 적어 둔다: 곁 모드와 대장 바로의 켬·길은 판을 나가는 중에 먼저 풀리거나 바뀌는데 기록은 그 뒤에도 쓴다.
## 기록만 읽는다 (화면·저장·판의 흐름에는 안 쓴다). 판이 아직 안 섰으면 kind=-.

const META := &"run_kind"
const CARDS := &"run_kind_cards"
const MAIN := "본편"
const RUSH := "대장바로"
const HUNT := "적장사냥"
const ENDLESS := "무한"


## 판이 설 때 (Main.begin_run). 대장 바로는 켜졌어도 안 바뀌는 판이 있어 (조작 안내 등) BossRush.begin이 바꾼 뒤 rush로 고쳐 적는다.
static func mark(m: Node) -> void:
	var side := SideMode.of(m)
	m.set_meta(META, ENDLESS if side == SideMode.ENDLESS else HUNT if side == SideMode.HUNT or FoeHunt.on() else MAIN)


static func rush(m: Node) -> void:
	m.set_meta(META, RUSH)


## 대장 바로가 입힌 길 (BossRush.dress).
static func rush_cards(m: Node, way: StringName, row: Dictionary) -> void:
	var cards := "표대로"
	if way == RushPath.HAND:
		cards = "손으로"
	elif RushPath.branch(m.build.hero, way):
		cards = "갈래:%s" % way
	elif (row.get("stacks", {}) as Dictionary).is_empty():
		cards = "-"
	m.set_meta(CARDS, cards)


## 머리줄 끝에 붙일 글 (앞에 빈칸 하나).
static func text(m: Node) -> String:
	var kind := String(m.get_meta(META, "-")) if m else "-"
	return " kind=%s" % kind + (" cards=%s" % m.get_meta(CARDS, "-") if kind == RUSH else "")
