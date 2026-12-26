class_name TroopMoraleData
extends Resource
## 적끼리 주는 힘이 보이게 (메인 12-25, build/plan/enemy_group_rules_12-23.md 4장·7장 4번). 수치는 모두 여기.
## ① 중장·정예·버퍼·대장이 쓰러지면 둘레 졸병이 한꺼번에 움찔 (끊김이 몸짓으로 보임, 헤일로 사례).
## ② 늘 켜진 걸음 ×1.3 대신 박자: 버퍼 몸짓 → 받는 졸병이 몸을 낮춤 → 잠깐 몰려옴 → 쉼.

@export_group("① 쓰러지면 움찔")
@export var flinch_radius: float = 360.0
## 맞는 동작을 보이고 멈춰 서는 시간(초). 짧으면 물러나자마자 되돌아와 안 읽힌다 (12-26 낱장: 0.45초면 1초에 제자리).
@export var flinch_anim: float = 0.8
## 졸병마다 멈춰 서는 시간을 이만큼(±비율) 어긋나게: 한꺼번에 물러나되 다시 다가올 때는 흩어지게. 못 치는 시간(lock_jitter)과 같은 차례로 어긋난다.
@export var stand_jitter: float = 0.3
## 예고를 풀고 새 예고를 못 하는 시간(초). 이 동안 다시 걸리지 않는다 (여럿이 겹쳐 쓰러져도 길어지지 않게).
@export var flinch_lock: float = 1.0
## 졸병마다 못 치는 시간을 이만큼(±비율) 어긋나게: 풀리는 순간 한꺼번에 내려치지 않게 (만주 24판에서 0.9초 멈춤이 한꺼번에 풀려 더 아팠음, 12-25).
@export var lock_jitter: float = 0.4
## 영웅에게서 멀어지는 쪽으로 주춤 물러나는 힘 (약 100px, 기가 꺾인 모양).
## 1000(약 150px)은 어려움 한산에서 더 아팠다 (분당 피해 +9.1, 24쌍, 12-26: 흩어진 졸병을 쫓게 됨) → 거리는 그대로, 함께·오래만.
@export var flinch_push: float = 720.0
## 대형 줄의 졸병: 예고와 줄 박자는 그대로라 몸짓도 짧게 (치는 동작을 오래 가리지 않게) — 맞는 동작(초)과 밀림.
@export var line_anim: float = 0.45
@export var line_push: float = 720.0
## 맞는 동작·몸 기울기를 평소 맞을 때의 몇 배로 깊게.
@export var flinch_deep: float = 2.6
## 쓰러진 자리에서 가까운 순서로 이만큼(초)씩 늦게 번져 나감, 가장 늦어도 wave_cap초 (거의 한꺼번에: 0.4초로 번지면 물러난 줄 모른다).
## 싸움 시계로 세므로 처치 멈춤 동안은 몸짓도 밀림도 멈춰 있다가, 멈춤이 끝나는 때에 함께 물러난다.
@export var wave_gap: float = 0.015
@export var wave_cap: float = 0.15
## 발 먼지는 가까운 이만큼에게만 (그리기 값싸게).
@export var dust_max: int = 8
@export var dust_path: String = "res://data/vfx/enemy/hoof_dust.tres"

@export_group("② 박자")
## 몸짓(초) → 몰려옴(초) → 쉼(초).
@export var cue_time: float = 0.5
@export var rush_time: float = 1.5
@export var rest_time: float = 2.5
@export var rush_mult: float = 1.5
## 몸을 낮출 때 눌림·기울기 배율 (몰려올 때와 빠르기 차이가 보이게).
@export var crouch_deep: float = 2.2
## 처음 박자가 시작되기까지 (버퍼마다 조금씩 어긋나게, 초).
@export var first_delay: float = 0.4
@export var first_spread: float = 0.7

@export_group("③ 북이 부르면 (BeatCall)")
## 난이도별 [보통, 어려움, 지옥]: 줄에서 기다리다 차례를 앞당겨 들어오는 무리 수 (지옥의 둘은 서로 다른 쪽).
@export var call_squads: PackedFloat32Array = PackedFloat32Array([1.0, 1.0, 2.0])
## 몰려오는 동안 앞 무리에서 다음 무리까지의 사이(GruntSquadData.next_after)에 곱한다.
@export var relay_mult: PackedFloat32Array = PackedFloat32Array([1.0, 0.5, 1.0])
## 북소리(몸짓 시작)에서 부른 무리의 첫 예고까지 적어도 이만큼(초): 사람이 듣고 준비할 틈.
@export var call_lead: float = 0.5
## 북소리가 들리는 거리(px, 걸음이 빨라지는 둘레보다 멀다)와, 곧 준비될 무리 (지옥은 다른 쪽의 둘)를 기다렸다 치는 가장 긴 초. 준비될 무리가 없으면 안 기다린다.
@export var call_radius: float = 600.0
@export var call_wait: float = 2.5
## 북잡이가 화면 끝에서 이만큼(px) 넘게 안에 있을 때만 부른다 (누가 부르는지 보이게). 밖이면 기다리지 않고 울리고, 들어온 졸병의 걸음만 빨라진다.
@export var call_edge: float = 80.0
## 적장 둘이 협공하는 동안은 (다른 적의 새 공격이 모두 쉰다) 끝날 때까지 이 초까지 기다렸다 친다. 넘으면 그냥 울린다.
@export var pair_wait: float = 4.0
