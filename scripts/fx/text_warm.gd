class_name TextWarm
extends RefCounted
## 판 시작 글자 예열 목록 (FxWarmupLayer가 그린다): 싸우는 중 처음 나오는 글자를 그 글꼴·크기·테두리로 [글꼴, 글, px, 테두리 px].
## 글꼴은 크기·테두리마다 글자판(텍스처)을 만들고, 새 글자마다 그려 넣어 다시 올린다 — 싸우는 중 처음이면 폰(S20)이 그 틀에
## 10~20ms(새 크기면 더) 멈칫했다 (강화 받음 글·우두머리 이름·안내 띠·승리 도장, 끊김 12-05). 글은 데이터에서 모은다.


## hero·stage가 없으면 늘 나오는 HUD 글자만. view_w = 화면 폭 (우두머리 이름이 폭에 맞춰 줄어드는 크기, 0이면 줄임 없음).
## light = 느린 몫(패 고르기 글 폭 세기 ~0.5s, 우두머리 글 ~0.4s)을 건너뛴다 (TextWarmCache 열쇠용: 가벼운 나머지 글의 지문, ~30ms).
static func texts(hero: HeroData = null, stage: StageTheme = null, view_w: float = 0.0, light: bool = false) -> Array:
	var im := Feedback.feel_data().impact_data()
	var out: Array = HeroBadge.warm_texts() + ComboCounter.warm_texts(load(ComboCounter.DATA_PATH) as ComboTextData) + WaveBanner.warm_texts()
	for px in [im.number_size, im.number_size_big, im.number_size_heavy]:  # 피해 숫자 (FxLayer: 테두리 + 글씨)
		out.append([UiStyle.TITLE_FONT, "0123456789", px, im.number_outline])
	for bonus in [HitBonus.COUNTER, HitBonus.BACK, HitBonus.GUARD]:  # 반격·뒤치기 글자 (FxLayer.add_label → 숫자와 같은 그리기)
		out.append([UiStyle.TITLE_FONT, String(HitBonus.label(bonus, im)[0]), im.label_size, im.number_outline])
	out.append([UiStyle.BODY_FONT, "0123456789:", 34, 6])  # 시계 (Hud)
	var rout := FormationRout.DATA  # 대형 무너뜨림 글자 (FxLayer.add_label, 크기 따로)
	if rout.label != "":
		out.append([UiStyle.TITLE_FONT, rout.label, rout.label_size, im.number_outline])
	var pd := load("res://data/pairs/herd_ambush.tres") as FoePairData
	for pair_text: Array in [[pd.call_text, pd.text_px], [pd.break_text, pd.break_px]]:  # 협공 외침·깨짐 (FxLayer.add_label)
		out.append([UiStyle.TITLE_FONT, pair_text[0], pair_text[1], im.number_outline])
	out += RewardFx.warm_texts(hero)
	if not light:
		out += UpgradeCardWarm.texts(hero, view_w)  # 패 고르기 화면 (패 창이 열리는 틀에 처음 글자를 그리던 멈칫, 끊김 12-08)
	out += hero_line_texts(hero)
	out += skill_texts(hero, im)  # 기술이 띄우는 글자 (해시계 십이지 등)
	out += DeathFx.warm_texts(hero)  # 세종 글자 조각
	if stage:
		out += ZoneHopCover.warm_texts(stage.zone_hop)  # 구역 넘기 글자 가림 (경복궁)
	if not light:
		out += BossBanner.warm_texts(bosses(stage), view_w)
		out += BossMoveName.warm_texts(bosses(stage))  # 대장 기술 이름 붓글씨 (큼·작음)
		out += BossTextWarm.texts(bosses(stage))  # 필살 이름·답 글·셈·휘청·군기 알림
	out += FirstTimeTip.warm_texts()
	var fin := FinaleStamp.DATA
	out.append([UiStyle.TITLE_FONT, fin.text, fin.font_px, 18])  # 승리 도장 (FinaleStamp._draw)
	return out


## hero의 기술 가운데 글자를 띄우는 것(warm_texts가 있는 SkillDef)의 예열 글자. hero 자료를 따라 내려간다.
static func skill_texts(hero: HeroData, im: ImpactFeelData) -> Array:
	var out: Array = []
	if hero == null:
		return out
	var seen := {}
	var todo: Array = [hero]
	while not todo.is_empty():
		var v: Variant = todo.pop_back()
		if v is Array:
			todo.append_array(v)
			continue
		if not (v is Resource) or v is Texture or v is PackedScene or v is Script or v is Mesh or v is AudioStream:
			continue
		var id := (v as Object).get_instance_id()
		if seen.has(id):
			continue
		seen[id] = true
		if v is SkillDef and (v as Object).has_method(&"warm_texts"):
			out += (v as Object).call(&"warm_texts", im)
		for p in (v as Object).get_property_list():
			if p["usage"] & PROPERTY_USAGE_STORAGE and (p["type"] == TYPE_OBJECT or p["type"] == TYPE_ARRAY):
				todo.append((v as Object).get(p["name"]))
	return out


## stage에서 닿는, 우두머리 띠가 뜨는 적들: 우두머리(is_boss)와 boss_feel이 있는 중간 우두머리·정예 무리
## (BossBanner가 elite_spawned로도 띄운다). 전장 자료를 따라 내려간다: 우두머리·물결 표·정예 무리 어디든.
static func bosses(stage: StageTheme) -> Array[EnemyData]:
	var out: Array[EnemyData] = []
	if stage == null:
		return out
	var seen := {}
	var todo: Array = [stage]
	while not todo.is_empty():
		var v: Variant = todo.pop_back()
		if v is Array:
			todo.append_array(v)
			continue
		if v is Dictionary:
			todo.append_array((v as Dictionary).values())
			continue
		if not (v is Resource) or v is Texture or v is PackedScene or v is Script or v is Mesh or v is AudioStream:
			continue
		var id := (v as Object).get_instance_id()
		if seen.has(id):
			continue
		seen[id] = true
		if v is EnemyData and ((v as EnemyData).is_boss or (v as EnemyData).boss_feel != null):
			out.append(v as EnemyData)
		if v is StageGuestRow and (v as StageGuestRow).name_override != "":  # 판별 객귀 이름(이름 세션 12-10)도 미리 그림
			todo.append((v as StageGuestRow).shown_enemy())
		for p in (v as Object).get_property_list():
			if p["usage"] & PROPERTY_USAGE_STORAGE and (p["type"] == TYPE_OBJECT or p["type"] == TYPE_ARRAY or p["type"] == TYPE_DICTIONARY):
				todo.append((v as Object).get(p["name"]))
	return out


## 영웅 대사 컷인 글 (HeroLineCutin: 붓글씨 cutin_font_px, 테두리 outline_px).
static func hero_line_texts(hero: HeroData) -> Array:
	var hl := HeroLines.for_hero(hero.id) if hero else null
	if hl == null or hl.lines.is_empty():
		return []
	var look := HeroLineLook.default()
	return [[UiStyle.TITLE_FONT, " ".join(hl.lines), look.cutin_font_px, look.outline_px]]
