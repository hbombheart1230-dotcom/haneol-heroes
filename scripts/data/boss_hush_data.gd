class_name BossHushData
extends Resource
## 우두머리 큰 한 방 동안 조용히 (BossHush, 사용자 2026-12-02 안 '나'): 우두머리가 큰 한 방(BigHit)을 겨누는 동안
## (예고 시작부터 칠 때까지, tail초 더) 다른 적은 새 공격을 시작하지 않는다. 이미 시작한 예고·이어치기는 그대로.
## 모든 난이도 같음. 광폭 뒤 불려 나온 적·중간·정예 예고가 큰 한 방과 겹쳐 피할 틈이 0.15초로 줄던 것.

@export var enabled: bool = true
## 우두머리에게서 이 거리(px) 안의 적만 멈춘다. 0이면 전장 전체.
@export var radius: float = 0.0
## 큰 한 방을 친 뒤에도 이만큼(초) 더 멈춘다 (0 = 칠 때까지). 우두머리 회복(recovery)이 끝나면 그 전에도 풀린다
## (회복 끝 = 다음 공격 고름이라 큰 한 방이 아님) — 회복보다 길게 잡아도 회복까지만 (독립 검토 5ee7ab11).
@export var tail: float = 0.0
## 잔챙이(우두머리·중간·정예 아닌 적)도 멈추나. 거짓이면 중간 우두머리·정예만.
@export var include_trash: bool = true
## 멈췄던 적이 풀릴 때 한꺼번에 덤비지 않게 0~이만큼(초) 사이로 흩어 시작한다 (풀린 그 순간 몰림 = 큰 한 방 피한 뒤 반격 틈을 덮음).
@export var release_spread: float = 1.2
