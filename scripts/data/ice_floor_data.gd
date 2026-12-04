class_name IceFloorData
extends Resource
## 얼음 바닥 (0.5 요동 구역 1, 2026-12-02 사용자 '나'): 적만 미끄러진다 — 영웅 조작은 그대로.
## 적은 쫓는 걸음을 바로 바꾸지 못해 지나치고(돌아서는 데 turn_time초), 맞으면 더 멀리 밀린다.
## ZoneData.ice에 붙이면 그 구역에서만 (비면 얼음 없음). 그리는 쪽(얼음 바닥 그림)은 아직 — 구역 1 바닥은 모래 그림.

## 쫓는 걸음이 새 방향·빠르기에 닿기까지 걸리는 초 (0 = 지금처럼 바로). 클수록 더 미끄러져 지나친다.
@export var turn_time: float = 0.55
## 밀림이 줄어드는 빠르기에 곱하는 값 (1 = 지금, 작을수록 멀리 밀림).
@export var knock_damping_mult: float = 0.35
## 우두머리도 미끄러지는지 (기본 끔: 우두머리 공격 자리·예고가 흔들리지 않게).
@export var bosses: bool = false
## 공격 중(예고·휘두르기)에도 미끄러지는지 (기본 끔: 예고 자리가 그대로여야 읽힌다).
@export var while_busy: bool = false


## e가 이 얼음에서 미끄러지는지.
func slides(e: Enemy) -> bool:
	return bosses or e.data == null or not e.data.is_boss
