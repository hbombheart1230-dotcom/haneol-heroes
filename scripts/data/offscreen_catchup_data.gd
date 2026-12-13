class_name OffscreenCatchupData
extends Resource
## 화면 밖 적 따라붙기 (사용자 12-10 "적들 카메라 밖에 있으면 빨리 영웅한테 붙게, 특히 원거리나 적장들").
## 판정 화면(CameraView, 흔들림 뺌) 밖에 delay초 넘게 있는 적은 영웅 쪽으로 빨리 걷는다. 순간이동 아님.
## 화면에 들어오면(여유 margin px) 곧 평소 속도. 쏘기는 그대로 화면 안에서만 (PocketGuard.shot_ok) — 예고 규칙 그대로.

@export var enabled: bool = true
## 화면 밖으로 치는 여유 (px): 화면 가장자리에서 이만큼 더 나가야 '밖'. 쏘기 판정 여유(shot_screen_margin)와 같게.
@export var margin: float = 24.0
## 밖에 이만큼(초) 넘게 있어야 빨라짐 (가장자리에서 잠깐 나갔다 들어오는 것은 그대로).
@export var delay: float = 0.5
## 이동 배율: 졸병 / 원거리 / 단단한 적 (정예·중장·중간 우두머리·우두머리). 여럿이면 큰 쪽.
@export var mult_normal: float = 1.8
@export var mult_ranged: float = 2.5
@export var mult_hard: float = 2.5
## 원거리(거리 유지형)가 화면 안 가장자리 이만큼(px) 안쪽에 있으면 물러나지 않는다 (물러나다 화면 밖으로 다시 나가 서성이지 않게).
@export var edge_keep: float = 60.0
## 원거리는 화면 안쪽으로 이만큼(px) 들어와야 따라붙기가 끝난다 (가장자리 바깥 여유 띠에서 반쯤 보인 채 서지 않게).
@export var ranged_inset: float = 30.0
## 원거리가 걸어 들어오는 등장 자리: 화면 가장자리 밖 이만큼(px) (물결 walk_in_margin보다 가깝게, 음수 = 물결 값 그대로).
@export var ranged_walk_in_margin: float = 30.0
## 대형: 가운데가 화면 밖이면 멈춤·장전 동안에도 걸어 들어오고 겨누지 않는다 (12-13 A). 화면 안쪽 ranged_inset에 들면
## halt_time 뒤 겨눔(예고). 시험 스위치 (짝 측정 끔: HH_AP_FORM_WALK_OFF=1, tools만 읽음).
@export var formation_walk_in: bool = true
## 걸어 들어오는 대형 가운데 속도 하한 = 영웅 걷는 속도 × 이 값 (12-13 ①, 뛰는 영웅을 따라잡게). 0 = 끔. 화면 안에 들면 원래 속도.
## 구성원은 자리로 갈 때 이 하한 × member_follow_mult (가운데에 처지지 않게).
@export var walk_in_hero_mult: float = 1.05
@export var member_follow_mult: float = 1.1
## 걸어 들어오는 가운데가 이 초 넘게 나아가지 못하면(걸을 수 있는 곳 끝) 이번 주기는 예전처럼 멈춤 → 겨눔.
@export var walk_in_stall: float = 1.0
## 한 틱에 기대 거리의 이 몫보다 덜 나아가면 막힌 것으로 센다.
@export var stall_progress: float = 0.25
## 한 주기에 걸어 들어오기는 이 초까지 (구성원이 자리로 못 가도 멈춤에 갇히지 않게).
@export var walk_in_max: float = 6.0
## 가운데는 화면 안이어도 살아 있는 구성원 이 몫 이상이 화면 밖이고 영웅과 stop_range보다 멀면 걸어 들어온다 (12-13 다음 손잡이).
## 0 = 끔 (가운데만 봄). 시뮬 짝 끔: HH_AP_MEMBERS_IN_OFF=1.
@export var members_off_ratio: float = 0.5
## 세로 화면에서 줄(LINE)·호(ARC) 대형의 옆 폭을 화면 폭 - 양쪽 fit_margin 안에 맞춘다 (12-13 ②, 노량 총수 10명 576px). 깊이·사격은 그대로.
@export var portrait_fit: bool = true
@export var fit_margin: float = 40.0
