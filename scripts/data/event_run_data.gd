class_name EventRunData
extends Resource
## 줄 전장 사건에서 띠를 따라 정말 달려 지나가는 적 (EventRunFx, 36): 징 돌격의 왜군 졸병. 그림만 — 자리·때·판정은 BattleEventData.

## 달리는 적의 그림 (시트·재질·크기 그대로).
@export var who: EnemyData
## 저마다 [띠 안 옆자리 (반폭 몫), 앞뒤 자리 px, 빠르기 배율, 크기 배율]. 첫째가 치는 틀에 영웅 자리에 있다.
@export var men: Array[Vector4] = [Vector4(0, 0, 1, 1), Vector4(-0.6, 95, 1.04, 0.97), Vector4(0.62, -70, 0.97, 1.03), Vector4(-0.45, -150, 1.07, 1), Vector4(0.4, 170, 0.94, 0.98)]
@export var speed: float = 780.0
## 치기 전 이 초부터 달려온다 (화면 밖에서).
@export var lead: float = 0.95
## 치는 때까지 영웅을 따라 옮기는 빠르기 px/초 (첫째가 영웅 자리를 지나게).
@export var follow: float = 150.0
@export_group("걸음")
## 발 하나가 땅에 박혀 있는 거리와 두 발이 다 뜬 거리 (크기 1 px).
@export var planted: float = 42.0
@export var flight: float = 74.0
@export var lift: float = 9.0
## 시트에서 디딘 발이 한 칸에 뒤로 밀리는 px (크기 1).
@export var baked: float = 4.6
## 왼발·오른발이 디딘 세 칸의 첫 칸 (그다음 칸은 뜸), 다리가 시작하는 높이 (칸 몫).
@export var first: Vector2i = Vector2i(0, 4)
@export var hip: float = 0.58
@export_group("흙먼지")
@export var dust: Texture2D
@export var dust_color: Color = Color(0.86, 0.76, 0.6, 0.6)
@export var dust_size: float = 74.0
@export var dust_time: float = 0.55
@export var shadow: Texture2D
@export var shadow_color: Color = Color(0.05, 0.04, 0.03, 0.45)
