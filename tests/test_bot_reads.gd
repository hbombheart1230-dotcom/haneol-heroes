extends GdUnitTestSuite
## 봇 코드는 적·화살의 자리와 빠르기를 BotSight.at으로만 읽는다 (12-26 메인: 화면 밖 자리가 세 번 다른 곳에서 샜다).
## 진짜 자리를 꼭 읽어야 하는 줄은 그 줄에 "참자리: <까닭>"을 적는다. 봇은 물체를 옮기지도 않는다 (옮겼다 되돌리기만 해도 판이 갈린다). 게임의 도움 함수를 거쳐 읽는 것은 HELPERS와 관문의 body 갈래 (blind_gate)가 본다.

## 봇의 판단이 지나는 파일 가운데 이름이 bot_로 안 시작하는 것.
const MORE := ["sim_charge", "sim_skilled", "sim_answer_walk", "sim_dodge", "stage_sim"]
## 영웅 자신·화면 네모·손가락·격자는 숨은 것이 아니다.
const OPEN := ["p", "player", "_player", "bot.player", "sim.player", "bot_player", "_bot.player", "view", "r", "g.region"]
## 안에서 적의 참자리를 읽는 게임의 도움 함수: 봇은 부르지 않는다.
const HELPERS := ["t.call(&\"escape\""]  # PilsalTrapAnswer.escape
## 물체의 자리를 바꾸는 말. 관문(bot_blind)과 그 도구(bot_swap)만 쓴다.
const MOVES := "BotSwap\\.move\\(|\\.(global_)?position\\s*[+*-]?=[^=]"
## 화면에 안 적힌 판정값 (12-26 아스트라 2차 1번): 화살의 판정 반지름·빠르기·방향, 접촉 피해와 그 규칙, 충돌체 크기. 봇은 BotGuess로 어림한다. 꼭 읽는 줄에는 "참값: <까닭>".
const RULES := "\\b(a|n|best|arrow)\\.(speed|direction|radius|player_radius)\\b|as EnemyArrow\\)\\.(speed|direction|radius|player_radius)\\b|\\bcontact_damage\\b|contact_only_attacking|\\bbody_r\\(|CollisionShape"
const TOUCH := ["bot_finger.gd", "bot_touch_replay.gd"]  ## e.position이 손가락 자리인 파일


func _files() -> PackedStringArray:
	var out := PackedStringArray()
	for f in DirAccess.get_files_at("res://tests"):
		if f.ends_with(".gd") and (f.begins_with("bot_") or MORE.has(f.get_basename())):
			out.append(f)
	return out


static func bad(line: String, touch := false) -> bool:
	if line.contains("참자리:"):
		return false
	var code := line.get_slice("#", 0)
	var re := RegEx.create_from_string("([A-Za-z_][\\w\\.]*|[\\)\\]])\\.(global_position|global_transform|get_global_position|position|velocity|walk_velocity)\\b")
	for m in re.search_all(code):
		if not OPEN.has(m.get_string(1)) and not (touch and m.get_string(2) == "position"):
			return true
	return HELPERS.any(func(h: String) -> bool: return code.contains(h))


static func moves(line: String) -> bool:
	return RegEx.create_from_string(MOVES).search(line.get_slice("#", 0)) != null


static func reads_rule(line: String) -> bool:
	return not line.contains("참값:") and RegEx.create_from_string(RULES).search(line.get_slice("#", 0)) != null


func test_bot_code_guesses_what_the_screen_does_not_say() -> void:
	assert_bool(reads_rule("	var w := path(a.global_position, a.direction, 1.0)")).is_true()
	assert_bool(reads_rule("	if e.contact_damage > 0:")).is_true()
	assert_bool(reads_rule("	x((n as EnemyArrow).speed)")).is_true()
	assert_bool(reads_rule("	x(BotGuess.speed(a), SimWorld.body_r(e))")).is_true()
	assert_bool(reads_rule("	x(BotGuess.speed(a), a.data.radius)")).is_false()
	var found := PackedStringArray()
	for f in _files():
		if f in ["bot_blind.gd", "stage_sim.gd"]:  # 관문이 흔드는 곳, 세계를 굴리는 곳
			continue
		var n := 0
		for line in FileAccess.get_file_as_string("res://tests/" + f).split("\n"):
			n += 1
			if reads_rule(line):
				found.append("%s:%d %s" % [f, n, line.strip_edges()])
	assert_array(Array(found)).override_failure_message("BotGuess로 어림하거나 그 줄에 '참값: <까닭>'을 적는다:\n" + "\n".join(found)).is_empty()


func test_the_finder_finds() -> void:
	assert_bool(bad("	var to := boss.global_position - p.global_position")).is_true()
	assert_bool(bad("	x((n as Node2D).global_position)")).is_true()
	assert_bool(bad("	var v := e.velocity")).is_true()
	assert_bool(bad("	var to := BotSight.at(boss) - p.global_position")).is_false()
	assert_bool(bad("	x(e.global_position)  # 참자리: 셈만")).is_false()
	assert_bool(bad("## boss.global_position")).is_false()
	assert_bool(bad("	BotLift.dash(p, t.call(&\"escape\", pos))")).is_true()
	assert_bool(moves("	BotSwap.move(e, at(e))")).is_true()
	assert_bool(moves("	e.global_position = to")).is_true()
	assert_bool(moves("	if e.position == to:")).is_false()


func test_bot_code_reads_enemies_only_through_its_eyes() -> void:
	var found := PackedStringArray()
	var files := _files()
	assert_int(files.size()).is_greater(30)
	for f in files:
		var n := 0
		for line in FileAccess.get_file_as_string("res://tests/" + f).split("\n"):
			n += 1
			if bad(line, TOUCH.has(f)):
				found.append("%s:%d %s" % [f, n, line.strip_edges()])
	assert_array(Array(found)).override_failure_message("BotSight.at으로 읽거나 그 줄에 '참자리: <까닭>'을 적는다:\n" + "\n".join(found)).is_empty()


## 봇은 물체를 옮기지 않는다: 옮겼다 되돌리기만 해도 판이 갈린다 (12-26: 네 판 가운데 두 판). 관문의 body 갈래만 그것을 알고 쓴다.
func test_bot_code_never_moves_a_body() -> void:
	var found := PackedStringArray()
	for f in _files():
		if f in ["bot_blind.gd", "bot_swap.gd"] or TOUCH.has(f) or f == "stage_sim.gd":
			continue
		for line in FileAccess.get_file_as_string("res://tests/" + f).split("\n"):
			if moves(line):
				found.append("%s %s" % [f, line.strip_edges()])
	assert_array(Array(found)).is_empty()
