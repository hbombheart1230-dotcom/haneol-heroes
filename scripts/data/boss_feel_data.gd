class_name BossFeelData
extends Resource
## 보스전 박자·연출 (EnemyData.boss_feel). 네 무대 보스가 함께 쓴다: 부하를 부리고 단계마다 군령(BossPhaseData.seal_label)으로
## 조합(EnemyAttackData.follow_up)을 거는 장수 박자. 공격 구성은 보스 데이터마다 다르다.
## 하데스 값은 예고·틈 비율과 한 방 피해가 터무니없지 않은지 보는 데만 썼다. 비어 있는 보스는 옛 방식 그대로
## (차례대로 돌기, 단계 바뀌면 바로 소환, 처치하면 바로 승리).
## 순서: 등장(intro_hold 동안 치지 않음) → 단계 전환(낙인·글자·북 → pick_delay 뒤 강화 → summon_delay 뒤 부하)
## → 처치(finale_time 동안 느린 시간·확대·한지 번짐·"적장 격파" 띠, 그 뒤 승리).

@export_group("공격 고르기")
## 켜면 공격을 차례 대신 고른다: 바로 전과 같은 종류는 빼고, 지금 거리에서 닿는 공격을 먼저 (한 판 15~20번뿐이라 연속 없음).
@export var pick_by_range: bool = true
## 보스 공격은 보스가 화면 안(가장자리에서 이 px 안쪽)에 있을 때만 시작한다 (화면 밖 돌진 금지). 음수면 끔.
@export var onscreen_margin: float = 60.0
## 화면 밖에서도 시작해도 되는 수 (EnemyAttackData.resource_name): 영웅 자리에 표시가 떨어지는 먼 수만 (구루시마 화포, 12-14).
## 예고·표시는 영웅 자리라 화면 안에 보인다. 비면 모든 수가 화면 안 문턱을 지킨다.
@export var onscreen_free: PackedStringArray = PackedStringArray()

@export_group("추격")
## 0보다 크면 보스 이동 속도를 이 값으로 (쉬지 않고 쫓아오는 우두머리). 0 = EnemyData.move_speed 그대로.
@export var chase_speed: float = 0.0
## 영웅이 멀리 떨어지면 예고 뒤 짧게 내달려 따라붙기 (BossChaseDash). 비면 없음.
@export var chase_dash: ChaseDashData
## 어려움·지옥 무작위 기술 뽑기 묶음 (BossDraw). 비면 없음.
@export var draw_pool: BossDrawPool
## 무리(같은 물결 중간 우두머리 여럿) 가운데 동시에 예고하는 수 최대. 0 = 제한 없음.
@export var group_windup_cap: int = 0
## 무리 안 큰 수(EnemyAttackData.group_big 또는 뽑기 기술)는 한 번에 하나 (K3, 12-13). 끄면 예전대로.
@export var group_big_one: bool = true

## 큰 박자 (BossBigBeat): every초마다 큰 기술 하나 + 주변 예고 멈춤 + 쓰러짐 창. 비면 없음. 모든 난이도.
@export var big_beat: BigBeatData
## 보스 틀 (BossFrame): 평소 갑옷·필살(체력 줄)·무력화 체크·막는 상태·광폭 한 번. 비면 지금 규칙 그대로.
@export var frame: BossFrameData
## 맞서는 장수 (BossDuelData, 와키자카): 영웅만 한 몸·짙은 발밑 고리·연타 뒤 뒤로 빠지기. 비면 거대 우두머리 그대로.
@export var duel: BossDuelData
## 고정 거대형 (FixedGiant): 조류·물때·뱃전 낮아짐. 비면 없음.
@export var fixed_giant: FixedGiantData
## 체력 막대를 이만큼 줄로 나눠 보인다 (BossHpLines: 먹 눈금 + 남은 줄 ×N, 사용자 12-08 레이드). 1 이하면 끔.
@export var hp_lines: int = 12
## 무력화 게이지 크기 배율 (BossBreak, 우두머리마다): 판당 무력화 1~2번이 되게 맞춘다 (메인 12-08). 1 = 공용 크기.
## 깎는 몫(피해·묶임·받아침·떨쳐냄) 모두를 이 값으로 나눈다 — 묶임·받아침·떨쳐냄은 게이지 크기의 비율이라 크기만 키우면 안 먹어서.
@export var break_gauge_mult: float = 1.0

@export_group("등장")
## 등장 뒤 이 시간(초)은 치지 않는다 (이름 띠·붉은 깜박임이 끝날 즈음 첫 공격).
@export var intro_hold: float = 2.2

@export_group("단계 전환")
## 전환 동안 보스는 치지 않고(무적은 BossPhaseData.invuln_time), 영웅도 이 시간(초) 동안 맞지 않는다.
@export var transition_hold: float = 1.8
## 낙인이 떨어지고 글자가 읽힌 뒤 강화 고르기를 연다(초).
@export var pick_delay: float = 0.7
## 전환 한 박자 동안 보일 동작 (시트에 있을 때만, 예: 칼을 하늘로 드는 외침 shout). 비면 없음.
@export var phase_anim: StringName = &"shout"
## 부하 먹 번짐 예고를 시작하는 때(초, 전환 시작부터). 예고 0.6초 뒤 나타난다.
@export var summon_delay: float = 1.0
## 보스와 함께 있을 부하 최대 (근접 전용 영웅이 보스와 함께 감당할 수). 넘는 소환은 버린다.
@export var max_minions: int = 3
## 부하는 영웅 반대편, 보스 뒤 이 거리(px)·부채꼴 폭(도)에 나온다 (지휘관 뒤 진형, 영웅 바로 옆이 아니라).
@export var summon_distance: float = 190.0
@export var summon_spread_deg: float = 100.0
## 단계 전환 말고도 이 간격(초)마다 부하를 다시 부른다 (지금 단계의 부하, 1단계면 2단계 부하). 0 = 꺼짐.
## 부르기 전 짧은 외침 동작(phase_anim, summon_cue초)을 보이고 먹 번짐 예고 뒤 나온다. max_minions는 그대로.
@export var summon_every: float = 0.0
## 싸움 시작부터 첫 주기 소환까지(초). 음수면 summon_every.
@export var summon_first: float = -1.0
## 주기 소환 외침 동작 길이(초). 그동안 우두머리는 새 공격을 시작하지 않는다.
@export var summon_cue: float = 0.5
## 부하 최대(max_minions)에 함께 나온 다른 중간 우두머리(무리)도 세는지. 끄면 부른 부하만 센다 (셋 싸움에서도 부하가 다 나온다).
@export var cap_counts_group: bool = true

@export_group("중간 보스")
## 단계가 바뀔 때 강화 고르기를 연다 (중간 보스는 끔: 강화는 물결 끝 숨 고르기에서).
@export var phase_pick: bool = true
## 등장 띠 아래 글자 (비면 BossBanner 기본 "적장 출현").
@export var intro_subtitle: String = ""

@export_group("처치")
## 아래 기본값은 예전 값. 마지막 우두머리 넷(boss_general·cc_frog·jurchen_chieftain·waegun_commander)은 tres의 Boss_feel에
## 약 1.5배 값을 적는다 (사용자 2026-11-30 "지금보다 길게": 3.9 / 느린 1.65·0.75 / 확대 0.35·1.65·1.2 / 번쩍 2.1).
## 중간 우두머리는 feel/*_mid_group_feel.tres·정예 tres가 따로 짧은 값을 가진다 (그리고 승리 연출은 없다, BossStaging.play_finale).
## 마지막 일격 뒤 승리 화면까지 실제 시간(초). 그동안 영웅은 맞지 않고 남은 부하는 흩어진다.
@export var finale_time: float = 2.6
## 느린 시간 배율·길이(초)·되돌아오는 시간(초).
@export var finale_slow_scale: float = 0.2
@export var finale_slow_time: float = 1.1
@export var finale_slow_back: float = 0.5
## 확대 배율 (무대 기본 확대에 곱함)과 들어가는·머무는·돌아오는 시간(초, 실제 시간).
@export var finale_zoom: float = 1.28
@export var finale_zoom_in: float = 0.25
@export var finale_zoom_hold: float = 1.1
@export var finale_zoom_out: float = 0.8
## 한지색 번짐 진하기와 빠지는 시간(초).
@export var finale_flash_alpha: float = 0.7
@export var finale_flash_time: float = 1.4
## 처치 띠 글자 (BossBanner).
@export var finale_subtitle: String = "적장 격파"

@export_group("지옥 단계 (D1)")
## 난이도가 extra_phase_from 이상이면 단계 끝에 이 단계를 하나 더 (BossDraw.apply). 이어치기 사슬로 몰아친다 — 수치 올리기가 아니다.
## patterns가 비면 앞 단계 공격을 이어 쓴다. 뽑은 기술도 함께 들어간다.
@export var extra_phase: BossPhaseData
@export var extra_phase_from: int = 2

@export_group("똑똑함 따라치기 (사다리)")
## 똑똑함 단계(SmartsLadder)가 smarts_follow_from 이상이면 자기 이어치기 끝에 이 공격 한 고리를 더 (BossSmartsFollow).
## 비면 끔. 사용자 2026-12-01: 어려움(똑똑함 2)부터 압박형 똑똑함 — 수치는 그대로.
@export var smarts_follow: EnemyAttackData
@export var smarts_follow_from: int = 2
## 지옥 둘째 고리 (hard_hell_plan 2장): 똑똑함 단계가 smarts_follow_2_from 이상이면 그 끝에 한 고리 더 (앞 고리와 같은 꼴이면 안 붙음).
## 막는 영웅 성장: 공격 속도 — 첫 고리를 넘기고 바로 받아치는 버릇. 비면 꺼짐 (기본).
@export var smarts_follow_2: EnemyAttackData
@export var smarts_follow_2_from: int = 3
## 단계 넘김(66·33·지옥 15%)마다 그 전장 중간 우두머리를 이만큼 부른다 (난이도 difficulty_mode: 보통·어려움·지옥). 비면 꺼짐 (기본).
## 막는 영웅 성장: 개수·범위 — 무리를 쓸어 버티는 힘. 수치는 그대로, 적 수만 (상한 16은 그대로).
@export var phase_mids_by_mode: PackedInt32Array = PackedInt32Array()

@export_group("광폭 (모든 난이도)")
## 체력이 문턱 아래면 빠르고 똑똑하게 (BossFrenzy). 비면 없음. 지옥 단계와 다른 문턱 (광폭은 상태라 뒤 단계에도 걸린다).
@export var frenzy: BossFrenzyData
## 광폭 밀고 당기기 (BossFrenzyShove, BossFrenzyData.shove_every): 붙은 영웅을 밀어내는 기술·멀리 있는 영웅을 끌어오는 기술. 비면 그쪽은 안 함.
@export var frenzy_push: EnemyAttackData
@export var frenzy_pull: EnemyAttackData
## 광폭 새 기술 하나 (BossFrenzySkill, 사용자 12-23): 포효가 끝나면 맨 먼저 혼자, 이름과 함께. 비면 없음.
@export var frenzy_skill: BossFrenzySkillData
## 거인 변신 (GiantForm, 12-16 요동 모용희 50% 얼음 거인): 광폭 외침과 같이 조짐 → 변신 → 충격파, 그 뒤 공격은 거인 넓이. 비면 없음.
@export var giant_form: GiantFormData

@export_group("끌어당기는 바람 (모든 난이도)")
## 제자리 대장이 멀리 있는 영웅을 바람으로 끌어온다 (BossFarWind, 12-25 구루시마). 비면 없음.
@export var far_wind: BossFarWindData

@export_group("빠질 길 막기 (모든 난이도)")
## 줄 공격(돌진·찌르기)에 따로 표시가 없으면 이 표시(보통 FLANKS 띠 둘)를 함께 깐다 (BossMark.marks_for). 비면 없음.
@export var lane_flanks: BossMarkData
## 양옆 띠를 줄이 친 뒤 몇 초에 터뜨릴지, 난이도별 (보통·어려움·지옥). 빈 칸·0 = 띠 자료의 strike_delay 그대로 (FlankWait).
@export var flank_wait_by_level: PackedFloat32Array = PackedFloat32Array()

@export_group("제어 한도")
## 당기기 거리 한도 (제어 규칙, test_boss_normal_skills). 기본 260px, 와키자카만 440 (메인 12-11: 사용자 승인 당기기 ×2).
@export var pull_limit: float = 260.0
