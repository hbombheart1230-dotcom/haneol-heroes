class_name PilsalCamData
extends Resource
## 필살 카메라 (연구 12-13 '효과 자연스러움'): 대장 필살이 치는 순간과 영웅 필살(4번 다 모아 놓기)에만 짧게 당겼다 돌아온다.
## 흔들림(Feedback.add_trauma)·멈춤(GameTime.stop)은 있는 것을 다시 쓴다. 한 손 조작이라 예고를 가리면 안 된다:
## 화면 안에 보이는 적 예고가 당긴 화면 밖으로 밀려나면 그만큼 덜 당기고, 거의 못 당기면 건너뛴다 (PilsalCam.safe_zoom).
## 시험 스위치 '필살 확대' (test_toggles.tres → enabled) 켬/끔. 대장 12명 일괄이 아니라 큰 박자가 있는 대장의 필살 마지막 칼에만.

@export var enabled: bool = true
## 당기는 배율 (대장 필살 / 영웅 필살). 1이면 그쪽은 끔.
@export_range(1.0, 1.3) var boss_zoom: float = 1.1
@export_range(1.0, 1.3) var hero_zoom: float = 1.07
## 들어가는 시간 · 머무는 시간 · 돌아오는 시간 (실제 초, 합 0.3~0.5).
@export var zoom_in: float = 0.07
@export var hold: float = 0.1
@export var zoom_out: float = 0.26
## 대장 필살이 치는 순간 흔들림 (0~1, Feedback.add_trauma)과 멈춤 (실제 초, 게임 속도 배율). 영웅 필살은 제 멈춤·밀기가 이미 있다.
@export var boss_trauma: float = 0.25
@export var boss_stop: float = 0.05
@export var boss_stop_scale: float = 0.15
## 예고가 당긴 화면 가장자리에서 이만큼(px, 세계) 안쪽에 남아야 한다.
@export var edge_margin: float = 60.0
## 예고 때문에 이 배율보다 덜 당겨야 하면 아예 건너뛴다 (티 안 나는 흔들림 방지).
@export var min_zoom: float = 1.03
