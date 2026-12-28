extends GdUnitTestSuite
## 필살 답 글은 늘 하나 (PilsalWhy.word, 12-29): 같은 글이 또 뜨면 새로 시작하고, 다른 글이면 앞 글은 바로 걷힌다. 피해 숫자는 그대로다.


func _words(fx: FxLayer) -> Array:
	return fx._fx.filter(func(f: Dictionary) -> bool: return f.get("tag", &"") == PilsalWhy.TAG)


func test_the_same_answer_word_starts_over_instead_of_piling_up() -> void:
	var fx: FxLayer = auto_free(FxLayer.new())
	for i in 6:
		PilsalWhy.word(fx, Vector2(i * 12.0, 0), "더 멀리 돌아라", PilsalWhy.COLOR, PilsalWhy.PX, 1.6)
		assert_float(_words(fx)[0]["t"]).is_equal(0.0)
		fx._process(0.3)
	assert_int(_words(fx).size()).is_equal(1)
	assert_float(_words(fx)[0]["pos"].x).is_equal(60.0)  # 가장 새 자리


func test_another_answer_word_replaces_the_old_one_and_leaves_other_text() -> void:
	var fx: FxLayer = auto_free(FxLayer.new())
	fx.add_label(Vector2.ZERO, "막힘", Color.WHITE)
	PilsalWhy.word(fx, Vector2.ZERO, "너무 일러!", PilsalWhy.COLOR, PilsalWhy.PX, 1.6)
	PilsalWhy.word(fx, Vector2.ZERO, "1/2", Color.WHITE, 96, 2.0)
	assert_int(_words(fx).size()).is_equal(1)
	assert_str(_words(fx)[0]["text"]).is_equal("1/2")
	assert_int(fx.number_count()).is_equal(2)  # 답 글 아닌 글은 남는다


## 답 글을 띄우는 자리는 모두 같은 자리(TAG)를 쓴다: 답 코드가 add_label을 바로 부르지 않는다.
func test_every_answer_uses_the_one_place() -> void:
	for dir: String in ["res://scripts/combat/", "res://scripts/fx/"]:
		for file in DirAccess.get_files_at(dir):
			if file.begins_with("pilsal_") and file.ends_with(".gd") and not file in ["pilsal_why.gd", "pilsal_result.gd"]:  # 결과 글(깎인 체력·막음)은 답 글이 아니다
				assert_bool(FileAccess.get_file_as_string(dir + file).contains(".add_label(")).override_failure_message(file).is_false()


## 불화살을 되받는 순간의 "받아치기!"도 필살 답일 때는 그 자리를 쓴다. 보통 화살은 그대로.
func test_the_deflect_word_takes_the_place_only_for_answer_shots() -> void:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	add_child(p)
	p.set_physics_process(false)
	var ctx := SkillContext.new()
	ctx.player = p
	ctx.fx = auto_free(FxLayer.new())
	ctx.hit_stop_enabled = false
	ArrowDeflect.reset()
	PilsalWhy.word(ctx.fx, Vector2.ZERO, "더 물러나라", PilsalWhy.COLOR)
	DeflectCue.on_deflect(ArrowDeflect.get_default(), ctx, Vector2.ZERO, Vector2.RIGHT)
	assert_str(_words(ctx.fx)[0]["text"]).is_equal("더 물러나라")
	DeflectCue.on_deflect(ArrowDeflect.get_default(), ctx, Vector2.ZERO, Vector2.RIGHT, true)
	assert_int(_words(ctx.fx).size()).is_equal(1)
	assert_str(_words(ctx.fx)[0]["text"]).is_equal(Loc.t(ArrowDeflect.get_default().first_label))
	ArrowDeflect.reset()
