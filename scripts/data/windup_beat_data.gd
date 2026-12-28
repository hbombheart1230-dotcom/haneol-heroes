class_name WindupBeatData
extends Resource
## 정예·중장 예비동작 박자 (WindupBeat, 그림만 · 예고 길이·판정·피해 그대로). 사용자 34: "공격을 하는 예비동작이 잘 안보이긴해".
## 빨리 젖힘 → 가장 크게 젖힌 칸에서 머묾 → 맞기 직전 짧게 내려침 → 맞는 순간 무기가 내려온 칸.
## 칸은 도구가 고르지 않고 시트를 눈으로 보고 적는다 (12-28).

const PATH := "res://data/feel/windup_beat.tres"
static var _cache: WindupBeatData

@export var enabled: bool = true
## 구운 시트 이름 → [가장 크게 젖힌 칸, 무기가 내려온 칸] (attack 동작). 없는 시트는 예전 그대로.
@export var sheets: Dictionary = {}
## 예고의 이 몫 안에 젖힌 칸에 닿는다.
@export_range(0.05, 0.9) var raise_share: float = 0.3
## 맞기 이만큼(초) 전부터 사이 칸으로 내려친다.
@export var snap_sec: float = 0.09
@export_group("돌진")
## 돌진(시트 동작 run)은 예고 동안 달리던 자세로 멈춰 있기만 했다 → 치는 동작의 젖힌 자세로 버티다 뛰쳐나간다.
@export var charge_hold: bool = true
## 3D 몸이 그때 쓰는 동작.
@export var charge_key: StringName = &"l1_attack"
## 달리기 시작 → 몸이 닿을 때까지 내려치는 빠르기 (초): 길이 이보다 길면 처음은 천천히, 끝은 이만큼 빠르게 (ChargeCut).
@export var charge_swing: float = 0.14


static func get_default() -> WindupBeatData:
	if _cache == null:
		_cache = load(PATH) as WindupBeatData if ResourceLoader.exists(PATH) else WindupBeatData.new()
	return _cache
