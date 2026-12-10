extends SceneTree
## 영어 글 넘침 보고 (그림 없이 글 폭만 잰다). 화면 폭 720 기준으로, 칸에 안 들어가 글자가 줄거나(줄임) 칸 밖으로 나가는(넘침) 글을 적는다.
## HH_LANG=en godot --headless --path . -s res://tools/i18n/en_fit_report.gd -- <출력 .tsv>
## 고칠 때는 글자 크기 말고 영어 글을 줄인다 (data/i18n/en/*.po). 칸·크기는 그리는 코드와 같은 수를 쓴다.
## 대상: 머리 위 이름표·위 체력 띠(이름만), 소개 카드 큰 이름·칭호·별호·한 줄, 전장 카드 제목·한 줄, 기술 단추 이름, 반격 외침, 아래 기술 칸 이름.

const VW := 720.0
var rows: PackedStringArray = []
var bad := 0


func _initialize() -> void:
	Loc.apply(Loc.EN)
	_enemies()
	_stages()
	_skills()
	var out := OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "user://en_fit.tsv"
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_line("kind\tbase_px\tgot_px\tover_px\ttext")
	for r in rows:
		f.store_line(r)
	print("en_fit: %d problems -> %s" % [bad, out])
	quit()


## 칸 width에 px로 그린 글: TITLE·BODY 글꼴, shrink=true면 그리는 쪽이 줄이고(fit), false면 그대로 넘친다.
func _check(kind: String, font: Font, s: String, px: int, width: float, shrink: bool) -> void:
	s = Loc.t(s)
	if s == "":
		return
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	if w <= width:
		return
	var got := px
	if shrink:
		while got > 11 and font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, got).x > width:
			got -= 1
	bad += 1
	rows.append("%s\t%d\t%d\t%d\t%s" % [kind, px, got, int(w - width), s.replace("\n", "|")])


func _enemies() -> void:
	var feel := BossIntroFeel.get_default()
	var bar_w := VW - BossBarDrawer.TOP_FREE.x - 118.0  # test_name_only와 같은 셈 (Hud.boss_bar_right 118)
	var fmt := Loc.t(WaveBannerData.default().more_format)
	var big := int(BossBanner.NAME_PX * feel.name_scale)
	var name_w := VW - WaveBannerData.default().group_side_margin * 2.0
	for f in DirAccess.get_files_at("res://data/enemies"):
		var d := load("res://data/enemies/" + f) as EnemyData if f.ends_with(".tres") else null
		if d == null or d.display_name == "" or not (d.is_elite or d.is_boss or d.boss_feel):
			continue
		var nm := BossIntroDraw.name_only(d.display_name)
		var parts := BossIntroDraw.split_name(d.display_name)
		_check("name_tag", UiStyle.TITLE_FONT, nm, EnemyNameTag.BOSS_PX if d.is_boss else EnemyNameTag.NAME_PX, 360.0, true)
		if d.is_boss or d.boss_feel:
			_check("hp_bar", UiStyle.TITLE_FONT, fmt % [nm, 2], 46, bar_w, true)
			_check("boss_banner", UiStyle.TITLE_FONT, d.display_name, BossBanner.NAME_PX, name_w, true)  # 소개 카드 없는 옛 띠
		_check("intro_name", UiStyle.TITLE_FONT, parts[1], big, name_w, true)
		_check("intro_rank", UiStyle.BODY_FONT, parts[0], feel.small_px, VW, false)
		if d.intro:
			_check("intro_title", UiStyle.BODY_FONT, d.intro.title, feel.small_px, VW, false)
			_check("intro_line", UiStyle.BODY_FONT, d.intro.line, feel.small_px, VW, false)


func _stages() -> void:
	var r := Rect2(24, 0, VW - 48, StageSelect.CARD_H)
	var x := 24.0 + 14.0 + (r.size.y - 28.0) + 22.0  # StageCardDrawer: 그림 칸 오른쪽
	var room := r.end.x - 150.0 - x
	for f in DirAccess.get_files_at("res://data/stages"):
		var st := load("res://data/stages/" + f) as StageTheme if f.ends_with(".tres") else null
		if st == null:
			continue
		_check("stage_title", UiStyle.TITLE_FONT, st.title, 50, room, true)
		if st.subtitle != "":
			_check("stage_line", UiStyle.BODY_FONT, st.entry_line("순신").split("\n")[0], 19, room, true)


func _skills() -> void:
	var r := 110.0  # TouchController.skill_button_radius 기본
	for f in DirAccess.get_files_at("res://data/heroes"):
		var h := load("res://data/heroes/" + f) as HeroData if f.ends_with(".tres") else null
		if h == null or h.kit == null:
			continue
		for def: SkillDef in [h.kit.tap, h.kit.dash, h.kit.charge, h.kit.counter]:
			if def == null:
				continue
			_check("skill_button", UiStyle.TITLE_FONT, def.display_name, 30, r * 1.9, true)
			_check("skill_status", UiStyle.TITLE_FONT, def.display_name, 16, 74.0, true)
		if h.kit.counter:
			_check("counter_shout", UiStyle.TITLE_FONT, Loc.t(h.kit.counter.display_name) + "!", 44, VW * 0.26, true)
