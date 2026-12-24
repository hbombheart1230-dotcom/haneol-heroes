extends GdUnitTestSuite
## 디버프에 걸린 채 겹쳐 오는 수의 바닥 예고는 어느 대장이든 어느 난이도든 보인다 (12-25: 와키 지옥에서 안 보이는 원에 맞던 것).
## 대장 자료를 모두 훑으니 새 대장·새 디버프도 저절로 걸린다.


func _attacks(r: Resource, seen: Dictionary, out: Array[EnemyAttackData]) -> void:
	if r == null or seen.has(r) or r is Texture2D or r is Script or r is SpriteFrames:
		return
	seen[r] = true
	if r is EnemyAttackData and (r as EnemyAttackData).debuff:
		out.append(r)
	for q in r.get_property_list():
		if int(q["usage"]) & PROPERTY_USAGE_STORAGE and int(q["type"]) in [TYPE_OBJECT, TYPE_ARRAY]:
			var v: Variant = r.get(q["name"])
			for x: Variant in (v if v is Array else [v]):
				if x is Resource:
					_attacks(x, seen, out)


func test_every_boss_shows_the_attack_that_overlaps_its_debuff() -> void:
	var bosses := 0
	var overlaps := PackedStringArray()
	var hidden := PackedStringArray()
	var ts := TellShowData.get_default()
	for f in DirAccess.get_files_at("res://data/enemies"):
		if not f.ends_with(".tres"):
			continue
		var e := load("res://data/enemies/" + f) as EnemyData
		if e == null or not e.is_boss:
			continue
		bosses += 1
		var found: Array[EnemyAttackData] = []
		_attacks(e, {}, found)
		for d in found:
			for mode in 3:
				if BossDebuffData.at(d.debuff.overlap, mode) <= 0.0:
					continue
				var h := BossDebuff.fit_attack(d, mode)
				if h.follow_up == null:
					continue
				var a := EnemyAttack.new(h.follow_up, 0.0)
				a.last_struck = h
				var who := "%s %s 난이도 %d" % [e.id, d.move_name, mode]
				overlaps.append(who)
				if not (BossDebuff.keeps_tell(a) or Whiteout.keeps_tell(a) or ts.keeps_floor(h.follow_up)):
					hidden.append(who)
	print("[겹치는 수] 대장 %d · %s" % [bosses, ", ".join(overlaps)])
	assert_int(bosses).is_greater_equal(12)
	assert_int(overlaps.size()).is_greater_equal(5)  # 실제로 훑었는지 (와키·갈다합·갈로한·오시와케·소다)
	assert_array(hidden).override_failure_message("안 보이는 겹친 수: %s" % ", ".join(hidden)).is_empty()
