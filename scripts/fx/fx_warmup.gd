class_name FxWarmup
extends RefCounted
## 효과 첫 사용 멈칫 없애기 (예열): 판을 시작할 때(무대 제목 띠 동안, 첫 물결 전) 그 판에 쓰일 영웅 기술·평타·피격·적 효과가
## 처음 쓸 때 하던 일을 미리 한다. 무엇을 할지는 데이터에서 모은다 (영웅 데이터·무대 적 목록·효과 설정을 따라 내려가며),
## 그래서 기술·적이 늘어도 목록을 손으로 고치지 않는다. 측정·원인: docs/research/fx_warmup.md, tools/perf/first_use_perf.gd.
##   1. 시트 자르기 (VfxSheets: 압축 풀기 + 장마다 텍스처) — 기술 그림 시트, 탄 시트 (<이름>_sheet + <이름>_sheet_grid)
##   2. 코드로 만드는 입자 그림 (VfxTextures, 픽셀마다 계산)
##   3. 잡음 텍스처를 만드는 재질 (Projectile.flow_material)
##   4. 늦게 불러오는 효과 설정 — 코드가 const PATH(…tres)로 처음 쓸 때 load()하는 설정 자원을 전부 자동으로 (lazy_paths)
##   5. 그리기 한 번 (FxWarmupLayer): 모은 그림을 효과 재질(셰이더·더하기 섞기)로 거의 투명하게 — 셰이더·텍스처 첫 사용, 글꼴 크기
##      (글은 프레임마다 글자 수 상한으로 나눠 그린다: FxWarmupLayer.TEXT_CHARS_PER_FRAME)

## 측정 도구가 끌 수 있다 (전/후 비교).
static var enabled: bool = true
## 마지막 예열에 걸린 시간(ms, 그리기 한 번 제외)과 모은 수 (측정 보고용).
static var last_ms: float = 0.0
## 그 가운데 const PATH 설정 자원을 미리 불러온 시간(ms).
static var lazy_ms: float = 0.0
## 원인 나누기 (측정 도구): 건너뛸 부분 — "sheets" 시트 자르기, "shapes" 입자 그림, "flow" 잡음 재질, "draw" 그리기 한 번,
## "extra" 불려 올 영웅 (tools/perf/summon_first_perf.gd 전후).
static var skip: PackedStringArray = PackedStringArray()
static var last_counts: String = ""
## 미리 불러온 설정 자원을 판 내내 쥔다 (캐시는 약한 참조라 놓으면 해제돼 싸우는 중 다시 디스크에서 읽는다).
static var _keep: Array = []
## 따라 내려갈 깊이 상한: 영웅 → 기술 → 효과 → 단계 모습 → 얹는 그림 배열 → 그림까지 (6이면 단계 모습 그림이 빠졌다, 끊김 12-11).
const MAX_DEPTH := 10
## 예열 그리기 화면 한 변 (px): 그림은 가운데 ±60 안에 모인다. 화면 밖은 그리기에서 빠지니 너무 작게 하지 않는다.
const SIZE_PX := 256
## 판 시작 글자 예열이 한 틀에 쓰는 시간 (마이크로초). S20에서 32자 묶음이 17~20ms로 판 시작 1~2초에 50ms 넘는 틀을 20여 개 만들었다 (12-31).
const TEXT_BUDGET_US := 3000


## 이 판 예열: 모으고, 미리 만들고, 그리기 한 번을 parent 밑에 건다. 반환: 모은 것 (없으면 빈 사전).
## extra: 더 따라갈 시작점 (원정 판에 불려 올 영웅·부르기 기술 — HomeSummonRules.warm_roots, 첫 부르기 멈칫 12-10).
static func run(parent: Node, hero: HeroData, stage: StageTheme, extra: Array = []) -> Dictionary:
	if not enabled or parent == null:
		return {}
	HeroWarmAhead.stop(parent)  # 목록에서 미리 데우던 것: 남은 몫은 아래에서 나눠 마저 (한 것은 WarmMarks)
	if parent.is_inside_tree() and hero != null:
		WarmMarks.open(hero.id, FoldRewarm.key_of(parent.get_viewport()))  # 그 사이 폴드를 접었거나 다른 영웅이면 표를 버린다
	var t0 := Time.get_ticks_usec()
	var more := extra.filter(func(r: Variant) -> bool: return r != null) if not skip.has("extra") else []
	var found := collect(roots(hero, stage) + more)
	prepare(found)
	if found["flow"].has(PowderSmoke.SMOKE) or found["flow"].has(PowderJarFx.JAR):
		PowderSmoke.warm()  # 연기 무늬는 뒤 일꾼이 (이 틀을 안 잡는다)
	BossIntroDraw.warm(found["intros"])
	InkVeil.warm()
	InkSoftBlot.tex()  # 해시계 귀퉁이 먹: 싸우는 중 첫 발동에 만들지 않게
	if not skip.has("draw"):
		var layer := FxWarmupLayer.new()
		layer.textures = found["textures"]
		layer.hero_id = String(hero.id) if hero else ""
		for r: Variant in more:  # 원정에서 불려 올 영웅의 전용 셰이더도 데운다
			if r is HeroData:
				layer.extra_heroes.append(String((r as HeroData).id))
		layer.words = found["words"]
		layer.flow = found["flow"]
		layer.flow_per_frame = 1  # 한 틀에 하나씩: 첫 틀에 모두 컴파일하지 않게 (끊김 37)
		layer.text_budget_us = TEXT_BUDGET_US
		layer.texts = warm_texts(hero, stage, parent.get_viewport().get_visible_rect().size.x if parent.is_inside_tree() else 0.0)
		hide_in_view(parent, layer)
		FoldRewarm.watch(parent, hero, stage)  # 접고 펼 때 글자판을 새 배율로 다시 데운다 (싸움 가운데 몰리지 않게)
	last_ms = (Time.get_ticks_usec() - t0) / 1000.0
	last_counts = "%s textures %d vfx %d sheets %d words %d" % [hero.id if hero else &"-", found["textures"].size(),
		found["vfx"].size(), found["sheets"].size(), found["words"].size()]
	return found


## 예열 그림판을 본 화면이 아니라 숨은 작은 화면(SubViewport)에 건다 (run과 FoldRewarm이 같이 쓴다).
static func hide_in_view(parent: Node, layer: Node) -> void:
	var sv := SubViewport.new()  # 본 화면이 아니라 숨은 작은 화면에 그린다: 막 곱한 알파 재질·COLOR를 스스로 쓰는 셰이더는 modulate를 무시해 첫 틀에 보였다 (32 "이상한 창문")
	sv.size = Vector2i(SIZE_PX, SIZE_PX)
	sv.transparent_bg = true
	sv.use_hdr_2d = parent.get_viewport().use_hdr_2d if parent.is_inside_tree() else false  # 본 화면과 같은 형식이라야 같은 갈래가 데워진다
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	sv.gui_disable_input = true
	if parent.is_inside_tree():  # 글자판은 배율마다 따로다: 본 화면(canvas_items 늘이기라 폰에서 1보다 큼)과 같은 배율로 그려야 데운 글자를 본 화면이 쓴다
		sv.oversampling_override = parent.get_viewport().get_oversampling()
	sv.add_child(layer)
	parent.add_child(sv)


## 판 도중에 적이 바뀔 때 (적장 사냥의 다음 싸움): 그 적들의 효과만 더 예열한다. 설정 자원·글자는 판 시작에 했다.
static func more(parent: Node, foes: Array) -> void:
	if not enabled or parent == null or foes.is_empty():
		return
	var found := collect(foes)
	prepare(found)
	if found["flow"].has(PowderSmoke.SMOKE) or found["flow"].has(PowderJarFx.JAR):
		PowderSmoke.warm()
	if skip.has("draw"):
		return
	var layer := FxWarmupLayer.new()
	layer.textures = found["textures"]
	layer.flow = found["flow"]
	layer.flow_per_frame = 1
	hide_in_view(parent, layer)  # 본 화면에 비치지 않게 (여러 틀에 나눠 그리니 더)


## 싸우는 중 처음 나오는 글자 (경지 오름·타 수·물결 제목·피해 숫자): FxWarmupLayer가 같은 글꼴·크기·테두리로 미리 그린다.
## 글꼴은 크기·테두리마다 글자판(텍스처)을 만들고 새 글자마다 다시 올린다 — 싸우는 중이면 폰(S20)이 그 틀에 멈칫했다 (끊김 12-05).
static func warm_texts(hero: HeroData = null, stage: StageTheme = null, view_w: float = 0.0) -> Array:
	return TextWarmCache.texts(hero, stage, view_w)  # 처음 한 번만 센다 (user:// 파일)


## 따라 내려갈 시작점: 영웅, 무대 적(물결·표·정예·보스), 늦게 불러오는 효과 설정들.
static func roots(hero: HeroData, stage: StageTheme) -> Array:
	var out: Array = [hero, stage, Feedback.feel_data(), RangedFeelData.get_default(), DeathStyleData.get_default(),
		BrushFlickData.get_default(), SkillHitFeelData.get_default(), SkillStageFeel.get_default()]
	_keep.clear()
	var tl := Time.get_ticks_usec()
	for path in lazy_paths():  # 새 설정 자원이 늘어도 목록을 손으로 고치지 않는다 (싸우는 중 load 0: tools/perf/hitch_events.gd)
		var res := load(path)
		_keep.append(res)
		out.append(res)
	lazy_ms = (Time.get_ticks_usec() - tl) / 1000.0
	return out.filter(func(r: Variant) -> bool: return r != null)


## 전역 클래스 스크립트의 const PATH(또는 …_PATH) 가운데 .tres·.res를 가리키는 것: 처음 쓸 때 load()하는 설정 자원들.
## (스크립트는 이미 읽혀 있고 상수 사전만 본다. 새 설정을 const PATH로 두면 자동으로 들어온다.)
static func lazy_paths() -> PackedStringArray:
	if not _lazy.is_empty():
		return _lazy  # 스크립트 상수는 실행 중에 안 바뀐다: 판마다 클래스 천여 개를 다시 훑지 않는다
	var out := PackedStringArray()
	for c in ProjectSettings.get_global_class_list():
		if not String(c["path"]).begins_with("res://scripts/"):  # 애드온·도구 스크립트를 새로 컴파일하지 않게 (내보낼 때 빠지는 것도)
			continue
		var sc := load(String(c["path"])) as Script
		if sc == null:
			continue
		var consts := sc.get_script_constant_map()
		for k in consts:
			var v: Variant = consts[k]
			if v is String and (k == "PATH" or String(k).ends_with("_PATH")) and (v as String).begins_with("res://") 					and ((v as String).ends_with(".tres") or (v as String).ends_with(".res")) and ResourceLoader.exists(v) and not out.has(v):
				out.append(v)
	_lazy = out
	return out


static var _lazy := PackedStringArray()


## 자원 그래프를 따라가며 모은다: textures (Texture2D), vfx (SkillVfxData), sheets ([시트, 칸 수(Vector2i), 장 수]),
## words (기술 이름 — 컷인 글씨), flow (그림 없이 그리는 효과의 셰이더 — 이 판 대장이 쓰는 것만, 12-23). 순수 계산 (납탄 그림 한 장만 여기서 만든다: 자원이 갖고 있어 한 번).
static func collect(start: Array) -> Dictionary:
	var found := empty_found()
	var seen := {}
	for r in start:
		_walk(r, found, seen, 0)
	return found


static func empty_found() -> Dictionary:
	return {"textures": [], "vfx": [], "sheets": [], "words": PackedStringArray(), "flow": [], "intros": []}


## 시작점 하나씩 나눠 모은다 (HeroWarmAhead: 틀마다 조금). seen은 이어서 쓰는 것.
static func collect_into(r: Variant, found: Dictionary, seen: Dictionary) -> void:
	_walk(r, found, seen, 1)


static func _walk(v: Variant, found: Dictionary, seen: Dictionary, depth: int) -> void:
	if depth > MAX_DEPTH:
		return
	if v is Array:
		for x in v:
			_walk(x, found, seen, depth + 1)
		return
	if v is Dictionary:
		for x in (v as Dictionary).values():
			_walk(x, found, seen, depth + 1)
		return
	if not (v is Resource) or v is Script or v is Shader or v is PackedScene or v is AudioStream or v is Font:
		return
	var r := v as Resource
	var id := r.get_instance_id()
	if seen.has(id):
		return
	seen[id] = true
	if r is Texture2D:
		if not (r is NoiseTexture2D):
			found["textures"].append(r)
		return
	if r is SpriteFrames:  # 몸 그림 (영웅·적 시트): 장면이 이미 그리므로 따라가지 않는다
		return
	if r is BossIntroData:  # 등장 그림의 잘린 끝 그물 (32)
		found["intros"].append(r)
	if r is SkillVfxData:
		found["vfx"].append(r)
	if r is ShotLookData and (r as ShotLookData).art == null:  # 조총 납탄: 첫 발 때 점마다 칠하던 그림을 지금 (한 번 만들어 자원이 갖고 있다)
		found["textures"].append((r as ShotLookData).texture())
	if r is SnowSlideData and not found["flow"].has(SnowBalls.SHADER):  # 갈다합 필살의 눈 (30)
		found["flow"].append_array([SnowBalls.SHADER, SnowBalls.MASS])
	if r is StrikeFieldData and not found["flow"].has((r as StrikeFieldData).shader()):  # 위험한 곳을 채우는 필살 (33): 표시만 — 그물째 StrikeField.warm이 데운다
		found["flow"].append((r as StrikeFieldData).shader())
	if r is BossMarkData and (r as BossMarkData).fold_paper and not found["flow"].has(PaperBurst.SHADER):  # 접히는 그림 폭 (30)
		found["flow"].append_array([PaperBurst.SHADER, FoldPaper.SHADER, PaperPicture.SHADER])
	if r is BossHitData and (r as BossHitData).surge and not found["flow"].has(TideBandFx.SHADER):
		found["flow"].append(TideBandFx.SHADER)
	if r is BossHitData and (r as BossHitData).split and not found["flow"].has(AxeSplitFx.SHADER):  # 도끼가 가른 땅 (33): 갈로한이 나오는 판만
		found["flow"].append(AxeSplitFx.SHADER)
	if r is BossHitData and not found["flow"].has(BossHitFx.JET):  # 맞는 순간 (30): 표시만 — 그물째 BossHitFx.warm이 데운다
		found["flow"].append(BossHitFx.JET)
	if r is PowderJarData and not found["flow"].has(PowderJarFx.JAR):  # 던지는 옹기 (30): 표시만 — 그물째 PowderJarFx.warm이 데운다
		found["flow"].append(PowderJarFx.JAR)
	if r is EventArtData and (r as EventArtData).kind == EventArtData.Kind.AVALANCHE and not found["flow"].has(SnowRollMesh.SHADER):  # 4군 눈사태의 구르는 덩이 (35)
		found["flow"].append(SnowRollMesh.SHADER)
	if r is EnemyData and EnemyMotionData.get_default().mount_ids.has(String((r as EnemyData).id)):  # 말이 버틴 발굽 흙 (35)
		_walk(load(MountSteady.BRACE), found, seen, depth + 1)
	var sh := flow_shader(r)
	if sh and not found["flow"].has(sh):
		found["flow"].append(sh)
	if r is BossFrameData and (r as BossFrameData).pilsal_range_kind == PilsalRange.Kind.FOLD:  # 접히는 종이: 셰이더 둘과 그물 (12-23)
		found["flow"].append_array([PilsalPaper.FACE, PilsalPaper.INK].filter(func(x: Shader) -> bool: return not found["flow"].has(x)))
	if r is BossFrameData:  # 필살에 맞은 영웅을 휩싸는 불길 (PilsalResult, 모든 대장)
		found["flow"].append_array([FlowFlames.SHADER].filter(func(x: Shader) -> bool: return not found["flow"].has(x)))
	if r is RoadFxData and (r as RoadFxData).solid > 0.0 and not found["flow"].has(IceSpikes.DRY):  # 이만주 내려찍기의 마른 붓 송곳 (33)
		found["flow"].append(IceSpikes.DRY)
	if r is BossDebuffData and (r as BossDebuffData).kind == BossDebuffData.Kind.CAGE and not found["flow"].has(BossCageView.SHADER):  # 쇠 방패 (29)
		found["flow"].append(BossCageView.SHADER)
	if r is BossDebuffData and (r as BossDebuffData).kind == BossDebuffData.Kind.SWALLOW and not found["flow"].has(FrogTongue.SHADER):  # 오이당 혀 (30)
		found["flow"].append(FrogTongue.SHADER)
	if r is BossDebuffData and (r as BossDebuffData).kind == BossDebuffData.Kind.STICKY and not found["flow"].has(HoneyStrands.SHADER):  # 꿀 줄기 (29)
		found["flow"].append(HoneyStrands.SHADER)
	if r is PilsalAnswerData and (r as PilsalAnswerData).kind == PilsalAnswerData.Kind.LOB and not found["flow"].has(PilsalFallThud.DUST):  # 넘어지는 몸의 먼지·꺼진 땅 (27)
		found["flow"].append_array([PilsalFallThud.DUST, PilsalFallThud.CRACK])
	if r is EliteBrushData and (r as EliteBrushData).chain and not found["flow"].has(ChainLinks.SHADER):  # 정예·중장의 쇠사슬 (37)
		found["flow"].append(ChainLinks.SHADER)
	var ropes := r is LassoSnareData or (r is ChainLinksData and (r as ChainLinksData).strand_px > 0.0) or (r is PilsalAnswerData and (r as PilsalAnswerData).kind == PilsalAnswerData.Kind.LASSO) or (r is BossDebuffData and (r as BossDebuffData).kind in [BossDebuffData.Kind.DRAG, BossDebuffData.Kind.FUSE, BossDebuffData.Kind.GRAB, BossDebuffData.Kind.FLING])
	if ropes and not found["flow"].has(RopeStrand.SHADER):  # 밧줄 (12-23)
		found["flow"].append(RopeStrand.SHADER)
	if r is LightningSkill and not found["flow"].has(GwStorm.BOLT):  # 광개토 낙뢰 (27): 표시만 — 그물째 GwStorm.warm이 데운다
		found["flow"].append(GwStorm.BOLT)
	if r is PlumBlossomSkill and not found["flow"].has(SaButterflyFx.WING):  # 사임당 큰 나비 (28): 표시만 — 그물째 SaButterflyFx.warm이 데운다
		found["flow"].append(SaButterflyFx.WING)
	if r is SkillDef and String((r as SkillDef).display_name) != "":
		found["words"].append(String((r as SkillDef).display_name))
	for p in r.get_property_list():
		if not (int(p["usage"]) & PROPERTY_USAGE_STORAGE):
			continue
		var n := String(p["name"])
		var val: Variant = r.get(n)
		if n.ends_with("_sheet") and val is Texture2D and (n + "_grid") in r:  # 탄 시트 (해일검기 물결 등)
			var g: Vector2i = r.get(n + "_grid")
			var cnt: int = int(r.get(n + "_count")) if (n + "_count") in r else 0
			found["sheets"].append([val, g, cnt])
		if val is Resource or val is Array or val is Dictionary:
			_walk(val, found, seen, depth + 1)


## 그림 없이 그리는 효과 자료가 쓰는 셰이더 (아니면 null).
static func flow_shader(r: Resource) -> Shader:
	if r is FlowRibbonData:
		return FlowRibbonFx.SHADER
	if r is HornWakeData:  # 뿔나팔이 깨운 순간 (36)
		return HornWakeFx.SHADER
	if r is BambooReapData:
		return BambooReapFx.SHADER
	if r is BladeCutData:
		return BladeCutFx.SHADER
	if r is LaneStrikeData:  # 울돌목 물살 (33)
		return LaneCurrentFx.SHADER if (r as LaneStrikeData).current else null
	if r is EventArtData:  # 전장 사건 바닥 (31)
		return (r as EventArtData).shader()
	if r is PushStrokeData:
		return PushStrokeFx.SHADER
	if r is FireData or (r is PilsalAnswerData and (r as PilsalAnswerData).fire_from_level < 3):  # 들불·화약통 둘레 불 (30)
		return FireArt.SHADER
	if r is RoadFxData:
		return (r as RoadFxData).shader()
	if r is FlowBurstData:
		return FlowBurstFx.SHADER if (r as FlowBurstData).fire else null
	if r is BossDebuffData and (r as BossDebuffData).kind == BossDebuffData.Kind.BLIND:
		return PowderSmoke.SMOKE if (r as BossDebuffData).dash_clear_px > 0.0 else Whiteout.SHADER
	if r is BossDebuffData and (r as BossDebuffData).kind == BossDebuffData.Kind.GRASS:
		return VenomGrass.SHADER
	if r is GiantDeckFloorData:  # 뱃전을 갑판으로 (36)
		return GiantDeckFloorData.SHADER
	if r is RiderFxData:  # 말발굽 흙 (35)
		return SnowWake.SNOW
	if r is BossFrenzySkillData:
		var z := r as BossFrenzySkillData
		return SnowWake.SNOW if z.plough else (FireScar.SHADER if z.scar else null)
	if r is BossDebuffData and (r as BossDebuffData).kind == BossDebuffData.Kind.DRAG:
		return SoilWake.SHADER if (r as BossDebuffData).palette else null
	if r is BossDebuffData and (r as BossDebuffData).kind == BossDebuffData.Kind.STICKY:
		return HoneyPool.SHADER
	if r is BossDebuffData and (r as BossDebuffData).kind == BossDebuffData.Kind.FLING:
		return BossFlingView.DUST  # 눌린 발밑 먼지 (27)
	if r is BossDebuffData and (r as BossDebuffData).spread_width > 0.0:
		return IceSheet.SHADER if (r as BossDebuffData).round_floor else WetDeck.SHADER
	if r is AcornFallData:
		return AcornFall.SHADER
	if r is LogRollData:  # 구르는 통나무 (37)
		return LogRollFx.SHADER
	if r is BeeStreamData:
		return BeeStream.SHADER
	if r is OutburstData:
		return OutburstFx.SHADERS[(r as OutburstData).look]
	if r is PatchLookData:  # 바닥 장판 (27)
		return PatchFloor.SHADER
	if r is EnemyAttackData and (r as EnemyAttackData).curtain_px > 0.0:  # 먹비 장막 (30)
		return RainCurtain.RAIN
	if r is ConstellationSkill:  # 세종 남는 별자리의 갈라진 땅 (30)
		return ConstellationSeam.SHADER if not (r as ConstellationSkill).hold_by_stage.is_empty() else null
	if r is SjLetterData:  # 세종 붓 글자 (28): 표시만 — 그물째 SjBand가 데운다
		return SjBand.SHADER
	if r is FlowFlamesData:
		return FlowFlames.SHADER
	return FlowPieceFx.SHADER if r is FlowPieceData else null


## 처음 쓸 때 CPU가 하던 일을 지금: 시트 자르기, 입자 그림, 잡음 재질.
static func prepare(found: Dictionary) -> void:
	if not skip.has("sheets"):
		for v in found.get("vfx", []):
			var d := v as SkillVfxData
			d.decal_at(0.0)
			d.strip_at(0.0)
		for s in found.get("sheets", []):
			VfxSheets.frames(s[0], (s[1] as Vector2i).x, (s[1] as Vector2i).y, int(s[2]))
	if not skip.has("shapes"):
		for shape in SkillVfxData.Shape.values():
			VfxTextures.get_texture(shape)
	if not skip.has("flow"):
		if found.get("flow", []).has(PilsalPaper.FACE):
			PilsalPaper.meshes()
		Projectile.flow_material()
