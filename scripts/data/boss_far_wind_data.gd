class_name BossFarWindData
extends Resource
## 제자리 대장이 멀리 있는 영웅을 바람으로 끌어당긴다 (BossFarWind, 12-25 사용자 "구루시마 멀리 있으면 멍때리지 않게 바람으로 끌어들이게").
## 피해·묶임 없음: 걷기는 되고 내닫기는 안 밀린다. 바람은 예고가 시작될 때의 영웅 자리와 대장을 잇는 길 하나 — 옆으로 비키면 안 끌린다.
## 난이도마다 다른 값은 [보통, 어려움, 지옥].

@export_group("언제")
## 영웅이 이보다 멀리 (px) 이만큼 (초) 있으면.
@export var far_px: float = 500.0
@export var far_time: PackedFloat32Array = PackedFloat32Array([3.0, 2.4, 1.8])
## 바람 끝에서 다음 바람까지 (초).
@export var every: PackedFloat32Array = PackedFloat32Array([10.0, 7.5, 6.0])
## 끌기 공격(갈고리)을 친 뒤 이만큼은 안 분다 (초).
@export var after_hook: float = 3.0

@export_group("바람")
## 예고 (초) · 부는 시간 (초) · 끌어오는 거리 (px, 서 있을 때).
@export var tell: float = 0.8
@export var blow: float = 1.0
@export var pull_px: float = 300.0
## 바람 길의 반 너비 (px).
@export var half_width: float = 150.0
## 대장에게 이보다 가까이는 안 끌고 온다 (px): 뱃칼(닿는 거리 286) 밖.
@export var stop_px: float = 380.0
## 바람이 그친 뒤 대장이 새 예고를 시작하지 않는 초.
@export var settle: PackedFloat32Array = PackedFloat32Array([0.8, 0.5, 0.45])
## 바람이 기절·휘청으로 끊겼으면: 풀린 뒤 다음 공격까지 남은 쉼을 이만큼으로 줄인다 (초).
@export var after_cut: float = 0.2
## 길 위 졸병도 이 힘으로 한 번 쓸린다 (밀림, 정예·대장 빼고).
@export var mob_shove: float = 260.0
## 이 난이도부터 바람 뒤 곧장 잇는 수 (EnemyAttackData.resource_name 차례로, 예고는 평소 길이).
@export var follow_from: int = 1
@export var follow: PackedStringArray = PackedStringArray()

@export_group("모습")
@export var pose: String = ""
@export var pose_to: float = 1.2
@export var tell_moment: StringName = &"far_wind"
@export var blow_sfx: StringName = &"mat_water"
## 끌려오는 동안 영웅 몸 (각도, 초): 무릎을 굽혀 버틴다 (HeroCcReact, 있는 몸짓).
@export var lean: Vector2 = Vector2(8.0, 1.3)
## 바람 그림 (BossWindView): 휘어 빨려 드는 붓결 + 모래·물보라·나뭇조각.
@export var look: BossWindLookData


static func at(list: PackedFloat32Array, mode: int) -> float:
	return list[clampi(mode, 0, list.size() - 1)] if not list.is_empty() else 0.0
