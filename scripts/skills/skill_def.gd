class_name SkillDef
extends Resource
## 기술 하나의 데이터 + 발동 로직 (영웅별 기술은 이 클래스를 상속).
## 수치는 .tres에서 조정한다. 런타임 상태(쿨타임 등)는 여기 두지 않는다 (공유 리소스).
## 싸우는 중 글자를 띄우는 기술은 `func warm_texts(im: ImpactFeelData) -> Array`([글꼴, 글, px, 테두리 px] 목록)를 두면
## 판 시작 예열(TextWarm.skill_texts)이 모아 미리 그린다 (첫 사용 때 글자판 새로 만들기 멈칫 없게). 이 모양을 지킬 것.

@export var id: StringName = &""
@export var display_name: String = ""
@export var cooldown: float = 4.0
## 스킬 버튼에 표시할 색.
@export var color: Color = Color(0.2, 0.5, 0.9)
## 전투 이펙트 색 (버튼 색과 별개).
@export var fx_color: Color = Color(0.4, 0.8, 1.0)
## 스킬 아이콘 (없으면 색 원으로 표시).
@export var icon: Texture2D
## 발동 소리 (SoundBank 종류). 비우면 칸에 따라 기본 (베기·반격).
@export var sfx: StringName = &""
## 기술 성질 (무대 장치 반응: 만주 들불은 thunder·meteor가 붙이고 water가 끈다). 비우면 반응 없음.
@export var element: StringName = &""
## 기술 꼴 태그 (적이 읽는 성장 맞서기 계기, noryang_mid_moves.md): "line" = 내닫은 길을 따라 치는 줄 기술 (그림자 닌자가
## 그 길에 띠를 깐다, HeroLine), "linger" = 남는 영역(DamageZone)을 남기는 기술 (무쇠 무사가 그 위에서 발 구른다).
## 새 영웅·기술은 태그만 달면 노량 중간 셋이 알아본다.
@export var counter_tags: PackedStringArray = PackedStringArray()
## 이 기술이 지나가는 쪽 (HitBlow: 1 = 왼쪽 → 오른쪽, -1 = 반대, 0 = 곧게 바깥으로, 2 = 위에서 내려침). 타마다·겨눔마다 달라지는 기술은 ctx.blow_*로 덮는다.
@export_range(-1, 2) var blow: int = 0
@export_group("시전 동작")
## 영웅 시트의 시전 동작 이름 (비거나 시트에 없으면 연타 1타 "attack"). 피해는 지금처럼 누르는 순간 나가므로,
## 동작은 맞닿는 칸(시트 strike_frames) cast_lead초 앞에서 시작해 칼이 닿는 그림이 피해와 거의 같이 보인다.
@export var cast_anim: StringName = &""
## 맞닿는 칸 앞에서 보여 줄 시간(초). 음수면 첫 칸부터 (휘감는 기술: 도는 동안이 곧 베기).
@export var cast_lead: float = 0.06
## 재생 속도 배율.
@export var cast_speed: float = 1.0
## 시전 동작 동안 영웅을 기술 그림(FxLayer) 위에 그린다 (CombatFeelData.cast_over_fx_z): 몸을 덮는 큰 고리·물보라 기술.
## 사용자 7ce32eb "4타 모션이 너무 약하다" — 해룡참 물결 고리·물보라가 0.35초 동안 순신을 가렸다.
@export var hero_over_fx: bool = false
## false면 기술 반경에 맞춰 긋던 단색 고리(FxLayer.add_ring: 범위를 재는 듯한 원·흰 테)를 그리지 않는다.
## 사용자 9e19cfb "해룡참·사임당 고리 빼 줘, 범위 재는 그림 있나 봐 봐" → 네 영웅 기술 모두 false. 예고 고리(유성 떨어질 자리)는 따로 둔다.
@export var range_rings: bool = true
## 맞은 적 한 타 충격 줄기 (HitImpactLayer.Style + 1, 0 = 영웅 것 HeroData.impact_style, 6 = 없음: 먹 방울만).
## 광개토 뇌진격 '지진'은 없음: 맞은 자리 심·빛 번짐이 무리에서 겹쳐 흰 원판·금 번개로 읽혔다 — 갈라짐·흙이 맞음을 맡는다 (사용자 20.13 '가', 12-18).
@export_enum("hero", "ink", "water", "thunder", "gold", "petal", "none") var hit_style: int = 0
## 맞은 적 충격 색 (알파 0 = 영웅 휘두름 색). 지진은 흙빛 — 금빛 심이 무리에서 겹쳐 흰·금 원판이 되지 않게.
@export var hit_color: Color = Color(0, 0, 0, 0)
## 충전 기술만: 모으는 동안 시전 동작 첫 칸(모으는 자세)을 붙잡는다 (서 있을 때).
@export var charge_pose: bool = true
## 영웅 몸이 직접 치는 모습 (그림만, BodyMotion): 몸 돌려 베기·순간이동 벰. 비면 cast_anim 그대로 (사용자 2026-12-08).
@export var body_motion: BodyMotionData
@export_group("조준 보정")
## 방향 기술만: 바라보는 방향 ± 이 각도의 절반 안에 적이 있으면 그쪽으로 (0이면 끔). 사거리(px),
## 부채꼴 안에 없을 때 가장 가까운 적 쪽으로 돌릴지.
@export var aim_assist_deg: float = 0.0
@export var aim_assist_range: float = 600.0
@export var aim_fallback_nearest: bool = false
## 충전 기술만: 모으는 동안 이동 손가락(조이스틱)으로 잡은 방향으로 곧게 (조준 보정·유도 없음, ChargeAim).
## 방향을 안 잡으면 모으기 시작할 때 바라보던 방향.
@export var charge_aim: bool = false
## charge_aim과 함께: 끌지 않으면 예전 자동 (조준 보정·주변 자동·영웅 자리), 끌면 그 방향·자리가 중심 (낙뢰·성좌진·화폭).
@export var charge_aim_auto: bool = false
## 충전 기술만: 모은 시간 비례 곡선·마디 (ChargeScaling, 공통). 기술이 자기 최소·최대 값을 이 곡선으로 잇는다.
@export var charge_scaling: ChargeScaling
@export_group("이펙트")
## 발동 순간 영웅 자리에서 (바라보는 방향으로) 터지는 이펙트.
@export var vfx_cast: SkillVfxData
## 적이 맞을 때마다 그 자리에서 터지는 이펙트.
@export var vfx_hit: SkillVfxData
## 한 시전에 적 하나당 맞음 그림(vfx_hit·먹 튀김·고리 ImpactExtras) 한 번만 (12-18 순신 '패 효과 정리': 겹물결·연파·이어 베기가 다시 칠 때 터짐·고리를 더 붙이지 않게).
@export var hit_vfx_once: bool = false
## 기술이 내리꽂히는 자리(범위 중심·벼락·별똥별)에서 터지는 이펙트. 번개 줄기 설정도 여기.
@export var vfx_impact: SkillVfxData
## 끄면 내리꽂히는 자리의 터짐 그림(vfx_impact 입자·겹·가장자리 자국)만 뺀다 — 띠(vfx_impact.strip)·무대 장치·진동·소리는 그대로
## (12-18 사용자 '칼질 우선': 순신 물 장식 지움).
@export var impact_art: bool = true
## 강화 단계 (이번 판 성장으로 오른다: 보통 +1, 큰 변형 +UpgradeDef.vfx_level_gain). 클수록 이펙트가 크고 화려하다.
@export var vfx_level: int = 0
## 짜인 연출 (안 D 12-15, 영웅·기술 공통 틀): 박자별 작은 붓 그림 + 맞은 적마다 몸 위 0.1초 먹 호 + 바닥 잔상 (FxBeatSeq).
## 비면 없음 (그림만, 판정 그대로). 기술은 play_beats 한 줄로 튼다.
@export var fx_beats: FxBeatSeq
## 켜면 강화 단계(SkillGrowthData)에 따라 판정·그림이 같이 커진다 (기본은 작게, 큰 강화/만렙은 크고 화려하게).
@export var growth: bool = false
## 비어 있지 않으면 이 기술의 '판정' 크기 배율을 단계마다 이 값으로 (SkillGrowthData.size 대신, 12-23 해룡참: 범위만 눌러 화면을 다 쓸지 않게).
## 그림 크기(size_mult)는 그대로. 기술이 그림을 판정 끝에 맞춰 그리면 보이는 끝 = 맞는 끝이다.
@export var growth_size: PackedFloat32Array = PackedFloat32Array()
## 폭(width)만 따로 크는 곡선 (넓게 0~4장, 비면 growth_size): 보통 · 어려움과 그 위. 끝 장이 정한 폭에 닿고 길이는 그대로 (파도격 굵기 끝 74·80, 32).
@export var width_growth: PackedFloat32Array = PackedFloat32Array()
@export var width_growth_hard: PackedFloat32Array = PackedFloat32Array()
## 무엇이 붙어도 폭은 여기까지 (보통, 어려움과 그 위. 0이면 끝 없음).
@export var width_max: Vector2 = Vector2.ZERO
## 이 기술이 닿는 둥근 끝 (px, 12-26 사용자 "범위만 그 정도로": 정복자·해시계·매화·화폭). 0 = 모든 기술의 끝 340 (StrongestFoe.PICK) 그대로.
## 상한(SkillGrowthData.free_cap)과 고르기(StrongestFoe.fair에 reach_end()를 준다)가 함께 읽는다. 변형과 짝패도 같은 끝을 쓴다.
## 340보다 크면 맞는 순간 화면 안의 적만 맞는다 (SkillContext.hit). 좁은 부채(곧은 기술)는 긴 것의 끝 그대로.
@export var range_end: float = 0.0
## 먼 데 닿는 기술인가 (12-27): 끝(range_end)을 따로 안 정했어도 길이나 겨눈 자리 때문에 화면 밖까지 닿는 것 (파도격 600px, 겨눈 적 자리에 놓이는 세종의 넷).
## 켜면 맞는 순간 화면 안의 적만 맞는다. range_end가 340보다 크면 켠 것과 같다.
@export var far_reaching: bool = false
## 넓게 장 수(0~4)마다 맞는 몫: 범위를 줄인 만큼 덜 걸리는 피해를 한 번 쓴 전체로 채운다 (12-26, 그 기술이 까는 지대와 변형까지 함께 곱해 잰 값). 비면 그대로. 졸병에게만: 앞의 대장은 크기와 상관없이 다 맞아, 대장까지 채우면 채움이 끝나는 장에서 약해진다 (12-26 실측).
@export var soldier_fill: PackedFloat32Array = PackedFloat32Array()
## 두 줄이 다 찼지만 변형을 고르기 전에만 soldier_fill 대신 쓰는 몫 (12-28: 마지막 장이 약하게 하지 않게). wait_until 값이 0보다 크면 변형을 고른 것. 비면 안 쓴다.
@export var wait_fill: PackedFloat32Array = PackedFloat32Array()
@export var wait_until: StringName = &""
## 4단계 '하나 더' (사용자 2026-12-07, 3→4단계 크기 ×1.12만으로는 안 느껴짐): 맨 위 단계면 이 칸들에 top_plus를 더한다
## (SkillGrowthData.scaled_def — int 칸은 +top_plus, PackedInt32Array는 끝 칸 +top_plus, String은 top_plus_text를 덧붙임).
## 한 번 치는 피해 숫자는 그대로 (개수만).
@export var top_plus_props: PackedStringArray = PackedStringArray()
@export var top_plus: int = 1
@export var top_plus_text: String = ""
@export_group("연출 · 컷인과 소리 층")
## true면 발동할 때 먹 띠 + 영웅 그림 + 기술 이름 컷인 (큰 기술: 반격 계열). 간격 상한은 SkillStageFeel.
@export var cutin: bool = false
## 발동 순간 더 겹쳐 울리는 소리 (국악기 등, SoundBank 종류).
@export var sfx_layers: Array[StringName] = []
## 내리꽂히는 순간(SkillContext.impact) 울리는 소리.
@export var impact_sfx: StringName = &""
## 큰 연출이 열리는 성장 단계 (0 = 처음부터, 사용자 12-15 '가', SkillFxGate). 판정·수치와 무관.
## 컷인은 cutin_from_stage부터, sfx_layers 칸마다 sfx_layer_stages 같은 칸부터 (모자라면 0),
## impact_sfx는 impact_sfx_from_stage부터 (그 전엔 impact_sfx_early, 비면 없음).
@export var cutin_from_stage: int = 0
@export var sfx_layer_stages: PackedInt32Array = PackedInt32Array()
@export var impact_sfx_from_stage: int = 0
@export var impact_sfx_early: StringName = &""
## 이 기술이 적을 맞힐 때마다 더 겹치는 소리 (영웅 공통 재질음 위에).
@export var hit_layer_sfx: StringName = &""
## 계속 치는 기술(도는 글자·장판)의 발동 첫 닿음에 한 번 끊어 치는 명중 진동 (세종 정음진 4타; 사임당은 물 때마다 impact 진동이 따로 있어 끔).
@export var first_tick_buzz: bool = false
@export_group("흔들림 한 번 (12-22 사용자 '3타 뇌진격 흔들림이 계속 크게')")
## 0보다 크면 이 기술의 화면 흔들림·밀침(발동·칼 박힘·맞은 적마다·박자마다)을 모두 빼고, 땅에 닿는 순간 한 번만 이 trauma까지 흔든다
## (더하지 않음: 이미 그만큼 흔들리는 중이면 그대로). 멈칫·소리·진동은 그대로. 기술이 닿는 순간 shake_land()를 부른다. 0 = 지금 그대로.
@export_range(0.0, 1.0) var shake_once: float = 0.0
## 켜면 흔들리는 순간 = 이 발동이 처음 적에 닿을 때 (FinisherBite; 순신 해룡참·사임당 풀벌레). 끄면 기술이 직접 shake_land() (광개토 뇌진격).
@export var shake_on_contact: bool = false


## 마무리 칼 박힘 (FinisherBite: 화면 멈칫·북·진동 한 번)을 첫 닿음이 아니라 박자의 마지막 타에 (쿵-쾅의 쾅, 광개토 뇌진격 시안 B 12-24).
@export var bite_last_beat: bool = false


## 넓게 장 수의 몫까지 셈한 피해 (SkillContext.hit이 한 번).
func filled(dmg: int, en: Enemy) -> int:
	if dmg <= 0 or soldier_fill.is_empty() or StrongestFoe.rank(en) != 0:
		return dmg
	var fill := wait_fill if _form_waits() else soldier_fill
	return maxi(roundi(dmg * fill[mini(SkillGrowthData.get_default().wide_cards(vfx_level), fill.size() - 1)]), 1)


func _form_waits() -> bool:
	return not wait_fill.is_empty() and float(get(wait_until)) <= 0.0 and mini(SkillRows.wide_of(vfx_level), SkillRows.many_of(vfx_level)) >= SkillRows.full()


## 이 기술과 그 변형·짝패가 고르고 칠 수 있는 끝 (px).
func reach_end() -> float:
	return range_end if range_end > 0.0 else StrongestFoe.PICK


## 먼 데 닿는 기술인가: 화면 밖의 적은 안 맞는다.
func only_seen() -> bool:
	return far_reaching or range_end > StrongestFoe.PICK


## 손가락으로 끌어 닿을 거리까지 고르는 기술인가 (세종 성좌진).
func steers_reach() -> bool:
	return false


## 넓게 패로 맞는 자리가 넓어진 배수 (같은 단계의 패 없을 때 = 1). 그림의 화면 상한을 그만큼 늘리는 데 쓴다 (FxCoverage.cap_k).
func wide_k() -> float:
	return 1.0


## wide_k 도우미: 지금 반경 now가 같은 단계의 패 없는 반경 base보다 몇 배인가 (1보다 작아지지 않는다).
func wider_than(now: float, base: float) -> float:
	return maxf(now / maxf(base * SkillGrowthData.get_default().judge_size(self), 1.0), 1.0) if base > 0.0 else 1.0


func shake_land() -> void:
	if shake_once > 0.0:
		Feedback.shake_to(shake_once)


@export_group("띄워서 패기 (AirJuggle, 12-16)")
## 이만큼(px) 잡몹을 띄운다 (광개토 뇌진격 마지막 박·정복자의 일격). 0이면 안 띄움. 기술이 정한 때에 부른다.
@export var air_launch_px: float = 0.0
## 맞힌 공중 잡몹을 다시 띄운다 (광개토 낙뢰·벽력돌파: 떠 있게 붙잡음).
@export var air_hold: bool = false
## 맞힌 잡몹이 그림만 살짝 뜬다 (px, 순신 칼바람). 싸움은 그대로.
@export var air_pop_px: float = 0.0
@export_group("")


## 발동. charge는 0~1 (충전 기술에만 의미).
## 반환: 진행 상태. 즉시 끝나는 기술은 SkillRun.instant(hits).
## 조준 보정된 방향 (aim_assist_deg 0이면 바라보는 방향).
## 강화로 바뀐 값이 실제로 쓰일 때의 값 (기술마다 상한이 있으면 덮어쓴다, 예: 풀벌레 수명 ≤ 마무리 간격).
## 패 글과 헛된 패 거르기(UpgradeEffect)가 읽는다. 기본은 그대로.
func effective(_prop: StringName, v: Variant, _kit: SkillKit) -> Variant:
	return v


## effective가 상한을 거는 속성들 (다른 값이 바뀌어 이 값이 줄거나 늘면 패 글에 따로 보인다).
func capped_props() -> Array[StringName]:
	return []


func aim(ctx: SkillContext) -> Vector2:
	if charge_aim and (ctx.aim_steered or not charge_aim_auto):  # 잡은 방향 그대로 (보정 없음)
		return ctx.aim_dir.normalized() if ctx.aim_dir.length_squared() > 0.0001 else ctx.player.facing
	var dir := Targeting.assist_dir(ctx.enemies(), ctx.player.global_position, ctx.player.facing,
		aim_assist_deg, aim_assist_range, aim_fallback_nearest)
	if aim_assist_deg > 0.0:  # 치던 적(AimKeep)이 보정 부채 안이거나, 어차피 가까운 적으로 돌릴 때면 그 적 쪽
		var kept := AimKeep.skill_target(ctx.player, aim_assist_range)
		var to := kept.global_position - ctx.player.global_position if kept else Vector2.ZERO
		if to.length_squared() > 1.0 and (aim_fallback_nearest or absf(ctx.player.facing.angle_to(to)) <= deg_to_rad(aim_assist_deg * 0.5)):
			return to.normalized()
	return dir


func cast(_ctx: SkillContext, _charge: float) -> SkillRun:
	return SkillRun.instant(0)


## 맞은 적 충격 줄기 모양 (hit_style). 기술이 단계에 따라 바꿀 수 있게 (세종 정음진 완성은 곧은 줄기 없음).
func effective_hit_style() -> int:
	return hit_style


## 켜면 시전 입자 터짐(vfx_cast)을 안 낸다 (그 자리에 기술이 다른 터짐을 따로 그릴 때, 세종 정음진 완성).
func skips_cast_burst() -> bool:
	return false


## 시전 연출(vfx_cast)이 터지는 자리. 기본은 영웅 몸, 적 자리에 펼쳐지는 기술(세종 정음진)은 그 자리.
func cast_point(ctx: SkillContext) -> Vector2:
	return ctx.player.global_position


## 충전 조준 길 표시 (charge_aim 기술): 충전 c에서 닿는 거리(px)와 맞는 폭(px). 0이면 길을 그리지 않는다.
func aim_length(_c: float) -> float:
	return 0.0


func aim_width(_c: float) -> float:
	return 0.0


## 충전 조준 표시를 기술 범위 모양으로 (영웅 발밑 기준, dir = 잡은 방향). 그렸으면 true, 아니면 길 띠 (aim_length·aim_width).
## 이 기술은 성장 배율이 들어간 사본 (SkillGrowthData.scaled_def)이라 그린 모양 = 판정.
## power = 끈 세기 0~1 (ChargeAim.power, 거리를 고르는 기술만 씀: 세종 성좌진).
func draw_aim(_canvas: CanvasItem, _c: float, _dir: Vector2, _d: ChargeMarkerData, _power: float = 1.0) -> bool:
	return false


## 짜인 연출을 튼다 (fx_beats 비면 아무것도 안 함). pos·dir = 기준 자리·방향, r = 판정 반경(박자 크기 기준),
## path = 0~1 → 자리 (기술의 길: 용 머리·물길·칼끝), hits = FxBeatPlay.hits_of(맞는 적, 맞는 시각).
func play_beats(pos: Vector2, dir: Vector2, r: float, path: Callable = Callable(), hits: Array = []) -> void:
	if fx_beats:
		FxBeatPlay.play(fx_beats, vfx_level, pos, dir, r, path, hits)
