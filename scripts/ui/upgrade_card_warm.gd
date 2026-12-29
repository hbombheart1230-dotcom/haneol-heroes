class_name UpgradeCardWarm
extends RefCounted
## 패 고르기 화면 글자 예열 (TextWarm이 모으고 FxWarmupLayer가 판 시작 때 그린다): 영웅이 받을 수 있는 패(강화·큰 변형)를
## 패 화면(UpgradeCards)과 같은 배치 함수로 늘어놓아, 그려질 글자를 글꼴·크기·테두리마다 한 번씩 모은다.
## 글꼴은 글자를 크기·테두리마다 글자판에 그려 넣는다 — 패 창이 열리는 틀에 처음 보는 글자를 그리느라 S20 release에서
## 52~59ms 멈칫했다 (끊김 12-08, 1판째만: 같은 앱 2판째는 이미 그려 둔 글자). 판 중에 바뀌는 숫자는 크기마다 따로 넣는다.

const NUMBERS := "0123456789.,%+-×→"
## 패 화면에 패는 셋 (폭이 셋 기준으로 정해진다).
const CARDS := 3


## [글꼴, 글, px, 테두리 px] 목록 (TextWarm과 같은 모양). 글은 그 크기·테두리에 나올 글자를 겹치지 않게 모은 것.
## view_w = 패 화면 폭 (0이면 720).
static func texts(hero: HeroData, view_w: float = 0.0) -> Array:
	var job := begin(hero, view_w)
	while not job.is_empty() and step(job, 1.0e9):
		pass
	return finish(job)


## 일을 잘게 나눠 틀마다 조금씩 하려는 쪽 (FoldRewarm: 한 틀 몇 ms 안): job = begin → step(job, 예산 ms)을 true가 아닐 때까지 → finish.
## 일 순서·결과는 texts와 같다 (texts가 이것을 끝까지 돌린다). 일 목록은 값만 세워 두고(싸다) 무거운 _card·_add는 step에서 한 건씩.
static func begin(hero: HeroData, view_w: float = 0.0) -> Dictionary:
	if hero == null or (hero.upgrade_pool == null and hero.major_pool == null):
		return {}
	var c := UpgradeCards.new()
	var w := view_w if view_w > 0.0 else 720.0
	c.size = Vector2(w, w * 16.0 / 9.0)
	var b := RunBuild.new()  # 값 "지금 → 뒤"·미리 보기 줄을 패 화면처럼 (읽기만, 원본 영웅 자료는 건드리지 않게 사본)
	b.hero = hero.duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL) as HeroData
	c.build = b
	var sets := {}  # [글꼴, px, 테두리] → {글자: true}
	var tasks: Array[Callable] = []
	for major in [false, true]:
		var pool: UpgradePool = b.hero.major_pool if major else b.hero.upgrade_pool
		if pool == null:
			continue
		var held := {}  # 다 가진 판 (짝·갈래 변형·"다음 고르기에" 줄이 이때 나온다)
		for u in pool.upgrades:
			held[u.id] = maxi(u.max_stacks - 1, 0)
		for u in pool.upgrades:
			for have in maxi(_top(u, major), 1):  # 단계 글·미리 보기는 가진 단계 수마다 다르다
				tasks.append(func() -> void: _card(c, u, major, {u.id: have} if have > 0 else {}, sets))
			tasks.append(func() -> void: _card(c, u, major, held, sets))
			if FormPairArt.is_pair(u):  # 짝패는 변형 손에 섞이면 패 폭이 조금 좁아져 글자 크기가 다르다
				for f in pool.upgrades:
					if FormPairArt.is_form(f):
						tasks.append(func() -> void: _card(c, u, major, {}, sets, f))
						tasks.append(func() -> void: _card(c, u, major, held, sets, f))
						break
		for br in pool.branches:  # 한 갈래로 잠긴 판 ("○○ 갈래 변형 닫힘"·"갈래로 잠김" 줄, 12-16 간판이 4영웅 모두에)
			var lock := {}
			for u in pool.upgrades:
				if u.branch == br.id:
					lock[u.id] = u.max_stacks
			for u in pool.upgrades:
				tasks.append(func() -> void: _card(c, u, major, lock, sets))
		tasks.append(func() -> void:
			var r := c.card_rect(0)
			for s in pool.synergies:  # 패 아래 "짝: …"
				var line := Loc.t("짝: ") + Loc.t(s.title)
				_add(sets, UiStyle.BODY_FONT, line, c.fit_px(line, r.size.x, c.desc_px), 5))
	tasks.append(func() -> void:
		_add(sets, UiStyle.TITLE_FONT, "큰 변형! 하나를 고르세요", 46, 8)
		for title: String in UpgradeCardLayout.TITLES:
			_add(sets, UiStyle.TITLE_FONT, title, UiStyle.fit_px(UiStyle.TITLE_FONT, title, 46, w - 32.0), 8)
		_forms(c, b.hero, w, sets)
		_add(sets, UiStyle.BODY_FONT, NUMBERS, c.value_px, 6)
		var g := SkillGrowthData.get_default()  # 기술 단계 미리 보기: 판 중 패 수에 따라 어느 단계든 (기술 패 수는 판마다 다름)
		for st in g.size.size():
			_add(sets, UiStyle.BODY_FONT, Loc.t("1장 더면 ") + UpgradeCardHints._stage_text(g, st), c.value_label_px, 5)
		_add(sets, UiStyle.BODY_FONT, NUMBERS, c.value_label_px, 5))
	tasks.append(func() -> void:
		for t: Array in BranchShow.warm_texts(b.hero, c.card_rect(0).size.x):  # 갈래 칸·'형' 도장·닫힘 줄 (12-14)
			_add(sets, t[0], t[1], t[2], t[3]))
	return {"tasks": tasks, "at": 0, "c": c, "sets": sets}


## 일 한 가지씩 예산(ms)만큼 한다. 남았으면 true (또 부르기), 끝났으면 false. 한 건이 예산을 넘겨도 그 건은 끝낸다.
static func step(job: Dictionary, budget_ms: float) -> bool:
	var tasks: Array = job["tasks"]
	var t0 := Time.get_ticks_usec()
	while job["at"] < tasks.size():
		(tasks[job["at"]] as Callable).call()
		job["at"] += 1
		if (Time.get_ticks_usec() - t0) / 1000.0 >= budget_ms:
			break
	return job["at"] < tasks.size()


## 끝난 일의 목록 (빈 일이면 []). 패 화면을 지운다.
static func finish(job: Dictionary) -> Array:
	if job.is_empty():
		return []
	var c: Variant = job["c"]
	if is_instance_valid(c):
		(c as Node).free()
	var out: Array = []
	var sets: Dictionary = job["sets"]
	for key: Array in sets:
		out.append([key[0], "".join(PackedStringArray((sets[key] as Dictionary).keys())), key[1], key[2]])
	return out


## 변형 고르기 제목과, 고른 뒤 붓글씨 이름 (FormNameBrush).
static func _forms(c: UpgradeCards, hero: HeroData, w: float, sets: Dictionary) -> void:
	for pool: UpgradePool in [hero.major_pool, hero.upgrade_pool]:
		for u in pool.upgrades if pool else ([] as Array[UpgradeDef]):
			if not FormPairArt.special(u):
				continue
			var nm := FormPairArt.name_of(u)
			_add(sets, UiStyle.TITLE_FONT, nm, FormNameBrush.fit(nm, w), FormNameBrush.OUTLINE)
			if FormPairArt.is_form(u):
				c.choices = [u] as Array[UpgradeDef]
				var head := c.head_text()
				_add(sets, UiStyle.TITLE_FONT, head, UiStyle.fit_px(UiStyle.TITLE_FONT, head, 46, w - 32.0), 8)


## 패 u 한 장 (가진 패 stacks)의 글을 UpgradeCards._draw_card와 같은 크기·테두리로 모은다.
static func _card(c: UpgradeCards, u: UpgradeDef, major: bool, stacks: Dictionary, sets: Dictionary, first: UpgradeDef = null) -> void:
	var list: Array[UpgradeDef] = []
	for i in CARDS:
		list.append(u)
	if first:  # 손의 첫 장이 변형일 때의 폭
		list[0] = first
	c.choices = list
	c.major = major and not FormPairArt.is_form(u) and first == null  # 변형 손은 평소 크기 (섞인 짝패의 띠도 "짝패")
	c.stacks = stacks
	c.gain = 1
	var r := c.card_rect(0)
	var band := c.band_of(u)
	_add(sets, UiStyle.BODY_FONT, band[0], c.fit_px(band[0], r.size.x - 12.0, c.band_px), 6)
	if u.icon == null:  # 그림 없는 패: 먹 인장에 이름 첫 글자 (테두리 없음)
		var s := UpgradeCardLayout.icon_rect(c, r).size.x
		_add(sets, UiStyle.TITLE_FONT, Loc.t(u.title).split(" · ")[-1].left(1), int(s * 0.45), 0)
	var nb := CardTier.name_band_text(r.size.x, c.tier_of(u), "")  # 아래 이름 띠: 등급 이름 한 마디
	_add(sets, UiStyle.BODY_FONT, nb[0], nb[1], 0)
	for it in UpgradeCardLayout.rows(c, u, r):
		if it["role"] == UpgradeCardLayout.Role.LEVEL:
			continue  # 단계 글은 이름 띠 안에 (위)
		_add(sets, it["font"], it["text"], it["px"], 6)  # 그리는 테두리와 같게 (_draw_card)


static func _add(sets: Dictionary, font: Font, text: String, px: int, outline: int) -> void:
	var key := [font, px, outline]
	var chars: Dictionary = sets.get_or_add(key, {})
	for ch in Loc.t(text):
		if ch != " " and ch != "\n":
			chars[ch] = true


## 잠긴 갈래면 한 단계 더 (BranchLock.top, lock_extra_stacks) — 그 단계 글도 미리 만든다.
static func _top(u: UpgradeDef, major: bool) -> int:
	if u.row != &"":
		return SkillRows.TOP if u.top_word != "" else SkillRows.full()  # 넷째 장의 말은 보통에서도: 저장한 글 목록을 난이도끼리 나눠 쓴다
	if major or u.max_stacks <= 1 or u.branch == &"":
		return u.max_stacks
	return u.max_stacks + maxi(UpgradeFormsData.get_default().lock_extra_stacks, 0)
