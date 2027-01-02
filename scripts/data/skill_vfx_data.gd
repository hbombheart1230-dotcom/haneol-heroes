class_name SkillVfxData
extends Resource
## 기술 이펙트 한 종류 (입자 터짐 + 선택적으로 번개 줄기). SkillDef의 vfx_cast·vfx_hit·vfx_impact에 붙인다.
## 텍스처는 VfxTextures가 코드로 만들고(외부 이미지 없음), SkillVfx가 수묵 셰이더로 그린다.

enum Shape { DOT, STAR, PETAL, SHARD, SPLAT, GLYPH }
## RADIAL = 사방, FORWARD = 방향(dir) 쪽 부채꼴, UP = 위쪽 부채꼴.
enum Aim { RADIAL, FORWARD, UP }

@export var shape: Shape = Shape.DOT
## GLYPH일 때 차례로 쓸 글자.
@export var glyphs: String = ""
@export var count: int = 8
@export var aim: Aim = Aim.RADIAL
## FORWARD·UP일 때 부채꼴 전체 각도(도).
@export var spread_deg: float = 60.0
## 처음 속도 범위(px/s)와 초당 감속 비율.
@export var speed: Vector2 = Vector2(80.0, 240.0)
@export var damping: float = 3.0
## 화면 아래쪽으로 당기는 힘(px/s², 물방울·꽃잎이 떨어지는 모양).
@export var gravity: float = 0.0
## 생기는 자리 흩어짐 반지름(px).
@export var spawn_radius: float = 8.0
@export var life: Vector2 = Vector2(0.35, 0.6)
## 크기 범위(px)와 수명 끝 크기 배율.
@export var size: Vector2 = Vector2(10.0, 20.0)
@export var size_end: float = 0.4
## 회전 속도 최대(라디안/초).
@export var spin: float = 0.0
## true면 날아가는 방향으로 기울고 stretch배 길어진다 (불똥·물줄기).
@export var align_to_velocity: bool = false
@export var stretch: float = 1.0
@export var color: Color = Color(1, 1, 1)
@export var color_end: Color = Color(1, 1, 1, 0)
## 몇 개에 하나꼴로 다른 색 불똥 (0 = 끔): 광개토 금빛 번개 사이 푸른 잔번개 (사용자 12-09 '푸른 번개는 아주 포인트만').
## 모든 터짐에 걸쳐 센다 (터짐 하나가 작아도 비율이 맞는다). 끝 색은 accent_color의 투명.
@export var accent_every: int = 0
@export var accent_color: Color = Color(0.72, 0.86, 1.0)
## 번개 옆 푸른 갈래 (SkillCtxFx.accent_arc): 굵기 배율, 시작 자리 (줄기 0~1, 클수록 짧게), 시간 배율.
@export var accent_arc_width: float = 0.22
@export var accent_arc_from: float = 0.7
@export var accent_arc_time: float = 0.7

@export_group("번개 줄기")
## 0보다 크면 impact 때 하늘에서 내리꽂는 번개 줄기를 그린다 (꺾이는 마디 수).
@export var bolt_segments: int = 0
@export var bolt_jitter: float = 26.0
@export var bolt_width: float = 10.0
@export var bolt_time: float = 0.22
@export var bolt_height: float = 420.0
@export var bolt_color: Color = Color(1.0, 0.95, 0.6)
## 이 성장 단계부터만 번개 줄기 (안 D 12-15: 낮은 단계 정복자의 일격이 '심하다' → 하늘 번개는 3단계부터). 0 = 늘.
@export var bolt_from_stage: int = 0


func has_bolt() -> bool:
	return bolt_segments > 0

@export_group("그림 (그려진 이펙트)")
## 비어 있지 않으면 이 그림을 터뜨린다 (assets/vfx/*.png: 아이콘에서 뽑거나 GPT 그림).
@export var decal: Texture2D
## 지름(px)과 끝 크기 배율, 보이는 시간(초), 처음 나타나는 시간(초).
@export var decal_size: float = 300.0
@export var decal_grow: float = 1.35
@export var decal_time: float = 0.55
@export var decal_fade_in: float = 0.08
## 화면을 크게 덮어도 짧아지거나 가운데부터 비지 않는다 (FxCoverage의 큰 이펙트 규칙 예외), 우두머리를 가렸는지도 처음 크기로 따진다 (BossClearView.cover_size): 커질수록 먼저 사라지던 정복자 옥새, 12-27.
@export var decal_stays: bool = false
## 회전 속도(라디안/초). true면 방향(dir) 쪽으로 돌려 놓는다 (베기·유성·벼락길).
@export var decal_spin: float = 0.0
@export var decal_align: bool = false
## 1보다 크면 방향(dir) 쪽으로 이만큼 길쭉하게 (그림이 어느 각으로 돌아 있든, VfxLongDecal). 폭은 그대로.
@export var decal_long: float = 1.0
## 그림이 원래 가리키는 방향(도, 0 = 오른쪽). 맞출 때 빼 준다 (번개 그림은 아래 = 90).
@export var decal_angle_deg: float = 0.0
## 붓으로 칠해지지 않고 맞는 칸에 온전히 나온다 (대장 내려찍기처럼 첫 칸에 힘이 있어야 하는 그림, BossBrush.adopt가 건너뜀).
@export var at_once: bool = false
## 온 둘레(360°)가 맞는 부채꼴 기술의 둥근 그림: 겨눈 쪽으로 밀지 않고 몸 가운데에, 칠해진 끝(art_fill)을 판정 끝에 (fit_exact·fit_uncapped와 함께).
@export var at_body: bool = false
## true면 돌리지 않고 그림 그대로 세운다 (내리꽂는 벼락·유성).
@export var decal_upright: bool = false
## 같은 그림을 이만큼 더 겹친다 (돌려서, 조금 작게). 강화 단계가 오르면 늘어난다.
@export var decal_layers: int = 1
## 이 성장 단계부터만 본 그림(조각·겹·먹 그림자)을 그린다. 그 전엔 바닥 자국만 (안 D 12-15 정복자: 낮은 단계는 짜인 연출의 얇은 먹 고리로). 0 = 늘.
@export var decal_from_stage: int = 0
## 더하기 빛 (어두운 바닥에서 빛나게): 세기와 색, 그림 대비 크기.
@export var glow: float = 0.0
@export var glow_color: Color = Color(1, 0.9, 0.6)
@export var glow_size: float = 0.9
## 이 그림 뒤에 시차를 두고 더 터뜨릴 붓 그림 겹 (번쩍임·불똥·연기·바닥 자국, VfxStackData). 비면 한 장 그대로.
@export var stack: VfxStackData

@export_group("띠 (직선 기술)")
## 직선 기술(파도격·벽력돌파·발묵)은 경로를 따라 이 그림을 늘려 그린다 (출발점에서 앞으로 펼쳐짐).
## 그림은 가로로 길고 오른쪽이 앞 (assets/vfx/*_strip.png).
@export var strip: Texture2D
## 띠 두께(px), 보이는 시간(초), 앞으로 다 펼쳐지는 시간(초).
@export var strip_width: float = 110.0
@export var strip_time: float = 0.5
@export var strip_reveal: float = 0.15
## 붓 획 그어짐 결 (대장 원소 붓 12-20, BossBrush): 그림이 결 따라 그어지는 몫(바퀴, 0 = 결 없음 → 가운데서 번짐)과
## 시작 각(바퀴, 그림의 +x = 0). 초승달은 한 끝 → 다른 끝, 고리는 한 바퀴. StrokeReveal이 이 그림을 들였을 때만 쓴다.
@export var paint_sweep: float = 0.0
@export var paint_from: float = 0.0
## 결이 가운데에서 바깥으로 (터짐 고리: 붓 튐이 밖으로 그어짐). 그러면 paint_from = 달리기 시작하는 반지름 몫 (그림 지름 대비, 0.5 = 끝).
@export var paint_out: bool = false
## 나선 결 (0~1, 둘레 결일 때): 둘레 몫에 반지름 몫을 이만큼 섞어 붓끝이 안에서 밖으로 돌며 달림 (화포 구덩이·회오리, 12-20 구루시마).
@export var paint_spiral: float = 0.0
## 띠 빛: 흰 심·양옆 빛 번짐·그을린 길·길 위 벼락 (12-17 효과 손질, StripLightData). 비면 없음.
@export var strip_light: StripLightData

@export_group("강화 단계")
## 기술 강화 단계(SkillDef.vfx_level)마다: 크기, 입자 수, 빛 세기가 늘어난다.
@export var level_size: float = 0.12
@export var level_count: float = 0.25
@export var level_glow: float = 0.12
## 이 단계부터 그림을 한 겹 더, 이 단계부터 금빛 고리까지 (화려해짐).
@export var flourish_level: int = 2
@export var ring_level: int = 4
## false면 강화 단계가 올라도 금빛 고리를 두르지 않는다 (해룡참: 사용자 27fcdcd "4타 금빛 원은 그냥 빼 줘").
@export var gold_ring: bool = true
## 단계 상한 (이 이상은 더 커지지 않음).
@export var max_level: int = 6
## 강화로 커지는 크기 배율의 상한 (최대 단계에서도 화면을 다 덮지 않게, 띠 두께·입자도).
@export var max_size_mult: float = 1.4
## 켜면 위 단계 값 대신 성장 단계(SkillGrowthData: 기본은 작게, 큰 강화는 크고 화려하게)를 쓴다.
@export var growth: bool = false
## 끄면 성장 단계가 그림 장 수를 늘리지 않는다 (크기·밝기만; 반격 울돌목 한 장, 사용자 12-14 '다').
@export var growth_layers: bool = true
## 모습 3·4단계에서 둘레에 얹는 그림 (영웅마다 안 가·나, SkillStageLook.pick으로 고름 — 비우거나 OFF면 지금 그대로).
@export var stage_look: SkillStageLook
@export_group("먹 그림자 (밝은 바닥에서 금빛이 묻히지 않게)")
## 알파 > 0이면 이 그림의 번개 줄기·그림·띠 밑에 같은 모양 먹 그림자를 깐다 (적 아래, VfxGround).
## 사용자 2026-12-04 숏폼 점수 "광개토 금 효과가 금 모래에 묻힌다" → 광개토 네 기술 (A안).
@export var ink_shadow: Color = Color(0, 0, 0, 0)
## 번개 줄기 그림자 굵기 (줄기 몸 대비 배), 그림·띠 그림자 크기 (그림 대비 배).
@export var ink_shadow_width: float = 1.8
@export var ink_shadow_size: float = 1.12


func has_ink_shadow() -> bool:
	return ink_shadow.a > 0.0


func _growth() -> SkillGrowthData:
	return SkillGrowthData.get_default() if growth else null


func level_of(level: int) -> int:
	if SkillRows.packed(level):  # 두 줄 셈 (SkillRows): 화려함 칸을 예전 값으로
		level = SkillGrowthData.get_default().stage_from[mini(SkillRows.flair_of(level), SkillGrowthData.get_default().stage_from.size() - 1)]
	return clampi(level, 0, max_level)


func size_mult(level: int) -> float:
	var g := _growth()
	if g:
		return g.size_at(level)
	return minf(1.0 + level_size * level_of(level), maxf(max_size_mult, 1.0))


func count_for(level: int) -> int:
	var g := _growth()
	return roundi(count * (g.count_at(level) if g else 1.0 + level_count * level_of(level)))


func layers_for(level: int) -> int:
	var g := _growth()
	if g:
		return decal_layers + (g.layers_at(level) if growth_layers else 0)
	if not growth_layers:
		return decal_layers
	return decal_layers + (1 if level_of(level) >= flourish_level else 0)


func glow_for(level: int) -> float:
	var g := _growth()
	if glow <= 0.0:
		return 0.0
	return glow * (g.glow_at(level) if g else 1.0 + level_glow * level_of(level))


## 밝기 배율 (조각·그림·띠).
func bright_for(level: int) -> float:
	var g := _growth()
	return g.bright_at(level) if g else 1.0 + level_glow * level_of(level)


## 금빛 고리를 두를 단계인지.
func ring_for(level: int) -> bool:
	if not gold_ring:
		return false
	var g := _growth()
	return g.ring_at(level) if g else level_of(level) >= ring_level


## 화면 상한 배율 (33): 상한에 걸리는 판정 맞춤 그림을 줄이는 값 (정예 터짐 0.85).
@export var cap_mult: float = 1.0


## 화면 너비 대비 상한 (성장 단계가 있으면 단계별, 없으면 base).
func screen_cap_for(level: int, base: float) -> float:
	var g := _growth()
	return (g.cap_at(level) if g and base > 0.0 else base) * cap_mult


@export_group("연출 · 조각 등장")
## 0보다 크면 그림을 통째로 내보내지 않고 이만큼의 부채꼴 조각으로 잘라, 시작 방향부터 차례로 휘감아 펼친다
## (조각마다 튀어나왔다 자리 잡음 → 다 모이면 번쩍 → 먹으로 번지며 조각이 흩어짐). 0이면 예전처럼 한 장.
@export var piece_count: int = 0
## 조각이 모두 나타나는 시간(초). 휘감는 기술은 이 시간에 맞춰 적을 차례로 벤다 (SweepOrder).
@export var piece_sweep: float = 0.18
## 조각이 처음 나타날 때 커지는 배율(튀어나옴)과 바깥으로 밀려 나왔다 들어오는 거리(px).
@export var piece_pop: float = 0.3
@export var piece_push: float = 26.0
## 그림 전체가 이만큼(라디안) 감겨 들어오며 멈춘다 (등속 회전 대신 감속).
@export var piece_spin_in: float = 0.9
## 사라질 때 조각이 바깥으로 흩어지는 거리(px).
@export var piece_scatter: float = 40.0
@export var wide_scatter: float = 0.0  ## 넓게 한 장마다 조각이 더 멀리 흩어지는 px (해시계 판이 깨질 때)
@export var wide_scatter_after: float = 0.05  ## 그 몫은 바늘이 다 돌고 이만큼 뒤 (깨지는 한 방과 함께) 한 번에 튄다 (초, SundialSkill.break_after와 같게)
## 다 모인 순간 번쩍임 (더하기 빛 세기, 0이면 없음).
@export var piece_flash: float = 0.9
## 1 = 시계 방향, -1 = 반대.
@export var piece_dir: float = 1.0
## 조각 모양: RADIAL = 부채꼴로 휘감음, SCROLL = 세로 띠가 가운데에서 양옆으로 (두루마리 펼침).
enum PieceMode { RADIAL, SCROLL }
@export var piece_mode: PieceMode = PieceMode.RADIAL

@export_group("연출 · 바늘과 눈금 (해시계)")
## true면 조각과 함께 그림자 바늘이 한 바퀴 돈다 (붓 획 그림).
@export var sweep_hand: bool = false
## 단계 모양 (12-17 '새로', 해시계: 반쪽 판 → 바늘 → 눈금 번쩍): 단계마다 보일 조각 몫 (비면 다), 바늘·눈금 번쩍이 나오는 단계.
@export var piece_share_by_stage: PackedFloat32Array = PackedFloat32Array()
@export var hand_from_stage: int = 0
@export var tick_from_stage: int = 0
@export var hand_color: Color = Color(0.1, 0.08, 0.06, 0.85)
@export var hand_width: float = 34.0
## 바늘 길이 (그림 지름 대비, 축에서 끝까지). 그림 바늘(hand_art)은 이 길이의 15%만큼 축 뒤로 나온다.
@export var hand_length: float = 0.42
## 0보다 크면 바늘이 지날 때마다 테두리 눈금이 하나씩 번쩍인다 (눈금 수).
@export var tick_count: int = 0
@export var tick_color: Color = Color(1.0, 0.85, 0.35)
@export var tick_size: float = 70.0
## 눈금이 번쩍이는 고리의 반지름 (그림 지름 대비: 판의 시각 눈금 자리).
@export var tick_ring: float = 0.4
## 눈금마다 울리는 소리 (SoundBank 종류).
@export var tick_sfx: StringName = &"mat_glyph"

@export_group("연출 · 예고와 자국")
## 0보다 크면 이 시간(초) 동안 기운이 가운데로 모인다 (지연 기술의 예고: 유성·화폭·벽력돌파).
@export var gather_time: float = 0.0
@export var gather_count: int = 10
@export var gather_radius: float = 220.0
@export var gather_color: Color = Color(1, 1, 1, 0.9)
## 0보다 크면 터진 자리 바닥에 먹 자국이 이 시간(초) 남는다 (적·영웅 아래).
@export var ground_time: float = 0.0
@export var ground_size: float = 260.0
@export var ground_color: Color = Color(0.08, 0.08, 0.1, 0.55)

@export_group("연출 · 맞은 자리")
## 0보다 크면 맞은 적마다 베인 자국(초승달 붓 획)이 맞은 방향에 가로로 긋는다 (크기 px).
@export var hit_mark_size: float = 0.0
@export var hit_mark_time: float = 0.22
@export var hit_mark_color: Color = Color(1, 1, 1, 0.95)

@export_group("연출 · 그림 속 움직임")
## 떠 있는 동안 그림 속이 일렁이는 세기 (0~1, 물·불·먹). 0이면 정지 그림.
@export var flicker: float = 0.0
## 사라지는 동안 가운데가 감겨 드는 각도(라디안, 소용돌이 흐름). 0이면 없음. 최대 4.
@export var twist: float = 0.0
## 영웅 색 띠 (그라데이션 맵 + 겹). 비우면 지금 그대로 (적·무대 그림).
@export var ramp: VfxRamp

@export_group("연출 · 판정 크기 맞춤")
## true면 기술이 판정 반경을 알려 줄 때 그림 지름을 판정에 맞춘다 (강화로 판정이 커지면 그림도). 강화 단계의 크기 배율은 쓰지 않는다.
@export var fit_to_hit: bool = true
## 그림 네모 안에서 칠해진 부분의 반지름 비율 (가장자리 투명 여백 제외, tools/art 측정값).
@export var art_fill: float = 0.88
## 고리 그림의 띠 안쪽 끝 uv 반지름 (0~0.5, 0 = 끔). 켜면 판정 끝에 맞춰 키울 때 띠 두께는 keep_band 반경 때 그대로
## (BandFan, SkillContext.impact의 band_radius). 바다용 고리 sea_dragon_ring.png: 알파가 0.46×반 폭부터 → 0.22.
@export var band_inner_uv: float = 0.0
## true면 조각 그림을 늘 띠로만 그려 가운데(band_inner_uv 안쪽)를 비운다 — 키우지 않아도 (광개토 뇌진격 착지 충격파: 몸이 보이게, 사용자 2026-12-08).
@export var band_hollow: bool = false
## band_hollow일 때 비운 가운데를 아예 그리지 않는다 (끄면 안쪽 테에서 한가운데로 옅어지는 부채가 남는다, 40 해시계).
@export var band_open: bool = false
## true면 판정에 맞춘 그림이 처음부터 끝까지 판정 끝에 머문다: 화면 상한·커지기 없이, 금빛 고리도 같은 둘레
## (해룡참: 사용자 7ce32eb "원이 초기에 칼날 길이랑 안 맞는다" — 기본 단계에선 상한에 깎여 판정의 0.86배였다).
@export var fit_exact: bool = false
## fit_exact 그림을 화면 상한에도 깎지 않고 붓 커지기도 안 한다 (판정 끝에 못박음, 딸린 심·잔향도): 깎이면 고리가 통째로 줄어 안전한 안쪽에 그려진다
## (모용희 눈보라 고리: 880이 세로 화면에서 약 494로 줄어 안쪽 260을 덮음, 12-22 메인).
@export var fit_uncapped: bool = false
## 0보다 크면: 도넛 판정(ring_inner > 0) 기술에 쓰일 때만 그림의 이 몫(칠해진 바깥, 반폭 = 1)을 판정 바깥 끝에 못박는다
## (BossElementFx.donut_fit: 상한·커지기 없음, 예고 자리 바닥 자국도 안 깖). 꽉 찬 원에 쓰일 때는 그대로.
@export var donut_out: float = 0.0
## 판정 끝 그림이 화면 상한에 막혀 판정보다 작게 그려질 때: 판정 둘레에 이 작은 그림을 edge_mark_spacing(px)마다 찍어
## 끝을 보인다 (크기 대신 겹; 강화 패 "넓은 진동·위엄" #229 — 금빛 단순 고리는 쓰지 않음). 비면 없음.
@export var edge_mark_vfx: SkillVfxData
@export var edge_mark_spacing: float = 80.0

@export_group("연출 · 움직이는 그림 (프레임 시트)")
## 비어 있지 않으면 decal 대신 이 시트를 프레임으로 재생한다 (docs/skill_vfx_sheets.md 규격). strip_sheet는 띠용.
@export var sheet: Texture2D
@export var strip_sheet: Texture2D
## 시트 칸 수 (가로 × 세로), 쓸 장 수 (0 = 전부), 초당 장 수, 끝나면 처음으로 (false면 마지막 장에 멈춤).
@export var sheet_cols: int = 4
@export var sheet_rows: int = 2
@export var sheet_count: int = 0
@export var sheet_fps: float = 16.0
@export var sheet_loop: bool = false
## 여러 장 효과 (FlipbookCue): 그림 자리에서 칸 넘기는 그림을 함께 건다 (EnemyAttackFx.play).
@export var flip_cue: FlipbookCue


@export_group("연출 · 부품 그림 (층별 슬롯, B안)")
## 층마다 따로 그린 정지 그림 (docs/skill_vfx_sheets.md B안). 비어 있으면 지금처럼 코드·공용 붓 그림을 쓴다.
## 본체 원판은 decal (예: 바늘 없는 해시계 판), 띠는 strip 슬롯을 그대로 쓴다.
## 바늘 (오른쪽을 가리키는 가로 그림, 왼쪽 끝이 돌리는 축). 비면 코드 바늘.
@export var hand_art: Texture2D
## 바닥 자국 (금 간 바닥·물자국·불탄 자국). 비면 공용 먹 웅덩이를 ground_color로 물들여 씀.
@export var ground_art: Texture2D
## 바닥 그림에 곱하는 색 (흰색 = 그대로).
@export var ground_art_tint: Color = Color.WHITE
## 흩어지는 조각 (물보라 덩어리·돌 조각·꽃잎…). 여러 장이면 번갈아. 비면 shape 모양 입자.
@export var part_art: Array[Texture2D] = []
## 켜면 그림이 잡음에 갉히지 않고 알파로 통째 사라진다 (VfxWholeFade 층, 12-22 묵포공 벌 — 작은 생물 그림이 흙 튐 조각으로 쪼개지지 않게). 끄면 지금대로.
@export var whole_fade: bool = false
## 켜면 조각 그림을 color로 물들인다 (흰 붓 그림 한 장을 전장마다 다른 색 먼지로, 걸음 먼지). 끄면 그림 색 그대로.
@export var part_tint: bool = false


## 판정 반경(px)에 맞춘 그림 지름.
func fitted_size(radius: float) -> float:
	return 2.0 * radius / maxf(art_fill, 0.1)


## 정점 색: r = 밝기, g = 일렁임(+색 띠 켬), b = 감김(+색 띠 줄), a = 남은 수명 (VfxRamp.pack, shaders/ink_decal.gdshader).
func ink_color(bright: float, life: float) -> Color:
	var cell := cell_share()
	return VfxRamp.pack(bright, flicker * cell, twist if cell >= 1.0 else 0.0, life, ramp)


## 이 그림이 묶음 그림에서 차지하는 몫 (한 장짜리 그림 = 1). 셰이더의 일렁임·감김은 묶음 전체의 UV로 셈해, 한 칸짜리 그림을 칸 밖으로
## 밀어 칸 테두리에서 곧게 잘랐다 (12-26 청록 고리): 일렁임은 칸 크기만큼 줄이고, 가운데가 묶음 가운데인 감김은 안 쓴다.
func cell_share() -> float:
	var t := (decal if decal else strip) as AtlasTexture
	if t == null or sheet or t.atlas == null:
		return 1.0
	return minf(t.region.size.x / t.atlas.get_width(), t.region.size.y / t.atlas.get_height())


## t초 때 그릴 그림 (시트가 있으면 그 장, 없으면 decal).
func decal_at(t: float) -> Texture2D:
	if sheet:
		return VfxSheets.frame_at(sheet, sheet_cols, sheet_rows, sheet_count, sheet_fps, t, sheet_loop)
	return decal


func strip_at(t: float) -> Texture2D:
	if strip_sheet:
		return VfxSheets.frame_at(strip_sheet, sheet_cols, sheet_rows, sheet_count, sheet_fps, t, sheet_loop)
	return strip


## 그림이 있는지 (정지 그림 또는 시트).
func has_decal() -> bool:
	return decal != null or sheet != null
