class_name HeroData
extends Resource
## 영웅 하나의 데이터: 능력치, 대시, 기본 공격, 단일 버튼 기술 구성.
## 새 영웅 = 새 .tres + 영웅 전용 SkillDef 스크립트.

@export var id: StringName = &""
@export var display_name: String = ""
## 영웅 고르기 화면의 짧은 소개 (줄바꿈 가능).
@export_multiline var tagline: String = ""
## 영웅 고르기 화면 일러스트 (전신).
@export var card_art: Texture2D
## 고른 뒤 그림 (비면 고르는 연출에서 그대로 쓴다, 채워지면 먹 번짐으로 바뀐다).
@export var select_art: Texture2D
## 고르기 카드 둘레 기운 (HeroSelectAura: 순신 물결·광개토 번개·세종 빛 글자·사임당 먹과 꽃잎). 비면 없음.
@export var select_aura: HeroSelectAura
## HUD 초상 (지금 게임 속 모델과 같은 얼굴, tools/art/make_portraits.py가 새 원화에서 자름). 비면 body_color 원.
@export var portrait: Texture2D
## 대사 컷인 누끼 상반신 (투명 바탕, tools/art/make_hero_cutouts.py). 비면 컷인 없이 머리 위 글만 (HeroLineView).
@export var line_art: Texture2D
## false면 고르기 화면에 "준비 중"으로만 보인다 (아직 기술·모델이 없는 영웅).
@export var playable: bool = true
## 한 타 충격 줄기 모양 (HitImpactLayer.Style, 1·2타부터): 순신 물결, 광개토 번개, 세종 금빛 획과 별빛, 사임당 먹 붓 (3타·큰 기술은 같은 모양이 더 큼).
@export_enum("ink", "water", "thunder", "gold", "petal") var impact_style: int = 0
## 이 영웅이 처음 서는 무대 (StageTheme.id). 이기면 무대 순서대로 다음 전장으로 이어간다.
@export var home_stage: StringName = &""
## 이 영웅의 전장 순서 (시간 순, 앞을 이겨야 다음이 열림). 전장 고르기 화면 (StageSelect).
@export var campaign: HeroCampaign
## 이 영웅을 처음 고르면 무대 전에 보여 줄 영웅 이야기 (data/intro/story_<영웅>.tres). 비우면 없음.
@export var story: IntroData
@export var body_color: Color = Color(0.15, 0.4, 0.8)
## 구워진 8방향 스프라이트 (tools/bake). 비어 있으면 수묵풍 코드 그림.
@export var sprite_sheet: SpriteSheetSet
## 스프라이트 표시 배율과 발 위치 보정(px).
@export var sprite_scale: float = 0.75
@export var sprite_offset: Vector2 = Vector2(0, -30)
## 기술 모습 성장 (첫 깸마다 한 단계, 결만: 색 띠·먹 꼬리·붓 번짐·소리 겹, LookTier). 비면 없음.
@export var look_growth: HeroLookGrowth
## 늘 켜진 얇은 몸 테두리 (EvadeRim이 다른 테두리가 꺼져 있을 때 그린다): 붉은 옷 영웅이 붉은 적 예고와 섞이지 않게
## (사용자 2026-12-05 세종 '가'). 알파 0이면 없음. 굵기(px)는 방향마다 jitter만큼 들쭉날쭉 (마른 붓 결, 0 = 고른 테).
@export var idle_rim_color: Color = Color(1.0, 0.82, 0.35, 0.0)
@export var idle_rim_px: float = 1.6
@export_range(0.0, 1.0) var idle_rim_jitter: float = 0.5

@export_group("능력치")
@export var max_hp: int = 100
## 휘두르는 동안 버팀 (SwingGuardData: 받는 피해 줄임·맞아도 안 끊김). 비면 없음.
@export var swing_guard: SwingGuardData
## 되찾기 (RallyData, 광개토 G안 12-13): 맞은 몫 일부를 때려서 되찾는다. 비면 없음.
@export var rally: RallyData
## 안 밀림 (HurtPoiseData, 광개토 G안 12-13): 맞는 순간 작은 밀림·움찔 곱. 비면 그대로.
@export var hurt_poise: HurtPoiseData
@export var move_speed: float = 340.0
## 멈춤 → 최고 속도까지 걸리는 시간(초)과 최고 속도 → 멈춤 시간. 0이면 즉시 (가벼움 ↔ 무게감).
@export var move_accel_time: float = 0.0
@export var move_decel_time: float = 0.0
## 피격 후 무적 시간(초).
@export var hurt_invuln_time: float = 0.6
## 회피 성공(예고 원을 대시로 벗어남) 즉시 무적 시간(초). 12-14부터 0 (사용자 '추천').
@export var evade_invuln_time: float = 0.0

@export_group("대시")
@export var dash_distance: float = 260.0
@export var dash_duration: float = 0.12
@export var max_dash_charges: int = 2
@export var dash_recharge_time: float = 1.2
## 0보다 크면 대시 경로 옆의 적을 이 힘으로 밀쳐 낸다 (광개토대왕 돌격). 대시 한 번에 적마다 한 번.
@export var dash_shove: float = 0.0
@export var dash_shove_radius: float = 70.0
## 영웅마다 다른 회피 생김새·도착 효과 (없으면 기본 대시).
@export var dash_style: DashStyleData
## 대시를 방향으로 나누기 (돌진 타격·뒤로 빠지기, DashDirData). 비면 예전 대시.
@export var dash_dir: DashDirData
## 치는 내닫기·피하는 내닫기를 보기에 나누기 (자세·칼 궤적·잔상·금테, DashLookData). 비면 예전 대시 그림.
@export var dash_look: DashLookData
## 내닫기 흔적: 지나간 길의 먹 붓 획 + 영웅 결 조각 (PlayerGroundFx). 비면 없음.
@export var dash_trail: DashTrailData

@export_group("무게감 (보이는 무게, 조작은 그대로)")
## 발밑 먹 그림자: 몸 반지름 배율·속 진하기.
@export var shadow_scale: float = 1.15
@export var shadow_alpha: float = 0.34
## 달리기 동작 재생 배율 (발이 땅에 붙게): 디딘 발이 뒤로 가는 빠르기 = 실제 이동 빠르기가 되는 값.
## 1보다 크게 재면 다리가 몸보다 빨리 돌아 허공을 걷는 듯하다 (F3, tools/shots/walk_probe.gd로 잰다).
@export var run_anim_scale: float = 1.0
## 대시 착지: 눌림(발 기준 가로·세로 배율)·되돌아오는 시간(초)·그림 멈칫(초, 이동은 그대로)·먹 튐 방울 수·흔들림·화면 밀림(px).
@export var land_squash: Vector2 = Vector2(1.1, 0.88)
@export var land_time: float = 0.12
@export var land_hold: float = 0.04
@export var land_drops: int = 4
@export var land_trauma: float = 0.0
@export var land_kick_px: float = 0.0
## 달리다 멈출 때 몸이 앞으로 쏠렸다 돌아오는 거리(px)·시간(초) (그림만).
@export var stop_slide_px: float = 6.0
@export var stop_slide_time: float = 0.14
## 달릴 때 몸무게 (출발 숙임·멈춤 젖힘·걸음 떠오름). 비면 data/feel/move_body.tres (MoveBodyData.default).
@export var move_body: MoveBodyData
## 명중 재질 소리 겹 (SoundBank 종류, 공통 몸통 "hit" 위에 같이 울린다). 예: 순신 물·칼.
@export var hit_sfx: Array[StringName] = []
## 넷째 탭 기술을 누르는 순간의 소리 (기술이 제 소리를 정하면 그것). 순신은 거의 1초마다 나서 울림 없는 칼바람 (36 "삑삑삑").
@export var tap_cast_sfx: StringName = &"slash"
## 궁극기를 모으는 동안 발밑 표시 (없으면 공통 붓 고리).
@export var charge_marker: ChargeMarkerData
## 무기가 몹에 박히는 느낌 (역경직, BladeBiteData). 비면 꺼짐 (예전 방식). 지금은 순신만.
@export var blade_bite: BladeBiteData
## 연타 중 처음 때린 몹에 붙기 (ComboLockData). 비면 꺼짐.
@export var combo_lock: ComboLockData
## 단단한 적을 큰 타로 맞힐 때 묵직함 (HardHitData, 비면 꺼짐). 지금은 광개토만 (사용자 2026-12-04 v3 '무게').
@export var hard_hit: HardHitData

@export_group("전투")
## 기합 소리 (VoiceData, 대사 없음). 비면 없음.
@export var voice: VoiceData
@export var attack: BasicAttackData
@export var kit: SkillKit
## 이 영웅이 만나는 보스의 체력 배율 (영웅 화력 차이를 메워 어느 무대 보스든 비슷한 길이로, BossHpScale).
## 근거: tests/test_hero_dps_probe.gd (허수아비 초당 피해), tests/test_boss_balance_sim.gd (16조합 시간).
@export var boss_hp_mult: float = 1.0
## 중간 우두머리·정예(boss_feel) 체력 배율. 음수면 boss_hp_mult와 같음. 0.4.5에서 우두머리 배율만 다시 맞춰 둘을 나눔.
@export var mid_boss_hp_mult: float = -1.0

@export_group("성장")
## 레벨업 때 나오는 성장 선택지.
@export var upgrade_pool: UpgradePool
## 정예 처치 보상: 기술 행동을 바꾸는 큰 변형.
@export var major_pool: UpgradePool
## 판 안 레벨이 오를 때마다 바로 적용하는 작은 능력치 상승 (UpgradeDef의 mods만 쓴다. 기술 모습은 LevelRules.vfx_every).
@export var level_up: UpgradeDef
## 막기 횟수 (판 안 패 "막기"로 늘어남, PlayerGuard). 숨 고르기마다 다시 찬다.
@export var guard_charges: int = 0
## 우두머리를 쓰러뜨린 뒤 결과 화면 전 승리 동작 길이(초, HeroVictory, 1.5 안쪽). 0이면 바로 결과 화면.
@export var victory_time: float = 1.2
## 우두머리 무력화 게이지에 묶임·느려짐·떨쳐냄이 채우는 몫 배율 (BossBreak, 영웅마다): 묶음 기술이 많은 영웅이 우두머리를 너무 자주 쓰러뜨리지 않게 (메인 12-09).
@export var break_cc_mult: float = 1.0
## 우두머리 무력화 게이지에 피해·받아치기가 채우는 몫 배율 (BossBreak, 영웅마다): 묶음 기술이 없는 영웅도 판당 1~2번 쓰러뜨리게 (메인 12-09).
@export var break_hit_mult: float = 1.0
