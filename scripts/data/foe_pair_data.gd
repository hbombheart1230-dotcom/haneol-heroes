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
## 본편에서 협공을 아끼는 전장 (처음 하는 사람의 자리: 영웅마다 첫 전장) — 난이도 calm_below 아래에서만 (0 보통 · 1 어려움 · 2 지옥). 메인 12-24.
@export var calm_stages: PackedStringArray = PackedStringArray(["hansan_1592", "manchuria_395", "four_garrisons_1443", "chochungdo"])
@export var calm_below: int = 1
## 그 전장의 보통: 한 판에 몇 번 · 쓸 종류 (moves의 차례 번호, 앞에서부터 맞는 것) — 가장 쉬운 앞뒤 가위 (옆으로 한 번이면 둘 다 빗나감).
@export var calm_times: int = 1
@export var calm_kinds: PackedInt32Array = PackedInt32Array([0])
@export var with_boss: bool = false
## 적장 사냥에서는 대장도 짝이 되고 (대장 + 중장, 대장 둘), 대장이 살아 있어도 협공한다 (필살이 없는 모드, 메인 12-24).
@export var hunt_bosses: bool = true
## 짝이 된 뒤 첫 협공까지 · 협공 사이 쉼 (초).
@export var first_wait: float = 4.0
@export var every: float = 9.0
## 외칠 채비 (FoePairHerd.get_ready): 쉼이 끝나기 이 초 전부터 새 공격을 안 함 · 끝난 뒤 이만큼까지만 (초) · 한 번에 벌리는 각·다 벌어진 각 (도)·빠르기·영웅과의 거리 (px).
@export var ready_time: float = 1.0
@export var ready_max: float = 2.0
@export var ready_turn: float = 40.0
@export var ready_wide: float = 140.0
@export var ready_speed: float = 230.0
@export var ready_near: float = 160.0
@export var ready_far: float = 320.0
## 쏘는 적은 채비 동안 이보다 가까이 안 온다 (px): 방패와 활은 활이 room_px (180) 안이면 못 고른다 (촬영 12-25).
@export var ready_shooter: float = 280.0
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
## 쉬는 범위 (FoePairHush): 이 난이도부터는 짝이 치기 open_lead초 앞 ~ open_tail초 뒤에만 쉰다 · 이 난이도부터는 그때도 길 밖의 한 무리는 친다 (3 = 아무 데도 안 씀)
## · 협공의 길로 치는 폭 (짝과 영웅을 잇는 줄에서 px).
@export var open_from: int = 3
@export var flank_from: int = 3
@export var open_lead: float = 0.5
@export var open_tail: float = 0.3
@export var way_px: float = 60.0
## 다른 적장의 예고가 이 초를 넘게 잇달아 외치지 못하면, 다른 적의 새 공격을 막아 외칠 차례를 만든다.
@export var quiet_wait: float = 1.8
## 묶임·예고 끊김으로 못 나간 협공을 다시 해 보기까지 (초).
@export var retry: float = 2.0
## 앞뒤 가위가 자리를 못 잡으면 미루지 않고 쓸기로 이어 친다 (FoePairHerd.instead) · 다른 예고를 기다리는 초.
@export var instead: bool = false
@export var instead_max: float = 0.6
## 외침부터 짝의 공격까지 둘이 묶이지 않는다 (맞기는 함). 끝난 협공이 깨진·미뤄진 수보다 적으면 켠다.
@export var steady: bool = true
## 다른 협공들 (12-25): 두 적에게 맞는 것을 이 차례로 돌아가며 쓰고, 끝에 '몰고 기다렸다 치기'.
@export var moves: Array[FoePairMoveData] = []
## 몰고 기다렸다 치기의 어려움·지옥 (reaim_from 난이도부터 이것으로). 비면 난이도 모두 같음.
@export var herd_more: FoePairMoveData
@export_group("깨짐")
## 깨진 뒤 남은 쪽이 머뭇거리는 초 (때릴 틈).
@export var hesitate: float = 0.8
## 이 난이도 (2 지옥)부터는 남은 적장 모두가 이만큼 (초) 휘청인다.
@export var daze_both_from: int = 2
@export var daze_long: float = 1.6
@export_group("보이기")
@export var call_text: String = "몰아넣어라!"
@export var break_text: String = "협공이 깨졌다"
## 안내 띠 (FoePairNote): 글 크기 · 화면 높이 몫의 자리들 (앞에서부터, 두 적의 머리·이름표와 안 겹치는 첫 자리) · 떠 있는 초 · 종류마다 처음 몇 번만.
@export var text_px: int = 36
@export var note_ys: PackedFloat32Array = PackedFloat32Array([0.158, 0.205, 0.255, 0.79])
@export var note_time: float = 1.5
@export var note_times: int = 3
## 외치는 순간 두 적 머리 위에 같은 표식 (HeadMark PAIR)이 떠 있는 시간 (초). 늘 떠 있는 표시는 없다 (사용자 12-24).
@export var mark_time: float = 0.6


## 이 전장·난이도의 본편에서 협공을 아끼나 (calm_times번, calm_kinds만).
func calm(stage_id: StringName, level: int) -> bool:
	return level < calm_below and calm_stages.has(String(stage_id))
