class_name EnemyAIData
extends Resource
## 적 무리 공통 규칙: 공격권, 둘러싸기, 처벌 시간, 일제 사격 박자, 무리 이벤트, 정예 변종.
## data/enemies/enemy_ai.tres 하나를 모든 적이 함께 쓴다.

@export_group("공격권 (Doom 2016식)")
## 동시에 덤비는 근접 적 최대 수. 나머지는 hold_radius 고리에서 맴돈다.
@export var max_melee_tokens: int = 3
## 이 거리 안에 들어오면 공격권을 달라고 한다.
@export var engage_radius: float = 280.0
## 공격권이 없으면 이 거리에서 플레이어 둘레를 돈다 (옆걸음 속도 배율).
@export var hold_radius: float = 240.0
@export var strafe_ratio: float = 0.5
## 고리에서 이 폭(px) 안쪽·바깥쪽에서는 천천히 다가가거나 물러난다.
@export var hold_band: float = 60.0
## 공격권을 가진 적이 이보다 멀어지면 돌려준다.
@export var release_radius: float = 420.0
## 거리 유지 고리 (C1): 쫓는 적은 영웅 몸 + 자기 몸 + margin(px)에서 멈춘다 (영웅 그림 위로 파고들지 않게).
## margin은 음수: 영웅 접촉 판정(감지 반경 30 + 적 몸)과 겹쳐야 접촉 피해가 그대로 들어온다.
## band(px) 앞부터 천천히 멈추고, 더 안쪽이면 살짝 물러난다. band가 0이면 끔.
@export var stand_off_margin: float = -8.0
@export var stand_off_band: float = 24.0

@export_group("적 공격 소리 (타격감 2차 E1)")
## 공격 종류(EnemyAttackData.Kind 번호) → [예고 소리, 타격 소리]. 공격 데이터에 따로 적으면 그것이 이긴다.
@export var attack_sfx: Dictionary = {}

@export_group("무게 등급 (B3)")
## 정예 갑옷 = 최대체력 × elite_armor_frac. 갑옷이 있는 동안 넉백 면역, 깨지면 armor_break_stun초 기절,
## armor_regen_delay초 뒤 다시 찬다. 분열로 나온 작은 적은 잡몹 취급.
@export var elite_armor_frac: float = 0.3
@export var armor_break_stun: float = 1.0
@export var armor_regen_delay: float = 6.0
## 보스: 넉백 면역, 경직 게이지 = 최대체력 × boss_stagger_frac. 차면 boss_stagger_time초 휘청, 다음 게이지는 growth배.
@export var boss_stagger_frac: float = 0.22
@export var boss_stagger_time: float = 0.8
@export var boss_stagger_growth: float = 2.0
## 우두머리·중간 우두머리 예고 중 (사용자 2026-12-01 '예고 중엔 안 멈춤', build/plan/boss_cc_benchmark.md 안 1):
## 켜면 맞아도 개별 멈춤(히트스톱)·칼 물기가 예고 시간을 멈추지 않고 떨림만 보인다 (번쩍임·소리·피해 숫자 그대로).
## 기절은 boss_windup_stun_keep배만 남긴다 (0 = 예고 중 기절 버림). 예고 밖(걷기·회복)은 지금처럼 멈춘다.
@export var boss_windup_keeps_going: bool = true
@export var boss_windup_stun_keep: float = 0.0
## 맞을 때 멈춤(히트스톱)·칼 물기 길이 배수: 우두머리(is_boss)와 중간 우두머리(boss_feel). 0 = 멈추지 않고 떨림만
## (사용자 2026-12-01 업계 기준: 우두머리는 맞은 티를 번쩍임·소리·떨림으로만, 멈춘 몫 목표 10% 아래).
@export var boss_freeze_scale: float = 0.0
@export var mid_freeze_scale: float = 0.5
## 발밑 막대: 두께(px), 갑옷 색, 경직 게이지 색.
@export var poise_bar_height: float = 4.0
## 정예 갑옷 막대는 맞은 뒤 이만큼(초)만 보인다 (깨져 다시 차는 동안은 계속). 대장·중장은 발밑 막대 없음 (12-24 '발밑 작대기').
@export var poise_bar_show: float = 1.0
@export var armor_bar_color: Color = Color(0.82, 0.88, 0.95, 0.95)
@export var stagger_bar_color: Color = Color(1.0, 0.78, 0.3, 0.95)
## 느려짐 발밑 표시 (번짐·남은 시간 고리)는 12-24에 뺐다 — 발밑의 뜻 모를 표시였고, 느린 것은 움직임으로 보인다.

@export_group("무력화 줄어듦")
## 우두머리에게 거는 기절·붙잡기·가둠 길이 배수 (EnemyData.stun_scale 대신, 느려짐은 stun_scale 그대로).
@export var boss_cc_scale: float = 0.25
## 같은 적에게 cc_dr_reset초 안에 다시 걸리면 앞 배수 × cc_dr_step (WoW·PoE식 점점 짧게). 우두머리·중간 우두머리·정예만.
@export var cc_dr_step: float = 0.5
@export var cc_dr_reset: float = 4.0
## 우두머리: 줄어서 안 걸린 기절 1초마다 휘청 게이지를 이 비율만큼 채운다 (게이지 최대 대비).
@export var boss_cc_to_poise: float = 0.15
@export_group("예고·처벌")
## 공격 직후 경직 중 받는 피해 배율 (빈틈을 찌르면 더 아프다).
@export var punish_mult: float = 1.3
## 예고 마지막 이 비율부터 몸이 번쩍인다 (곧 친다는 신호)와 그 밝기.
@export var strike_flash_from: float = 0.8
## 공통 예고 규칙 (하데스 슬라이스): 모든 적 예고는 붉은 먹으로 칠해 진해지다 맞기 strike_flash_time초 전부터 번쩍인다
## (비율이 아니라 남은 시간이라 예고 길이와 상관없이 같은 박자). 예고는 min_windup초 이상 (데이터 검사).
@export var strike_flash_time: float = 0.15
@export var min_windup: float = 0.6
## 예고 끝 몸 떨림 (하데스 PreAttackEndShake): 번쩍이는 동안 좌우로 이만큼(px) 이 빠르기(Hz)로 떤다. 0이면 끔.
@export var windup_shake_px: float = 3.0
@export var windup_shake_hz: float = 28.0
@export var strike_flash: float = 1.6

@export_group("일제 사격")
## 박자 간격(초)과 조준을 시작할 수 있는 창(초).
@export var volley_interval: float = 2.6
@export var volley_window: float = 0.25
## 나온 뒤 첫 예고는 박자를 기다리지 않고 바로 (예고는 그대로 거친다). false = 예전처럼 박자를 기다림.
@export var volley_first_free: bool = false
## 원거리 적이 나온 뒤 첫 예고까지 기다리는 시간 범위(초, 무작위). 근접 잡몹은 0.3~1.5 그대로.
@export var ranged_first_wait_min: float = 0.3
@export var ranged_first_wait_max: float = 1.5

@export_group("무리 이벤트")
## 무리 이벤트·분열로 동시 최대 수(EnemySpawner.max_alive)를 이만큼까지 넘을 수 있다 (모바일 상한).
@export var horde_extra_alive: int = 16
## 첫 이벤트 시각과 간격(초). 0이면 없음.
@export var horde_first: float = 25.0
@export var horde_interval: float = 30.0
## 포위(RING): 수, 반지름. 휩쓸기(WALL): 수, 간격, 출발 거리, 속도 배율, 직진 시간. 떼(SWARM): 수, 체력·속도·크기 배율.
@export var ring_count: int = 12
@export var ring_radius: float = 560.0
@export var wall_count: int = 9
@export var wall_spacing: float = 80.0
@export var wall_distance: float = 640.0
@export var wall_speed_mult: float = 1.4
@export var wall_time: float = 4.0
@export var swarm_count: int = 14
@export var swarm_hp_mult: float = 0.5
@export var swarm_speed_mult: float = 1.6
@export var swarm_scale: float = 0.8
## 우두머리·중간 우두머리(boss_feel 있는 적) 크기 배율 (그림·몸 판정, 공격 범위는 그대로). 사용자 0.4.3 "너무 작아 보인다 키우자" → 2.0,
## 시험판 4 "커지면서 화질이 구린 게 티 나" → 1.6 (원본 칸 224px를 덜 늘리게).
@export var boss_size_mult: float = 1.6
@export var mid_boss_size_mult: float = 1.3
@export var swarm_spread: float = 140.0

## 적 예고 테두리를 그리는 절대 z (TelegraphRim, 색 규칙 B): 기술 효과(검기 4·효과 5·타격 섬광 20·탄 21)보다 위.
@export var telegraph_rim_z: int = 22
## 영웅 가까운 예고는 채움도 위 층(테 바로 밑, z 21)에 (사용자 12-07 "1·2물결에 저 위에서 뜬금없이 죽는 것"): 영웅 그림·휘두르기
## 효과에 바닥 채움이 묻히던 것. 영웅이 적 또는 예고 과녁에서 이 거리(px) 안이면. 0이면 끔 (예전처럼 채움은 바닥).
@export var tell_near_top_px: float = 160.0
## 위 층 채움의 불투명 배율 (영웅 그림이 비쳐 보이게).
@export var tell_near_fill_alpha: float = 0.75

@export_group("정예 변종")
@export var elite_affixes: Array[EliteAffixData] = []

@export_group("근접 똑똑하게 (feel/melee-ai)")
## 난이도 단계(0 보통·1 어려움·2 지옥)부터 켜진다. -1 = 끔 (예전 그대로). 수치(체력·피해·속도)는 안 건드리고 움직임만 바뀐다.
## ㉮ 공격권 돌려주기: 공격이 한참 남은(쿨다운 token_lead초 넘게) 근접 적은 공격권을 쥐지 않는다 → 쉬는 3마리가 자리를 막지 않고 다음 적이 바로 든다.
@export var token_return_level: int = -1
@export var token_lead: float = 0.5
## 떠돌이 졸병의 작은 대형 (GruntSquads, 사용자 12-25 "규칙없이 다 달려들어서"): 몇씩 모여 둘레에 활꼴로 서서 돌고, 한 무리씩 들어와 친 뒤
## 물러난다. 이 난이도 단계부터 (-1 = 끔, 예전처럼 저마다 곧장).
@export var squad_level: int = -1
## 기다리는 활꼴(count = 한 무리 최대)과 들어왔을 때의 활꼴. 쓰는 값: count·shape·spacing·radius.
@export var squad_wait: FormationData
@export var squad_in: FormationData
## 자리가 모자라면 뒷줄 (줄 수, 줄 사이 px). 무리끼리 벌리는 각(라디안).
@export var squad_rows: int = 2
@export var squad_row_gap: float = 75.0
@export var squad_apart: float = 0.25
## 기다리며 옆으로 도는 걸음 (px/초), 설 곳을 다시 보는 사이(초), 영웅을 따라가는 늦음(초).
@export var squad_drift: float = 34.0
@export var squad_look: float = 0.5
@export var squad_lag: float = 0.2
## 이만큼(px) 안이면 자리에 가까워 느려지고, 이 각(라디안) 넘게 옆이면 영웅을 가로지르지 않고 둘레로 돈다.
@export var squad_arrive: float = 40.0
@export var squad_round: float = 0.7
## 다 섰다고 보는 자리 오차 평균(px), 못 서도 이만큼(초) 지나면 들어간다.
@export var squad_formed: float = 80.0
@export var squad_wait_max: float = 2.5
## 들어온 무리: 모두 한 번씩 치면 물러난다. 적어도·길어도 이만큼(초). 다음 무리까지 사이(초).
@export var squad_in_min: float = 0.6
@export var squad_in_max: float = 2.6
@export var squad_gap: float = 0.15
## 영웅이 기다리는 무리에 이만큼(px) 안으로 파고들면 그 무리가 바로 맞선다.
@export var squad_pressed: float = 125.0
## 뒤로 빠지는 빠르기 몫.
@export var rest_back_k: float = 0.6
## 맞은 지 이만큼(초) 안인 적은 자리로 빠지지 않고 예전처럼 다가선다 (연타가 이어지는 맛).
@export var rest_hit_stay: float = 0.8
## 떠돌이 졸병끼리 벌리는 간격 (px, 서로 밀어내는 반경의 바닥)과 기다릴 때 밀어내는 세기 (달리는 힘 = 1).
@export var ring_gap: float = 60.0
@export var ring_push: float = 2.0
## ㉯ 앞질러 조준: 예고 시작 때 영웅이 가던 쪽으로 속도 × 예고 시간 × lead_aim_k 만큼 앞에 겨눈다 (예고 그림은 그 자리에 그대로 뜬다). 최대 lead_aim_max px.
@export var lead_aim_level: int = -1
@export var lead_aim_k: float = 0.6
@export var lead_aim_max: float = 150.0
## 예고가 이 길이(초) 이상인 공격에만 앞질러 조준 (0 = 잡몹 0.6초 예고도, 0.8로 올리면 우두머리 규칙 아래는 제외).
@export var lead_aim_min_windup: float = 0.0
## 최대 체력이 이보다 큰 무거운 적(딱정벌레·중장병 등)은 앞질러 조준 안 함 (졸병 26·들쥐류는 안쪽).
@export var lead_aim_max_hp: int = 60
## ㉰ 둘러싸기: 공격권 없는 적이 제자리 맴돌지 않고 영웅이 가는 쪽 둘레로 돌아 들어간다 (영웅이 이 속도(px/s) 넘게 갈 때만).
@export var flank_level: int = -1
@export var flank_strafe_ratio: float = 0.85
@export var flank_min_speed: float = 60.0
## 영웅이 가는 쪽과 둘레 옆걸음 방향이 이만큼(0~1) 넘게 맞아야 그쪽으로 돈다 (정면·뒤쪽이면 예전 홀짝 방향).
@export_range(0.0, 1.0) var flank_side_min: float = 0.25

## 안 1 접근 중 공격 준비: trigger_range보다 walkup_bonus(px)까지 먼 영웅에게도 걸으며 예고를 시작하고, 예고 시간 동안 같은 속도로 다가가
## 도착과 동시에 친다 (예고 그림은 도착할 자리부터 뜬다, 예고 길이는 그대로 0.6초 이상). -1 = 끔. 가벼운 근접 잡몹만 (앞질러 조준과 같은 대상).
@export var walkup_level: int = -1
@export var walkup_bonus: float = 70.0
## false = 땅 내려치기(SLAM, 영웅 자리에 원) 졸병은 제외: 예고 원이 영웅 자리라 일찍 시작하면 서 있는 영웅이 그대로 맞는다 (한산 sim: 만주 졸병 피해 2배·패 0/6→2/6).
@export var walkup_slam: bool = false
## 걸어서 시작한 예고는 사거리 끝이 아니라 이만큼(px) 더 들어가 친다: 도착하면 영웅이 찌르기 끝이 아니라 안쪽에 든다.
## 사거리(trigger_range) = 찌르기 길이(length)인 졸병은 도착하면 영웅이 정확히 끝에 서서 조금만 밀려도 빗나갔다
## (test_measured_sim 탐침 2026-12-02: 걸어서 친 52번 중 35번 빗나감, 29번이 예고 바로 밖). 0 = 예전.
@export var walkup_depth: float = 30.0
## 내려치기 뛰어들기 (사용자 2026-12-03 안 '가'): 땅 내려치기(SLAM) 졸병은 예고 끝 slam_leap_time초 동안 겨눈 원 가장자리로 뛰어들어
## 맞는 순간 몸이 원 가장자리(반지름 + slam_leap_gap)에 온다 — 예전엔 170px 밖 제자리에서 휘둘러 '닿기도 전에 맞는' 것처럼 보였다.
## 숫자(피해·반지름·예고 길이)는 그대로. 영웅 지금 자리에서 slam_leap_keep px 안으로는 안 들어가 밀지 않는다. 벽·소품에 막히면 거기서 휘두름.
@export var slam_leap: bool = true
@export var slam_leap_time: float = 0.3
@export var slam_leap_gap: float = 8.0
@export var slam_leap_keep: float = 60.0
## 한 번에 뛰는 거리 상한(px)과 속도 상한(걷기 속도 배): 먼 데서 시작한 내려치기·밀려난 뒤 순간이동처럼 보이지 않게 (검토).
@export var slam_leap_max_px: float = 120.0
@export var slam_leap_speed_mult: float = 3.0


## 갇힘 풀기 (EnemyUnstick, 초충도 들쥐 2026-12-04): 영웅 쪽으로 가려는데(걷기 빠르기 절반 넘게) unstick_secs초 동안
## 순 이동이 unstick_min_net px 안이고 영웅에게서 unstick_far px 넘게 떨어져 있으면, 영웅 둘레 등장 자리에 unstick_rise초 동안 다시 솟는다.
## 막는 원과 벽 사이 주머니(영웅은 못 들어가는 틈)에 남아 물결이 안 끝나던 것. 0 = 끔. 우두머리·중간 우두머리·대형·공격 중은 빼고 (BossChaseDash가 따로).
@export var unstick_secs: float = 3.0
@export var unstick_min_net: float = 48.0
@export var unstick_far: float = 160.0
@export var unstick_rise: float = 0.5
## 가려는 방향이 영웅 쪽과 이만큼(코사인) 넘게 맞아야 센다: 물러나는 궁수·둘레 옆걸음은 세지 않음.
@export_range(-1.0, 1.0) var unstick_toward: float = 0.5
## 주머니 (PocketGuard·ReachField, 한산 짐 상자 너머 총수 2026-12-04): 영웅 몸 반지름 (main.tscn 몸 원 22),
## 주머니에 이만큼(초) 있으면 대형이 아닌 적은 영웅 둘레로 다시 솟는다 (0 = 끔), 쏘는 자리는 보이는 화면 가장자리 밖 이만큼(px)까지 (음수 = 화면 검사 끔).
@export var pocket_hero_r: float = 22.0
@export var pocket_secs: float = 1.5
@export var shot_screen_margin: float = 24.0
## 쏘는 선이 막는 원 반지름의 이 비율 안을 지나면 가림 (스치는 정도는 쏜다). 가린 채 제자리 unstick_secs초면 영웅 둘레로 (사수만, 대형 빼고).
@export var shot_cover_frac: float = 0.8

## 이 난이도 단계에서 켜졌는지 (gate -1 = 끔).
static func on(gate: int, level: int) -> bool:
	return gate >= 0 and level >= gate  # DifficultyGate.level_ok와 같은 규칙 (여기서 부르면 enemy_ai.tres preload 순환, test_difficulty_gate가 같음을 본다)
