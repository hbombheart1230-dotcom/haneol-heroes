extends GdUnitTestSuite
## 대장 바로 표 만들기 (HH_RUSH_TABLE=1일 때만 돈다, 수치를 바꾸지 않는 보고): 영웅마다 자기 전장을 GrownHeroes(우두머리가 나오는 순간)로
## 씨앗 HH_SEEDS개(기본 3) 돌려 평균 경지·패를 [rush-row] 줄로, 다 모은 표를 [rush-table] 한 줄(JSON)로 찍는다.
## 그 JSON을 그대로 data/runs/boss_rush_table.tres의 rows = 에 옮긴다 (Godot 사전 글꼴과 같다).
## HH_RUSH_HEROES=yi_sun_sin,sejong 처럼 영웅을 나눠 돌릴 수 있다 (러너 시간).

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]


func after_test() -> void:
	BossSim.reset_globals()


func test_make_table() -> void:
	if OS.get_environment("HH_RUSH_TABLE") != "1":
		return
	var pick := OS.get_environment("HH_RUSH_HEROES")
	var heroes: Array = HEROES if pick == "" else Array(pick.split(","))
	var seeds := maxi(int(OS.get_environment("HH_SEEDS")), 3) if OS.get_environment("HH_SEEDS") != "" else 3
	var rows := {}
	for hid: String in heroes:
		var camp := (load("res://data/campaigns/%s.tres" % hid) as HeroCampaign)
		for slot in camp.slots:
			var got := []
			for s in seeds:
				var g: Array = await GrownHeroes.take(self, hid, s + 1, GrownHeroes.At.BOSS, String(slot.id))
				got.append([int(g[1]), g[3]])
			var row := BossRushTable.summarize(got)
			rows[BossRushTable.key(hid, slot.id)] = row
			print("[rush-row] %s %s levels %s -> %s" % [hid, slot.id, str(got.map(func(x: Array) -> int: return x[0])), JSON.stringify(row)])
			GrownHeroes._cache.clear()  # 사본이 쌓이지 않게
	print("[rush-table] " + JSON.stringify(rows))
	assert_int(rows.size()).is_greater(0)
