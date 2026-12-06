extends GdUnitTestSuite
## 지킴 성질 (EnemyTraitData.ally_ids — 굴려 막기·방패 등) 짝 지킴이 (12-07): 적 사본을 새 id로 바꿀 때
## ally_ids를 안 고치면 성질이 말없이 꺼진다 (묵포도·초충도 2 쇠똥벌레가 cc_grasshopper만 지켜 새 방아깨비 사본을 못 지킴).
## 물결에 지킴 성질 가진 적이 나오는 전장이면, 그 전장 물결 (졸병·대형·정예 묶음) 안에 짝 id가 하나는 있어야 한다.

const DIR := "res://data/stages"


func _wave_enemies(st: StageTheme) -> Array[EnemyData]:
	var out: Array[EnemyData] = []
	if st.waves == null:
		return out
	for w: WaveData in st.waves.waves:
		if w == null:
			continue
		out.append_array(w.enemies)
		out.append_array(w.elite_group)
		for f: FormationData in w.formations + w.smarts_formations:
			if f and f.member:
				out.append(f.member)
	return out


func test_guard_traits_have_an_ally_in_the_same_stage() -> void:
	var bad := PackedStringArray()
	var checked := 0
	for f in DirAccess.get_files_at(DIR):
		if f.get_extension() != "tres":
			continue
		var st := load(DIR.path_join(f)) as StageTheme
		if st == null:
			continue
		var list := _wave_enemies(st)
		var ids := {}
		for e in list:
			if e:
				ids[String(e.id)] = true
		for e in list:
			if e == null:
				continue
			for t: EnemyTraitData in e.traits:
				if t == null or t.ally_ids.is_empty():
					continue
				checked += 1
				if not Array(t.ally_ids).any(func(a: String) -> bool: return ids.has(a)):
					bad.append("%s: %s %s" % [f, e.id, t.id])
	assert_int(checked).is_greater(0)
	assert_array(Array(bad)).override_failure_message("짝 없는 지킴 성질: " + ", ".join(bad)).is_empty()
