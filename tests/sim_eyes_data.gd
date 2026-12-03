class_name SimEyesData
extends Resource
## 시뮬 봇의 눈 (tests/sim_eyes.tres, 메인 2026-12-02 "보이는 것만 보고 피하게"): 배우는 봇(SimDodge.LEARNED)은 예고가 화면에
## 실제로 보이기 시작한 때 + 반응 시간이 지나야 피할 수 있다. 바닥 예고는 TellShowData.floor_visible (보통 내내, 어려움 '다' 마지막
## 0.4초, 지옥 '가' 없음 — 남기는 공격 빼고). 바닥이 없으면 몸짓·소리만: 알아챌 확률을 따로 굴린다. 놓침 단계(miss)와는 별개.
## 값은 모두 짐작으로 시작 (사람 실험 없음).

## 사람 반응 시간 (초): 본 뒤 손이 움직이기까지 (metrics 4장의 0.25).
@export var react: float = 0.25
## 몸짓·소리만 있을 때 알아보는 데 더 드는 시간 (초, hard_hell_plan 2장 짐작 +0.15).
@export var body_extra: float = 0.15
## 몸짓·소리만 있는 예고를 알아챌 확률 (예고마다 한 번 굴림, 짐작).
@export_range(0.0, 1.0) var body_notice: float = 0.7
## 끄면 예전 봇 (보이는 것과 상관없이 예고 시간으로만 피함).
@export var on: bool = true

const PATH := "res://tests/sim_eyes.tres"
static var _cached: SimEyesData


static func get_default() -> SimEyesData:
	if _cached == null:
		_cached = load(PATH) as SimEyesData
		if _cached and OS.get_environment("HH_EYES") != "":
			_cached.on = OS.get_environment("HH_EYES") == "1"
		if _cached and OS.get_environment("HH_EYES_BODY") != "":  # 몸짓 알아챌 확률 덮기 (민감도 재기)
			_cached.body_notice = float(OS.get_environment("HH_EYES_BODY"))
	return _cached
