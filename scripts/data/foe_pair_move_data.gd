class_name FoePairMoveData
extends Resource
## 협공의 종류 하나 (data/pairs/<이름>.tres, 사용자 12-25 "협공 종류를 늘리자"): '몰고 기다렸다 치기' (herd_ambush.tres) 밖의 것.
## 틀 (쉼 → 외침 → 자리 잡기 → 침 → 빈틈, 깨짐)은 FoePairs와 FoePairData 그대로, 여기는 자리·공격·끊는 법만 (FoePairMoves).
## 규칙: 예고는 차례로 하나씩, 두 예고 모두 사람 반응 0.35초를 뺀 걷기로 나갈 수 있다 (tests/test_foe_pair_moves.gd), 영웅을 묶지 않는다.

## PINCER 앞뒤 가위 · SHIELD 방패와 활 · RUSH 번갈아 돌진 · HERD 몰고 기다렸다 치기의 어려움·지옥 (보통은 FoePairData 그대로, 쓸기도 거기 것)
enum Kind { PINCER, SHIELD, RUSH, HERD }

@export var kind: Kind = Kind.PINCER
@export var call_text: String = ""
## 먼저 치는 쪽의 공격 (SHIELD는 없음: 막기만 한다) · 뒤에 치는 쪽의 공격 (쏘는 적이면 제 쏘기 한 발).
@export var first: EnemyAttackData
@export var second: EnemyAttackData

@export_group("자리")
## 자리로 뛰는 빠르기 (px/초, 영웅이 치면서 걷는 216~260보다 넉넉히 빨라야 앞뒤에 선다) · 이 안이면 다 온 것 (px) · 이 초 안에 못 서면 조용히 미룬다.
@export var run_speed: float = 440.0
@export var near_px: float = 34.0
@export var place_max: float = 1.8
## 영웅 곁을 돌아갈 때 영웅에게서 떨어지는 거리 · 화면 가장자리에서 떨어지는 거리 (px).
@export var keep_px: float = 120.0
@export var view_pad: float = 48.0
## PINCER: 앞을 막는 쪽·뒤로 도는 쪽이 서는 거리 (영웅에서 px). RUSH: 둘째 기마가 서는 거리는 back_dist.
@export var front_dist: float = 125.0
@export var back_dist: float = 230.0
## 두 적이 영웅을 사이에 두고 벌어진 각 (도): 이보다 좁으면 치지 않는다.
@export var angle_min: float = 162.0
## 앞뒤로 설 때 가로 몫 (세로 화면: 1보다 작으면 위아래로 눕는다).
@export var axis_x: float = 0.55

@export_group("쏘는 적")
## 겨누는 초 · 제 쏘기 피해의 몇 배 (한 발만 쏘므로) · 겨눔이 영웅을 따라가다 굳는 법 (비면 처음 자리).
@export var aim_time: float = 0.9
@export var shot_mult: float = 1.0
## 방패와 활의 두 번째 겨눔 초 (어려움부터, 0 = aim_time). 굳는 때 (track.lock)는 같다 — 반응할 틈은 안 준다.
@export var aim_again: float = 0.0
@export var track: AttackTrackData

@export_group("방패와 활 (SHIELD)")
## 막는 쪽이 쏘는 쪽 앞에 서는 거리 (px) · 영웅이 쏘는 쪽에서 이보다 멀어야 시작 (px).
@export var guard_dist: float = 230.0
@export var min_range: float = 320.0
## 영웅이 쏘는 쪽에 이보다 가까우면 고르지 않는다 (px): 물러나 자리 잡을 틈이 없다.
@export var room_px: float = 180.0
## 겨누는 동안 방패가 쏘는 쪽을 축으로 영웅을 따라 도는 빠르기 (도/초): 치면서 걸으면 막히고, 뛰거나 내달으면 앞질러 돌아간다.
@export var guard_turn: float = 32.0
## 쏘는 쪽에서 볼 때 영웅이 방패에서 이 각 (도)을 벗어나거나 쏘는 쪽 코앞 (방패까지의 절반 안)이면 돌아간 것 · 방패가 이만큼 (px) 밀리면 밀친 것: 겨눔이 끊긴다.
@export var around_deg: float = 40.0
@export var push_px: float = 30.0
## 다시 겨눌 때 밀린 거리를 이 빠르기로 (px/초) 잊는다 (잔 매가 쌓여 끊기지 않게).
@export var shove_back: float = 40.0

@export_group("번갈아 돌진 (RUSH)")
## 앞 돌진이 끝나고 다음 돌진 예고까지 (초, CommanderSpacingData.rush_gap과 같은 뜻).
@export var gap: float = 0.8
## 말 탄 적 (id).
@export var mounts: PackedStringArray = PackedStringArray()

@export_group("난이도 사다리 (FoePairLadder, 사용자 12-25)")
## 이 난이도 (1 어려움)부터 뒤에 치는 쪽이 영웅이 내린 자리로 겨눈다 · 이 난이도 (2 지옥)부터 세 번째 (third). -1 = 없음.
@export var reaim_from: int = -1
@export var third_from: int = 2
## 치고 나서 다음 예고까지 내린 자리를 보는 초 · 그 뒤 내닫기·다른 예고를 더 기다리는 초.
@export var look_time: float = 0.15
@export var look_max: float = 1.0
## 첫 겨눔에서 방패가 휘청였다 풀린 뒤 다시 겨누기까지 (초, 그동안 다시 외치는 몸짓).
@export var again_wait: float = 0.6
## 세 번째 (먼저 친 쪽, 첫 것과 다른 꼴): 영웅에게 다가서는 거리 (px) · 닿는 끝에서 이만큼 안이어야 침 (px) · 이 초 안에 못 다가서면 없이 끝.
@export var third: EnemyAttackData
@export var third_dist: float = 120.0
@export var third_reach: float = 45.0
@export var third_max: float = 0.9
## 세 번째가 떨어진 뒤 둘 다 새 공격을 안 하는 초 (때릴 틈).
@export var third_open: float = 1.5
## 세 번째 예고 동안 치는 쪽을 이만큼 (틱) 때리면 끊긴다 (0 = 안 끊김): 방패와 활의 답. 그동안 몸 둘레 빛이 깜빡인다. 가장 느린 기본 공격 (세종)으로도 닿을 수여야 한다: 1.9초에 서너 번 (촬영 12-26).
@export var third_cut: int = 0
## 번갈아 돌진: 둘째 기마가 영웅이 비킨 쪽으로 돌아가기를 기다리는 초 (어려움부터).
@export var side_wait: float = 0.7
@export_subgroup("졸병 줄")
## 이 난이도부터 (-1 = 없음) · 영웅에서 이 안의 졸병을 · 이만큼 있어야 · 많아야 이만큼 · 한 줄에 몇 · 영웅에서 줄까지 · 사이 · 걷는 빠르기.
@export var lane_from: int = -1
@export var lane_find: float = 360.0
@export var lane_min: int = 3
@export var lane_max: int = 10
@export var lane_row: int = 5
@export var lane_dist: float = 150.0
@export var lane_gap: float = 52.0
@export var lane_speed: float = 300.0
## 비운 쪽으로 적어도 이만큼 (px) 걸을 수 있어야 줄을 세운다.
@export var open_px: float = 260.0
