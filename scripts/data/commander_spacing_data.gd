class_name CommanderSpacingData
extends Resource
## 적장끼리 겹치지 않기 (사용자 19.1.1 플레이 12-10: "중장 셋이 겹쳐 몰매, 적장들은 겹치지 않게"). 값은 data/combat/commander_spacing.tres.
## 정예·중간 우두머리가 서로·우두머리와 몸 간격을 두고, 영웅 둘레를 각도로 나눠 서며, 같은 순간 치지 않게 차례를 엇갈린다.
## 우두머리는 밀리지도 기다리지도 않는다 (우두머리 세션 몫) — 다른 적장이 우두머리에게 비켜 준다. 졸병은 그대로.
## 쓰는 곳: CommanderSpacing (EnemySteer.chase 밀어내기, EnemySetup hush_hold 차례).

@export_group("켜기 (측정 짝을 같은 SHA로 돌리려고 나눔)")
@export var spread_on: bool = true  ## 몸 간격 + 영웅 둘레 각도 나누기
@export var stagger_on: bool = true  ## 같은 순간 치지 않게 차례 엇갈림

@export_group("몸 간격")
## 화면에 그려진 몸 (id → 몸통 너비·높이·발 자리(중심 아래)·잰 때의 size_mult, px). tools/shots/commander_width.gd로 잰 값 (12-25).
## 판정 반지름은 26~60인데 그림은 키가 200쯤이라, 앞뒤로 서면 원 간격으로는 겹쳐 보인다. 없는 적은 body_default.
@export var bodies: Dictionary = {}
@export var body_default: Vector4 = Vector4(90, 205, 40, 1.3)
## 두 적장 사이 최소 간격 = 몸 반지름 합 + 이만큼 (px).
@export var body_margin: float = 24.0
## 간격 안이면 밀어내는 세기 (이동 방향 1 기준).
@export var body_push: float = 1.2

@export_group("영웅 둘레 각도")
## 영웅에서 이 거리 안의 적장끼리만 각도를 나눈다.
@export var arc_radius: float = 340.0
## 영웅 둘레에서 서로 이 각(도)보다 가까우면 옆으로 돈다.
@export var arc_deg: float = 70.0
@export var arc_push: float = 0.8

@export_group("차례 엇갈림 (몰매 막기)")
## 다른 적장의 치는 순간과 이만큼(초) 안에 겹치게 될 새 예고는 시작을 미룬다 (이어치기는 그대로, 미룸은 상대 예고가 남은 만큼뿐).
@export var strike_gap: float = 0.45
