class_name StageTheme
extends Resource
## 무대 하나의 겉모습과 이름 (역사 속 전장). 바닥 색, 흩뿌릴 수묵 소품, 시작 문구.
## 무대 연표: docs/scenario.md 3.2.

@export var id: StringName = &""
## 시작 문구 윗줄 (예: "395년") / 아랫줄 (예: "만주 벌판").
@export var year_label: String = ""
@export var title: String = ""
@export_multiline var subtitle: String = ""  # 들어갈 때 한 줄 (시작 띠·전장 패)
## 이겼을 때 한 줄 (결과 화면, 비면 안 그린다).
@export var victory_line: String = ""
## subtitle 속 이 자리는 싸우는 영웅 이름 + 을/를로 바뀐다 (원정이면 원정 간 영웅).
const HERO_SLOT := "{hero_reul}"


## 화면에 쓸 들어갈 때 줄. 영웅 이름이 없으면 "영웅을".
func entry_line(hero_name: String) -> String:
	var n := Loc.t(hero_name if hero_name != "" else "영웅")
	return Loc.t(subtitle).replace(HERO_SLOT, n + Josa.reul(n))
## 무대 노래 (구간 넘나들기: 1절 평소 → 후렴 보스 → 후주 승리, 전주는 메뉴·이야기). 있으면 아래 곡들 대신 쓴다.
@export var song: StageSong
## 무대 배경 음악 (반복). song이 없을 때만.
@export var music: AudioStream
## 보스가 나오면 바꿔 트는 곡 (반복). 비우면 무대 곡을 그대로.
@export var boss_music: AudioStream
## 판이 끝났을 때 한 번 트는 짧은 곡. 비우면 무대 곡을 그대로.
@export var victory_music: AudioStream
@export var defeat_music: AudioStream

## 바닥 종류 (맞았을 때 튀는 것: wood 갑판·earth 흙과 모래·ice 얼음·water 물·paper 종이, GroundHitData.kinds). 비면 흙.
@export var floor_kind: StringName = &""

@export_group("배경 지도")
## 무대 전체를 덮는 큰 그림 (tools/art/make_backgrounds.py). 경로로 두고 무대를 열 때만 불러온다
## (무대 고르기 화면이 네 무대를 다 들고 있어도 큰 그림은 메모리에 올라오지 않게).
@export_file("*.png") var background_path: String = ""
## 지도를 그릴 월드 영역. 걸어 다닐 부분이 전장(Arena.rect)에 맞게 만든다.
@export var background_rect: Rect2 = Rect2()
## 카메라가 지도 위·아래 끝 밖을 볼 때 (CameraBounds) 민바탕 한지 대신 그림을 거울처럼 비춰 이어 그린다 (37: 카메라가 밖을 보는 일곱 전장 모두 — 아래 띠·위쪽 민바탕이 바닥과 다른 빛이었다).
## 구역 그림과 색 보정을 그대로 물려받아 빛과 결이 늘 맞고, 지도와 함께 한 번에 그린다 (한지 띠보다 그리기가 하나 준다).
@export var map_spill: bool = false
## 큰 지도 (끝없는 싸움 12-22): 그림 한 장 대신 이 결 그림을 background_rect 전체에 되풀이 (floor_base 빛으로 입힘).
## background_path가 있으면 쓰지 않는다. 비면 지금 그대로. 되풀이 한 칸 크기(월드 px).
@export var floor_tile: Texture2D
@export var floor_tile_px: float = 1024.0
## 결 그림에 입히는 빛. 투명하면 floor_base (회색 결), 흰색이면 그림 제 색 그대로 (전장 지도에서 뗀 바닥, 12-27).
@export var floor_tile_tint: Color = Color(0, 0, 0, 0)
## 흩뿌리는 소품을 전장 가장자리에서 이만큼 띄운다 (지도 가장자리 그림과 겹치지 않게).
@export var prop_inset: float = 0.0
## 지도에 그려진 막히는 것들 (월드 x, y, 반지름). tools/art/make_backgrounds.py가 원본 픽셀에서 옮긴다.
@export var map_blockers: PackedVector3Array = PackedVector3Array()
## 걸을 수 있는 곳 (월드 좌표 다각형, 몸 중심 기준: 난간·물·지붕 안쪽). 영웅·적·등장 자리가 이 안에 머문다 (WalkArea). 비면 사각 경계만.
@export var walk_area: PackedVector2Array = PackedVector2Array()
## 흩뿌린 소품 중 막히는 것 (그림 파일 이름, 확장자 없이). 발밑에 원 충돌.
@export var solid_props: PackedStringArray = PackedStringArray()
## 큰 소품 앞 가림 (영웅이 뒤에 서면 소품이 덮는다, PropOccluders). 비면 없음.
@export var occluder: PropOccluderData
## 전장 끝 풀숲 둑 + 발치 그림자 (EdgeBank, 걷는 영역 테두리를 따라). 비면 없음.
@export var edge_bank: EdgeBankData

@export_group("부서지는 물건")
## 깨면 탕약(체력 회복)이 나오는 물건. 비우면 없음.
@export var breakable: BreakableData

@export_group("무대 장치")
## 전장마다 플레이를 바꾸는 장치 (중립: 적에게 훨씬 세게). 비우면 없음. docs/research/stage_identity.md.
@export var hazards: Array[StageHazardData] = []

@export_group("적 (망령 군대)")
## 비어 있으면 장면(EnemySpawner)에 정해 둔 적을 그대로 쓴다.
@export var spawn_table: Array[EnemyData] = []
@export var spawn_weights: PackedFloat32Array = PackedFloat32Array()
@export var unlock_times: PackedFloat32Array = PackedFloat32Array()
@export var elite: EnemyData
@export var boss: EnemyData
## 이 판에 같이 나올 다른 전장의 적 (적장 사냥의 같이 오는 대장·중장): 물결에는 없고, 판 시작 미리 읽기 (그림·3D 몸·효과)만 같이 한다.
@export var also_warm: Array[EnemyData] = []
## 원거리 조준선 먹 그림자 배율 (밝은 바닥 전장만 1보다 크게, RangedTelegraphData.floor_shadow_mult).
@export var ranged_shadow_mult: float = 1.0
## 이 전장에서만 졸병에 더 붙이는 성질 (EnemyTraitData.for_ids로 적을 고름): 1장 졸병을 빌려 쓰는 전장의 물결 3 정예 수 (뒤잡기·장치 피하기 등).
@export var grunt_traits: Array[EnemyTraitData] = []
## 고르기 화면 카드 그림 (없으면 첫 소품).
@export var card_art: Texture2D
## 이 무대의 주인공 (고르기 화면 표시용).
@export var hero_hint: String = ""

## 어두운 바닥 전장: 망령 효과를 약하게·적 색을 맑게 (비우면 그대로).
@export var enemy_clarity: EnemyClarity
## 등급 사다리 (졸병·정예·중간·우두머리 테두리·불·빛, TierLookData). 비우면 예전 그대로.
@export var tier_look: TierLookData
## 예고가 바닥에 묻히는 전장: 근접 예고 채움 진하기·원거리 조준 획 굵기 배율 (1 = 그대로).
@export var telegraph_fill_mult: float = 1.0
@export var telegraph_line_mult: float = 1.0

@export_group("바닥")
@export var floor_base: Color = Color(0.92, 0.88, 0.79)
@export var floor_stain: Color = Color(0.09, 0.09, 0.11)
## 배경 지도 명도·채도 배율 (하데스식 대비, 1이면 그대로)과 화면 가장자리 먹 비네트 진하기 (0이면 없음).
@export var floor_value: float = 1.0
@export var floor_saturation: float = 1.0
@export var vignette: float = 0.0
## 가장자리 먹 비네트 경계를 잡음으로 흔드는 정도 (0 = 둥근 기울기 그대로, 1 = 한지에 번진 얼룩). 구역마다 진하기는 ZoneData.vignette.
@export var vignette_bleed: float = 0.0
## 가장자리 먹이 안쪽까지 들어오는 정도 (0 = 예전 폭, 1 = 넓고 또렷한 먹 얼룩). 화면 가운데(InkBleedTex.MIN_CLEAR)는 늘 빈다.
@export var vignette_reach: float = 0.0
## 그림 소품 아래 먹 그림자 농도 배율 (1 = 그대로, 밝은 한지 무대는 낮춘다).
@export var prop_shadow: float = 1.0
## 조명 한 벌 (바닥 색 보정 + 빛 웅덩이). 있으면 floor_value·floor_saturation 대신 쓴다.
@export var look: StageLook

@export_group("카메라")
## 카메라 확대 (1 = 기본). 영웅이 화면 높이에서 차지하는 비율을 키운다 (하데스 13%, 한얼 기본 9.5%).
## 스프라이트 배율 대신 카메라로 맞춰 판정·그림자·이펙트 비율은 그대로. 시야가 1/zoom로 줄어든다.
@export var camera_zoom: float = 1.0

@export_group("물결·보스 (하데스 슬라이스)")
## 있으면 시간 따라 계속 나오는 대신 물결 모드 (WaveSetData). 없으면 지금 방식 그대로.
@export var waves: WaveSetData
## 있으면 끝없는 싸움 (SurvivalData, 12-22): 물결·시간 등장 대신 가상 대기줄에서 화면 가장자리 밖으로. 비면 지금 그대로.
@export var survival: SurvivalData
## 구역 건너뛰기 (ZoneHop, 하데스의 섬 건너뛰기): 둘 이상이면 구역마다 물결을 나눠 치르고 내닫아 다음 구역으로. 비면 한 곳에서.
@export var zones: Array[ZoneData] = []
## 건너뛰기 연출 값 (비면 data/stages/zones/zone_hop_feel.tres).
@export var zone_hop: ZoneHopFeel
## 우두머리·중간 우두머리 대비색 (바닥색의 보색 쪽, BossInk.apply_contrast): 테두리빛이 이 색으로 기운다. 붉은 인주 금지. 알파 0이면 끔.
@export var boss_contrast_color: Color = Color(0, 0, 0, 0)

@export_group("소품 (코드로 그리는 수묵)")
## 바닥 1000×1000px당 풀포기·바위 수.
@export var grass_per_mpx: float = 9.0
@export var rock_per_mpx: float = 1.6
@export var grass_color: Color = Color(0.25, 0.27, 0.16, 0.55)
@export var rock_color: Color = Color(0.2, 0.19, 0.17, 0.6)
@export_group("소품 (그림)")
## 사용자 그림에서 잘라 낸 소품 (바위·수레·깃발 등). 바닥에 흩뿌린다.
@export var prop_textures: Array[Texture2D] = []
## 바닥 1000×1000px당 그림 소품 수.
@export var picture_props_per_mpx: float = 3.0
## 그림 소품 표시 배율 범위.
@export var prop_scale_min: float = 0.55
@export var prop_scale_max: float = 0.8

## 시작 위치 주변은 비워 둔다 (px).
@export var clear_radius: float = 260.0
@export var seed: int = 395
## 발밑 흔적: 걸음 먼지·내닫기 출발·도착 먼지 (그 바닥에 맞게, PlayerGroundFx). 비면 없음.
@export var step_fx: StepFxData
## 이 전장에서 적이 더 똑똑해지는 값 (StageSmartsData, 광개토 G안 12-13). 비면 공통 값.
@export var smarts: StageSmartsData
## 무대 원소 (12-21, 스위치 '대장 원소' 새로만): 원소 없는 정예·중장 벌(EnemyFxSet.stage_element)이 이 판에 빌려 쓴다. 비면 없음.
@export var element: BossElementSet
## 맞은 뒤 무적 깜빡임에서 옅어지는 진하기 (37). 0 = 공용 값 (HitReactionData.blink_alpha). 영웅이 바닥에 묻히는 무대만 더 진하게 (0.55~0.7: 깜빡임은 남게).
@export var hurt_blink_alpha: float = 0.0
