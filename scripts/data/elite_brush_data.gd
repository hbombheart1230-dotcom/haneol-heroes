class_name EliteBrushData
extends Resource
## 무대 원소를 빌리는 정예·중장의 제 붓 획 한 벌 (35, EliteBrush). 빈 칸은 예전 그림. 판정·때·예고는 읽기만.

@export_group("베기 (CONE)")
## 맞기 전에 그어지기 시작해 맞는 틀에 다 그어지고 꼬리부터 마른다. 앞서는 시간 = 이 획의 draw_on (뒤따르는 획의 늦음 포함).
@export var cone: ElementStrokeData
## 판정이 한 바퀴인 베기(EliteBrush.FULL_TURN도 이상)에 저절로 쓰는 획: 등 뒤에서도 왜 맞았는지 보이게 둘레를 다 긋되,
## 닫힌 고리가 아니라 안쪽에서 시작해 굵어졌다 가늘게 빠지는 붓 한 바퀴 (ElementStrokeData.arc_in). 비면 cone.
@export var turn: ElementStrokeData
@export_group("내려찍기 (SLAM)")
## 맞은 자리에서 밖으로 휘어 나가는 획(맞는 틀에 다 그어짐)과 땅이 답하는 것. 제 그림이 있는 것(부르기·비·침)은 그대로.
@export var slam: ElementStrokeData
@export var slam_hit: BossHitData
@export_group("땅굴 (EnemyLeap BURROW, 38)")
## 땅속을 지나는 동안 앞머리 양옆으로 갈라지는 획 그림 (잿빛 둔덕 획 셋 대신). 비면 예전 둔덕.
@export var burrow_tex: Texture2D
## 획 길이·굵기 (그림자 반지름의 배). 그림에서 쓰는 가로 끝 (가는 꼬리는 뺀다).
@export var burrow_size := Vector2(1.5, 0.42)
@export var burrow_tex_end: float = 0.8
@export_group("밀쳐내기 (SHOCKWAVE)")
## 이 이름의 기술만 (move_name): 몸에서 밖으로 휘어 나가는 획 + 바닥이 답함.
@export var push_moves: PackedStringArray = PackedStringArray()
@export var push: ElementStrokeData
@export var push_hit: BossHitData
## 이 이름의 기술만 (36, push보다 먼저): 겨눈 쪽이 가장 굵고 등 뒤로 갈수록 가늘어지는 한 획이 몸에서 판정 끝까지 밀려 나간다.
## 판정은 둘레 전부라 뒤에도 가늘게 닿는다. 사방으로 터지는 갈래가 아님 (순신이 맞힌 적의 갈래와 헷갈리지 않게).
@export var shove_moves: PackedStringArray = PackedStringArray()
@export var shove: ElementStrokeData
@export_group("당기기 (PULL)")
## 판정 띠의 먼 끝에서 몸 쪽으로 끌려오는 팽팽한 한 획.
@export var pull: ElementStrokeData
@export var pull_wide: float = 1.0
@export_group("돌진 (CHARGE)")
## 몸이 지나간 길을 따라 끌린 붓 자국. 그림 여백만큼 판정 폭에 charge_wide를 곱해 긋는다.
@export var charge: ElementStrokeData
@export var charge_wide: float = 1.0
## 멈춘 자리에서 땅이 답함 (반지름 = 판정 폭 × charge_hit_k).
@export var charge_hit: BossHitData
@export var charge_hit_k: float = 0.9
@export_group("일섬 (곧은 THRUST)")
## 몸 → 판정 끝으로 길게 그어지는 칼 획과 끝에서 갈라지는 것 (반지름 = 판정 폭 × cut_hit_k).
@export var cut: ElementStrokeData
@export var cut_wide: float = 1.0
@export var cut_hit: BossHitData
@export var cut_hit_k: float = 1.0
## 이 그림 서랍(move_tag)의 찌르기는 예전 그림 그대로 (37): 창2 = 묶는 사슬 갈고리 — 사슬이 안 보이면 왜 묶였는지 모른다.
@export var cut_skips: PackedStringArray = PackedStringArray()
## 맞기 전부터 긋는 공통 박자(StrikeLead)를 이 획도 쓴다 (37): 목록에 있는 기술은 맞는 틀에 다 그어진다. 끔 = 맞는 틀부터 긋는다.
@export var cut_leads := false
@export_group("묶는 사슬 (창2)")
## 창2 서랍(올가미·갈고리)을 고리 이은 쇠사슬로 (37, ChainSnareFx; 기술에 bind_look이 있으면 그 밧줄로). 비면 예전 그림.
@export var chain: ChainLinksData
@export_group("한 줄 띠 (36, 표시 BAND·ACROSS)")
## 화면을 가로지르는 띠를 lane_px쯤 되는 획 여럿으로 잇달아 긋는다 (LaneBrush). lane_roll초에 걸쳐 끝에서 끝으로.
@export var lane: ElementStrokeData
@export var lane_wide: float = 1.0
@export var lane_px: float = 500.0
@export var lane_roll: float = 0.06
## 띠 위쪽 가장자리의 가는 결 (밝은 마른 붓 한 줄). 비면 없음. x = 가운데에서 떨어진 몫, y = 굵기의 몫 (띠 폭의), z = 획 하나의 길이 px.
@export var lane_edge: ElementStrokeData
@export var lane_edge_at := Vector3(0.3, 0.2, 750.0)
## 줄을 따라 땅이 답함 (BossHitFx.run).
@export var lane_hit: BossHitData
@export_group("다른 원소를 쓰는 기술")
## {기술 이름: BossElementSet}: 이름부터 불인 기술은 무대가 바람이어도 불로 (명량 수군 대장 불길 바닥).
@export var moves_as: Dictionary = {}
