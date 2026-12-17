class_name BossElementSwitch
extends Resource
## 시험 스위치 '대장 원소' (사용자 12-17): 대장 기술 효과에 세력별 자연 원소 겹 (판정·예고 그대로, 그림만).
## 연속 그림 = 방법 1 (Codex 6칸, FlipbookFx) · 코드 소품 = 방법 2 (붓 그림 조각 입자, ElementPropsFx) · 지금 = 원소 겹 없음.

enum Mode { FLIPBOOK, PROPS, NOW }

const PATH := "res://data/vfx/element/element_switch.tres"

@export var mode: Mode = Mode.FLIPBOOK

static var _d: BossElementSwitch


static func data() -> BossElementSwitch:
	if _d == null:
		_d = load(PATH) as BossElementSwitch if ResourceLoader.exists(PATH) else BossElementSwitch.new()
	return _d


static func now() -> Mode:
	return data().mode
