class_name FoePairData
extends Resource
## 적장 둘의 협공 하나 (data/pairs/<이름>.tres, 사용자 12-24 "적들 협공"): 몰이가 넓게 쓸고, 기다리던 짝이 그 끝에 친다.
## 규칙 (메인 12-24): 신호가 보인다 (짝 사이 먹 획·외침), 큰 예고는 차례로 (겹치지 않음), 내닫기 두 칸으로 피한다, 하나를 쓰러뜨리거나
## 휘청이게 하면 깨진다. 영웅을 묶지 않는다.

@export_group("언제")
## 짝이 서는 판 (메인 12-24 "본편과 사냥 둘 다"): 적장 사냥 · 본편. 정예·중장 둘이 함께 살아 있으면 짝이 된다.
@export var in_hunt: bool = true
@export var in_story: bool = true
## 대장이 살아 있는 동안에도 협공을 시작하나. 끔 = 대장의 큰 예고 (필살)와 겹치지 않는다 (검토 12-24: 협공 시작은 예고 문을 안 거친다).
## 본편에서 협공이 없는 전장 (처음 하는 사람의 자리: 영웅마다 첫 전장) — 난이도 calm_below 아래에서만 (0 보통 · 1 어려움 · 2 지옥). 메인 12-24.
@export var calm_stages: PackedStringArray = PackedStringArray(["hansan_1592", "manchuria_395", "four_garrisons_1443", "chochungdo"])
@export var calm_below: int = 1
@export var with_boss: bool = false
## 본편 대장전 (사용자 12-29 "적전술로 해결하란거였자나", FoePairBoss): 이 난이도부터 옆 적장 하나가 몰고 대장이 뒤이어 친다 (0 보통 · 1 어려움 · 2 지옥, 9 = 끔).
## 대장이 쉬는 때에만 시작하고, 필살·큰 예고·광폭 시작·무력화 중에는 안 한다.
@export var boss_from: int = 1
## 대장전 협공 사이 쉼 (초) [보통, 어려움, 지옥]과 짝이 선 뒤 첫 협공까지. 문이 닫혀 있으면 더 늦어진다 (분당 2~3번이 목표).
@export var boss_every_by_mode: PackedFloat32Array = PackedFloat32Array([16.0, 14.0, 12.0])
@export var boss_first_wait: float = 5.0
## 몰이의 공격이 영웅에게 닿는 때와 대장의 공격이 떨어지는 때 사이 최소 (초). 몰이가 쏘는 적이면 화살이 날아가는 만큼 대장의 예고를 늦춘다.
@export var boss_gap: float = 0.4
## 몰이가 화면 끝에서 이만큼 (px) 안쪽일 때만 시작한다.
@export var boss_edge: float = 110.0
## 적장 사냥에서는 대장도 짝이 되고 (대장 + 중장, 대장 둘), 대장이 살아 있어도 협공한다 (필살이 없는 모드, 메인 12-24).
@export var hunt_bosses: bool = true
## 짝이 된 뒤 첫 협공까지 (초).
@export var first_wait: float = 4.0
## 협공 사이 쉼 (초) [보통, 어려움, 지옥]: 어려울수록 자주 온다 (메인 12-27). 예고·피해·때릴 틈은 난이도와 상관없이 같다.
@export var every_by_mode: PackedFloat32Array = PackedFloat32Array([9.0, 7.0, 5.0])
## 영웅이 몰이에게서 이 안에 있어야 시작한다.
@export var start_range: float = 560.0
@export_group("차례")
## 외침 뒤 몰이가 예고를 그리기까지 (초): 짝이 누구인지 읽을 틈.
@export var call_time: float = 0.6
## 몰이의 쓸기 (넓은 띠, 내달아 자리를 뺏는다) · 기다리던 짝의 찌르기 (제자리에서 좁고 긴 띠 — 몰이와 다른 공격).
## 짝의 공격은 몰이의 공격이 떨어진 순간 예고를 그린다. 짝이 쏘는 적이면 찌르기 대신 제 쏘기를 쓴다.
@export var herd: EnemyAttackData
@export var ambush: EnemyAttackData
## 외침이 막혀 (알림 띠 등) 시작 못 하면 이 초 뒤 그만둔다.
@export var give_up: float = 2.0
## 외침부터 짝의 공격까지 (약 2.3초) 다른 적 (대장 빼고)이 새 공격을 미루는 초 (틱마다 다시 건다). 쉬는 동안은 평소대로.
@export var hush: float = 0.2
## 묶임·예고 끊김으로 못 나간 협공을 다시 해 보기까지 (초).
@export var retry: float = 2.0
## 외침부터 짝의 공격까지 둘이 묶이지 않는다 (맞기는 함). 끝난 협공이 깨진·미뤄진 수보다 적으면 켠다.
@export var steady: bool = true
## 영웅이 묶이거나 끌렸으면 풀리고 이 초가 지난 뒤에만 시작한다 (본편·사냥 모두, 메인 12-27). 도는 중에 묶이면 거둔다.
@export var after_bound: float = 0.8
@export_group("깨짐")
## 깨진 뒤 남은 쪽이 머뭇거리는 초 (때릴 틈).
@export var hesitate: float = 0.8
@export_group("보이기")
@export var call_text: String = "몰아넣어라!"
@export var break_text: String = "협공이 깨졌다"
@export var text_px: int = 44
## 외침 글이 뜬 뒤 타수 글·경지 오름이 더 비켜 있는 초 (외치는 시간에 더함).
@export var clear_time: float = 0.5
@export var break_px: int = 56
## 외침 글이 이름표보다 얼마나 더 위에 뜨나 (px).
@export var text_lift: float = 6.0
## "협공이 깨졌다" 자리: 영웅 위쪽 빈 자리 (영웅에게서 위로 px — 영웅 몸·적 이름과 안 겹치게).
@export var break_up: float = 132.0
## 외치는 순간 두 적 머리 위에 같은 표식 (HeadMark PAIR)이 떠 있는 시간 (초). 늘 떠 있는 표시는 없다 (사용자 12-24).
@export var mark_time: float = 0.6


## 난이도 mode의 협공 사이 쉼.
func every(mode: int) -> float:
	return every_by_mode[clampi(mode, 0, every_by_mode.size() - 1)]


## 난이도 mode의 대장전 협공 사이 쉼.
func boss_every(mode: int) -> float:
	return boss_every_by_mode[clampi(mode, 0, boss_every_by_mode.size() - 1)]


## 이 전장·난이도의 본편에서 협공을 쉬나.
func calm(stage_id: StringName, level: int) -> bool:
	return level < calm_below and calm_stages.has(String(stage_id))
