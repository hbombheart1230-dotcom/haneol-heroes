extends GdUnitTestSuite
## 풀렸을 수 있는 객체를 `as`로 바꾸지 않기 (정적 검사). 출시 엔진 4.7.2는 풀린 객체를 `as`로 바꾸면 SIGSEGV로 죽는다
## (2026-12-03 S20, PC 최소 시험 3/3). 디버그 엔진·시험은 오류 줄만 내서 놓치기 쉽다.
## 이 검사가 보는 것은 get_meta·배열·사전·.get()에서 꺼낸 값을 같은 줄에서 바로 as로 바꾸는 꼴만이다 (멤버 값, front()·pop_back(),
## 다음 줄에서 바꾸는 꼴은 못 잡는다: 담아 둔 노드는 늘 유효 확인 먼저).
## 메타·배열·사전에 담아 둔 노드는 Variant로 받아 is_instance_valid를 먼저 본다 (MetaRef.live).
## WeakRef.get_ref()는 풀리면 null이라 괜찮다. Resource·RefCounted는 담아 두면 풀리지 않아 괜찮다.

## 배열·사전에서 꺼낸 노드를 `as`로 바꾸지만 바로 앞에서 유효를 확인했거나 방금 모은 목록인 곳: [파일, 줄에 든 글, 곳 수]
const CHECKED := [
	["scripts/art/live3d/live3d_library.gd", "[0] as Skeleton3D", 1],
	["scripts/combat/formation_brain.gd", "(left[i] as Enemy)", 1],
	["scripts/combat/formation_brain.gd", "(_aiming[0] as Enemy)", 1],
	["scripts/combat/formation_rout.gd", "as Enemy", 5],
	["scripts/combat/spawn_waves.gd", "sp.target.get(\"health\") as Health", 1],
	["scripts/fx/frenzy_freeze.gd", "(p[0] as Node)", 1],
	["scripts/heroes/shin_saimdang/critter_skill.gd", "(mine[i] as SummonCritter)", 1],
	["scripts/ui/hud.gd", "bosses[0] as Enemy", 1],
	["scripts/world/zone_hop.gd", "main.get(\"player\") as Player", 1],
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
		for line in FileAccess.get_file_as_string(path).split("\n"):
			n += 1
			var code := line.get_slice("#", 0)
			for m in meta.search_all(code):
				if _can_be_freed(m.get_string(1)):
					bad.append("%s:%d 메타에서 꺼내 as %s → MetaRef.live 먼저" % [short, n, m.get_string(1)])
			for m in stored.search_all(code):
				if not _can_be_freed(m.get_string(1)) or meta.search(code):
					continue
				var ok := false
				for key: String in left:
					if left[key] > 0 and key.get_slice("|", 0) == short and code.contains(key.get_slice("|", 1)):
						left[key] -= 1
						ok = true
						break
				if not ok:
					bad.append("%s:%d 배열·사전에서 꺼내 as %s → is_instance_valid 먼저 (확인했으면 CHECKED에)" % [short, n, m.get_string(1)])
	for key: String in left:  # 쓰이지 않는 허용 줄은 지운다 (자리가 바뀌면 새 곳이 숨어들지 않게)
		if left[key] != 0:
			bad.append("CHECKED가 남음: %s (%d)" % [key, left[key]])
	assert_array(bad).is_empty()


func test_the_check_knows_which_classes_can_be_freed() -> void:
	for name in ["Node2D", "Enemy", "SlamWeight", "BossStaging", "Health", "Object"]:
		assert_bool(_can_be_freed(name)).override_failure_message(name).is_true()
	for name in ["Tween", "Texture2D", "EnemyAttackData", "CcResist", "Vector2", "Array", "InkBatch"]:
		assert_bool(_can_be_freed(name)).override_failure_message(name).is_false()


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
