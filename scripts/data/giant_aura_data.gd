class_name GiantAuraData
extends Resource
## 거인 기운 (12-20 사용자 승인 '추천안', GiantAura): 소다 '불붙은 배 거인'·모용희 '눈보라 얼음 거인'.
## 겹은 시간에 따른 단계: B 늘 (몸 가장자리 획 + 바닥 조각) → A 광폭 때 더함 (몸 뒤 열린 기운) → C 마지막에 화면 가장자리만 옅게.
## 지킬 것 (astra 위험 셋): 닫힌 원 금지(A는 열린 활·소용돌이 조각), 바닥은 들쭉날쭉 조각, C는 가장자리 저밀도. 적·영웅을 가리지 않게
## 몸 획·A는 몸 뒤, 바닥은 바닥 층, C는 예고 아래. 보라 금지, 예고 모양에 빨강 금지.

enum AMode { HALO, SPIRAL }

@export_group("B 늘 — 몸")
## 획이 나는 뼈와 그 뼈에서의 어긋남 (3D 화면 px). 두 배열은 같은 길이.
@export var bones: PackedStringArray = PackedStringArray()
@export var offsets: PackedVector2Array = PackedVector2Array()
@export var body: AuraStrokeSet
## 실루엣 밖에서 나게 (12-21 astra 2차·적장 규칙): 몸 가운데(뼈 자리 평균)에서 바깥으로 밀어내는 거리 (× unit)·나아가는 쪽을 바깥으로 기울이는 몫.
@export var out_push: float = 0.0
@export var out_lean: float = 0.0
## 켜지는 데 걸리는 시간 (초): 나타날 때·광폭·마지막 모두.
@export var fade: float = 1.2

@export_group("B 늘 — 바닥")
## 바닥 조각 (length = 반지름, width = 안쪽 반지름 몫, jitter 무시). 발밑 타원 반지름 (× unit)·눌림.
@export var ground: AuraStrokeSet
@export var ground_spread: float = 1.6
@export var ground_squash: float = 0.5
## 조각 테 거칠기 (들쭉날쭉, 둥근 테가 예고로 읽히지 않게).
@export var ground_rough: float = 0.42

@export_group("A 광폭")
@export var a: AuraStrokeSet
## HALO = 몸 뒤 열린 활에서 바깥·위로 (불 광배), SPIRAL = 발밑에서 돌며 오름 (눈 소용돌이).
@export var a_mode: AMode = AMode.HALO
## 기운 가운데 뼈 (비면 발밑에서 a_height 위): 광배는 목뼈 = 어깨 위 실루엣 밖 (12-20 메인).
@export var a_bone: String = ""
## 기운 가운데 높이(뼈가 없을 때)·반지름 (× unit). 활은 a_from~a_to (도, 화면: -90 = 위) — 아래가 열려 있다.
@export var a_height: float = 1.4
@export var a_radius: float = 1.3
@export var a_from: float = -205.0
@export var a_to: float = 25.0
## 활 위 가운데 비움 (도): 바로 위(-90°) 둘레 이 폭은 비운다 (열린 광배, 12-21).
@export var a_gap: float = 0.0
## SPIRAL: 도는 빠르기 (라디안/초), 오름 (× unit / 초), 타원 눌림.
@export var a_spin: float = 2.4
@export var a_rise: float = 0.9
@export var a_squash: float = 0.35

@export_group("C 마지막 — 화면 가장자리")
## 체력이 이 몫 이하면 켠다.
@export var c_hp: float = 0.25
@export var c: AuraStrokeSet
## 가장자리에서 안쪽으로 나는 깊이 (× 화면 짧은 변).
@export var c_depth: float = 0.12
