extends GdUnitTestSuite
## 풀렸을 수 있는 객체를 `as`로 바꾸지 않기 (정적 검사). 출시 엔진 4.7.2는 풀린 객체를 `as`로 바꾸면 SIGSEGV로 죽는다
## (2026-12-03 S20, PC 최소 시험 3/3). 디버그 엔진·시험은 오류 줄만 내서 놓치기 쉽다.
## 이 검사가 보는 것: get_meta·배열·사전·.get()에서 꺼낸 값, 저장해 둔 속성(`x.prop as T`)·그 파일 멤버(`target as T`)를 같은 줄에서
## 바로 as로 바꾸는 꼴. 부모 스크립트에게 물려받은 멤버, 괄호를 몇 겹 낀 꼴·`a if c else x.y`도 잡는다.
## 못 잡는 것: front()·pop_back(), 다른 변수에 담았다가 다음 줄에서 바꾸는 꼴, 여러 줄에 걸친 괄호, 안쪽 클래스 멤버.
## 저장해 둔 속성·멤버는 MetaRef.valid(값) as T로.
## 메타·배열·사전에 담아 둔 노드는 Variant로 받아 is_instance_valid를 먼저 본다 (MetaRef.live).
## WeakRef.get_ref()는 풀리면 null이라 괜찮다. Resource·RefCounted는 담아 두면 풀리지 않아 괜찮다.

## 배열·사전에서 꺼낸 노드를 `as`로 바꾸지만 바로 앞에서 유효를 확인했거나 방금 모은 목록인 곳: [파일, 줄에 든 글, 곳 수]
const CHECKED := [
	["scripts/combat/air_look.gd", "(list[i] as Enemy)", 1],  # fan: 같은 함수에서 is_instance_valid로 방금 모은 목록
	["scripts/world/hazards/set_piece_beats.gd", "pair[0] as Enemy", 1],  # 바로 앞 줄 is_instance_valid
	["scripts/world/hazards/set_piece_react.gd", "pair[0] as Enemy", 1],  # ring_pass: 바로 앞 줄 is_instance_valid
	["scripts/world/hazards/set_piece_host.gd", "(_list[i][0] as Enemy)", 1],  # begin(): 방금 SetPieceReact.targets로 모은 산 적
	["scripts/combat/orbit_glyphs.gd", "follow as Enemy if follow and is_instance_valid(follow)", 1],
	["scripts/art/live3d/live3d_library.gd", "[0] as Skeleton3D", 1],
	["scripts/combat/formation_brain.gd", "(left[i] as Enemy)", 1],
	["scripts/combat/formation_rout.gd", "as Enemy", 5],
	["scripts/fx/frenzy_freeze.gd", "(p[0] as Node)", 1],
	["scripts/heroes/shin_saimdang/critter_skill.gd", "(mine[i] as SummonCritter)", 1],
	["scripts/heroes/shin_saimdang/petal_hop.gd", "(live[i] as Enemy)", 1],  # throw: 같은 함수에서 is_instance_valid로 방금 모은 목록
	["scripts/heroes/yi_sun_sin/yi_blade_turn.gd", "(rig.get(\"pivot\") as Node3D)", 1],  # pivot은 rig의 자식: 부르는 _process가 is_instance_valid(rig)를 먼저 본다
]


func test_no_cast_on_stored_nodes() -> void:
	var meta := RegEx.create_from_string(r"get_meta\([^()]*\)[^\n]*?\bas\s+(\w+)")
	var left := {}
	for c in CHECKED:
		left["%s|%s" % [c[0], c[1]]] = c[2]
	var bad := PackedStringArray()
	for path in _scripts("res://scripts"):
		var short := path.trim_prefix("res://")
		var n := 0
		var text := FileAccess.get_file_as_string(path)
		var members := _all_members(path)
		for line in text.split("\n"):
			n += 1
			var code := line.get_slice("#", 0)
			for m in meta.search_all(code):
				if _can_be_freed(m.get_string(1)):
					bad.append("%s:%d 메타에서 꺼내 as %s → MetaRef.live 먼저" % [short, n, m.get_string(1)])
			var held := _held_casts(code, members)
			for type in held:
				if not _can_be_freed(type) or meta.search(code):
					continue
				var ok := false
				for key: String in left:
					if left[key] > 0 and key.get_slice("|", 0) == short and code.contains(key.get_slice("|", 1)):
						left[key] -= 1
						ok = true
						break
				if not ok:
					bad.append("%s:%d 담아 둔 값을 as %s → MetaRef.valid·is_instance_valid 먼저 (확인했으면 CHECKED에)" % [short, n, type])
	for key: String in left:  # 쓰이지 않는 허용 줄은 지운다 (자리가 바뀌면 새 곳이 숨어들지 않게)
		if left[key] != 0:
			bad.append("CHECKED가 남음: %s (%d)" % [key, left[key]])
	assert_array(bad).is_empty()


func test_the_check_sees_property_and_member_casts() -> void:
	var members := _members("var target: Node2D\n@onready var health: Health = $Health\n\tvar local := 1\n")
	assert_array(Array(members)).contains_exactly_in_any_order(["target", "health", "owner"])
	for code in ["var tgt := e.target as Node2D", "var p := target as Player", "f(delta, target as Player)",
			"(sp.target as Player).is_dead()", "var c := (e.target) as Node2D", "var h := health as Health", "x.a.sprite as Node2D"]:
		assert_int(_held_casts(code, members).size()).override_failure_message(code).is_equal(1)
	for code in ["var tgt := MetaRef.valid(e.target) as Node2D", "var m := n as Enemy", "var p := e.get_parent() as EnemySpawner",
			"var h := local as Health"]:
		assert_int(_held_casts(code, members).size()).override_failure_message(code).is_equal(0)


func test_the_check_sees_through_parentheses() -> void:
	var members := _members("var sprite: AnimatedSprite2D\n")
	for code in ["var c := ((e.target)) as Node2D", "var c := ( e.target ) as Node2D", "var s := (sprite) as Node2D",
			"var s := ((self.sprite)) as Node2D", "var p := (main.player if main else null) as Player",
			"var p := (null if over else target) as Player", "var p := (a if c else (b if d else e.target)) as Player",
			"((e.target) as Player).die()", "var n := ((arr[0])) as Node2D", "var n := (arr[0] if c else null) as Enemy",
			"var n := (d[\"k\"] if c else null) as Node", "var n := d.get(Vector2i(x, y)) as Node", "var n := e.get_meta(StringName(k)) as Enemy",
			"var n := left[i] as Enemy"]:
		assert_int(_held_casts(code, members).size()).override_failure_message(code).is_equal(1)
	for code in ["var c := (MetaRef.valid(e.target)) as Node2D", "var p := MetaRef.valid(main.player if main else null) as Player",
			"var p := (e.get_parent()) as EnemySpawner", "var p := (n if e.target else null) as Enemy",
			"var p := get_node(String(e.name)) as Node2D",
			"var a := [1, 2] as Array"]:
		assert_int(_held_casts(code, members).size()).override_failure_message(code).is_equal(0)


## 자식 스크립트에서 부모의 멤버를 바로 as 하는 것도 잡는다.
func test_the_check_knows_inherited_members() -> void:
	var path := "res://scripts/player/player_view_3d.gd"
	assert_bool(_members(FileAccess.get_file_as_string(path)).has("player")).is_false()
	var members := _all_members(path)
	assert_bool(members.has("player")).is_true()
	assert_bool(members.has("owner")).is_true()
	assert_int(_held_casts("var p := player as Player", members).size()).is_equal(1)


## 풀린 노드를 도우미에 넘기면 null (오류 없이).
func test_valid_returns_null_for_freed_node() -> void:
	var holder := {"n": Node2D.new()}
	assert_bool(MetaRef.valid(holder.n) == holder.n).is_true()
	(holder.n as Node2D).free()
	assert_bool(MetaRef.valid(holder.n) == null).is_true()
	assert_bool(MetaRef.valid(null) == null).is_true()


## 겨냥하던 노드가 먼저 풀려도 갇힘 풀기·이동·근접 판단이 오류 없이 지나간다.
func test_freed_target_is_skipped() -> void:
	var e := (load("res://scenes/enemy.tscn") as PackedScene).instantiate() as Enemy
	add_child(auto_free(e))
	e.set_physics_process(false)
	var t := Node2D.new()
	add_child(t)
	e.target = t
	t.free()
	e.unstick.tick(e, 0.1, Vector2.RIGHT * 100.0)
	assert_vector(EnemySteer.chase(e, [])).is_equal(Vector2.ZERO)
	assert_vector(EnemySteer.dir_to_target(e)).is_equal(Vector2.ZERO)
	EnemyMeleeContext.apply(e)


func test_the_check_knows_which_classes_can_be_freed() -> void:
	for name in ["Node2D", "Enemy", "SlamWeight", "BossStaging", "Health", "Object"]:
		assert_bool(_can_be_freed(name)).override_failure_message(name).is_true()
	for name in ["Tween", "Texture2D", "EnemyAttackData", "CcResist", "Vector2", "Array", "InkBatch"]:
		assert_bool(_can_be_freed(name)).override_failure_message(name).is_false()


## 파일 맨 앞 들여쓰기의 var 이름 (+ 늘 담아 둔 값으로 보는 target·엔진 속성 owner).
func _members(text: String) -> PackedStringArray:
	var re := RegEx.create_from_string(r"(?m)^(?:@\w+(?:\([^)\n]*\))?\s+)*(?:static\s+)?var\s+(\w+)")
	var out := PackedStringArray()
	for m in re.search_all(text):
		out.append(m.get_string(1))
	for always in ["target", "owner"]:
		if not out.has(always):
			out.append(always)
	return out


## 그 파일과 부모 스크립트들의 멤버.
func _all_members(path: String) -> PackedStringArray:
	var out := _members(FileAccess.get_file_as_string(path))
	var base := (load(path) as Script).get_base_script()
	while base:
		out.append_array(_members(FileAccess.get_file_as_string(base.resource_path)))
		base = base.get_base_script()
	return out


## 한 줄에서 저장된 속성·멤버를 바로 as 하는 곳의 형 이름들.
func _held_casts(code: String, members: PackedStringArray) -> Array[String]:
	var cast := RegEx.create_from_string(r"\s+as\s+(\w+)")
	var out: Array[String] = []
	for m in cast.search_all(code):
		if _is_held(code.substr(0, m.get_start()), members):
			out.append(m.get_string(1))
	return out


## `as` 앞 글의 끝 식이 저장해 둔 값인가. 괄호는 벗겨 들어가고, 함수 부름의 결과는 아니다.
func _is_held(before: String, members: PackedStringArray) -> bool:
	var text := before.strip_edges(false, true)
	if text.ends_with("]"):  # 배열·사전에서 꺼낸 것 (배열 글 자체는 아니다)
		var at_open := _open_pair(text, "[", "]")
		return at_open > 0 and _ends_value(text[at_open - 1])
	if text.ends_with(")"):
		var open := _open_pair(text, "(", ")")
		if open < 0:
			return false
		if open > 0 and _ends_value(text[open - 1]):  # 함수 부름: .get()·get_meta()만 담아 둔 값
			var name := text.substr(0, open)
			return name.ends_with(".get") or name.ends_with("get_meta")
		return _is_any_held(text.substr(open + 1, text.length() - open - 2), members)
	var tail := RegEx.create_from_string(r"(?<!\w)[a-z_]\w*$").search(text)
	if tail == null:
		return false
	var at := tail.get_start()
	if at >= 2 and text[at - 1] == ".":  # x.prop
		return RegEx.create_from_string(r"[\w\)\]]").search(text[at - 2]) != null
	return members.has(tail.get_string())


## 괄호 안: `a if c else b`면 값이 되는 a·b만 본다.
func _is_any_held(inner: String, members: PackedStringArray) -> bool:
	var text := inner.strip_edges()
	if text.ends_with(")") and _open_pair(text, "(", ")") == 0:  # 통째로 한 겹 더 싼 것
		return _is_any_held(text.substr(1, text.length() - 2), members)
	var pick := RegEx.create_from_string(r"^(.*?)\s+if\s+.*?\s+else\s+(.*)$").search(text)
	if pick:
		return _is_any_held(pick.get_string(1), members) or _is_any_held(pick.get_string(2), members)
	return _is_held(inner, members)


## 값이 끝나는 글자인가 (그 뒤의 괄호는 부름·꺼내기).
func _ends_value(c: String) -> bool:
	return RegEx.create_from_string(r"[\w\)\]]").search(c) != null


## 글 끝의 닫는 괄호와 짝인 여는 괄호 자리 (없으면 -1: 여러 줄).
func _open_pair(text: String, opening: String, closing: String) -> int:
	var depth := 0
	for i in range(text.length() - 1, -1, -1):
		if text[i] == closing:
			depth += 1
		elif text[i] == opening:
			depth -= 1
			if depth == 0:
				return i
	return -1


## 노드처럼 따로 풀리는 객체인가 (RefCounted·값 형은 아님).
func _can_be_freed(name: String) -> bool:
	var at := name
	var classes := ProjectSettings.get_global_class_list()
	for hop in 12:
		if ClassDB.class_exists(at):
			return not ClassDB.is_parent_class(at, "RefCounted")
		var next := ""
		for c in classes:
			if String(c["class"]) == at:
				next = String(c["base"])
		if next == "":
			return false
		at = next
	return false


func _scripts(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_scripts(dir.path_join(d)))
	return out


func test_hero_notes_take_freed_nodes() -> void:  # 광개토 벼락길 늦은 람다가 풀린 영웅으로 strip을 부르던 것 (통합 run 47250058163)
	var p := Player.new()
	var e := Enemy.new()
	p.free()
	e.free()
	var d := SkillDef.new()
	d.counter_tags = PackedStringArray(["line", "big", "gather", "attach"])
	HeroLine.note(p, d, Vector2.ZERO, Vector2(100, 0))
	HeroCues.note_cast(p, d)
	HeroCues.note_finisher(p)
	HeroCues.note_pull(e, d)
	HeroCues.note_attach(e, d)
	assert_bool(is_instance_valid(p)).is_false()  # 멈추지 않고 여기까지 옴
