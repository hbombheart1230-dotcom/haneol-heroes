class_name AttackTrackData
extends Resource
## 따라 겨눔 (12-24 사용자 "그냥 맞고 패자 할 정도로 아다리가 안 맞아", EnemyAttackData.track): 겨눔이 예고 첫 틱에 굳어 걸어 나가면
## 끝이던 것(오시와케 칼 베기 9.7번 가운데 8.9번)을, 끝 lock초 전까지 영웅을 따라간 뒤 굳게 한다 (AttackTrack). 굳는 순간 한 번 번쩍.
## 일찍 내달아 빠져나간 것은 그대로 피한 것 (내닫기를 벌주지 않음). 비면 지금 그대로.

## 치기 이만큼(초) 전에 굳는다 — 굳은 것을 보고 내닫을 시간. 예고가 이보다 짧으면 안 따라간다.
@export var lock: float = 0.42
## 띠·부채꼴이 도는 빠르기 (도/초).
@export var turn_deg: float = 260.0
## 예고 동안 몸이 영웅 쪽으로 내딛는 빠르기(px/초)와 멈추는 거리(px, 몸 가운데 ~ 영웅). 0 = 제자리 (거인).
@export var step_speed: float = 0.0
@export var step_keep: float = 110.0
@export_group("떨어지는 자리 (SLAM — 거인 앞발)")
## 자리가 영웅을 따라 미끄러지는 빠르기 (px/초).
@export var slide_speed: float = 420.0
## 몸에서 이만큼(px)까지만 닿는다 (0 = 끝없음).
@export var reach_px: float = 0.0
## 영웅 한가운데가 아니라 옆으로 이만큼(px) 비켜 떨어진다: + = 적이 볼 때 왼쪽 (왼발), - = 오른쪽. 반지름보다 작게.
@export var side_px: float = 0.0
@export_group("맞으면")
## 영웅이 버텨서(광개토 휘두르는 중) hero_knock이 안 걸릴 때, 대신 이만큼(실제 초) 멈칫 + 묵직한 소리 — 안 밀리는 개성은 그대로. 0 = 없음.
@export var brace_jolt: float = 0.0
