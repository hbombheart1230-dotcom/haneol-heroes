class_name AutoFinishData
extends Resource
## 4타 자동 (사용자 12-08 안 '가': "4타 자동으로 쓰면 어때?" — 봇처럼 끌고 다니며 연타하고 마무리가 섞여 나가는 흐름).
## 켜면 네 영웅 모두: 자동 평타도 1·2·3타로 세고 (SkillKit.combo_auto_counts와 같은 길), 자동 3타가 닿은 뒤 탭 없이
## 마무리 기술이 나간다 (TapChain.tap을 그대로 — 손 탭 넷째와 같은 마무리). 적이 닿는 거리에 없으면 나가지 않는다.
## 손 탭은 그대로 (탭으로 더 빨리 잇기). 시험판 비교 스위치(data/feel/test_toggles.tres auto_finisher), 기본 = 이 파일 값.

const PATH := "res://data/feel/auto_finish.tres"

## 켬 = 4타 자동. 끔 = 지금 게임 (자동 평타는 영웅 SkillKit.combo_auto_counts대로, 마무리는 손 탭으로만).
@export var on: bool = true
## 자동 3타를 친 뒤 이 시간(초) 안에 3타가 닿고 마무리가 준비되면 나간다. 넘기면 이번 마무리는 없음.
@export var wait: float = 0.8
## 닿는 거리: 근접 영웅은 평타 거리(melee_range) × 이 값, 던지는 영웅(kit.ranged_taps)은 원거리 사거리 × ranged_reach_mult.
@export var melee_reach_mult: float = 1.3
@export var ranged_reach_mult: float = 1.0

static var _cached: AutoFinishData


static func get_default() -> AutoFinishData:
	if _cached == null:
		_cached = load(PATH) as AutoFinishData if ResourceLoader.exists(PATH) else null
		if _cached == null:
			_cached = AutoFinishData.new()
	return _cached
