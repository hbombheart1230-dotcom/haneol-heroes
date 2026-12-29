class_name EnemyBehaviourData
extends Resource
## 적 종류별 움직임·특수 동작 (군대마다 다른 버릇). EnemyData.behaviour에 붙인다. 없으면 그냥 쫓아온다.

## CHASE = 쫓아옴, HOP = 포물선으로 뛰어오름(방아깨비), AMBUSH = 숨어 있다가 가까이 오면 덮침(사마귀).
enum Style { CHASE, HOP, AMBUSH }

@export var style: Style = Style.CHASE
## 비어 있지 않으면 EnemyData.attack 대신 이 공격을 쓴다 (예: 여진 졸병 = 돌진).
@export var attack: EnemyAttackData
## 보스 패턴 바꾸기 (비어 있으면 EnemyData.patterns 그대로).
@export var patterns: Array[EnemyAttackData] = []
## 공격권(EnemyAIData.max_melee_tokens)을 받아야 다가오는지. false면 늘 바로 덤빈다.
@export var uses_token: bool = true
## 비어 있지 않으면 졸병 기마로 움직인다 (GallopRun·RiderStance: 달려와 서고, 노려보다 돌진하고, 버틴 뒤 걸어 나간다).
@export var gallop: GallopData

@export_group("쏜 뒤 자리 옮기기")
## 0보다 크면 사격 묶음(이어치기 끝 한 발)을 쏜 뒤 회복 동안 옆으로 걷는다 (걷기 빠르기 배율). 묶음마다 좌우를 바꾼다.
## 한산 철포 대장 '북 박자 3연발 + 자리 옮기기' (build/plan/boss_identity_options.md).
@export var shift_after_volley: float = 0.0

@export_group("손 밖에서 드나들기")
## 0보다 크면 공격이 쉬는 동안(다음 공격까지 keep_outside_lead초 넘게 남음) 영웅의 지금 손 닿는 거리(PlayerReach) + 이만큼(px)
## 바깥에 머문다. 공격이 준비되면 보통처럼 다가와 친다. 명량 화염 무사 — 범위 성장에 맞서는 적 (myeongnyang_mid_moves.md).
@export var keep_outside_reach: float = 0.0
@export var keep_outside_lead: float = 0.3
## 보통(MoveTier 영웅 안 보는 단계): 영웅 손 길이 대신 이 거리(px, 영웅 중심에서)를 손 길이로 본다.
@export var keep_outside_fixed: float = 140.0

@export_group("노량 맞서기 (MidAnswers)")
## 그림자 닌자 '물길 따라 던지기': 영웅이 줄 기술(counter_tags "line")을 쓰면 다음 공격 대신 이 공격 (marks PATH 띠)을 한 번.
## line_answer_gap초에 한 번, 줄을 본 뒤 line_answer_fresh초 안일 때만.
@export var line_answer: EnemyAttackData
@export var line_answer_gap: float = 5.0
@export var line_answer_fresh: float = 2.0
## 무쇠 무사 '소용돌이 밟기': 영웅이 남긴 머무는 영역(DamageZone, counter_tags "linger") 안에 zone_stomp_after초 넘게 있으면
## 그 자리 발 구르기 (zone_stomp, 자기 발밑 SLAM). zone_stomp_gap초에 한 번.
@export var zone_stomp: EnemyAttackData
@export var zone_stomp_after: float = 0.3
@export var zone_stomp_gap: float = 4.0
@export_group("광개토 2·3장 맞서기 (MidAnswers)")
## 요동 돌격 기병 '끌려도 박차고 나가기': 영웅의 끌기 기술(counter_tags "gather") 판정에 든 뒤 pulled_fresh초 안이면
## 쉬는 시간을 당겨 다음 공격을 이것(돌진)으로. pulled_gap초에 한 번.
@export var pulled_answer: EnemyAttackData
@export var pulled_gap: float = 6.0
@export var pulled_fresh: float = 1.0
## 요동 성벽 명궁 '동료 싸우는 동안 저격': 원정 동료(AllyHero)가 판에 있으면 다음 공격을 이것(영웅을 지나는 띠). ally_gap초에 한 번.
@export var ally_answer: EnemyAttackData
@export var ally_gap: float = 4.0
## 신라 창 장 '큰 기술 빈틈 찌르기': 영웅이 큰 기술(counter_tags "big")을 쓴 뒤 big_fresh초 안이면 쉬는 시간을 당겨
## 다음 공격을 이것(긴 찌르기)으로. big_gap초에 한 번.
@export var big_answer: EnemyAttackData
@export var big_gap: float = 5.0
@export var big_fresh: float = 1.5
@export_group("세종·사임당 2·3장 맞서기 (MidCues)")
## 대마도 녹슨 낭인: 영웅의 붙는 기술(attach)이 attached_for초 넘게 붙어 있으면 다음 공격을 이것(돌진)으로.
@export var attached_answer: EnemyAttackData
@export var attached_for: float = 0.5
@export var attached_gap: float = 6.0
## 대마도 신호 쇠뇌: 영웅이 camp_radius 안에 camp_after초 넘게 머물면 그 자리에 이것(둘레 원).
@export var camp_answer: EnemyAttackData
@export var camp_radius: float = 120.0
@export var camp_after: float = 2.5
@export var camp_gap: float = 5.0
## 4군 6진 기마: 돌진이 빗나가면 빗나감 경직 대신 곧 이것(되돌아 돌진).
@export var miss_answer: EnemyAttackData
## 4군 6진 털가죽 궁수: 영웅이 건 느려짐·멈춤이 풀리는 순간 쉬는 시간을 당겨 이것.
@export var unslow_answer: EnemyAttackData
@export var unslow_gap: float = 6.0
## 초충도2 갑옷 사마귀: 영웅 4타 마무리 고리가 떴을 때 손 닿는 거리 + finisher_range 안이었고 마무리가 나가면 이것.
@export var finisher_answer: EnemyAttackData
@export var finisher_range: float = 120.0
@export var finisher_gap: float = 5.0
## 초충도2 창 개구리: 영웅이 걸을 수 있는 곳 가장자리 wall_px 안에 wall_after초 넘게 있으면 영웅 뒤(벽 쪽)로 이것(뛰어들기).
@export var wall_answer: EnemyAttackData
@export var wall_px: float = 120.0
@export var wall_after: float = 1.5
@export var wall_gap: float = 6.0
@export var wall_land_px: float = 70.0
## 묵포도도 괴물: 쉬는 동안 영웅과 지킬 아군(무리의 부르는 이·원거리) 사이에 선다 (막는 판정·피해 줄이기 없음).
@export var guard_ally: bool = false
@export var guard_frac: float = 0.45

@export_group("방패 (정면 막기)")
## 0보다 크면 플레이어가 이 각도(도) 앞쪽에 있을 때 받는 피해를 front_guard_mult배로 (왜군 방패 무사).
@export var front_guard_deg: float = 0.0
@export var front_guard_mult: float = 0.3
## 켜면 자기가 공격하는 동안(예고·휘두름·회복)은 방패를 내린다: 막는 건 걸어올 때만, 칠 때 받아치거나 빗나간 뒤 등을 친다.
## 경복궁 정예 '문지기 방패' (build/plan/boss_identity_options.md). 막힌 타에는 '막힘' 글자 (HitBonus.GUARD).
@export var guard_opens_on_attack: bool = false
## 세우는 방패 (ShieldBlock, 신라 구원 궁수 장 2026-12-04): 켜면 앞면이 세워질 때 영웅 쪽으로 고정된다 (영웅을 따라 돌지 않음).
## 막힌 타에 '막힘' 글자. 뒤(앞면 밖)에서 맞으면 back_break면 한 방에 쓰러지고, 세운 이는 back_break_stun초 멈칫.
@export var hold_facing: bool = false
@export var back_break: bool = false
@export var back_break_stun: float = 0.0
## 0보다 크면 앞면이 막을 때 세운 이(궁수 장)가 쉬는 중이면 바로 겨눈다 — 다시 이만큼(초) 지나야 또 (막고 되쏘기). 예고는 원래 공격 그대로.
@export var block_riposte_gap: float = 0.0
## 방패병 '길막이' (ShieldGrunt, 2026-12-04): 0보다 크면 앞면이 초당 이 각도(도)로만 영웅 쪽으로 돈다 (옆·뒤로 돌아가면 열림).
@export var turn_rate_deg: float = 0.0
## 앞면으로 이만큼 맞으면 guard_break_time초 방패를 내린다 (0 = 안 무너짐). 무거운 타(영웅 3타째 강타·heavy)는 한 번에 heavy_break_time초.
@export var guard_break_hits: int = 0
@export var guard_break_time: float = 3.0
@export var heavy_break_time: float = 2.0
## 켜면 앞면에 닿은 내닫기를 멈추고 dash_bounce px 튕겨 낸다 (피해 없음). 긴 내닫기는 방패를 깨고 지나간다 (heavy_break_time).
@export var blocks_dash: bool = false
@export var dash_bounce: float = 40.0

@export_group("뛰기 (HOP)")
@export var hop_interval: float = 1.6
@export var hop_distance: float = 220.0
@export var hop_time: float = 0.45
@export var hop_height: float = 70.0
## 플레이어 쪽에서 좌우로 비트는 최대 각도(도).
@export var hop_swerve_deg: float = 45.0
## 켜면 영웅 쪽이 아니라 옆으로 (뛸 때마다 좌우를 바꿈) 뛴다: 거리를 지키는 쏘는 적 (초충도 방아깨비 명궁 '뛰며 쏘기').
@export var hop_around: bool = false
## 0보다 크면 영웅과 이 거리(px)보다 가까이 뛰어들지 않는다 — 한 번 뛰는 길이를 남은 거리만큼 줄이고, 안이면 뛰지 않는다
## (거인 오이당 12-14: 영웅 머리 위로 뛰어넘던 것). 0 = 예전처럼 늘 hop_distance.
@export var hop_stop: float = 0.0

@export_group("매복 (AMBUSH)")
## 플레이어가 이 거리 안에 오면 모습을 드러낸다. 그 전에는 흐릿하고 느리게.
@export var ambush_range: float = 260.0
@export var ambush_alpha: float = 0.22
@export var ambush_speed_mult: float = 0.4


## MidAnswers가 볼 칸이 하나라도 있는가 (Enemy가 틱마다 묻는다).
func has_answers() -> bool:
	return line_answer != null or zone_stomp != null or pulled_answer != null or ally_answer != null or big_answer != null 		or attached_answer != null or camp_answer != null or miss_answer != null or unslow_answer != null 		or finisher_answer != null or wall_answer != null
