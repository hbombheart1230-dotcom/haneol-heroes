class_name BigBeatData
extends Resource
## 우두머리 큰 박자 (BossFeelData.big_beat, 벤치마크 boss_benchmark_12-08 '30~50초마다 큰 기술 하나'): every초 시계가 차면
## 우두머리가 다음 공격 대신 attack(이어치기 사슬 그대로)을 쓴다. 외침(label·cue) 때부터 사슬이 끝날 때까지 다른 적은 새 위험 예고를
## 시작하지 않고(BossHush), 부르기 줄도 차례를 미룬다(BossCalls). 끝나면 down_time초 '쓰러짐 창' (BossReel 휘청).
## 모든 난이도에서 켠다 (정체성 장치, 메인 12-08). 수치는 전장마다 이 데이터로.

## 시계 (초, 싸움 시간 — 단계 전환 무적 동안은 멈춤).
@export var every: float = 35.0
## 첫 큰 박자까지 (초). 음수면 every.
@export var first: float = -1.0
## 큰 기술 (사슬 첫 공격). 사슬은 follow_up으로 잇는다. trigger_range를 넉넉히 (어디서든 시작).
@export var attack: EnemyAttackData
## 시작 외침 글자 (비면 없음)와 외침 한 박자(초): 그동안 우두머리는 서서 외치고 주변 새 예고는 이미 멈춘다.
@export var label: String = ""
@export var cue: float = 0.6
@export var cue_anim: StringName = &"shout"
## 사슬이 끝난 뒤 쓰러짐 창 (초, 벤치마크 2~3).
@export var down_time: float = 2.5
## 0 이상이면 마지막 칼을 못 피했을 때(맞음) 휘청 없이 이만큼(초)만 쉬고 돌아온다 (BossPilsalDodge가 판정한 사슬만, 메인 12-11). −1 = 늘 휘청.
@export var fail_recover: float = -1.0
## 시계가 찼는데 이만큼(초) 안에 큰 기술을 시작하지 못하면 (화면 밖 등) 이번은 접고 retry초 뒤 다시.
@export var max_wait: float = 4.0
## 시작한 사슬이 이만큼(초) 넘게 안 끝나면 (다음 단계가 화면 밖 등으로 못 시작) 접는다 — 주변 멈춤이 끝없이 이어지지 않게.
@export var max_run: float = 14.0
@export var retry: float = 3.0
## 사슬 첫 칸이 피해 없는 부르기·자세(0 피해)면 켠다 (메인 12-16 필살 고조): 그 칸은 외침 박자 끝(첫 진짜 타 예고 시작)에
## 세우기·터짐 그림만 하고, 사슬은 follow_up부터 — 첫 타가 진짜 공격.
@export var fold_head: bool = false


## 사슬에서 실제로 끼워 넣는 첫 공격 (fold_head면 첫 칸 다음).
func start_attack() -> EnemyAttackData:
	return attack.follow_up if fold_head and attack and attack.follow_up else attack
