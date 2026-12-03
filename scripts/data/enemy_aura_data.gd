class_name EnemyAuraData
extends Resource
## 둘레에 미치는 힘 (EnemyData.aura): 깃발·북잡이처럼 서 있기만 해도 판을 바꾸는 적. EnemyAura가 매 틱 적용한다.
## 아군 빠르게 (둘레 안 적의 이동 배율), 먹물 장판 (둘레 안 영웅이 느려짐 — 피해는 없음: 맞은 뒤 무적이 큰 공격을 막지 않게).

@export var radius: float = 160.0
## 둘레 안 아군 이동 배율 (1 = 없음).
@export var ally_speed_mult: float = 1.0
## 둘레 안 영웅 이동 배율 (1 = 장판 없음). 회피(내닫기)는 막지 않는다.
@export var field_slow_mult: float = 1.0
## 장판 그림 (먹물 둥근 얼룩) 진하기. 화면을 가리지 않게 옅게.
@export var field_alpha: float = 0.22
@export_group("되밀려 오기 (PushReturn)")
## 켜면 둘레 안 졸병이 영웅에게 크게 밀렸다가 멈추면 그때 영웅 자리로 제 공격을 한 번 건다 (명량 삿갓 낭인 "물살 타라" —
## 밀침에 맞서는 적, myeongnyang_mid_moves.md). 정예·우두머리는 안 한다.
@export var push_return: bool = false
## 이 빠르기(px/s, 밀린 순간 넉백) 이상 밀린 것만 (평타 작은 밀림은 빼고 해룡참 420·반격 520 같은 큰 밀침).
@export var push_return_min_speed: float = 300.0
## 한 번에 되돌아오는 졸병 수 상한, 같은 졸병이 다시 하기까지(초), 되돌아오는 공격의 예고 최소(초).
@export var push_return_cap: int = 2
@export var push_return_cooldown: float = 3.0
@export var push_return_windup: float = 0.8
## 되돌아올 졸병은 영웅이 제 공격 닿는 거리(trigger_range) + 이만큼(px) 안일 때만 (멀리 밀려 닿지 않는 찌르기는 걸지 않는다).
@export var push_return_reach_slack: float = 60.0
@export_group("등불 말리기 (노량 등불 무사)")
## 켜면 둘레(빛) 안 적(자신 포함)의 짝패·상태 표식(SynergyMark "syn_*" 메타·느려짐)을 바로 말린다. 기절·얼어붙음은 그대로.
## 짝패를 모아 '적시고 → 크게' 잇는 성장에 맞선다 (noryang_mid_moves.md). 빛은 light_color 번짐 + 붓 고리 (피해·느려짐 없음).
@export var dry_marks: bool = false
@export var light_color: Color = Color(0.95, 0.88, 0.62, 0.16)
