extends "res://tools/sim/ap/pair_run.gd"
## 재기 가지 전용 (합치지 않는다): 일부러 바꾼 것 열둘 (진짜 아홉, 가짜 셋)을 이름을 가린 채 재서 봇이 몇 개를 놓치나 센다 (12-26, 돌리기 전에 적음).
## 바꿈 (게임 값의 ±13~20%). 먼저 묶음 1: 예고 ×0.85·×1.15, 받는 피해 ×1.15·×0.87, 쉬는 틈 ×0.85·×1.15, 가짜 둘. 묶음 2: 적 체력 ×1.15·×0.87, 한꺼번에 있는 적 ×1.2, 가짜 하나.
## 가림: k01~k12가 어느 것인지는 HH_PLANT_KEY(보지 않고 만든 수)가 정한다. 판정을 모두 적은 뒤에 연다. 출력에도 바꾼 값은 안 찍는다.
## 전장: 명량·신라 구원·4군, 어려움 (봇 22.1의 이김 67·50·71%). 보통은 이김 82%로 천장에 닿아 바꿨고 (메인), 만주는 어려움에서도 88%라 같은 영웅의 신라 구원으로 (㉯의 선택). 모두 돌리기 전.
## 사람 열여섯: 기준 여덟 + 더한 여덟 4·5·6·9·11·14·16·17.
##  더한 여덟: 4~19번 가운데 실력·버릇 인자가 ±1.645(양 끝 사람의 값)를 넘는 8·15번을 뺀 열넷에서 python random.Random(20261226).sample로 여덟.
##  (처음에 열여섯에서 그대로 뽑았더니 8·15번이 끼어, 판을 돌리기 전에 '가운데에서 뽑는다'는 규칙대로 빼고 같은 난수로 다시 뽑았다.)
## 엇갈림: 씨앗 12011부터 열여섯, 한 씨앗을 세 사람이, 한 사람이 씨앗 셋을 한다 (자리 차이 0·1·3: 두 사람이 겹치는 씨앗은 많아야 하나). 전장마다 다섯 자리 돌린다.
## 판정 (으뜸): 판 점수 짝 차이의 '사람을 뽑은' 95% 폭이 0을 비키면 가림. 72짝 = 기준 여덟만, 144짝 = 열여섯. 놓침 = 진짜인데 모름이거나 방향이 거꾸로. 가짜가 가려지면 헛알림.
## 곁 잣대 (미리 정함, 이 둘뿐): 분당 피해 · 대장까지 간 비율, 같은 사람 폭으로. 어렵게 한 것은 점수↓ 피해↑ 비율↓, 쉽게 한 것은 거꾸로라야 맞는 방향.
## '셋 중 하나라도'는 두 벌로 적는다: 날것 (95% 폭 셋)과 바로잡은 것 (셋을 보는 값으로 98.3% 폭 셋). 가짜 셋에도 똑같이 셈해 헛알림을 곁에 적는다.
##  가짜가 셋뿐이라 헛알림 0/3도 참값이 63%보다 작다는 것밖에 말하지 못한다. 그래서 가짜로 비율을 빼는 셈은 참고로만 적고 결론은 98.3% 폭으로 낸다.
## 기대 (가릴 확률 72 / 144, 어려움): 판 점수는 예고 ×0.85 70/90, ×1.15 55/80, 피해 ×1.15 35/60, ×0.87 32/55, 쉬는 틈 ×0.85 25/45, ×1.15 20/38, 체력 둘 25/45씩, 적 수 ×1.2 20/35 → 놓침 5.9 / 4.1.
##  분당 피해는 예고 90/98·75/92, 피해 둘 50/70, 쉬는 틈 둘 35/55, 체력 둘 20/35, 적 수 30/50. 대장까지 간 비율은 10~30/20~45로 가장 무디다.
##  셋 중 하나라도: 놓침 날것 4 / 2.5, 바로잡으면 5 / 3. 헛알림 (가짜 셋) 점수만 0.2, 셋 중 하나 날것 0.4, 바로잡으면 0.15.
## env: HH_PLANT_KEY, HH_PLANT_SET=1|2, HH_PAIR_CELLS (순서가 돌리는 자리를 정하지 않는다: 전장 이름으로), HH_PAIR_HAND, 씨앗은 HH_AP_SEED_BASE·N. 갈래 이름 = "k01-p5".

const PEOPLE := [0, 1, 2, 3, 20, 21, 22, 23, 4, 5, 6, 9, 11, 14, 16, 17]
const STEPS := [0, 1, 3]
const FIRST := 12011
const TURN := {"myeongnyang_1597": 0, "silla_relief_400": 5, "four_garrisons_1443": 10}
const SETS := {
	1: [["WINDUP", "0.85"], ["WINDUP", "1.15"], ["DMG", "1.15"], ["DMG", "0.87"], ["REST", "0.85"], ["REST", "1.15"], ["NUDGE", "1"], ["NUDGE", "2"]],
	2: [["HP", "1.15"], ["HP", "0.87"], ["CAP", "1.2"], ["NUDGE", "3"]],
}

var _key := {}


## 순수: 이 열쇠에서 번호 → 바꿈 (Fisher-Yates, 난수는 파이썬에서도 같게 만들 수 있는 식 하나).
static func key_of(key: int, which: int) -> Dictionary:
	var a: Array = SETS[which].duplicate()
	var x := key * 10 + which
	for i in range(a.size() - 1, 0, -1):
		x = (x * 1103515245 + 12345) % 2147483648
		@warning_ignore("integer_division")
		var j := (x / 65536) % (i + 1)
		var t: Array = a[i]
		a[i] = a[j]
		a[j] = t
	var out := {}
	for i in a.size():
		out["k%02d" % (i + 1 + (0 if which == 1 else 8))] = a[i]
	return out


## 순수: 이 전장의 이 씨앗을 하는 세 사람.
static func people_of(stage: String, seed_no: int) -> Array:
	@warning_ignore("integer_division")
	var i := (seed_no - FIRST) / 7
	return STEPS.map(func(d: int) -> int: return PEOPLE[posmod(i - d - int(TURN[stage]), PEOPLE.size())])


func _initialize() -> void:
	_key = key_of(int(OS.get_environment("HH_PLANT_KEY")), int(_env("HH_PLANT_SET", "1")))
	for k in int(_env("HH_AP_SEED_N", "1")):
		var s := int(OS.get_environment("HH_AP_SEED_BASE")) + 7 * k
		for cell in cells_of(OS.get_environment("HH_PAIR_CELLS"), "", ""):
			for who: int in people_of(cell.get_slice("-", 0), s):
				for arm: String in ["base"] + _key.keys():
					_wait.append(["%s-p%d" % [arm, who], s, "%spersona%d" % [_env("HH_PAIR_HAND", "v23"), who], cell])


func _arm(arm: String, _seed_no: int, _cell: String) -> Dictionary:
	var k: Array = _key.get(arm.get_slice("-", 0), [])
	return {} if k.is_empty() else {"HH_RULER_" + String(k[0]): k[1]}
