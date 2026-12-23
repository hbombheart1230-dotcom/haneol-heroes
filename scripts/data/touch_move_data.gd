class_name TouchMoveData
extends Resource
## 손가락 → 이동 연결 값 (TouchMoveInput.apply, TouchController가 시작 때 넣는다).
## F2 (테스터 0.4.2: "상하좌우로 막 움직이려는데 캐릭터가 잘 안 따라와서 자꾸 대시만 하게 된다"):
## 조금만 밀어도 최고 속도 가까이, 방향을 바꿀 때 손가락이 덜 가도 되게, 걷는 중 방향 전환이 내닫기로 새지 않게.
## enabled = false면 예전 값 그대로 (폰에서 비교용).

@export var enabled: bool = true
## 이 거리(px) 미만은 이동 0, 이 거리(px)에서 최고 속도.
@export var dead_zone: float = 8.0
@export var full_speed_radius: float = 50.0
## 밀기 → 빠르기 곡선 지수 (1 = 곧은 줄, 1보다 작으면 조금만 밀어도 빨리).
@export var curve_exponent: float = 0.6
## 누른 자리가 손가락에서 이 거리(px) 넘게 멀어지면 끌려온다 (방향 전환을 빠르게).
@export var anchor_follow_radius: float = 70.0
## 최고 속도 거리 밖에 멈춰 있던 손가락 (= 걷는 중)은 '멈춰 있다가 튕김'의 쉬운 기준 대신 걷는 중 기준으로 내닫기를 잰다.
@export var rest_ignores_full_push: bool = true
## 걷는 중으로 보는 밀기 거리(px, TouchMoveInput.walk_push_radius). 40px만 밀어도 최고 속도의 85%로 걷는데 50px 밖만 걷기로 봐서,
## 얕게 걷다 꺾거나 가만히 밀다 꺾으면 쉬운 기준으로 내닫았다 (손맛 연구 12-23). 0이면 예전 (full_speed_radius, 가운데를 지나면 새로 셈).
@export var walk_push_radius: float = 0.0
## 튕기기 시작점부터 잰 빠르기도 본다 (FlickOnset). 끄면 예전 0.1초 창 평균만.
@export var onset_judge: bool = false
## 시작점 = 빠르기가 꼭대기의 이 비율 아래로 떨어지는 곳. 이만큼(초) 이어진 튕김만 그렇게 잰다.
@export var onset_ratio: float = 0.3
@export var min_burst: float = 0.03
## 걷다가 가파르게(px/초²) 튕기면 짧아도 내닫기 (TouchMoveInput.sharp_rise). 0이면 끔.
@export var sharp_rise: float = 0.0
## 그때 필요한 거리(px), 가파름을 재는 이어진 두 구간의 길이(초; 감도 표 rest_rise·regrip_rise도 이 길이로 잰다).
@export var sharp_dist: float = 60.0
@export var rise_window: float = 0.033
## 느린 프레임 안에서 뗀 손짓을 더 앞까지 보는 것은 그 앞에 움직이던 시간이 이보다(초) 짧을 때만.
@export var late_run: float = 0.07
## 닿음이 이 시간(초) 안으로 끊겼다 이어지면 같은 손짓으로 본다 (TouchMoveInput.bridge_time). 0이면 끔.
@export var bridge_time: float = 0.0
## 이은 것으로 보는 자리 반지름(px), 이은 뒤 튕김이 되려면 새로 움직여야 하는 거리(px).
@export var bridge_radius: float = 40.0
@export var bridge_min_move: float = 14.0
## 손짓(제자리 꾹)으로 모으는 중 세게 튕기면 모으기를 버리고 내닫기 (2026-11-24 결정). 끄면(기본, 사용자 2026-11-30 시험판 5:
## "모으기가 시작된 뒤에는 손가락이 움직여도 떼기 전까지 조준, 취소 안 됨") 튕겨도 조준만, 기기가 터치를 취소해도 손 떼기처럼 발동.
@export var charge_flick_dashes: bool = false
## 손짓 모으기 중 터치 취소를 손 떼기로 내기 전 기다림(초): 이 사이 앱이 포커스를 잃으면 버린다 (앱 전환 때 기술이 나가지 않게).
@export var cancel_release_wait: float = 0.15
