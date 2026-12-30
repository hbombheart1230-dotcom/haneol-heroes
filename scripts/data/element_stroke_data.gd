class_name ElementStrokeData
extends Resource
## 대장 원소 붓 획 한 벌 (사임당 틀, 12-20 와키 바람): 판정 길을 따라 붓 띠가 그어지고(draw_on, 1-(1-k)²) 굵어지며(1.0 → grow)
## 머문 뒤 꼬리부터 마른다 (StrokeReveal 재질). 한 장 그림을 쌓지 않는다 — 박자마다 획 하나 + 흩날리는 먹 가루.
## 등급(BossFxFrame.tier, 보통 3 · 어려움·지옥 4)은 모양으로만: 뒤따르는 획 수·가루 수. 그림은 Codex image_gen.

@export_group("획")
## 획 띠 그림 (가로 = 꼬리 → 날카로운 끝).
@export var body_tex: Texture2D
## 획 폭(px, 크기 배율 곱).
@export var width_px: float = 64.0
## 부채 반지름 대비 획이 지나는 반지름.
@export var radius_k: float = 0.78
## 부채 각 대비 획이 쓸고 가는 각 (1 = 판정 끝에서 끝까지).
@export var sweep_k: float = 1.0
## 길 따라 굵기: 꼬리 몫·끝 몫 (끝은 날카롭게 가늘어짐).
@export var tail_w: float = 0.55
@export var tip_w: float = 0.2
@export var tint: Color = Color(1, 1, 1, 0.95)
@export_group("시트 속 휜 획 (33)")
## 그림 한 장에 휘어 그려진 획을 그 휜 줄을 따라 읽어 곧은 판정 띠 위에 편다 (BossElementFx.sweep). 획마다 시작 → 붓끝의 점들 (그림 좌표 0~1).
## 갈라진 띠(EnemyAttackData.strips)는 줄마다 차례로 하나씩, echo_delay초씩 어긋나게. 비면 그림을 곧게 편 띠로 쓴다.
@export var sheet_lines: Array[PackedVector2Array] = []
## 획마다 휜 줄에서 옆으로 읽는 반폭 (그림 가로의 몫).
@export var sheet_half: PackedFloat32Array = PackedFloat32Array()
## 시작 쪽은 이 몫만큼 좁게 읽는다 (1 = 고르게): 그림의 꼬리가 가늘어도 띠 시작까지 두께가 찬다 (소다 불길).
@export var sheet_tail: float = 1.0
## 획마다 [띠 가운데에서 겨눈 쪽으로 비킨 몫, 굵기 몫 (둘 다 띠 폭 기준), 휘는 깊이 (굵기 기준: 가운데가 바깥으로 불룩)].
## 띠가 하나면 여기 적힌 수만큼 나란히 긋고 (낫 둘), 줄이 갈라졌으면 줄마다 차례로 하나씩.
@export var lanes: PackedVector3Array = PackedVector3Array([Vector3(0, 1, 0)])
## 획이 띠의 시작·끝을 넘는 몫 (띠 길이 기준): 마른 꼬리와 붓끝만 조금. 시작이 대장 몸 밑이면 넉넉히 (발톱).
@export var overrun: Vector2 = Vector2.ZERO
## 켜면 치기 직전(예고 끝)에 긋기 시작해 마지막 획까지 맞는 순간 다 그어져 있다 (BossElementFx.lead_brush, 묵포공 발톱: 판정은 한꺼번인데 한 줄만 보였다).
@export var before_hit: bool = false
## 켜면 그림의 + 쪽(시작 → 끝을 볼 때 오른쪽)이 늘 화면 위로 (불 혀는 위로 솟는다). 끄면 + 쪽 = 겨눈 쪽.
@export var licks_up: bool = false
@export_group("세 색")
## 몸 = 원소색(맑고 진하게), 테 = 가는 먹(다섯에 하나쯤), 밝은 결 한 줄 (12-23 사용자 '너무 시커멓지 않니'). body_color의 알파 0 = 끔 (그림 색 그대로).
@export var body_color: Color = Color(0, 0, 0, 0)
@export var rim_color: Color = Color(0.07, 0.08, 0.1, 1)
@export var light_color: Color = Color(1, 1, 1, 1)
## 있으면 그림 밝기로 이 띠에서 색을 찾아 다시 칠한다 (왼쪽 = 어두운 곳). 결·모양은 그대로.
@export var tone: GradientTexture1D
## 그 그림의 밝기 범위 (낮은 값, 높은 값, 굽이): 그림마다 결의 밝기가 달라도 띠의 같은 자리에 걸리게 (39). (0, 1, 1) = 그대로.
@export var tone_range: Vector3 = Vector3(0, 1, 1)
## 띠를 쓸 때: 1이면 속이 비치지 않는다 (그림의 옅은 결까지 단단하게), 0 = 그림 투명도 그대로.
@export var tone_solid: float = 0.0
## 띠를 쓸 때: 마르면서 밝은 결이 꼬리부터 식는 몫 (칠 때 가장 밝다), 0 = 안 식음.
@export var tone_dim: float = 0.0
@export_group("시간")
## 그어짐 (사임당 draw_on 0.24).
@export var draw_on: float = 0.24
## 굵기 1.0 → grow (사임당 1.35, ease-out) — 그어지는 동안 자라 칼 닿은 박자에 가장 굵고, 그 뒤 그대로.
@export var grow: float = 1.35
## 켜면 부채 획을 몸 아래(기술 그림 층, CombatFeelData.skill_art_z)에 그린다 — 굵은 획이 영웅을 덮지 않게 (갈다합·모용희 12-22). 끄면 지금대로 몸 위.
@export var under_bodies: bool = false
## 둘레 획(ring)을 몸 아래에 그린다 (오이당 배 튕기기 33). under_bodies를 켜 둔 다른 둘레 획은 예전 그대로 몸 위라 따로 둔다.
@export var ring_under: bool = false
## 켜면 둘레 획의 폭에 몸 배율을 곱하지 않고 바깥 가장자리가 판정 끝에서 멈춘다 (33 욕심 떨치기: 거인 몸 배율로 판정 150px 밖 222px까지 넘쳤다).
@export var ring_fit: bool = false
## 켜면 부채 획의 바깥 가장자리가 판정 끝에서 멈춘다: 다 굵어진 폭의 반만큼 안으로 (구루시마 뱃칼 12-22). 폭은 반지름의 절반까지. 끄면 radius_k대로.
@export var fit_edge: bool = false
## 켜면 부채 획이 나선 없이 판정 바깥 끝을 고르게 따라간다 (fit_edge와 함께, 와키 부채바람 12-22). 끄면 지금대로.
@export var edge_arc: bool = false
## edge_arc 획이 시작하는 자리 (반지름의 몫): 1 = 처음부터 판정 끝. 작으면 안에서 시작해 끝으로 나간다 (한 바퀴 획의 두 끝이 안 맞닿게).
@export var arc_in: float = 1.0
## 0보다 크면 부채 획이 이 몫의 반지름에서 시작해 그어지는 동안 제 반지름까지 밀려 나가고, 한쪽 끝이 아니라 겨눈 쪽 가운데에서
## 양옆으로 번진다 (밀쳐내기 36). 0 = 안 함.
@export var push_from: float = 0.0
## 0보다 크면 부채 획 폭 × (판정 반지름 ÷ 이 값)^width_ref_pow: 큰 타일수록 굵게 (와키 부채바람 세 자락: 작게 → 중간 → 크게). 0 = 늘 같은 폭.
@export var width_ref_r: float = 0.0
@export var width_ref_pow: float = 1.2
## 부채 각이 이 도 이하면 (좁고 먼 부채) 획이 바깥 끝을 쓸지 않고 몸 앞에서 바깥 끝까지 곧게 터져 나간다
## (좁은 부채의 바깥 끝은 짧아 뭉치고 영웅에 가렸다). 폭 = 반지름 × lead_width, lead_bend(rad)만큼 휘두르는 쪽으로 휜다. 0 = 안 함.
@export var lead_deg: float = 0.0
@export var lead_width: float = 0.5
@export var lead_bend: float = 0.2
## 획 그림을 가로로 이 몫까지만 쓴다 (1 = 다): 그림 끝이 머리카락처럼 가늘어 획 끝이 안 보일 때 줄인다.
@export var tex_end: float = 1.0
## 곧은 띠(band)에서 그림의 이 자리만 쓴다 (39): 붓 그림의 위아래 빈 여백까지 띠 폭으로 쳐서 실제 획이 반 폭으로 그려지던 것. 폭 배율과 판정 끝 너머로 늘리는 몫 (둘 다 판정의 15% 안).
@export var band_crop: Rect2 = Rect2(0, 0, 1, 1)
@export_range(1.0, 1.15) var band_broad: float = 1.0
@export_range(0.0, 0.15) var band_over: float = 0.0
## 0보다 크면 꼬리가 앞끝을 이 초만큼 늦게 뒤쫓는다: 획이 한 자리에 서지 않고 시작 각 → 끝 각으로 지나간다. 0 = 꼬리는 제자리.
@export var tail_chase: float = 0.0
## 나올 때 이미 칠해진 몫 (칼 닿는 순간 획이 거의 다 보이게 — 순신 정점 붓 터짐 splash_start와 같은 뜻, Codex 12-20).
@export var start_k: float = 0.0
@export var hold: float = 0.14
## 칼 닿은 뒤 마를 때까지 굵기가 이 몫까지 가늘어짐 (빨리 식는 칼바람, Codex 12-20).
@export var thin_to: float = 1.0
@export var dry: float = 0.36
## 마르는 동안 이 몫까지 옅어진다 (0 = 색 그대로 갉히기만): 끝난 판정이 남은 것처럼 보이지 않게.
@export var dry_fade: float = 0.0
## 켜면 마를 때 잡음 갉음 없이 획 전체가 알파로 옅어짐 (12-22 묵포공 벌 띠). 끄면 지금대로.
@export var whole_fade: bool = false
## 칼 닿은 뒤 획 전체가 쓸어 가는 쪽으로 더 나아감 (rad, travel_time초 동안 ease-out) — 바람이 지나가는 움직임 (Codex 12-20).
@export var travel: float = 0.0
@export var travel_time: float = 0.132
## 꼬리는 travel의 이 몫만 나아감 (앞끝 1) — 굳은 초승달이 아니라 앞이 더 끌려 나가며 휘어짐.
@export var travel_tail: float = 1.0
## 호를 현(곧은 줄) 쪽으로 펴는 몫 (0 = 호 그대로). 바람 줄이 동심 호(물결)로 읽히지 않게 (12-20 메인).
@export var straighten: float = 0.0
## 둘레(ring) 획: 반지름이 길 따라 안쪽 몫 → 바깥 몫 (판정 고리 안쪽~바깥 사이, 나선이라 원만 있지 않게).
@export var ring_span := Vector2(0.45, 1.0)
## 꼬인 줄 (12-20 갈고리 당기기, ElementStrokePaths.twist): 길이 따라 감기는 바퀴 수, 흔들림 폭 = 판정 띠 폭 × twist_amp_k.
## 둘레 갈래마다 흔들림 몫 (0 = 고르게): 각 ±15°·길이 ±25%·굵기 ±30% × vary (찍어 낸 바람개비처럼 안 보이게).
@export var vary: float = 0.0
@export var twist_turns: float = 2.5
@export var twist_amp_k: float = 0.6
## 꼬인 줄이 영웅 둘레 clear_r(px) 안에서는 굵기 × clear_k (12-22 Codex: 갈고리 먹 띠가 영웅을 가림). clear_r 0 = 끔.
@export var clear_r: float = 0.0
@export var clear_k: float = 0.25
@export_group("뒤따르는 획 (등급)")
## 등급(0~4)별 획 수 (본 획 포함). 보통 3 → 2, 어려움·지옥 4 → 3.
@export var strokes_by_tier: PackedInt32Array = PackedInt32Array([1, 1, 2, 2, 3])
## 뒤따르는 획: 시차(초), 굵기 배율, 본 획 반지름 대비 배율 (차례대로, 모자라면 마지막 값).
@export var echo_delay: float = 0.05
@export var echo_width_k: float = 0.5
@export var echo_radius: PackedFloat32Array = PackedFloat32Array([0.85, 1.08, 0.92])
## 뒤따르는 획 그림 (비면 본 획 그림) — 회청 결로 본 획과 가장자리를 가른다.
@export var echo_tex: Texture2D
## 뒤따르는 획은 본 획에서 떨어져 끝이 엇갈림: 쓸어 가는 각을 이 범위 몫으로 줄이고 그만큼 앞뒤로 민다 (VfxRng).
@export var echo_trim: Vector2 = Vector2(0.55, 0.85)
## 바람 줄이 본 획을 앞질러 나감: 쓸어 가는 쪽으로 반각의 이 몫만큼 (VfxRng 0.6~1배), 끝에서 바깥으로 이만큼 더 벌어짐 (흩어짐).
@export var echo_lead: float = 0.0
@export var echo_flare: float = 0.0
@export_group("먹 가루")
## 가루 그림 (Codex image_gen, 가로 = 바람 방향).
@export var dust_tex: Texture2D
## 등급별 가루 수.
@export var dust_by_tier: PackedInt32Array = PackedInt32Array([3, 3, 4, 5, 7])
## 등급별 획 굵기 배율 (12-20 메인: 4단계 급은 크기 대신 먹 질량 — 판정이 크기를 정하므로 굵기로). 비면 모두 1배.
@export var width_by_tier: PackedFloat32Array = PackedFloat32Array()
## 가루 하나 크기(px)·속도(px/s)·수명(초). 획 끝이 지난 자리에서 결 방향으로 날아감.
@export var dust_size: Vector2 = Vector2(90, 45)
@export var dust_speed: Vector2 = Vector2(160, 320)
@export var dust_life: Vector2 = Vector2(0.45, 0.8)
@export var dust_tint: Color = Color(1, 1, 1, 0.85)
@export_group("닿음 붓 터짐")
## 칼 닿는 순간 획 머리에서 결 방향으로 튀는 짧은 가루 (한 박자에 쾅): 수·크기 배율·수명(초).
@export var snap_count: int = 0
## 터짐 그림 (비면 가루 그림) — 가늘고 끝이 날카로운 붓털.
@export var snap_tex: Texture2D
@export var snap_size_k: float = 1.8
@export var snap_life: float = 0.06
## 두 번째 터짐 (닿은 뒤 snap2_delay초, 나아간 획 머리에서): 수 (0 = 없음).
@export var snap2_count: int = 0
@export var snap2_delay: float = 0.075
## 바람 베임 (12-20 메인 (가)): 닿은 뒤 cut_at초부터 cut_life초 동안 획 머리에 붙어 결 방향으로 찢겨 날리는 흰 붓털 한 장. null = 없음.
@export var cut_tex: Texture2D
## 크기 (px, 가로 = 결 방향). 뭉친 매듭(그림 왼쪽)이 머리에 오게 그림.
@export var cut_size := Vector2(300, 120)
@export var cut_at: float = 0.033
@export var cut_life: float = 0.1
## 붓털에 곱하는 색 (흰색 = 그대로).
@export var cut_tint: Color = Color.WHITE


func strokes(tier: int) -> int:
	return strokes_by_tier[clampi(tier, 0, strokes_by_tier.size() - 1)] if strokes_by_tier.size() > 0 else 1


func dust(tier: int) -> int:
	return dust_by_tier[clampi(tier, 0, dust_by_tier.size() - 1)] if dust_by_tier.size() > 0 else 0


## 이 등급의 획 폭 (px, 크기 배율 곱하기 전).
func width_at(tier: int) -> float:
	return width_px * (width_by_tier[clampi(tier, 0, width_by_tier.size() - 1)] if width_by_tier.size() > 0 else 1.0)


func life() -> float:
	return draw_on + hold + dry


## i번째 뒤따르는 획의 반지름 배율 (0 = 본 획).
func echo_r(i: int) -> float:
	if i <= 0 or echo_radius.is_empty():
		return 1.0
	return echo_radius[mini(i - 1, echo_radius.size() - 1)]


## 칠함 진행이 start_k인 나이 (1-(1-k)²의 역): 획은 이 나이로 태어난다.
func start_age() -> float:
	return (1.0 - sqrt(clampf(1.0 - start_k, 0.0, 1.0))) * draw_on
