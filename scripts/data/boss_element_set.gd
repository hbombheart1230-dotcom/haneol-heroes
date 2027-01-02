class_name BossElementSet
extends Resource
## 대장 한 명(과 그 진영 중장·정예)의 원소 붓 획 (12-20, 사용자 12-18 원소 표). 꼴마다 한 칸, 빈 칸은 예전 그림.
## 원소가 있는 벌에만 쓴다 (12-22 스위치 없앰 — 원소 없는 우두머리는 예전 그림 그대로).

## 원소 이름 (표시·시험용: wind, typhoon, fire …).
@export var element: StringName = &""
## 부채꼴 베기 (CONE): 판정 호를 따라 휘어 쓸리는 획.
@export var cone: ElementStrokeData
## 부채꼴 베기를 그림 없이 엔진이 그리는 불·물결 (12-23, FlowRibbonFx). 있으면 cone 획 대신.
@export var cone_flow: FlowRibbonData
## 가로로 쓰는 띠(EnemyAttackData.swept, 12-24)를 따라 지나가는 엔진 획. 비면 지금 그림 (CommanderBasicFx).
@export var sweep_flow: FlowRibbonData
## 벤 자국 (BladeCutFx, 29): own_cut = 가로·비스듬한 띠와 따라 겨누는 내려베기 띠 모두에 (죽림공 낫 2연). cuts = 이름으로 고른 기술에 {"기술 이름": BladeCutData}, 이름이 같은 다른 꼴이 있으면 "이름#종류"
## (부채꼴도 됨, null을 적으면 그 기술만 뺌). 걸린 기술은 다른 치는 그림 없이 이 획만.
@export var own_cut: BladeCutData
## 비스듬한 띠(band_tilt_deg, 갈라진 줄 포함)를 칠하는 붓 한 획 (33, BossElementFx.sweep): 전에 쓰던 시트의 붓결을 판정 줄 위로. own_cut보다 먼저. 대장 제 원소에만.
@export var band_brush: ElementStrokeData
@export var cuts: Dictionary = {}
## 앞으로 미는 한 획 (30, PushStrokeFx): push_distance가 있는 곧은 띠에. 다른 치는 그림 없이 이 획만 (벤 자국보다 먼저).
@export var push: PushStrokeData
## 세운 것이 땅에서 솟으며 흙이 튐 (30, PlantHit → BossHitFx): spawn_on_strike로 세운 것마다 발치에.
@export var plant: BossHitData
## 둘레 쓸기 (SHOCKWAVE, 12-20 칼바람 쓸기): 둘레를 휘감는 바람 칼날 여러 갈래 (나선, ElementStrokeFx.ring).
@export var ring: ElementStrokeData
## 비우지 않으면 둘레 획은 이 기술에만 (무대 벌을 빌리는 정예·중장의 밀쳐내기에 덧그려지지 않게, 33).
@export var ring_moves: PackedStringArray = PackedStringArray()
## 욕심 떨치기(greed_shrug)만의 둘레 획과 몸 밖으로 쏟아지는 떼 (33). 비면 ring.
@export var shrug: ElementStrokeData
@export var shrug_swarm: OutburstData
## 당기기 (PULL, 12-20 갈고리 당기기): 판정 띠를 따라 꼬여 감기는 바람 줄 (ElementStrokePaths.twist). 갈고리 그림은 그대로.
@export var pull: ElementStrokeData
## 내려찍기 (SLAM, 12-20 군기 꽂기): 꽂은 자리에서 쓸려 나가는 바람 (ElementStrokeFx.ring, 안 → 밖). 깃발 그림은 그대로.
@export var slam: ElementStrokeData
## 돌진 (CHARGE, 12-22 효과 볼륨: 대장 돌진이 영웅 3단계보다 좁고 짧았음): 판정 띠(몸 → aim × length) 안을 몸 쪽 → 끝으로 긋는 획
## (ElementStrokePaths.twist, 흔들림 폭 = 띠 폭 × twist_amp_k라 띠 밖으로 나가지 않음). 지금 그림 위에 더함. null = 예전대로.
@export var charge: ElementStrokeData
## 대장 제 띠 공격 (돌진 칸이 빈 CHARGE·THRUST, 12-22 모양 바꾸기): 몸 → 띠 끝으로 곧게 긋고 꼬리부터 지워지는 붓 한 획 (ElementStrokeFx.band).
## 폭·끝 = 판정 띠. 이 원소를 빌리는 정예·중장에는 안 쓴다 (BossElementFx.own_band). null = 예전대로.
@export var own_band: ElementStrokeData
## 끄면 own_band를 돌진에만 쓴다 (죽림공: 낫 움켜잡기 찌르기는 제 그림이 있음).
@export var own_band_thrust: bool = true
## 돌진이 지나간 길의 한 획 (40): 있으면 꼬인 줄(charge)·길 그림·자국 원 대신 이 획 하나가 띠를 채운다. null = 예전대로.
@export var charge_band: ElementStrokeData
## 붙잡아 던지기(BossGrabView)로 손을 뻗은 띠의 한 획 (39): 맞든 빗나가든 닿은 자리가 보이게. null = 안 그음.
@export var grab_band: ElementStrokeData
## 켜면 own_band를 긋는 기술도 띠 끝의 맞닿음 그림을 함께 그린다 (시마즈: 칼 획 끝에 불, 37). 끄면 획만.
@export var own_band_tip: bool = false
## 길을 따라 나는 효과 (RoadFx, 30): {공격 종류 (EnemyAttackData.Kind): RoadFxData}. 있으면 그 종류의 치는 그림은 이것만. 빌려 쓰는 정예·중장은 예전대로.
@export var roads: Dictionary = {}
## 둘레 쓸기와 같이 그릴 그림 (없으면 획만).
@export var ring_art: SkillVfxData
## 부채꼴 베기의 덩어리 그림 (12-20 메인 C): '지금' 그림을 바람으로 바꾼 판 — 획과 같이 그림. null = 획만.
@export var cone_art: SkillVfxData
## 내려찍기 그림 (12-21 모용희 내려 베기): 그 기술에 지금 그림(STRIKE 칸)이 없을 때만 원소 획과 같이 그림. 있으면 art_swap으로. null = 획만.
@export var slam_art: SkillVfxData
## 대장 공격 뒤 바닥 자국 그림 (12-20 사용자: 와키 판 불씨 자국 → 회청빛 바람 먼지). null = 벌의 mark_art 그대로.
@export var mark_art: Texture2D
## 바닥 자국 그림에 곱하는 색 (12-28 한산). 흰색 = 그림 색 그대로.
@export var mark_tint: Color = Color.WHITE
## 켜면 이 무대의 중장·정예 베기는 무기 자국(매끈한 초승달) 대신 원소 획으로 (12-28 한산: 순신 칼과 닮아서).
@export var own_cone: bool = false
## 끄면 부채꼴 공격 뒤엔 예고 자리 자국을 안 깐다 (와키 부채 칼바람 12-22: 바람 한 획만, 다음 예고 위에 소용돌이가 남지 않게).
@export var mark_cone: bool = true
## 예고 기운 (12-20, 모든 기술의 예고 시작): 몸으로 모여드는 바람 줄 (ElementStrokeFx.ring, ring_span 밖 → 안). null = 벌의 예고 그림.
@export var gather: ElementStrokeData
## 예고 기운 고리 (밖, 안) px — 몸 배율(size_k)을 곱한다.
@export var gather_r := Vector2(190.0, 45.0)
## 모여드는 가운데를 몸 발밑에서 위로 이만큼(px, size_k 곱) 올린다 (와키 12-22: 치켜든 부채로 모임, 바닥 예고와 안 겹침). 0 = 지금대로.
@export var gather_lift: float = 0.0
## 켜면 모여드는 줄이 예고 끝까지 하나씩 이어 나온다 (와키 12-22). 끄면 예고 처음에 한꺼번에 (지금대로).
@export var gather_through: bool = false
## 그림은 그대로 (사용자 12-21 '그림은 그대로 두고 효과만 사임당식'): 원소 획(gather·cone·ring)이 지금 그림을 빼지 않고 그 위에 더해지며,
## art_swap의 결만 옮기는 본(그림 없음)은 예고 그림에도 쓴다. false = 와키·구루시마처럼 획이 그림을 갈아 끼움.
@export var keep_art := false
@export_group("제 힘으로 움직이는 것 (12-23 사용자 '그림이 아닌 그래픽으로')")
## 있으면 대장의 예고 기운을 안 긋고, 솟기·뛰기 예고에만 벌 한 줄기가 난다 (BeeStream). 이 원소를 빌리는 정예·중장은 예전대로.
@export var stream: BeeStreamData
## 켜면 대장은 예고 때 몸 둘레의 원소 획을 안 긋는다 (오이당 30: 거인이라 초록 끈이 몸에서 멀리 떠 예고 테와 겹쳤다). 예고는 몸동작과 빨강 테. 이 원소를 빌리는 정예·중장은 예전대로.
@export var quiet_windup: bool = false
@export_group("그래픽 터짐 (12-23)")
## 기술(move_name, 비었으면 resource_name) → FlowBurstData: 이 기술은 맞닿음 그림·원소 획·바닥 자국 대신 엔진이 그리는 터짐만.
@export var bursts: Dictionary = {}
## 기술 → PowderJarData: 예고 동안 심지가 타는 옹기를 던지고, 치는 순간 그것이 깨지며 터진다 (PowderJarFx, 30 소다).
@export var jars: Dictionary = {}
## 이 도약 기술은 지나온 길 한 획(LeapTrail)과 내려찍은 자리의 얼음 송곳(IceSpikes)만 (12-23 이만주, 바위 화환 그림 대신).
@export var spike_leaps: PackedStringArray = PackedStringArray()
@export_group("덜어 내기 (12-23 사용자 '허접한 건 과감히 잘라')")
## 원소 획을 안 긋는 기술 (move_name, 비었으면 resource_name): 제 그림이 이미 맞는 자리를 보여 주는데 그 위에 겹치던 획.
@export var no_stroke: PackedStringArray = PackedStringArray()
## 칠 때 손에서 맞는 자리까지 쇠사슬이 스치고 거두는 기술 (ChainLashFx, 와키 사슬 끝 베기 29).
@export var lash_moves: PackedStringArray = PackedStringArray()
## 잔향(BossFxFrame echo_at에 한 번 더 나오는 같은 그림)을 뺄 기술.
@export var no_echo: PackedStringArray = PackedStringArray()
## 끄면 당기기 뒤 길을 따라 같은 자국을 찍지 않는다.
@export var pull_marks: bool = true
## 지금 그림 손질 (ArtTrim): 판정 밖 옅게, 고운 가루로 사라짐, 같은 그림 한 장만. null = 그대로.
@export var trim: ArtTrimData
@export_group("그림 갈아 끼우기 (12-20 구루시마: 물결 → 바람)")
## 지금 그림의 몸 그림(decal·strip, 아틀라스면 그 바탕 그림) → 원소 본: 본의 그림·결(paint_*)·돌기·빛 색만 옮기고
## 크기·시간은 원래 그림 그대로. 값이 null이면 그 그림을 뺀다 (원소 획만). 예고 그림엔 쓰지 않는다.
@export var art_swap: Dictionary = {}
## 갈아 끼운 새 그림은 제 색 그대로 (12-21 적장 새 그림: 원소 색을 그림에 그려 넣음) — 원래 그림의 띠(ramp)와 벌 틀 띠(frame_ramp)로 다시 칠하지 않는다.
@export var art_own_colour := false
## 갈아 끼운 새 그림을 이 띠로 다시 칠한다 (12-28 한산: 휜 바람 그림은 그대로, 색만 마른 모래). 비면 예전 그대로.
@export var art_ramp: VfxRamp
## 갈아 끼운 새 그림은 본의 겹 수·먹 그림자·조각 수(decal_layers·ink_shadow·ink_shadow_size·piece_count)로 (12-21 오이당 착지: 원래 decal_layers 0이라
## 새 그림이 먹 그림자로만 그려져 검게 보임). false = 원래 그림 값 그대로 (기존 세트 영향 없음).
@export var art_layers := false
## 갈아 끼운 그림 크기·머무는 시간 배율 (12-22 효과 볼륨: 와키·구루시마 갈고리·뱃칼이 영웅 3단계의 30%): art_swap과 같은 열쇠 → 배율.
## 크기 = decal_size·strip_width (판정 맞춤 그림은 art_fill ÷ 배율), 시간 = decal_time·strip_time. 열쇠가 없으면 1.0 (다른 세트 그대로).
@export var art_size_mul: Dictionary = {}
@export var art_life_mul: Dictionary = {}

## true면 도넛 기술(ring_inner > 0)에 예고 자리 바닥 자국을 안 깐다 — 가운데(안전한 곳)를 덮었다 (모용희 눈보라 고리, 12-22 메인).
@export var donut_clear: bool = false

## 부채꼴 채우기 (12-20 와키 3연 베기, BossFanFill): 지금 그림 초승달이 판정 부채 가운데 줄만 채워 옆이 안전해 보였다 — 같은 초승달을
## 부채 반각의 이 몫(+ 쪽 · - 쪽 둘 다)만큼 돌려 옆 칸도 채운다. 비면 안 함 (영웅 FAN_SIZE_K는 그대로).
@export var fan_fill: PackedFloat32Array = PackedFloat32Array()
## 어려움·지옥(4단계 급)만 더하는 몫 (크기가 아니라 무게: 판정 안 빈 곳을 한 겹 더).
@export var fan_fill_hard: PackedFloat32Array = PackedFloat32Array()
## 옆 초승달 크기 (본 초승달 대비).
@export var fan_fill_size: float = 0.85
## 옆 초승달은 돌리지 않고 거의 나란히 (X로 엇갈리지 않게, 12-20 메인): 방향은 그 자리 각의 이 몫만 기울고, 가운데 자리는 이 배율만큼 더 바깥(부채 호 쪽).
@export var fan_fill_tilt: float = 0.25
@export var fan_fill_reach: float = 1.5
## 친 뒤 남는 먹 자국 한 겹 (4단계 급만, 판정 부채 안 가운데): 큰 그림 반지름 = 부채 반지름 × 0.5, 시차는 stack.delays. 비면 없음.
@export var fan_late: VfxStackData
## 친 뒤 남는 바닥 자국 (12-22 효과 볼륨, 모든 모양·모든 단계): 내려찍기 = 떨어진 자리, 둘레 = 몸, 부채꼴 = 부채 가운데. 시차는 stack.delays.
## fan_late는 부채꼴·4단계 급만 — 이쪽은 그림 갈아 끼움(keep_art 아님)·내려찍기에도 씀. 비면 없음.
@export var late: VfxStackData
## late 그림 반지름 = 판정 반지름 × 이 값 (stack.sizes가 또 곱함). 부채꼴은 0.5 안팎.
@export var late_k: float = 1.0
## 부채꼴만 따로 (12-22 시마즈·갈로한): 부채 가운데(반지름 × FAN_CENTER_K) 원이 몸 뒤로 넘지 않게 작게. 0 = late_k 그대로.
@export var late_cone_k: float = 0.0
## 부채꼴 뒤에만 다른 자국 (12-23 덩어리 손질): 빈 VfxStackData = 부채꼴 뒤엔 안 깖. null = late 그대로.
@export var late_cone: VfxStackData
## late를 깔 기술 (move_name, 12-22 죽림공 대숲 낫질만). 비면 모든 기술.
@export var late_moves: PackedStringArray = PackedStringArray()
## 광폭 둘레 원소 그림 (12-22 사용자 '가', FrenzyElementData): 몸 둘레·외침 획·퍼지는 고리. 비면 예전 먹 그림.
@export var frenzy: FrenzyElementData
## 광폭 외침 고리 색 (FrenzyRing, 12-23 사용자 "광폭 고리 원소색은?"): 원소색이 몸이고 먹은 가는 테만. 알파 0 = 예전 먹 고리.
@export var frenzy_ring: Color = Color(0, 0, 0, 0)
## 광폭 전은 차분하게 (12-22 사용자 '광폭 전에는 깔끔하게'): 광폭·필살이 아니면 예고 때 몸 둘레에 도는 기운만 뺀다.
## 맞는 순간의 획·바닥 자국은 늘 다 나온다 (12-23: 다 뺐더니 돌진 길이 비어 보였다 — 23에서 사용자가 "제일 자연스럽다"고 한 획).
@export var calm_before_frenzy := false


@export_group("정예·중장 공용 기술 그림 (12-22, 무대 원소 빌리기)")
## 무대 원소를 빌리는 정예·중장의 공용 기술 그림(MoveVfxTable) 색 띠. 비면 군대 색(EnemyFxSet.move_ramp) 그대로.
@export var move_ramp: VfxRamp
## 서랍 번호가 없는 나머지 군대 그림(찌르기·돌진 끝 터짐 등)도 move_ramp로 물들임 (BorrowedMoveLook.rest). 끔 = 예전 잿빛 그대로.
@export var tint_rest := false
## 띠 표시(통나무·불화살 한 줄 …)의 획 색 (33): 이 무대 원소를 빌리는 정예·중장은 군대 붓 그림에 이 조각의 몸·테·결 색만 입힌다. 비면 군대 색.
@export var band: BandPieceData
## 판정이 있는 치는 그림을 판정 크기로 (12-27): 세기 배율·붓 커지기·몸 아래 착지 배율을 크기에 안 쓰고 겹·빛에만 쓴다 —
## 다 퍼진 그림이 예고 원 밖 영웅을 덮지 않게 (BorrowedMoveLook.snug). 끔 = 예전 크기.
@export var snug := false
## snug일 때 찌르기·돌진 끝 터짐(판정 없음)의 반지름 = 띠 폭 × 이 값.
@export var tip_k := 0.9
## 그 끝 터짐이 남는 시간 배율: 작은 터짐이 오래 서 있으면 바닥에 난 풀처럼 보인다 (명량 초록).
@export var tip_time := 0.55
## 창 찌르기 끝 터짐을 찌른 쪽으로 이만큼 길쭉하게 (33): 둥근 꽃이 아니라 꿰뚫고 나간 자국으로. 1 = 둥글게.
@export var thrust_long := 1.0
## 끝 터짐과 함께 터지는 것 (33): 몸은 맞는 폭 그대로 두고, 밖으로는 가는 조각과 금만 튀었다 바로 사라진다 ('여기까지 맞는다'로 읽히지 않게).
@export var tip_hits: Array[BossHitData] = []
## 그 크기 (끝 터짐 반지름의 배, tip_hits와 같은 차례, 모자라면 1).
@export var tip_hit_k := PackedFloat32Array()
## 기술 그림 시간 배율: 서랍 번호(move_tag) → 배율 (없는 번호는 1). 넘치는 기술을 줄인다 — 틀이 세운 본 그림·잔향·바닥 먹의 시간·시차,
## 크기·판정·예고 그대로 (BorrowedMoveLook.timed).
@export var move_time: Dictionary = {}
## 이 전장 졸병의 내려찍기가 튀기는 것 (34, GroundHitFx.troop): 바닥 종류(누런 흙·널) 색이 전장 원소와 어긋나는 곳만. 비면 바닥 종류 그대로.
@export var troop_floor: GroundHitKind
## 이 원소를 입은 정예·중장이 친 순간의 붓 호 색 (36, TroopHitFx): 이미 쓰는 색표와 그 칸 이름 (core·body·deep). 비면 예전 크림빛.
@export var hit_tone: FlowPaletteData
@export var hit_shade: StringName = &"body"
## 그 호의 앞날(나아가는 끝)만 이 칸 색으로 (37, 만주: 바닥과 같은 갈색이라 그림자로 읽혔다). 비면 한 톤.
@export var hit_edge: StringName = &""
## 그 호의 진하기 (37, 만주: 비치면 노란 바닥이 배어 올리브색 그림자가 됐다). 0 = 공용 (TroopHitData.arc_color 알파).
@export var hit_alpha: float = 0.0
## 졸병이 친 순간의 붓 호도 이 색으로 (39, 한산 은빛). 끄면 졸병은 공용 크림빛.
@export var hit_small: bool = false
## 정예·중장의 그 호를 공용 그림 대신 이 획으로 몸 아래에 긋는다 (39 한산, HitArcFx: 크기·길은 공용 호와 같다). 비면 공용 그림.
@export var hit_stroke: ElementStrokeData
## 이 무대 정예·중장의 제 붓 획 (35, EliteBrush): 베기·밀쳐내기·돌진·일섬. 비면 예전 그림.
@export var elite: EliteBrushData


func move_time_k(tag: StringName) -> float:
	return float(move_time.get(tag, move_time.get(String(tag), 1.0)))


## 기술 이름 → 올가미 (LassoSnareData, 30 갈로한 올가미 낚기): 예고에 돌리고 치는 순간 조인다. 그 기술의 다른 치는 그림은 안 나온다.
@export var snares: Dictionary = {}
## 기술 이름 → 입 자리 (발에서 px): 입에서 나온 혀 하나로 당긴다 (39 오이당 긴 혀, TongueLashFx). 그 기술의 다른 치는 그림은 안 나온다.
@export var tongues: Dictionary = {}


## 이 기술의 벤 자국 (없으면 null).
func cut_for(move: String, d: EnemyAttackData) -> BladeCutData:
	for key: String in ["%s#%d" % [move, d.kind], move]:
		if cuts.has(key):
			return cuts[key]
	return own_cut if d.swept() or (d.kind == EnemyAttackData.Kind.THRUST and d.track != null) else null


## 이 꼴의 휘두름 획 (없으면 null = 예전 그림).
func strike_for(kind: int) -> ElementStrokeData:
	if kind == EnemyAttackData.Kind.CONE:
		return cone
	if kind == EnemyAttackData.Kind.SHOCKWAVE:
		return ring
	if kind == EnemyAttackData.Kind.PULL:
		return pull
	if kind == EnemyAttackData.Kind.SLAM:
		return slam
	if kind == EnemyAttackData.Kind.CHARGE:
		return charge
	return null



var _swapped := {}  # 원래 그림 → 갈아 끼운 사본 (붙잡아 두니 id가 다시 쓰일 일 없음)


## 원래 그림 v를 원소 그림으로 (art_swap에 없으면 v 그대로, 값이 null이면 null).
const KEEP_SIZE := &"keep_size"
const OWN_COLOUR := &"own_colour"
const GRAIN := ["paint_sweep", "paint_from", "paint_out", "paint_spiral", "whole_fade"]  # whole_fade 12-22: 원소 본이 통째 사라짐이면 갈아 끼운 그림도
const ART := ["decal", "strip", "decal_spin", "glow_color", "glow"]
const ART_LAYERS := ["decal_layers", "ink_shadow", "ink_shadow_size", "piece_count"]  # art_layers일 때만 (piece_count 12-21 죽림공 낫 고리: 원래 6조각으로 흩어져 새 고리가 끊겼다 다시 굵어짐)
## 본에 기본값과 다르게 적었을 때만 옮기는 칸 (12-22 효과 볼륨): 오래 남기기·겹. 안 적으면 원래 그림 것 (크기·시간은 원래대로).
const ART_IF_SET := ["decal_time", "decal_layers"]
static var _plain := SkillVfxData.new()


func swap_art(v: SkillVfxData) -> SkillVfxData:
	if v == null or art_swap.is_empty():
		return v
	if _swapped.has(v):
		return _swapped[v]
	var out := v
	var key: Variant = _key(v)
	if key != null and art_swap.has(key):
		var to: SkillVfxData = art_swap[key]
		if to == null:
			_swapped[v] = null
			return null
		out = v.duplicate() as SkillVfxData
		# 본에 그림이 없으면 '그림은 그대로, 나타남만' (사용자 12-21): 결만 옮긴다.
		var keep := to.decal == null and to.strip == null
		for f in GRAIN if keep else GRAIN + ART:
			out.set(f, to.get(f))
		if not keep and art_layers:
			for f in ART_LAYERS:
				out.set(f, to.get(f))
		for f in ART_IF_SET:  # 그림 없는 본(keep)도: 적었으면 오래 남기기·겹을 더함
			if to.get(f) != _plain.get(f):
				out.set(f, to.get(f))
		if not keep:  # 12-22 효과 볼륨 배율 (art_size_mul·art_life_mul)
			var k: float = art_size_mul.get(key, 1.0)
			var l: float = art_life_mul.get(key, 1.0)
			out.decal_size *= k
			out.strip_width *= k
			out.art_fill /= k  # 판정 맞춤 그림(표시 터짐·내려찍기)은 크기 = 판정 반지름 ÷ art_fill이라 decal_size가 안 닿음 (12-22 화포 1.4배가 그대로였음)
			out.decal_time *= l
			out.strip_time *= l
		if keep:
			out.set_meta(KEEP_SIZE, true)  # 크기도 원래대로 (붓 커지기 안 씀)
		elif art_ramp:
			out.ramp = art_ramp
		elif art_own_colour:
			out.ramp = null
			out.set_meta(OWN_COLOUR, true)  # 틀 띠도 안 씀 (BossFxFrame.staged)
	var st := _swap_stack(out.stack) if out.stack else null
	if st != out.stack:  # 겹(메아리 등)의 옛 그림도 갈아 끼움
		if out == v:
			out = v.duplicate() as SkillVfxData
		out.stack = st
	_swapped[v] = out
	return out


func _swap_stack(s: VfxStackData) -> VfxStackData:
	var layers: Array[SkillVfxData] = []
	var changed := false
	for l in s.layers:
		var n := swap_art(l)
		changed = changed or n != l
		if n:
			layers.append(n)
	if not changed:
		return s
	var s2 := s.duplicate() as VfxStackData
	s2.layers = layers
	return s2


## 찾는 열쇠: 그림 텍스처. 아틀라스 조각이면 "<바탕 그림 경로>@x,y"(조각 자리, 12-21 시마즈 — 한 아틀라스에 결이 다른 조각들) → 없으면 바탕 그림.
func _key(v: SkillVfxData) -> Variant:
	var t: Texture2D = v.decal if v.decal else v.strip
	if not t is AtlasTexture:
		return t
	var at := t as AtlasTexture
	var cut := "%s@%d,%d" % [at.atlas.resource_path, int(at.region.position.x), int(at.region.position.y)]
	return cut if art_swap.has(cut) else at.atlas
