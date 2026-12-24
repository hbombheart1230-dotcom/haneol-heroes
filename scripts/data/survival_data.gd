class_name SurvivalData
extends Resource
## 끝없는 싸움 (docs/design/survival_modes.md, 사용자 12-22 "말 그대로 무한, 막 조합해서 뺑뺑이, 죽을 때까지"):
## 무대(StageTheme.survival)에 넣으면 물결·시간 등장 대신 끝없는 바퀴(SurvivalRounds). 비면 지금 무대 그대로.
## 이 모드에서만 적 체력·공격력·속도를 바퀴마다 곱으로 끝없이 올린다 (다른 전장의 '수치로 어렵게 하지 않기'는 그대로).
## 예고 시간(공격 준비·겨눔)은 올리지도 줄이지도 않는다 — 읽고 피할 수 있어야 하는 것은 여기서도 지킨다.

@export_group("화면")
## 화면에 동시에 있는 졸병 최대 = 폰이 버티는 끝값 (S20 재기로 정함). 수로 못 올리는 몫은 배율과 조합이 맡는다.
@export var cap: int = 14  # S20 12-22: 12 = 17.7ms·16 = 19.8ms (만주 17.0ms), 28·32 앱 꺼짐
## 앞 바퀴들 상한 비율 (바퀴 0, 1, … — 넘으면 1.0). 앞 2분 누그러뜨리기.
## 12-23 (메인 "와장창": 화면 안 적 가운데값 9 이상): 0.4부터 → 0.7부터 (첫 바퀴 6 → 10마리). 앞 바퀴는 약한 배율(damage_start)이 누그러뜨린다.
@export var early_cap: PackedFloat32Array = PackedFloat32Array([0.7, 0.8, 0.9, 1.0])
## 무리 (메인 12-23): 졸병은 하나씩 사방에서가 아니라 한 무리씩 같은 쪽에서 붙어 나온다. 무리 크기 (이 사이에서 판 씨앗으로).
## 빈자리가 무리 크기만큼 나면 (죽으면 바로) 다음 무리가 다른 쪽에서. pack_max 0이면 끔 (예전처럼 하나씩).
## 표가 끝난 뒤의 바퀴: 켜면 표의 마지막 값에 머문다 (1.0을 넘는 표 = 뒤로 갈수록 여럿, 메인 12-24 "초반엔 적게, 나중엔 다수로"). 끄면 1.0.
@export var cap_holds: bool = false
@export var pack_min: int = 3
@export var pack_max: int = 5
## 무리 안 흩어짐: 무리 자리에서 이 거리(월드 px) 안.
@export var pack_spread: float = 70.0
## 등장 자리: 보이는 화면(CameraView.settled_rect) 가장자리에서 바깥으로 이 거리(월드 px) 사이.
@export var edge_min: float = 40.0
@export var edge_max: float = 100.0
## 무리 상황(휩쓸기·포위·떼)이 상한을 잠깐 넘겨도 되는 수 (몇 초: 넘친 동안 새 졸병은 안 섬).
@export var burst_extra: int = 6
## 한 물리 틱에 새로 세우는 수 (한 프레임에 여럿을 만들면 폰에서 멈칫).
@export var spawn_per_tick: int = 2
## 뒤처진 졸병 되돌리기: 보이는 화면에서 바깥으로 (화면 크기 × recall_beyond)보다 멀면 지우고 줄로 (체력 그대로, 처치 아님).
@export var recall: bool = true
@export var recall_beyond: float = 1.0
@export var recall_per_tick: int = 3
## 화면 밖에서 걸어 들어오는 동안의 빠르기 배율 (들어오면 제 빠르기). 1.0이면 끔. 화면 안 몫 높이기 (메인 12-24).
@export var rush_in: float = 1.0

## 경지 오를 때 회복 몫 (판 기본 LevelRules.level_heal 대신). 사용자: 끝없는 싸움은 회복 없음 → 0.
## 약초 꾸러미(기본 보상 패)도 이 모드엔 없다 (RunOffers). 영웅 고유 회복(사임당 매화 반격·광개토 되찾기)은 그대로.
@export var level_heal: float = 0.0

@export_group("바퀴")
## 한 바퀴 길이 (초)와 끝의 숨 고르기 (새 졸병 없음, 줄은 그대로).
@export var round_time: float = 75.0
@export var breather: float = 6.0
## 바퀴 시작 뒤 첫 상황까지 (초)와 겹치는 상황 사이 (초, 작을수록 겹침).
@export var event_at: float = 12.0
@export var event_gap: float = 4.0
## 바퀴 k의 상황 수 (넘으면 마지막 값): 앞은 하나, 뒤로 갈수록 둘·셋 겹치기.
@export var events_by_round: PackedInt32Array = PackedInt32Array([1, 1, 1, 1, 2, 2, 2, 2, 3])
## 앞 몇 바퀴는 쉬운 졸병(easy_pool)·쉬운 상황(휩쓸기·떼)만.
@export var easy_rounds: int = 2
## 한 바퀴 졸병 종류 수 (그림 메모리: 한꺼번에 쥐는 종류를 묶는다). 대형 구성원은 따로 하나.
## 졸병 한 종류 그림 ≈ 20MB (손실 압축 = 메모리에선 RGBA 그대로), 33종 모두면 ≈ 670MB → 경로로만 들고 바퀴마다 읽는다 (SurvivalLoad).
@export var kinds_per_round: int = 3
## 바퀴 졸병 가중치 (체력 낮은 종류부터): 약한 적이 많아 한 번에 여럿 쓸리게.
@export var weights: PackedFloat32Array = PackedFloat32Array([5.0, 2.0, 1.0])
## 네 영웅 장의 모든 졸병 (막 섞기)과 앞 바퀴용 쉬운 졸병, 사수 대형들 — 자원 경로 (무대를 읽을 때 그림을 다 끌어오지 않게).
@export_file("*.tres") var pool: PackedStringArray = PackedStringArray()
@export_file("*.tres") var easy_pool: PackedStringArray = PackedStringArray()
@export_file("*.tres") var formations: PackedStringArray = PackedStringArray()
## 정예 (사용자 12-24 "열두 전장의 졸병 + 정예를 그냥 무작위로"): 바퀴마다 한 종류를 무작위로 뽑아, 바퀴가 elite_at초 지났을 때
## 화면 가장자리에서 나온다. 쉬운 앞 바퀴 (easy_rounds)에는 없다. 수는 elite_more_every 바퀴마다 하나씩 늘어 elite_max까지.
## 행동·난이도별 값은 제 전장 것 그대로, 수치만 바퀴 배율.
@export_file("*.tres") var elites: PackedStringArray = PackedStringArray()
@export var elite_at: float = 20.0
@export var elite_more_every: int = 4
@export var elite_max: int = 3

@export_group("오름 (바퀴마다 곱)")
## 체력은 꾸준히, 공격력은 그보다 천천히, 속도는 가장 천천히. 끝 없음.
## 바퀴 0 배율 (회복이 없어 앞 바퀴 잔 피해만으로 3분에 지던 것, 12-22 3차 시뮬): 공격은 낮게 시작해 빨리 오른다 (바퀴 6쯤 ×1).
@export var hp_start: float = 1.0
@export var damage_start: float = 0.55
@export var hp_growth: float = 1.15
@export var damage_growth: float = 1.1
@export var speed_growth: float = 1.03
## 바퀴마다 한 마리의 경험 몫 (표가 끝나면 마지막 값, 비면 1.0): 적이 늘어난 만큼 낮춰 경지가 예전 빠르기로 오르게 (메인 12-24, 패 바닥).
@export var xp_by_round: PackedFloat32Array = PackedFloat32Array()


func xp_at(k: int) -> float:
	return 1.0 if xp_by_round.is_empty() else xp_by_round[clampi(k, 0, xp_by_round.size() - 1)]


## 바퀴 k에 나오는 정예 수 (쉬운 앞 바퀴·정예 목록이 비면 0).
func elites_at(k: int) -> int:
	if elites.is_empty() or k < easy_rounds:
		return 0
	return clampi(1 + (k - easy_rounds) / maxi(elite_more_every, 1), 1, maxi(elite_max, 1))


func events_at(k: int) -> int:
	if events_by_round.is_empty():
		return 1
	return events_by_round[mini(k, events_by_round.size() - 1)]


func cap_scale(k: int) -> float:
	if k < early_cap.size():
		return early_cap[k]
	return early_cap[-1] if cap_holds and not early_cap.is_empty() else 1.0


## 판 시작에 미리 읽을 적: 없음 (바퀴마다 SurvivalLoad가 이번·다음 바퀴 것만 뒤에서 읽는다).
func candidates() -> Array:
	return []
