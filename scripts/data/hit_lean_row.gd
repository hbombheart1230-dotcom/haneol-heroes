class_name HitLeanRow
extends Resource
## 맞은 적장의 몸이 그 쪽으로 넘어가는 크기 한 줄 (HitLeanData): 대장 단계(평소·휘청·기꺾)와 중장·정예.

## 윗몸이 넘어가는 각(도): 평타 / 4타·기술. 3타는 평타 × HitLeanData.heavy_mult.
@export var basic_deg: float = 4.0
@export var big_deg: float = 7.0
## 몸 그림이 그 쪽으로 옮겨 갔다 오는 px (반걸음 비틀, 자리·판정은 그대로): 평타 / 4타·기술.
## 온몸도 발을 축으로 이 몫만큼 같이 기운다 (서 있는 몸만 — 꿇거나 묶인 기꺾은 0에 가깝게).
@export var body_share: float = 0.6
@export var basic_step: float = 0.0
@export var big_step: float = 8.0
## 돌아오는 시간(초): 평타 / 4타·기술.
@export var basic_back: float = 0.22
@export var big_back: float = 0.35
## 되흔들림: 돌아오며 반대쪽으로 넘어갔다 서는 반 바퀴 수 (0 = 곧게 돌아옴).
@export var sway: float = 0.0
