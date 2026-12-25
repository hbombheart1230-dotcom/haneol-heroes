class_name TroopMoraleData
extends Resource
## 적끼리 주는 힘이 보이게 (메인 12-25, build/plan/enemy_group_rules_12-23.md 4장·7장 4번). 수치는 모두 여기.
## ① 중장·정예·버퍼·대장이 쓰러지면 둘레 졸병이 한꺼번에 움찔 (끊김이 몸짓으로 보임, 헤일로 사례).
## ② 늘 켜진 걸음 ×1.3 대신 박자: 버퍼 몸짓 → 받는 졸병이 몸을 낮춤 → 잠깐 몰려옴 → 쉼.

@export_group("① 쓰러지면 움찔")
@export var flinch_radius: float = 360.0
## 맞는 동작을 보이고 멈춰 서는 시간(초).
@export var flinch_anim: float = 0.45
## 예고를 풀고 새 예고를 못 하는 시간(초). 이 동안 다시 걸리지 않는다 (여럿이 겹쳐 쓰러져도 길어지지 않게).
@export var flinch_lock: float = 0.9
## 쓰러진 자리 반대로 크게 밀려나는 힘 (몸짓이 크게 보이게).
@export var flinch_push: float = 320.0

@export_group("② 박자")
## 몸짓(초) → 몰려옴(초) → 쉼(초).
@export var cue_time: float = 0.5
@export var rush_time: float = 1.5
@export var rest_time: float = 2.5
@export var rush_mult: float = 1.5
## 처음 박자가 시작되기까지 (버퍼마다 조금씩 어긋나게, 초).
@export var first_delay: float = 0.4
@export var first_spread: float = 0.7
