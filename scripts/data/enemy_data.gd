class_name EnemyData
extends Resource
## 적 한 종류의 데이터. 새 적 = 새 .tres (+ 행동이 다르면 전용 스크립트).

@export var id: StringName = &""
@export var max_hp: int = 30
@export var move_speed: float = 120.0
## 플레이어 접촉 시 피해량.
@export var contact_damage: int = 10
## 켜면 몸으로 닿는 피해는 돌진·공격 중(예고·휘두른 뒤 포함)에만 (서 있거나 걸어서 따라붙을 땐 0). 대장 넷 (B6 2026-12-01:
## 이동·탄 안 A로 빨라진 대장이 걸어서 따라붙어 예고 없이 몸으로 치던 것, 사용자 안 나').
@export var contact_only_attacking: bool = false
@export var body_radius: float = 20.0
## 무기 길이(px): 거리 유지 고리에서 이만큼 더 떨어져 선다 (창·두 손 무기, 타격감 2차).
@export var reach_px: float = 0.0
## 처치 시 얻는 경험치.
@export var xp: int = 1
@export var color: Color = Color(0.75, 0.2, 0.25)
## 예고 공격 (없으면 접촉 피해만).
@export var attack: EnemyAttackData
## 0보다 크면 플레이어와 이 거리(px)를 유지한다 (궁수). 0이면 추적.
@export var preferred_range: float = 0.0
## 넉백을 받는 정도 (중장병은 작게).
@export var knockback_scale: float = 1.0
## 맞는 쪽 반응 무게 등급 (HitWeightData: 가벼움·묵직함·정예). 비면 예전 반응 그대로.
@export var hit_weight: HitWeightData
## 슈퍼아머 (던파식): 잡몹이어도 맞아서 예고가 끊기거나 넘어지지 않는다 (중장병).
@export var super_armor: bool = false
## 보스 단계 (체력 비율 내림차순). 비면 단계 없음.
@export var phases: Array[BossPhaseData] = []
## 처치 때 날아가는 거리 배율 (무거운 적·보스는 작게).
@export var launch_scale: float = 1.0
## 죽는 모양: &"smoke" (망령 → 푸른 연기), &"paper" (초충도 생물 → 조각난 종이 + 먹).
@export var death_style: StringName = &"smoke"
## 쓰러지는 죽음 (EnemyDeathPose): 죽는 동작("death" 클립·시트)이 있으면 처치부터 사라지기 시작까지(초, 판 시각).
## 음수 = 처치 연출(boss_feel.finale_time) 안에 다 사라지게 맞춤 (연출이 없으면 쓰지 않음). 0 = 쓰지 않고 바로 날아간다.
@export var death_hold: float = -1.0
## 기록상 살아남은 장수 (와키자카·시마즈·이만주·모용희·도도, 사용자 12-05): 쓰러뜨리면 죽는 동작 대신 등을 돌려
## retreat_time초 동안 retreat_px만큼 물러나며 먹 안개로 옅어진다 (EnemyRetreat). 처치 띠·결과 화면은 '적장 퇴각'.
@export var defeat_retreat: bool = false
@export var retreat_time: float = 1.0
@export var retreat_px: float = 140.0
## 그 가운데 다 쓰러진 뒤 누워 있는 시간(초). 나머지 시간에 죽는 동작이 끝까지 돈다.
@export var death_rest: float = 0.45
## 누운 몸이 죽음 모양(연기·종이 + 먹 자국)과 함께 옅어져 사라지는 시간(초).
@export var death_fade: float = 0.35
## 기절 시간 배율 (보스·정예는 작게). 1 미만이면 예고 공격을 끊지 않는다.
@export var stun_scale: float = 1.0
## 잡몹 경직(초, 하데스 OnHitStun 0.5): 음수면 공통값 (HitReactionData.stagger_time).
@export var stagger_time: float = -1.0
## 경직이 걸리면 기다리던 공격 대기를 처음부터 (디아1·Flare식, 예고 중이면 끊김 규칙대로).
## 상한은 ImpactFeelData.reset_max_gap_mult (영구 경직 방지).
@export var hit_resets_attack: bool = false
## 움직임·특수 동작 (군대마다 다른 버릇). 없으면 그냥 쫓아온다.
@export var behaviour: EnemyBehaviourData
## 여러 공격 패턴을 차례로 쓴다 (보스). 있으면 attack 대신 사용.
@export var patterns: Array[EnemyAttackData] = []
## 보스: 처치하면 승리, 화면 위 체력 막대 표시.
@export var is_boss: bool = false
## 우두머리 기합 소리 (VoiceData: 큰 공격 예고·광폭·쓰러짐). 비면 없음.
@export var voice: VoiceData
## 보스전 박자·연출 (공격 고르기, 등장·전환·처치). 비면 옛 방식.
@export var boss_feel: BossFeelData
## 등장 소개 원화·칭호·대사 (BossIntroCard, 우두머리·중간 우두머리). 비면 예전 이름 띠.
@export var intro: BossIntroData
## 보스 체력 궁합 (영웅 id → 배율, HeroData.boss_hp_mult에 곱함). 영웅 배율 하나로 안 맞는 조합만 (BossHpScale).
@export var boss_hp_by_hero: Dictionary = {}
## 둘레에 미치는 힘 (깃발·북잡이: 아군 빠르게, 먹물 장판). 비면 없음.
@export var aura: EnemyAuraData
## 0보다 크면 나온 뒤 이만큼(초) 지나 조용히 사라진다 (우두머리가 세운 방패벽, EnemyActions.plant).
@export var lifetime: float = 0.0
## 영웅 몸을 막는 벽 (경복궁 목책 '막아 두기'): 참이면 장애물 층(16)에도 올라 영웅이 지나가지 못한다. 거짓이면 적끼리만 부딪힘.
@export var blocks_hero: bool = false
## 거짓이면 영웅 자동 공격(평타 조준·번짐)이 이 적을 고르지 않는다 (목책: 사용자 2026-12-04 "자동 공격 대상에서 빼기, 기술·대시로만 부숨").
@export var auto_target: bool = true
## 화면 밖 따라붙기(OffscreenCatchup)에서 뺀다: 거대 고정형·땅 밑/숨기처럼 일부러 화면 밖에 있는 적.
@export var offscreen_exempt: bool = false
## 참이면 영웅 평타 탄(세종 글자 탄 등 Projectile.basic)이 닿을 때 피해 없이 막힌다 — 엄폐물. 기술·내닫기는 그대로 맞는다.
@export var blocks_basic_shots: bool = false
## 참이면 적 탄(화살·조총)도 몸에 닿으면 막힌다 — 영웅이 뒤에 숨는 엄폐물 (ShotCover, 신라 큰 나무 방패).
@export var blocks_enemy_shots: bool = false
## 체력 막대를 그리지 않는다 (목책처럼 적이 아니라 지형으로 읽히는 것, 메인 2026-12-03). 이름표는 정예·우두머리만이라 따로 칸 없음.
@export var hide_hp_bar: bool = false
## 0보다 크면, 우두머리가 세운 이것(EnemyActions.plant)이 부서질 때 세운 우두머리가 이만큼(초) 휘청 (명량 지옥 대장기: "기세가 꺾였다").
@export var break_reels_owner: float = 0.0
## 성질 (난이도가 켠다): 비면 지금 그대로. 어느 난이도에 무엇을 쓸지는 active_traits()가 고른다 (난이도 틀 자리).
@export var traits: Array[EnemyTraitData] = []
## 한 수 단계 (MoveTier, 사용자 2026-12-04 '가': 같은 수를 단계마다 다르게). 고른 난이도(0 보통·1 어려움·2 지옥)가
## move_read_from 이상이면 영웅 기술·버릇을 보고 맞받아 쓰고(지금 방식), 아래면 move_rhythm초마다 영웅을 안 보고 늘 같은 박자로 쓴다 (0 = 안 씀).
## 아군과 합(깨우기·넋 일으키기·흩어 몰기·덩치 막아서기)은 move_ally_from 이상에서만. 기본 0·0 = 지금 그대로 (1장 적).
@export var move_read_from: int = 0
@export var move_ally_from: int = 0
@export var move_rhythm: float = 0.0
## 정예: 정해진 시각에 나오고, 처치하면 큰 변형 보상.
@export var is_elite: bool = false
## 큰 몸: 적장(정예·우두머리)은 아니어도 그려진 몸 간격(CommanderFormation.part)과 큰 몸 차례(TellTurn)를 받는다 — 무사·중장·방패병 (12-28).
@export var big_body: bool = false
## 켜면 북잡이(DrumVolley)가 둘레에서 북을 치는 동안은 스스로 쏘지 않고 마지막 박자에만 겨눈다 (쏘는 때가 북소리로 읽힘).
## 북잡이가 없거나 쓰러지면 예전처럼 제때 쏜다. 한산 철포 대장 (사용자 2026-12-01 안 한1).
@export var fire_on_beat: bool = false
## 있으면 나오자마자 이 박자로 북을 친다 (보통에서도). 어려움·지옥 성질 '북 박자 일제히'는 따로 (MidBossTraits).
@export var drum_volley: DrumVolleyData
## 있으면 그 판 영웅의 먹빛 사본이 영웅 동작을 늦게 되풀이한다 (ShadowMirror, 명량 중간 '그림자', 보통에서도).
@export var mirror_copy: MirrorCopyData
@export var display_name: String = ""
## 구워진 8방향 스프라이트 (tools/bake). 비어 있으면 코드 그림.
@export var sprite_sheet: SpriteSheetSet
@export var sprite_scale: float = 1.0
## 크기 기준표 (사용자 12-13, 네 영웅 평균 키(세계 약 164px) = 100, 어느 영웅이 와도 같은 크기: 잡몹 85~90·원거리 80~85·정예·중장병 105~110·중간 우두머리 120·사람 대장 160·짐승 대장 180~200·초거대 250+):
## 그림만의 배율 (그림·발 자리·그림자·고리·체력띠·이름·효과가 따라감). 몸 판정·닿는 거리·빠르기는 그대로. 1 = 그대로.
@export var art_scale: float = 1.0
## 걷는 동안 그림만 통통 뜨는 높이 (세계 px, 0 = 끔)와 한 박 초 (StepHop, 메뚜기 졸병). 자리·판정은 그대로, 진짜 뛰기보다 훨씬 낮게.
@export var step_hop_px: float = 0.0
@export var step_hop_sec: float = 0.32
## 공격 넓이 배율 (반지름·길이·폭·시작 거리, 이어치기까지): 몸을 줄인 대장 (적장 사냥, FoeHuntBody)이 같은 비로. 1 = 그대로.
@export var attack_area: float = 1.0
## 이 적의 크기 기준표 값 (영웅 = 100, 위 표). 0 = 적지 않음. 초거대(HitReactionData.giant_size 이상)는 맞음 번쩍을 약하게 (12-14).
@export var look_size: float = 0.0
## 고해상 (12-13): 3D 대장 화면(SubViewport) render_scale을 이 값으로 — S20에서 텍셀 하나가 1.25픽셀 넘게 늘지 않게. 0 = 데이터 그대로.
@export var hires_render_scale: float = 0.0
## 이 적이 쏘는 탄 그림 배율 (겉모습만: 판정 반지름·속도·피해는 그대로). 잡몹 1, 정예·중간 우두머리 약 1.3, 우두머리 약 1.6 (덩치에 맞게).
@export var shot_scale: float = 1.0
## 활이 아닌 것(먹물·창·곤봉)으로 쏜다: 손에 시위 바람을 안 그린다 (WindPassFx.snap, 33). 겉모습만.
@export var no_bow: bool = false
@export var sprite_offset: Vector2 = Vector2(0, -24)
## 스프라이트 색 보정 (보스 금빛 등).
@export var sprite_tint: Color = Color(1, 1, 1)

## 지휘관 공격 이펙트 한 벌 (군대마다, EnemyFxSet). 비우면 없음 (잡몹).
@export var attack_fx: EnemyFxSet
## 말 탄 중장의 말발굽·돌진 (35, RiderFx·RiderPose). 비우면 예전 그대로.
@export var rider: RiderFxData
## 기마 중장의 움직임: 서서 노려보다 → 제자리에서 모아 → 확 터져 나가고 → 버티며 멎는다 (37, RiderStance). 비우면 걷는 적장 그대로.
@export var stance: GallopData

@export_group("망령 (사람 모습 + 수묵·후처리)")
## 망령 빛 색 (군대마다). 알파 0이면 망령 처리 없음 (곤충 등). 알파 = 세기.
@export var ghost_color: Color = Color(0, 0, 0, 0)
## 몸 불투명도 (1 = 안 비침), 발쪽이 사라지는 비율, 발밑 도깨비불 크기 배율.
@export var ghost_body_alpha: float = 1.0
@export var ghost_fade: float = 0.1
## 몸 비침 배율 (−1 = BossInkData.see, 기본 불투명). 실제로 떠다니는 귀신형만 0보다 크게 (사용자 12-08).
@export var see_through: float = -1.0
@export var ghost_fire_scale: float = 1.0
## 발 도깨비불 색만 (알파 0이면 ghost_color). 몸 발쪽 물듦·테두리는 ghost_color 그대로 — 정예 진영 불꽃 (12-09 사용자 '추천대로').
@export var fire_color: Color = Color(0, 0, 0, 0)
@export_group("잘 보이게 (shaders/enemy_rim.gdshader)")
## 몸 둘레 망령 빛 테두리 색. 알파가 0이면 셰이더를 쓰지 않는다.
@export var rim_color: Color = Color(0, 0, 0, 0)
## 테두리 두께 (구운 텍스처 픽셀). 정예·보스는 더 크게.
@export var rim_width: float = 3.0
## 테두리 바깥 옅은 번짐 진하기 (두 배 거리, 0이면 없음). 어두운 바닥에서 몸이 떠 보이게.
@export var rim_halo: float = 0.55
## 망령이면 테두리 색에 망령 색을 섞는 비율 (1 = 망령 색만). 진하기는 rim_color 알파를 따른다.
@export var ghost_rim_mix: float = 0.45
## 몸 밝기 더하기와 대비 배율 (칙칙한 회색 망령을 바닥에서 띄운다).
@export var body_lift: float = 0.0
@export var body_contrast: float = 1.0
## 군대 색과 섞는 비율 (0 = 원래 색).
@export var army_tint: Color = Color(1, 1, 1)
@export var tint_mix: float = 0.0
## 칙칙함 고치기 (12-09 Codex 검토, EnemyLook.apply_color_fix): 밝기 지키는 군대 색·그림자 따뜻한 채움·바깥 번짐 없앰,
## 색 테두리는 1.25px 깨끗한 띠. 굽기 쪽(tools/bake/bright_look.py TONE)과 짝 — 그 시트를 다시 구운 적만 켠다.
@export var color_fix: bool = false
## 우두머리 읽힘 덮어쓰기 (음수 = 등급·전장 기본값): 몸 바깥 먹 그림자 두께(텍스처 px)·진하기, 대비 번짐, 몸 채도.
@export var ink_px_override: float = -1.0
@export var ink_alpha_override: float = -1.0
@export var halo_override: float = -1.0
@export var sat_override: float = -1.0
## 무대 색 맞추기 (EnemyToneData: 채도·먹 그림자·붉은 천 바꾸기, 구운 그림·3D 모두). 비면 원래 색 그대로.
@export var tone: EnemyToneData


## 난이도 단계 level에서 켜진 성질 (min_level 이하). 보통(0)은 성질에 normal_from_wave가 있고 wave(1부터)가 그 이상일 때만, 아니면 빈 목록 = 지금 그대로.
## level = 똑똑함 단계 (SmartsLadder), mode = 고른 난이도: 지옥 전용 성질은 min_mode 2 (DifficultyGate).
## 분신 (노량 붉은 자객): 영웅에게 다가가면 가짜를 세움 (CloneData, EnemyClones). 비면 없음.
@export var clones: CloneData
## 내닫기 따라 하기 (노량 검은 닌자): 가까운 영웅이 내닫으면 조금 뒤 같은 쪽으로 내닫아 붙음 (DashCopyData, EnemyDashCopy). 비면 없음.
@export var dash_copy: DashCopyData
## 떼 함성 돌격 (신라 왜병 고참): 외치면 둘레 졸병과 한꺼번에 곧게 돌격 (GroupChargeData, GroupCharge). 비면 없음.
@export var group_charge: GroupChargeData
## 처음 만나 재주를 부릴 때 띄울 안내 이벤트 (data/tips/tips.tres의 event, TraitTips). 비면 없음.
@export var meet_tip: StringName = &""

func active_traits(level: int = 0, wave: int = 0, mode: int = 0) -> Array[EnemyTraitData]:
	return pick_traits(traits, level, wave, mode)


## active_traits와 같은 규칙으로 목록 list에서 고른다 (전장 성질 StageTheme.grunt_traits도 같은 규칙).
static func pick_traits(list: Array[EnemyTraitData], level: int, wave: int, mode: int) -> Array[EnemyTraitData]:
	var out: Array[EnemyTraitData] = []
	for t in list:
		if DifficultyGate.trait_on(t, level, wave, mode):  # 난이도 문 한 곳 (12-20)
			out.append(t)
	return out
