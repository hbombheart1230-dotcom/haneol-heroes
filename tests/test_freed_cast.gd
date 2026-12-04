extends GdUnitTestSuite
## 풀렸을 수 있는 객체를 `as`로 바꾸지 않기 (정적 검사). 출시 엔진 4.7.2는 풀린 객체를 `as`로 바꾸면 SIGSEGV로 죽는다
## (2026-12-03 S20, PC 최소 시험 3/3). 디버그 엔진·시험은 오류 줄만 내서 놓치기 쉽다.
## 이 검사가 보는 것: get_meta·배열·사전·.get()에서 꺼낸 값, 저장해 둔 속성(`x.prop as T`)·그 파일 멤버(`target as T`)를 같은 줄에서
## 바로 as로 바꾸는 꼴 (front()·pop_back(), 다른 변수에 담았다가 다음 줄에서 바꾸는 꼴, 부모 스크립트 멤버는 target만 잡는다).
## 저장해 둔 속성·멤버는 MetaRef.valid(값) as T로.
## 메타·배열·사전에 담아 둔 노드는 Variant로 받아 is_instance_valid를 먼저 본다 (MetaRef.live).
## WeakRef.get_ref()는 풀리면 null이라 괜찮다. Resource·RefCounted는 담아 두면 풀리지 않아 괜찮다.

## 배열·사전에서 꺼낸 노드를 `as`로 바꾸지만 바로 앞에서 유효를 확인했거나 방금 모은 목록인 곳: [파일, 줄에 든 글, 곳 수]
const CHECKED := [
	["scripts/combat/orbit_glyphs.gd", "follow as Enemy if follow and is_instance_valid(follow)", 1],
	["scripts/art/live3d/live3d_library.gd", "[0] as Skeleton3D", 1],
	["scripts/combat/formation_brain.gd", "(left[i] as Enemy)", 1],
	["scripts/combat/formation_brain.gd", "(_aiming[0] as Enemy)", 1],
	["scripts/combat/formation_rout.gd", "as Enemy", 5],
	["scripts/fx/frenzy_freeze.gd", "(p[0] as Node)", 1],
	["scripts/heroes/shin_saimdang/critter_skill.gd", "(mine[i] as SummonCritter)", 1],
	["scripts/ui/hud.gd", "bosses[0] as Enemy", 1],
	["scripts/combat/aura_tricks.gd", "MetaRef.valid(t[0]) as Node2D", 2],
	["scripts/combat/rain_curtain.gd", "MetaRef.valid(_shots[i]) as", 2],
]


func test_no_cast_on_stored_nodes() -> void:
	var meta := RegEx.create_from_string(r"get_meta\([^()]*\)[^\n]*?\bas\s+(\w+)")
	var stored := RegEx.create_from_string(r"(?:\]|\.get\([^()]*\))\)?\s+as\s+(\w+)")
	var left := {}
	for c in CHECKED:
		left["%s|%s" % [c[0], c[1]]] = c[2]
	var bad := PackedStringArray()
	for path in _scripts("res://scripts"):
		var short := path.trim_prefix("res://")
		var n := 0
		var text := FileAccess.get_file_as_string(path)
		var members := _members(text)
		for line in text.split("\n"):
			n += 1
			var code := line.get_slice("#", 0)
			for m in meta.search_all(code):
				if _can_be_freed(m.get_string(1)):
					bad.append("%s:%d 메타에서 꺼내 as %s → MetaRef.live 먼저" % [short, n, m.get_string(1)])
			var held := _held_casts(code, members)
			for m in stored.search_all(code):
				held.append(m.get_string(1))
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
	assert_array(Array(members)).contains_exactly_in_any_order(["target", "health"])
	for code in ["var tgt := e.target as Node2D", "var p := target as Player", "f(delta, target as Player)",
			"(sp.target as Player).is_dead()", "var c := (e.target) as Node2D", "var h := health as Health", "x.a.sprite as Node2D"]:
		assert_int(_held_casts(code, members).size()).override_failure_message(code).is_equal(1)
	for code in ["var tgt := MetaRef.valid(e.target) as Node2D", "var m := n as Enemy", "var p := e.get_parent() as EnemySpawner",
			"var h := local as Health"]:
		assert_int(_held_casts(code, members).size()).override_failure_message(code).is_equal(0)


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
	e._melee_context()


func test_the_check_knows_which_classes_can_be_freed() -> void:
	for name in ["Node2D", "Enemy", "SlamWeight", "BossStaging", "Health", "Object"]:
		assert_bool(_can_be_freed(name)).override_failure_message(name).is_true()
	for name in ["Tween", "Texture2D", "EnemyAttackData", "CcResist", "Vector2", "Array", "InkBatch"]:
		assert_bool(_can_be_freed(name)).override_failure_message(name).is_false()


## 파일 맨 앞 들여쓰기의 var 이름 (+ 부모에게 물려받는 일이 잦은 target).
func _members(text: String) -> PackedStringArray:
	var re := RegEx.create_from_string(r"(?m)^(?:@\w+(?:\([^)\n]*\))?\s+)*(?:static\s+)?var\s+(\w+)")
	var out := PackedStringArray()
	for m in re.search_all(text):
		out.append(m.get_string(1))
	if not out.has("target"):
		out.append("target")
	return out


## 한 줄에서 저장된 속성·멤버를 바로 as 하는 곳의 형 이름들.
func _held_casts(code: String, members: PackedStringArray) -> Array[String]:
	var prop := RegEx.create_from_string(r"(?:[\w\)\]]\.[a-z_]\w*|(?<!\w)\((?:\w+\.)+[a-z_]\w*\))\s+as\s+(\w+)")
	var bare := RegEx.create_from_string(r"(?<![\w.])([a-z_]\w*)\s+as\s+([A-Z]\w*)")
	var out: Array[String] = []
	for m in prop.search_all(code):
		out.append(m.get_string(1))
	for m in bare.search_all(code):
		if members.has(m.get_string(1)):
			out.append(m.get_string(2))
	return out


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
