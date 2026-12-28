extends GdUnitTestSuite
## 변형 패의 그림 (36): 쓸어버리기는 저마다 제 그림을 보이고, 나란히 놓이는 두 변형은 한눈에 다른 그림이다.

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]
const SLOTS: Array[StringName] = [&"tap", &"dash", &"charge", &"counter"]
const APART := 0.06  ## 16칸으로 줄인 두 그림의 평균 색 차이가 이보다 작으면 같은 그림으로 본다


func _form(h: HeroData, slot: StringName, side: StringName) -> UpgradeDef:
	for u: UpgradeDef in h.major_pool.upgrades:
		if u.form_of == slot and u.side == side:
			return u
	return null


## 고르는 화면에 실제로 나오는 그림: 제 그림, 없으면 기술 그림 (FormPairArt.draw와 같은 차례).
func _shown(h: HeroData, u: UpgradeDef) -> Texture2D:
	var own := FormPairUiData.get_default().art.get(u.id) as Texture2D
	if own:
		return own
	var b := RunBuild.new()
	b.hero = h
	return FormPairArt.skill_at(b, u.form_of).icon


func _small(t: Texture2D) -> Image:
	var i := t.get_image().duplicate() as Image  # 창 없는 실행에서는 그림이 함께 쓰는 것이라, 베끼지 않으면 뒤 시험의 그림까지 줄어든다
	if i.is_compressed():
		i.decompress()
	i.convert(Image.FORMAT_RGB8)
	i.resize(16, 16, Image.INTERPOLATE_LANCZOS)
	return i


func _gap(a: Image, b: Image) -> float:
	var sum := 0.0
	for y in 16:
		for x in 16:
			var p := a.get_pixel(x, y)
			var q := b.get_pixel(x, y)
			sum += (absf(p.r - q.r) + absf(p.g - q.g) + absf(p.b - q.b)) / 3.0
	return sum / 256.0


func test_every_sweep_card_points_at_its_own_picture() -> void:
	var art := FormPairUiData.get_default().art
	var seen := 0
	for id: String in HEROES:
		var h := load("res://data/heroes/%s.tres" % id) as HeroData
		for slot in SLOTS:
			var u := _form(h, slot, FormPairUiData.SWEEP)
			assert_object(u).override_failure_message("%s %s: 쓸어버리기 없음" % [id, slot]).is_not_null()
			var t := art.get(u.id) as Texture2D
			assert_object(t).override_failure_message("%s: 제 그림 없음" % u.id).is_not_null()
			assert_str(t.resource_path.get_file()).is_equal("%s.png" % u.id)
			seen += 1
	assert_int(seen).is_equal(16)


func test_the_two_forms_of_a_skill_never_show_the_same_picture() -> void:
	for id: String in HEROES:
		var h := load("res://data/heroes/%s.tres" % id) as HeroData
		for slot in SLOTS:
			var a := _form(h, slot, FormPairUiData.SWEEP)
			var b := _form(h, slot, FormPairUiData.FOCUS)
			var gap := _gap(_small(_shown(h, a)), _small(_shown(h, b)))
			assert_float(gap).override_failure_message("%s와 %s가 같은 그림이다 (%.3f)" % [a.id, b.id, gap]).is_greater(APART)


## 같은 파일을 두 이름으로 베껴 넣지 않는다: 제 그림끼리도 모두 다르다.
func test_no_two_own_pictures_are_alike() -> void:
	var art := FormPairUiData.get_default().art
	var small := {}
	for id: StringName in art:
		var i := _small(art[id])
		for other: StringName in small:
			var gap := _gap(i, small[other])
			assert_float(gap).override_failure_message("%s와 %s가 같은 그림이다 (%.3f)" % [id, other, gap]).is_greater(APART)
		small[id] = i
