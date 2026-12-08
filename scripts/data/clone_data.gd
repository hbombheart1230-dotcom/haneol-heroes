class_name CloneData
extends Resource
## 분신 (EnemyData.clones, EnemyClones — 노량 붉은 자객, 적 다양화 2묶음 12-08): 영웅에게 다가가면 연기 속에 가짜 count명을 세우고
## 진짜는 셋 가운데 아무 자리로 바꿔 선다. 가짜는 걸어오기만 하고 치지 않으며 한 대 맞으면 연기로 사라진다 (처치·경험치 없음).
## 진짜만 발밑 먹 그림자가 있다 (가려낼 단서). 보통부터 켬 (개성 장치, 사용자 12-08).

## 가짜 수.
@export var count: int = 2
## 영웅이 이 거리(px) 안에 들어오면 나뉜다.
@export var trigger_px: float = 300.0
## 가짜를 세우는 옆 거리(px, 영웅 쪽 방향에 수직으로).
@export var side_px: float = 90.0
## 가짜가 남는 시간(초). 지나면 연기로 사라진다.
@export var life: float = 9.0
## 다시 나뉘기까지(초, 앞 가짜가 다 사라진 뒤부터).
@export var every: float = 12.0
## 가짜 몸 진하기 (노드 알파 — 비침 규칙 12-08: 분신은 그 동안만 노드 알파로). 밤 바닥(노량)은 발밑 그림자가 안 보여 이것이 주 단서.
@export var decoy_alpha: float = 0.7
## 나뉘고 사라질 때 연기 (화약 연기 그림 재사용). 비면 없음.
@export var puff: SkillVfxData
