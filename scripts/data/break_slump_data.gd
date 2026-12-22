class_name BreakSlumpData
extends Resource
## 대장 무력화 몸 무너짐 (12-15 연구 안 A + 휘청 글): 그로기 동안 3D 몸이 주저앉아 버티다 일어나고, 휘청(틀 밖 깸)은 얕게 꺾였다 선다.
## 3D 설정(data/live3d/<id>.tres)에 "groggy" 동작(쓰러짐 동작 파일 + "hold" 주저앉은 시각)이 있을 때만. 없으면 지금처럼 선 채.

## 깨진 뒤 주저앉은 자세(hold)까지 걸리는 초.
@export var fall_time: float = 0.35
## 그로기 끝 이 초 동안 되감아 일어선다.
@export var rise_time: float = 0.45
## 버티는 동안 숨 몰아쉼: hold 둘레로 앞뒤로 움직이는 동작 초 · 빠르기(Hz).
@export var breathe: float = 0.08
@export var breathe_hz: float = 0.9
## 휘청(틀 밖 깸): hold의 이 비율까지만 꺾였다 되돌아온다.
@export var plain_depth: float = 0.45

@export_group("휘청 글 (금빛 아님: 금색은 그로기 성공 '기세를 꺾었다!' 전용)")
@export var plain_word: String = "휘청!"
@export var plain_word_px: int = 60
## 보이는 초 (금빛 1.4초보다 짧게).
@export var plain_word_time: float = 0.8
## 휘청이 필살을 끊었을 때의 글.
@export var cut_word: String = "휘청! 필살이 끊겼다"
@export var cut_word_px: int = 56
@export var cut_word_time: float = 1.3
