extends SceneTree
## 달리는 돌진(ChargeRun, 대장 빼고)의 그림이 어느 길로 그려지나 (36): 적 × 돌진마다 한 줄. 그림을 켜지 않고 자료만 읽는다.
## CP <적> <기술> elite road blade hit(run) flowburst twist strike impact


func _initialize() -> void:
	await process_frame
	var seen := {}
	for f in DirAccess.get_files_at("res://data/enemies"):
		var d := load("res://data/enemies/%s" % f.trim_suffix(".remap")) as EnemyData if f.contains(".tres") else null
		if d == null or d.is_boss:
			continue
		var list: Array = [d.attack] + d.patterns
		if d.draw_pool:
			for p in d.draw_pool.get_property_list():
				var v: Variant = d.draw_pool.get(p["name"])
				if v is Array:
					list.append_array((v as Array).filter(func(x: Variant) -> bool: return x is EnemyAttackData))
		for i in range(20):
			for a: Variant in list.duplicate():
				if a is EnemyAttackData and a.follow_up and not list.has(a.follow_up):
					list.append(a.follow_up)
		for a: Variant in list:
			if not (a is EnemyAttackData) or a.kind != EnemyAttackData.Kind.CHARGE:
				continue
			var set0 := d.attack_fx
			var el: BossElementSet = set0.element_set() if set0 and set0.element == null else null
			var elite := el != null and el.elite != null and el.elite.charge != null
			var fx := EliteBrush.dressed(set0, a) if set0 else null
			var es: BossElementSet = fx.element_set() if fx else null
			var h: Variant = null
			for k: String in ["%s@%s" % [BossElementFx.move_id(a), d.id], BossElementFx.move_id(a)]:
				if fx and h == null:
					h = fx.hits.get(k)
			if fx and h == null and a.impact_vfx:
				h = fx.hits.get(a.impact_vfx)
			var key := "%s|%s" % [d.id, BossElementFx.move_id(a)]
			if seen.has(key):
				continue
			seen[key] = true
			print("CP %s tier %d elite %s road %s blade %s hit %s burst %s twist %s strike %s impact %s basic %s t %.2f w %.0f" % [key, TierLookData.tier(d), elite,
				RoadFx.of(fx, a) != null, es != null and es.cut_for(BossElementFx.move_id(a), a) != null, _n(h), es != null and es.bursts.has(BossElementFx.move_id(a)),
				es != null and es.strike_for(int(a.kind)) != null, _n(EnemyAttackFx.pick(a, fx, EnemyFxSet.Slot.STRIKE)), _n(EnemyAttackFx.pick(a, fx, EnemyFxSet.Slot.IMPACT)),
				CommanderBasic.is_basic(a), a.charge_time, a.width])
	print("CP done")
	quit()


func _n(r: Variant) -> String:
	return "-" if r == null else String((r as Resource).resource_path.get_file())
