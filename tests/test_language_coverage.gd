extends GdUnitTestSuite
## 화면에 보이는 한국어 글은 모두 영어 번역(data/i18n/en/*.po)이 있어야 한다.
## 세는 쪽은 tools/i18n/extract_strings.py --check (스크립트·데이터의 한국어 글을 모아 PO 열쇠와 맞춘다).
## 개발 메모·시험 글·내부 표식만 tools/i18n/allow_ko.txt에 적는다. 새 카드·적·전장 글을 넣고 PO를 안 채우면 여기서 걸린다.

const SCRIPT := "tools/i18n/extract_strings.py"
const ALLOW := "res://tools/i18n/allow_ko.txt"


func _run_check() -> Array:
	var root := ProjectSettings.globalize_path("res://")
	for py in ["python3", "python"]:
		var out: Array = []
		var code := OS.execute("sh", ["-c", "cd '%s' && %s %s --check" % [root, py, SCRIPT]], out, true)
		if code == 127 or code == -1:
			continue  # 이 파이썬이 없다
		return [code, "".join(out)]
	return [-1, ""]


func test_every_visible_korean_string_has_english() -> void:
	var r := _run_check()
	if r[0] == -1:
		# 러너(CI)에서는 파이썬이 없으면 검사가 조용히 빠지지 않게 실패시킨다. 개인 PC에서만 건너뜀.
		assert_bool(OS.get_environment("GITHUB_ACTIONS") != "true").override_failure_message("파이썬을 못 찾아 영어 빠진 글 검사를 못 돌렸다").is_true()
		push_warning("파이썬이 없어 영어 빠진 글 검사를 건너뜀 (개인 PC)")
		return
	print("[coverage] python exit=%d" % r[0])
	assert_int(r[0]).override_failure_message("영어 번역이 빠진 화면 글이 있다 (PO에 더하거나 개발 메모면 allow_ko.txt에):\n%s" % String(r[1]).left(1500)).is_equal(0)


## 허용 목록이 PO 번역이 이미 있는 글을 숨기지 않는다 (번역이 생기면 목록에서 뺀다).
func test_allow_list_has_no_translated_string() -> void:
	var f := FileAccess.open(ALLOW, FileAccess.READ)
	assert_object(f).is_not_null()
	var have := {}
	for p in Loc.po_files():
		var tr := load(p) as Translation
		for id in tr.get_message_list():
			have[String(id)] = true
	var dup := PackedStringArray()
	while not f.eof_reached():
		var line := f.get_line().strip_edges()
		if line == "":
			continue
		var s := String(JSON.parse_string(line))
		if have.has(s):
			dup.append(s)
	assert_array(dup).override_failure_message("번역이 있는데 허용 목록에도 있음: %s" % ", ".join(dup)).is_empty()


## 새로 채운 글은 영어로 바뀌어 나온다 (한국어 그대로 나오면 열쇠가 어긋난 것).
func test_gap_samples_translate() -> void:
	Loc.apply(Loc.EN)
	for ko in ["창 든 문지기", "학익진", "받아쳤다!", "다음은 전체판에서 열림", "입은 패"]:
		assert_str(Loc.t(ko)).override_failure_message("영어 없음: %s" % ko).is_not_equal(ko)
	assert_str(Loc.t("%s 끝") % "First Wave").is_equal("First Wave cleared")
	Loc.apply(Loc.KO)
