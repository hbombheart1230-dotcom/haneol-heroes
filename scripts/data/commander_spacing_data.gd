class_name CommanderSpacingData
extends Resource
## 적장끼리 겹치지 않기 (사용자 19.1.1 플레이 12-10: "중장 셋이 겹쳐 몰매, 적장들은 겹치지 않게"). 값은 data/combat/commander_spacing.tres.
## 정예·중간 우두머리가 서로·우두머리와 몸 간격을 두고, 영웅 둘레를 각도로 나눠 서며, 같은 순간 치지 않게 차례를 엇갈린다.
## 우두머리는 밀리지도 기다리지도 않는다 (우두머리 세션 몫) — 다른 적장이 우두머리에게 비켜 준다. 졸병은 그대로.
## 쓰는 곳: CommanderSpacing (EnemySteer.chase 밀어내기, EnemySetup hush_hold 차례).

@export_group("켜기 (측정 짝을 같은 SHA로 돌리려고 나눔)")
@export var spread_on: bool = true  ## 몸 간격 + 영웅 둘레 각도 나누기
@export var stagger_on: bool = true  ## 같은 순간 치지 않게 차례 엇갈림

@export_group("대형 (12-25, CommanderFormation)")
## 켜면 몸 간격·둘레 각 밀기 대신 자리 (앞줄·뒷줄) + 그려진 몸 타원 간격 + 한 번에 하나 차례.
@export var form_on: bool = true
## 앞 방향의 가로 몫 (세로 화면: 1보다 작으면 위아래로 눕는다) · 영웅이 움직일 때 대형이 도는 빠르기 (도/초) · 이보다 어긋나면 앞을 새로 잡는다 (도).
@export var axis_x: float = 0.55
@export var turn_deg: float = 70.0
@export var front_flip_deg: float = 110.0
## 앞줄·뒷줄에서 이웃 사이 각 (도). 한 줄은 170도를 넘지 않는다.
@export var front_deg: float = 65.0
@export var back_deg: float = 40.0
## 자리가 화면 가장자리에서 떨어지는 거리 (px).
@export var view_pad: float = 60.0
## 제자리에서 흔들리는 각 (도)·거리 (px)·빠르기 — 서서 구경하지 않게.
@export var sway_deg: float = 9.0
@export var sway_px: float = 16.0
@export var sway_speed: float = 1.7
## 자리까지 run_from보다 멀면 run_mult배로 뛰고, slow_px 안이면 천천히.
@export var run_from: float = 110.0
@export var run_mult: float = 1.5
@export var slow_px: float = 45.0
## 그려진 몸 사이: 가로 = 너비 합의 절반 × gap_x, 세로 = 키 합의 절반 × gap_y. 밀어내는 세기, 공격 뒤 회복 중 벌어지는 빠르기 (px/초).
@export var gap_x: float = 1.1
@export var gap_y: float = 0.78
## 대장과 중장 사이의 세로 몫 (대장은 커서 조금만 겹쳐도 중장이 가린다).
@export var gap_y_boss: float = 0.88
@export var part_push: float = 2.2
@export var settle_speed: float = 110.0
## 회복의 이 몫이 지난 뒤부터 걷는다 (그 앞은 친 자세를 보인다).
@export var settle_from: float = 0.45
## 겹쳤을 때 벌어지는 걸음의 상한 (제 빠르기의 배). 뛰는 만큼 발도 빨라진다.
@export var part_run: float = 1.5
## 대장이 있을 때의 상한 · 대장이 이만큼(초) 뒤에 올 자리를 미리 비킨다.
@export var part_run_boss: float = 1.9
@export var boss_ahead: float = 0.3

@export_group("대장전 대형 (12-29, BossRanks)")
## 대장이 있는 동안 큰 몸 모두 (무사·중장·방패 포함)가 그려진 몸 크기로 정한 자리에 선다. 끄면 앞줄·뒷줄 고정 각 그대로.
@export var rank_on: bool = true
## 난이도 (보통·어려움·지옥)마다: rank_on을 쓰나 (0 = 끔) · rank_early의 몫 · rank_stay를 쓰나. 위아래의 한 값은 세 난이도 모두의 스위치다 (12-30).
@export var rank_on_by_mode: PackedInt32Array = PackedInt32Array([1, 1, 1])
@export var rank_early_by_mode: PackedFloat32Array = PackedFloat32Array([1.0, 1.0, 1.0])
@export var rank_stay_by_mode: PackedInt32Array = PackedInt32Array([1, 1, 1])
## 두 그림이 겹쳐도 봐주는 몫 (작은 몸의 너비·키).
@export var over_x: float = 0.12
@export var over_y: float = 0.18
## 자리끼리의 여유 (겹치지 않는 거리의 배) · 이 배 안이면 미리 벌어진다 (자리의 여유보다 작아야 제자리에서 떨지 않는다) · 대장 쪽에서 이 각(도) 안에만 선다 (등 뒤는 물러날 길) · 옆이 모자랄 때 한 번에 멀어지는 거리 (px, 두 번까지).
@export var rank_room: float = 1.2
@export var rank_push: float = 1.12
@export var rank_reach: float = 100.0
## 자리를 다시 잴 때 한 틱에 재는 적 수 (한 틱에 몰리지 않게).
@export var rank_batch: int = 2
## 그림 너비가 big_from (px)을 넘는 대장은 옆을 더 넓게 쓴다: 넘친 px마다 big_deg 도, 많아야 big_max 도 더 (등 뒤 한쪽은 그대로 빈다).
@export var big_from: float = 160.0
@export var big_deg: float = 0.2
@export var big_max: float = 30.0
## 겹친 그림에서 빠져나오는 걸음의 가장 큰 빠르기 (제 빠르기의 배).
@export var rank_run: float = 2.4
## 겹친 채 맞은 큰 몸이 때린 쪽으로 밀리는 첫 빠르기 (px/초, 끝에서 0) · 밀리는 시간 (초) · 다시 밀릴 때까지 (초). 많아야 rank_shove × shove_time ÷ 2 px (RanksShove).
@export var rank_shove: float = 360.0
@export var shove_time: float = 0.18
@export var shove_rest: float = 0.6
## 대장 그림을 둘러 가려고 앞을 보는 시간 (초).
@export var rank_look: float = 0.35
## 걸어오는 다른 큰 몸을 먼저 보내며 늦추는 빠르기 (배).
@export var rank_yield: float = 0.15
@export var rank_far: float = 55.0
## 대장이 큰 기술을 예고하는 동안의 여유: 옆이 이만큼 더 비켜 대장이 다 보인다.
@export var rank_aside: float = 1.35
## 칼·방패: 대장 방향에서 이 각(도)부터 — 영웅이 옆으로 빠질 자리에 서서 노려본다.
@export var rank_side_deg: float = 50.0
## 자리에 이만큼 (px) 다가서면 멈춰 서고, 자리가 이만큼 달아나면 다시 걷는다.
@export var rank_near: float = 22.0
@export var rank_keep: float = 130.0
## 대장이 예고하는 동안은 자리에서 이만큼 (px) 떨어져 있어도 서서 노려본다 · 겹친 채로는 새 예고를 이만큼 (초)까지 미룬다.
@export var rank_stare: float = 260.0
@export var rank_wait: float = 1.2
## 대장의 옆걸음·물러나기가 큰 몸 위에 내려서지 않게 트는 각 (도)까지.
@export var rank_turn: float = 55.0
## 쏘는·돕는 적: 대장 방향에서 이 각(도)부터, 칼 줄보다 이만큼 (px) 뒤.
@export var rank_back_deg: float = 24.0
@export var rank_back: float = 60.0
## 칠 때는 공격이 닿는 거리의 이 몫까지만 제 각으로 다가선다 · 거기서 대장 그림에 안 겹치는 데가 없으면 이 몫까지 · 치러 간 자리의 여유 (겹치지 않는 거리의 배, RanksStrike) · 칠 때만 rank_reach보다 더 옆까지 (도, 큰 대장의 가장 넓은 각은 안 넘는다).
@export var rank_in: float = 0.8
@export var rank_tip: float = 0.95
@export var rank_strike: float = 1.03
@export var rank_lean: float = 8.0
## 적장이 덜 치지 않게 (37, 대형을 끈 때와 짝지어 잼): 칠 때가 되면 칠 자리에 가 있게 미리 떠난다 (걸을 시간의 배, 많아야 rank_early_max초) · 차례를 기다리는 동안 닿는 자리에 그대로 선다 · 칠 때가 됐는데 이만큼 (초) 못 닿으면 한 번에 하나만 곧장 들어간다 (0 = 안 들어감).
@export var rank_early: float = 1.0
@export var rank_early_max: float = 1.6
@export var rank_stay: bool = true
@export var rank_give_up: float = 1.0
## 붙기 표를 쥐고도 못 치고 놓은 적장은 이만큼 (초) 뒤에 다시 받는다 (친 뒤에는 engage_rest 그대로).
@export var rank_retry: float = 0.3
## 떠돌이 졸병: 큰 몸이 이만큼 (초) 안에 치면 그려진 몸 타원의 clear_k배 밖으로 비킨다.
@export var clear_lead: float = 0.6
@export var clear_k: float = 0.8

@export_group("공격 차례 (12-25, CommanderTurn)")
## 앞 적장이 친 뒤 이만큼(초)은 지나 치는 수만 함께 예고 · 이어치기 사이를 기다리는 한도 (초) · 한 바퀴 뒤 새 예고 없는 틈 (초).
@export var beat: float = 0.55
@export var beat_over: float = 0.8
## 지옥의 beat_over (beat과 같으면 도형은 안 보고 때만 어긋나면 된다).
@export var beat_over_hell: float = 0.55
@export var chain_wait: float = 1.0
## 이어서 이만큼(초) 기다린 적장은 때 겹침·돌진만 보고 나간다.
@export var hold_max: float = 2.0
@export var round_rest: float = 0.6
## 난이도(보통·어려움·지옥)마다 round_rest의 몫.
@export var round_rest_mult: PackedFloat32Array = PackedFloat32Array([1.0, 0.6, 0.0])
## 앞 적장의 돌진이 끝나고 다음 적장의 돌진 예고까지 (초) · 기다리는 기마가 도는 거리 (px).
@export var rush_gap: float = 0.8
@export var rush_orbit: float = 300.0
## 겹친 채 예고를 시작하지 않게: 타원 crowd_k배 안이면 먼저 벌어진다, 길어야 crowd_wait초.
@export var crowd_k: float = 0.75
@export var crowd_wait: float = 0.5
## 두 적장이 strike_gap 안에 이어 치게 되면 (이어치기·대장 포함) 나중에 칠 중장의 예고가 이만큼 느리게 찬다 (0 = 그대로, 1 = 멈춤). 예고가 stall_until 넘게 찼으면 그대로.
@export var stall: float = 0.8
@export var stall_until: float = 0.85

@export_group("중장 무리 등장 자리 (12-25, MidEntrance)")
@export var enter_front: float = 300.0
@export var enter_side: float = 260.0
@export var enter_side_deg: float = 65.0
@export var enter_back: float = 460.0
@export var enter_help: float = 420.0
@export var enter_back_deg: float = 30.0
## 서로 이만큼(px)은 떨어진다.
@export var enter_apart: float = 120.0

@export_group("몸 간격")
## 화면에 그려진 몸 (id → 몸통 너비·높이·발 자리(중심 아래)·잰 때의 size_mult, px). tools/shots/commander_width.gd로 잰 값 (12-25).
## 판정 반지름은 26~60인데 그림은 키가 200쯤이라, 앞뒤로 서면 원 간격으로는 겹쳐 보인다. 없는 적은 body_default.
@export var bodies: Dictionary = {}
@export var body_default: Vector4 = Vector4(90, 205, 40, 1.3)
## 두 적장 사이 최소 간격 = 몸 반지름 합 + 이만큼 (px).
@export var body_margin: float = 24.0
## 간격 안이면 밀어내는 세기 (이동 방향 1 기준).
@export var body_push: float = 1.2

@export_group("영웅 둘레 각도")
## 영웅에서 이 거리 안의 적장끼리만 각도를 나눈다.
@export var arc_radius: float = 340.0
## 영웅 둘레에서 서로 이 각(도)보다 가까우면 옆으로 돈다.
@export var arc_deg: float = 70.0
@export var arc_push: float = 0.8

@export_group("차례 엇갈림 (몰매 막기)")
## 다른 적장의 치는 순간과 이만큼(초) 안에 겹치게 될 새 예고는 시작을 미룬다 (이어치기는 그대로, 미룸은 상대 예고가 남은 만큼뿐).
@export var strike_gap: float = 0.45


## 이 난이도에서 대장전 대형을 쓰나.
func ranks(mode: int) -> bool:
	return rank_on and (rank_on_by_mode.is_empty() or rank_on_by_mode[clampi(mode, 0, rank_on_by_mode.size() - 1)] != 0)


## 이 난이도에서 미리 떠나는 몫 (rank_early).
func early(mode: int) -> float:
	return rank_early * (rank_early_by_mode[clampi(mode, 0, rank_early_by_mode.size() - 1)] if not rank_early_by_mode.is_empty() else 1.0)


## 이 난이도에서 닿는 자리에 서서 차례를 기다리나 (rank_stay).
func stay(mode: int) -> bool:
	return rank_stay and (rank_stay_by_mode.is_empty() or rank_stay_by_mode[clampi(mode, 0, rank_stay_by_mode.size() - 1)] != 0)


func rest_for(mode: int) -> float:
	return round_rest * mode_mult(mode)


## 난이도 몫 (한 바퀴 틈·겹쳤을 때 기다림).
func mode_mult(mode: int) -> float:
	return (round_rest_mult[clampi(mode, 0, round_rest_mult.size() - 1)] if not round_rest_mult.is_empty() else 1.0)
