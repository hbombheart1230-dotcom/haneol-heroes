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
## 장판의 바닥 재질 (PatchFloor, 27): 있으면 먹 번짐과 고리 대신 이것 하나.
@export var field_look: PatchLookData
## 서 있는 깃발이면 그 붓 그림 (FlagArt). 비면 예전 한지빛 노보리.
@export var flag_art: FlagArtData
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
@export_group("뿔나팔 깨우기 (요동 뿔나팔수)")
## 비어 있지 않으면: 둘레 안에 기절한 아군이 wake_min 이상이면 이 공격(외침, 피해 0, wake_stun_mult)으로 바꿔 둔다. wake_gap초에 한 번.
@export var wake_attack: EnemyAttackData
@export var wake_min: int = 2
@export var wake_gap: float = 5.0
## 정말 깨웠을 때의 그림 (비면 없음).
@export var wake_look: HornWakeData
@export_group("넋 일으키기 (신라 무당)")
## 켜면 둘레 안에서 쓰러진 졸병 자리에 먹 소용돌이(ReviveSwirl)가 revive_time초 돌고 같은 졸병이 한 번 다시 선다.
## 영웅이 밟으면(revive_step_radius) 꺼진다. 동시 revive_live, 이 오라 한 판 합계 revive_cap까지 (무리 셋 판 길이 맞춤).
@export var revive: bool = false
@export var revive_time: float = 1.0
@export var revive_live: int = 4
@export var revive_cap: int = 8
@export var revive_step_radius: float = 40.0
@export_group("세종·사임당 2·3장 (AuraTricks)")
## 대마도 모래바람: 0보다 크면 둘레 안 아군은 영웅에게서 이만큼(px)보다 멀 때 겨눔·자동 겨눔 대상이 안 된다 (날아가는 것은 맞음).
## 둘레를 걸어 나오면 0.25초 안에 풀린다. 둘레는 veil_color 번짐 + 붓 고리로 또렷이 (빨강 아님).
@export var veil_beyond: float = 0.0
@export var veil_color: Color = Color(0.86, 0.76, 0.55, 0.18)
## 초충도2 두꺼비: 0보다 크면 둘레 안 영웅 소환수(풀벌레·나비)가 이 수 이상이면 혀로 하나 낚아챔 (예고 eat_windup초, eat_gap초에 한 번).
@export var eat_summons_min: int = 0
@export var eat_windup: float = 0.8
@export var eat_gap: float = 3.0
## 4군 6진 몰이꾼: 0보다 크면 둘레 안 아군은 영웅 300 안에서 서로 이만큼(px) 떨어진다 (번짐 평타에 둘 넘게 들기 어렵게).
@export var spread_px: float = 0.0
## 묵포도도 도적 다람쥐: 영웅 반격이 열리면 둘레 안 아군(자신 포함)이 반격 반경 밖으로 한 번 뛴다 (dodge_gap초에 한 번).
@export var dodge_counter: bool = false
@export var dodge_gap: float = 8.0
