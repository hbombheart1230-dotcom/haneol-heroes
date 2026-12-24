class_name FoePairData
extends Resource
## 적장 둘의 협공 하나 (data/pairs/<이름>.tres, 사용자 12-24 "적들 협공"): 몰이가 넓게 쓸고, 기다리던 짝이 그 끝에 친다.
## 규칙 (메인 12-24): 신호가 보인다 (짝 사이 먹 획·외침), 큰 예고는 차례로 (겹치지 않음), 내닫기 두 칸으로 피한다, 하나를 쓰러뜨리거나
## 휘청이게 하면 깨진다. 영웅을 묶지 않는다.

@export_group("언제")
## 적장 사냥 몇째 바퀴부터 (0 = 첫 바퀴). 겹쳐 나오는 적장이 짝이 되는 바퀴.
@export var from_round: int = 1
## 짝이 된 뒤 첫 협공까지 · 협공 사이 쉼 (초).
@export var first_wait: float = 4.0
@export var every: float = 7.0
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
## 협공 동안 다른 적 (대장 빼고)이 새 공격을 미루는 초 (틱마다 다시 건다 — 협공이 끝나면 이만큼 뒤에 풀림).
@export var hush: float = 0.4
@export_group("깨짐")
## 깨진 뒤 남은 쪽이 머뭇거리는 초 (때릴 틈).
@export var hesitate: float = 1.5
@export_group("보이기")
@export var call_text: String = "몰아넣어라!"
@export var break_text: String = "협공이 깨졌다"
@export var text_px: int = 44
@export var break_px: int = 56
## 외침 글이 이름표보다 얼마나 더 위에 뜨나 (px).
@export var text_lift: float = 6.0
## "협공이 깨졌다" 자리: 영웅 위쪽 빈 자리 (영웅에게서 위로 px — 영웅 몸·적 이름과 안 겹치게).
@export var break_up: float = 190.0
## 외치는 순간 두 적 발밑에 같은 붓 표시 하나 (초 · 몸 너비의 몇 배 · 굵기 · 빛). 늘 떠 있는 표시는 없다 (사용자 12-24).
@export var mark_time: float = 0.6
@export var mark_len: float = 3.2
@export var mark_px: float = 26.0
@export var mark_color: Color = Color(0.95, 0.78, 0.32, 0.95)
