class_name BossMarkData
extends Resource
## 우두머리 공격 예고와 같은 시각에 다른 자리에서도 터지는 표시 (BossMark, EnemyAttackData.marks): 화약 단지(둘레 여러 원)·
## 불배 흘려보내기(영웅을 지나는 긴 띠). 피해는 그 공격의 damage (난이도 배율이 이미 들어간 값), 대시로 피하면 회피.

enum Shape { CIRCLE, BAND }
## 표시를 놓는 법: AROUND = 예고 자리 둘레 고리에 count개 (첫 각도는 씨앗), ACROSS = 예고 자리를 지나 보스→영웅에 가로인 띠,
## PATH = 영웅이 방금 친 줄 기술의 줄을 따라 띠 하나 (HeroLine, 노량 그림자 닌자 — 줄이 없으면 아무 표시도 없다).
## 길이 = 줄 길이 + 앞뒤 path_pad, 폭 band_width.
## STUCK = 그 적이 꽂아 둔 칼 자리마다 (StuckBlade, 명량 쌍칼 무사 — 꽂힌 게 없으면 아무 표시도 없다).
## FLANKS = 줄 공격(돌진·찌르기) 양옆에 줄과 나란한 띠 둘 (빠질 길 막기, 사용자 결정 2026-12-01): 남은 길은 줄을 따라 앞뒤·몸 뚫기.
enum Place { AROUND, ACROSS, FLANKS, STUCK, PATH }

@export var shape: Shape = Shape.CIRCLE
@export var place: Place = Place.AROUND
## 몇 개, 예고 자리에서 얼마나 떨어져서(px, AROUND).
@export var count: int = 2
@export var spread: float = 170.0
## 원 반지름(px).
@export var radius: float = 80.0
## 띠 길이·폭(px, BAND).
@export var band_length: float = 1400.0
@export var band_width: float = 120.0
## 터질 때 이펙트 (비면 없음).
@export var vfx: SkillVfxData
@export_group("빠질 길 막기 (FLANKS)")
## 줄 길이(공격 length)의 flank_from~flank_to 구간에만 (0 = 우두머리, 1 = 줄 끝). 앞쪽을 비워 두면 우두머리 옆으로 비껴 들어가는 길이 남는다.
@export var flank_from: float = 0.3
@export var flank_to: float = 1.0
## 줄 가장자리와 띠 사이 틈(px). 띠 폭은 band_width.
@export var flank_gap: float = 0.0
## 주 공격이 친 뒤 이만큼(초) 늦게 터진다 (0 = 같이). 빠질 길 막기는 0.15: 주 공격을 내닫기 무적으로 넘긴 뒤 옆 띠에 내려앉으면 맞는다.
@export var strike_delay: float = 0.0
## PATH: 줄 앞뒤로 더 늘이는 길이(px).
@export var path_pad: float = 80.0
