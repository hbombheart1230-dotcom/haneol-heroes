extends PilsalWindowRig
## 필살 답 글대로만 하면 정말 풀리는가: 대장 열하나 × 보통·어려움·지옥 (37). 시마즈의 반격은 test_pilsal_counter가 세 난이도를 본다.
## 손은 글에 적힌 것만 한다 (물체 곁으로 걸어가 친다 · 돈다 · 숨는다 · 따라 걷는다 · 손을 뗀다). 대장은 치지 않는다.
## 그리고 굳을 때의 글: 걸어서는 못 나가는 모양이니 어느 대장이든 '내달려라'로 끝난다.

const Hands := preload("res://tools/sim/pilsal_know_hands.gd")
const READ := 36  ## 글을 읽는 틀 (0.6초)
const HIT_EVERY := 18  ## 곁에서 한 대씩 치는 틀 사이 (0.3초)

var _seen := {}
var _side := 0.0


func _ready_hero() -> void:
	var hd := load("res://data/heroes/yi_sun_sin.tres") as HeroData
	var c := SkillCaster.new()
	c.name = "SkillCaster"
	c.player = player
	c.kit = hd.kit
	player.add_child(c)
	c.set_process(false)
	c.set_physics_process(false)
	player.move_speed = hd.move_speed
	player.dash_distance = hd.dash_distance
	player.dash_duration = hd.dash_duration
	player.dash = DashCharges.new(hd.max_dash_charges, player.dash_recharge_time)


## 살아 있는 답 물체 가운데 가장 가까운 것.
func _nearest(b: Enemy) -> Enemy:
	var best: Enemy = null
	for w: Variant in b.get_meta(BossPilsalAnswer.TARGETS, []):
		if is_instance_valid(w) and not (w as Enemy).health.is_dead():
			if best == null or player.global_position.distance_to((w as Enemy).global_position) < player.global_position.distance_to(best.global_position):
				best = w
	return best


## 글대로 한 틀.
func _do(b: Enemy, f: int) -> void:
	player.set_move_input(Vector2.ZERO)
	if f < READ or b.has_meta(PilsalStillAnswer.META) or Hands.go(b, player, f, _seen):
		return
	var pos := player.global_position
	var off := pos - b.global_position
	var lasso := PilsalLassoAnswer.of(b)
	if lasso:  # 밖으로 크게 돌아라: 감기는 데보다 60px 밖을 한쪽으로
		_side = lasso.open_side if _side == 0.0 else _side
		var out := off.normalized()
		var r := lasso.rule.wrap_min_px + 60.0
		player.set_move_input((out.orthogonal() * -_side + out * clampf((r - off.length()) / 30.0, -1.0, 1.0)).normalized())
		return
	if b.has_meta(BossPilsalAnswer.SHOTS_LEFT):  # 물러나 불화살로 내달려라
		for n in sp.get_children():
			var a := n as EnemyArrow
			if a and not a.is_queued_for_deletion() and off.length() >= 230.0 and a.global_position.distance_to(pos) < 190.0 and not player.is_dashing():
				player.request_dash((a.global_position - pos).normalized())
				return
		player.set_move_input(off.normalized() if off.length() < 330.0 else Vector2.ZERO)
		return
	var w := _nearest(b)
	if w == null:
		return
	var to := w.global_position - pos
	player.set_move_input(to.normalized() if to.length() > 60.0 else Vector2.ZERO)
	if to.length() <= 80.0 and f % HIT_EVERY == 0:
		w.health.damage(12)


## 대장을 세워 큰 필살 하나를 글대로 푼다. 반환: [풀었나, 걸린 초].
func _told(d: EnemyData, mode: int) -> Array:
	BossSim.reset_globals()  # 앞 판의 멈칫이 남지 않게
	EnemyAttack.clock = func() -> float: return now
	await get_tree().physics_frame  # 물리 틀 안에서 굴려야 한 틱의 걸음이 맞다
	_seen = {}
	_side = 0.0
	player.set_move_input(Vector2.ZERO)
	var waki := d.boss_feel.frame.flag_powers_pilsal
	var b := _open(d, waki, false)
	b.difficulty_mode = mode
	b.difficulty_level = mode
	var ad := BossPilsalAnswer.data_of(b)
	if not ad.big_first:
		_lent = ad
		ad.big_first = true
	_arm(b)
	var from := now
	var ok := false
	for f in 60 * 16:
		player.health.current = player.health.max
		_do(b, f)
		player._physics_process(DT)
		_step(b)
		for n in sp.get_children():
			if n.is_queued_for_deletion():
				continue
			if n is EnemyArrow:
				n.set_physics_process(false)
				if (n as EnemyArrow).step(DT):
					n.free()
			elif n is ArrowDeflect:
				n.set_physics_process(false)
				(n as ArrowDeflect).step(DT)
		ok = int(b.get_meta(BossPilsalAnswer.OK, 0)) > 0
		if ok or int(b.get_meta(BossPilsalAnswer.FAIL, 0)) > 0:
			break
	BossPilsalAnswer.clear(b)
	_drop()
	return [ok, now - from]


## 답이 있는 대장 모두 (와키는 판 설정에서 틀이 정해진다).
func _everyone() -> Array[EnemyData]:
	var out: Array[EnemyData] = []
	var ids := {}
	for src: EnemyData in _bosses() + [load("res://data/enemies/waegun_commander.tres") as EnemyData]:
		var d := BossModePick.apply(src)
		if not ids.has(d.id) and d.boss_feel.frame.pilsal_answer:
			ids[d.id] = true
			out.append(d)
	return out


func test_doing_only_what_the_words_say_breaks_every_boss() -> void:
	_ready_hero()
	var bad := PackedStringArray()
	var seen := 0
	for d in _everyone():
		if d.boss_feel.frame.pilsal_answer.kind == PilsalAnswerData.Kind.COUNTER:
			continue
		for mode in 3:
			var r: Array = await _told(d, mode)
			seen += 1
			var line := "%s 난이도%d %s %.1f초" % [d.display_name, mode, "풀림" if r[0] else "못 풂", r[1]]
			print("[글대로] ", line)
			if not r[0]:
				bad.append(line)
	assert_int(seen).is_greater_equal(33)
	assert_array(bad).override_failure_message("\n".join(bad)).is_empty()


## 걸어서는 못 나간다 (test_pilsal_shape). 그러니 갈 곳만 말하지 않고 '내달려라'까지 말한다.
func test_the_lock_word_always_says_dash() -> void:
	var n := 0
	for src in _everyone():
		var f := src.boss_feel.frame
		var word := f.pilsal_lock_text if f.pilsal_lock_text != "" else "내달려라"
		assert_str(word).override_failure_message(src.display_name).ends_with("내달려라")
		for lang in [Loc.KO, Loc.EN]:
			Loc.apply(lang)
			var whole := "%s · %s" % [Loc.t("일"), Loc.t(word)]
			if lang == Loc.EN:
				assert_str(Loc.t(word).to_lower()).contains("dash")
			assert_float(UiStyle.TITLE_FONT.get_string_size(whole, HORIZONTAL_ALIGNMENT_LEFT, -1, 44).x).override_failure_message(whole).is_less(720.0 * BigBeatCueView.FIT)
		Loc.apply(Loc.KO)
		n += 1
	assert_int(n).is_greater_equal(12)
