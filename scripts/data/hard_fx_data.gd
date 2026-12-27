class_name HardFxData
extends Resource
## 어려움 이상에서 하나 더 일어나는 것 (33, HardFx): 게임 크기에서 2초 안에 어느 쪽이 어려움인지 보이게. 그림만 (판정·피해·예고·때 그대로).

const PATH := "res://data/feel/hard_fx.tres"

@export_group("앞발 할퀴기: 발톱 줄")
## "적 id/기술 이름" → 줄 하나의 벤 자국 (BladeCutData).
@export var claws: Dictionary = {}
## 발톱 줄 수 (보통, 어려움), 줄 사이 (띠 폭의 몫), 줄 폭 (띠 폭의 몫), 한 번 더 벌어지는 초와 벌어지는 배율.
@export var claw_lines: Vector2i = Vector2i(3, 5)
@export var claw_gap: float = 0.17
@export var claw_wide: float = 0.3
@export var again_at: float = 0.1
@export var again_spread: float = 1.25
@export_group("낫 2연: 둘째 획")
## "적 id/기술 이름" → 어려움의 마지막 타에 덧긋는 굵고 잎 많은 자국.
@export var last_cuts: Dictionary = {}
@export_group("대숲: 안 → 밖 두 차례")
## 안쪽 대숲의 반지름 몫, 바깥 대숲이 늦게 솟는 초.
@export var grove_inner: float = 0.58
@export var grove_late: float = 0.22
@export_group("접힌 솔기·도토리·벌·덩굴")
## 접힌 뒤 먹이 한 번 더 터지는 초.
@export var fold_again: float = 0.17
## 도토리가 떨어진 자리의 깨진 껍질과 먹 튐 (BossHitData), 반지름 (표시 반지름의 몫).
@export var shell: BossHitData
@export var shell_r: float = 0.8
## 둘째 벌 떼가 도는 반지름 (첫 떼의 몫).
@export var bee_ring: float = 0.72
## 덩굴 잎 크기 배율.
@export var vine_fat: float = 1.45

static var _cached: HardFxData


static func data() -> HardFxData:
	if _cached == null:
		_cached = load(PATH) as HardFxData
	return _cached
