class_name HurtPoiseData
extends Resource
## 안 밀림 (광개토 G안 A, 사용자 12-13 '묶음으로'): 맞는 순간 한 박자(HurtBeat)의 작은 밀림·움찔을 영웅마다 줄인다.
## 멈춤·번쩍·소리·진동·무적은 그대로 (맞은 것은 안다). 우두머리 기술의 끌기·밀치기·기절(PlayerCcGuard·PlayerKnock)은 그대로 받는다.

## 맞는 순간 뒤로 밀리는 거리 곱 (0 = 안 밀림).
@export_range(0.0, 1.0) var push_mult: float = 0.0
## 맞는 순간 움찔(기울기·물러남·시간) 곱 (HeroCcReact).
@export_range(0.0, 1.0) var flinch_mult: float = 0.4
