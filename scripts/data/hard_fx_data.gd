class_name HardFxData
extends Resource
## 어려움 이상에서 하나 더 일어나는 것 (33, HardFx): 게임 크기에서 2초 안에 어느 쪽이 어려움인지 보이게. 그림만 (판정·피해·예고·때 그대로).

const PATH := "res://data/feel/hard_fx.tres"

@export_group("앞발 할퀴기: 발톱 줄")
## "적 id/기술 이름" → 긁힌 줄 하나 (ScratchData).
@export var claws: Dictionary = {}
## 획 수 (보통, 어려움), 획 굵기 px (보통, 어려움), 길이 px, 겨눔에서 기운 각.
@export var claw_lines: Vector2i = Vector2i(3, 5)
@export var claw_px: Vector2 = Vector2(36, 21)
## 획 묶음을 몸에서 겨눈 쪽으로 더 내미는 px (몸에 덜 가리게).
@export var claw_push: float = 30.0
@export var claw_len: float = 190.0
@export var claw_deg: float = 40.0
@export_group("정예·중장: 한 단계 위의 붓")
## 어려움 이상의 베기·찌르기·둘레 치기를 이미 있는 윗등급 붓으로. 정예: 제 벌(vfx/enemy 파일 이름) → 중장 벤 자국 (BladeCutData).
@export var upper_elite: Dictionary = {}
## 중장: 무대 원소(vfx/element 파일 이름) → 대장 벤 자국 (BladeCutData) 또는 대장 원소 벌 (BossElementSet).
@export var upper_mid: Dictionary = {}
## 중장이 빌린 대장 붓의 등급, 획 굵기를 줄이는 기준 반지름 px.
@export var upper_tier: int = 3
@export var upper_ref: float = 300.0

@export_group("낫 2연: 둘째 획")
## "적 id/기술 이름" → 어려움의 마지막 타: 첫 획 붓을 반대쪽으로 한 번 더, 그 끝에서 튀는 잎 (ScratchData, 잎만).
@export var last_cuts: Dictionary = {}
## 덧긋는 획의 길이(판정 띠의 배율)와 늦음 초.
@export var back_len: float = 1.3
@export var back_after: float = 0.14
## 덧긋는 획이 나올 때 이미 칠해진 몫, 긋는 초 (지나가는 것이 보이게).
@export var back_start_k: float = 0.2
@export var back_draw: float = 0.14
## "적 id/기술 이름" → 어려움: 내려앉는 순간 / 예고 시작에 잎 한 겹 (ScratchData, 잎만).
@export var land_leaves: Dictionary = {}
@export var raise_leaves: Dictionary = {}
## 치고 나서 내려앉기까지 초.
@export var land_after: float = 0.25
@export_group("대숲: 안 → 밖 두 차례")
## 안쪽 대숲의 반지름 몫, 바깥 대숲이 늦게 솟는 초.
@export var grove_inner: float = 0.58
@export var grove_late: float = 0.22
@export_group("접힌 솔기·도토리·벌")
## 접힌 뒤 먹이 한 번 더 터지는 초.
@export var fold_again: float = 0.17
## 영웅 둘레 먹을 비우는 반지름, 다시 터지는 두 자리(영웅에서 선을 따라 px)와 그 길이.
@export var fold_clear: float = 60.0
@export var fold_end: float = 230.0
@export var fold_end_len: float = 200.0
## 도토리가 떨어진 자리의 깨진 껍질과 먹 튐 (BossHitData), 반지름 (표시 반지름의 몫).
@export var shell: BossHitData
@export var shell_r: float = 0.8
## 둘째 벌 떼가 도는 반지름 (첫 떼의 몫).
@export var bee_ring: float = 0.72

static var _cached: HardFxData


static func data() -> HardFxData:
	if _cached == null:
		_cached = load(PATH) as HardFxData
	return _cached
