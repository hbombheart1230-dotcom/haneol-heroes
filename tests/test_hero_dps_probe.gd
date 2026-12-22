extends GdUnitTestSuite
## 영웅 화력 재기 (보고용, 결정적): 영웅을 무적으로 두고 30초 동안 탭 연타 + 자동 평타 + 2·3·4번 기술 (틀: tests/hero_dps_rig.gd)
##  - 한 놈: 움직이지 않는 큰 허수아비 하나에 준 초당 피해 (보스전 화력)
##  - 떼: 같은 왜군 졸병 여섯이 계속 다시 나올 때 초당 피해·초당 처치 (잡몹 구간 화력)
## 맨몸과 대장 바로 표대로 자란 영웅 (자기 세 장 평균). 출처별 몫 (평타·1~4번 기술). 결과는 로그([hero-dps2]).
## 보스 체력 배율(HeroData.boss_hp_mult)의 근거.

const Rig := preload("res://tests/hero_dps_rig.gd")
const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]
const TIME := 30.0
## 대장 바로 표 (영웅 자기 세 장의 우두머리 나오는 순간 경지·패).
const OWN_STAGES := {"yi_sun_sin": ["hansan_1592", "myeongnyang_1597", "noryang_1598"],
	"gwanggaeto": ["manchuria_395", "yodong_402", "silla_relief_400"],
	"sejong": ["gyeongbokgung_1433", "tsushima_1419", "four_garrisons_1443"],
	"shin_saimdang": ["chochungdo", "chochungdo2_garden", "mukpodo_garden"]}
const SLOTS := [SkillCaster.Slot.TAP, SkillCaster.Slot.DASH, SkillCaster.Slot.COUNTER, SkillCaster.Slot.CHARGE]


func after_test() -> void:
	BossSim.reset_globals()


func _hero(id: String) -> HeroData:
	return ResourceLoader.load("res://data/heroes/%s.tres" % id, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as HeroData


## [허수아비 초당 피해, 떼 초당 처치, 떼 초당 피해, 허수아비 출처별 피해, 떼 출처별 피해, 떼 기절 비율]. row가 있으면 그 경지·패를 입고.
func _measure(hero: HeroData, row: Dictionary = {}) -> Array:
	BossSim.reset_globals()
	await get_tree().physics_frame
	var rig = Rig.new(self)
	rig.setup(hero, row)
	var d: Enemy = rig.dummy()
	rig.run(TIME)
	var dps := float(d.health.max - d.health.current) / TIME
	var share_single: Dictionary = rig.tally.duplicate()
	rig.list.clear()
	d.free()
	rig.tally = {}
	rig.stun_frames = 0
	rig.enemy_frames = 0
	rig.pack()
	rig.run(TIME, rig.refill_pack)
	var share_pack: Dictionary = rig.tally.duplicate()
	var out := [dps, rig.kills / TIME, rig.total() / TIME, share_single, share_pack,
		float(rig.stun_frames) / maxf(float(rig.enemy_frames), 1.0)]
	rig.teardown()
	return out


## 기술 하나만 허수아비에 (탭·평타 없이 3초): 기술 피해가 소리 없이 0으로 돌아가지 않게 (12-22: 세계에 붙는 노드를 안 돌려 0이었다).
func _solo(id: String, slot: SkillCaster.Slot) -> int:
	BossSim.reset_globals()
	await get_tree().physics_frame
	var rig = Rig.new(self)
	rig.setup(_hero(id))
	var d: Enemy = rig.dummy()
	rig.solo(slot, 3.0)
	var dealt: int = d.health.max - d.health.current
	rig.teardown()
	return dealt


func test_each_skill_alone_hits_the_dummy() -> void:
	var zero: PackedStringArray = []
	for id: String in HEROES:
		var parts: PackedStringArray = []
		for slot in SLOTS:
			var dealt: int = await _solo(id, slot)
			parts.append("%d번=%d" % [Rig.SLOT_NUM[slot], dealt])
			if dealt <= 0:
				zero.append("%s %d번" % [id, Rig.SLOT_NUM[slot]])
		print("[hero-dps2-solo] hero=%s %s" % [id, " ".join(parts)])
	assert_array(Array(zero)).override_failure_message("기술 피해 0: %s" % ", ".join(zero)).is_empty()


## 허수아비 한 놈 30초만: fix면 지금 틀, 아니면 12-22 앞 틀 (TickDelay·트윈 안 돎, 진행 출처는 첫 진행 하나).
func _single(hero: HeroData, row: Dictionary, fix: bool) -> Array:
	BossSim.reset_globals()
	await get_tree().physics_frame
	var rig = Rig.new(self)
	rig.tick_delays = fix
	rig.per_run = fix
	rig.setup(hero, row)
	var d: Enemy = rig.dummy()
	rig.run(TIME)
	var out := [float(d.health.max - d.health.current) / TIME, rig.tally.duplicate()]
	rig.teardown()
	return out


## A·B 견주기 (보고용): 맨몸 넷 + 자란 광개토(만주)를 고치기 전·뒤로.
func test_rig_fix_before_after() -> void:
	var cases: Array = []
	for id: String in HEROES:
		cases.append([id, "bare", {}])
	cases.append(["gwanggaeto", "grown_manchuria", BossRush.table().row(&"gwanggaeto", &"manchuria_395")])
	for c: Array in cases:
		for fix in [false, true]:
			var r: Array = await _single(_hero(c[0]), c[2], fix)
			print("[hero-dps2-ab] hero=%s state=%s rig=%s dps=%.1f share=%s" % [c[0], c[1], "after" if fix else "before", r[0], _share(r[1])])
	assert_int(cases.size()).is_equal(5)


func test_hero_firepower_report() -> void:
	var out := {}
	for id: String in HEROES:
		var r: Array = await _measure(_hero(id))
		out[id] = r
		_print2(id, "bare", r)
	_vs_yi(out, "bare")
	assert_int(out.size()).is_equal(HEROES.size())


## 대장 바로 표대로 자란 영웅 (자기 세 장의 우두머리 나오는 순간 평균 경지·패, 보통): 장마다 재고 셋의 평균.
func test_hero_dps2_grown_report() -> void:
	var t := BossRush.table()
	var out := {}
	for id: String in HEROES:
		var mean := [0.0, 0.0, 0.0, {}, {}, 0.0]
		var stages: Array = OWN_STAGES[id]
		for st: String in stages:
			var row := t.row(StringName(id), StringName(st))
			assert_bool(row.is_empty()).override_failure_message("%s/%s" % [id, st]).is_false()
			var r: Array = await _measure(_hero(id), row)
			print("[hero-dps2-stage] hero=%s stage=%s level=%d single=%.1f pack_dps=%.1f kills=%.2f stun=%.2f" % [id, st,
				int(row.get("level", 1)), r[0], r[2], r[1], r[5]])
			for i in [0, 1, 2, 5]:
				mean[i] += float(r[i]) / stages.size()
			for i in [3, 4]:
				for k in r[i]:
					mean[i][k] = float(mean[i].get(k, 0.0)) + float(r[i][k])
		out[id] = mean
		_print2(id, "grown", mean)
	_vs_yi(out, "grown")
	assert_int(out.size()).is_equal(HEROES.size())


## 성장한 영웅 화력 (보고용, HH_GROWN=1일 때만): 자기 무대를 성장과 함께 돌아 대장이 나오는 순간의 사본(GrownHeroes)으로
## 같은 30초 재기. 씨앗 셋의 평균과 순신 대비 배율.
func test_grown_firepower_report() -> void:
	if OS.get_environment("HH_GROWN") != "1":
		assert_bool(true).is_true()
		return
	var out := {}
	for id: String in HEROES:
		var sum := [0.0, 0.0]
		for s in [11, 23, 37]:
			var g: Array = await GrownHeroes.take(self, id, s, GrownHeroes.At.BOSS)
			var r: Array = await _measure(g[0])
			print("[hero-dps-grown] %s seed %d level %d: single %.1f dmg/s, pack %.2f kills/s" % [id, s, g[1], r[0], r[1]])
			sum[0] += r[0] / 3.0
			sum[1] += r[1] / 3.0
		out[id] = sum
	assert_int(out.size()).is_equal(HEROES.size())


func _vs_yi(out: Dictionary, state: String) -> void:
	var yi: Array = out["yi_sun_sin"]
	for id: String in HEROES:
		var r: Array = out[id]
		print("[hero-dps2] hero=%s state=%s vs_yi single=x%.2f pack_dps=x%.2f kills=x%.2f" % [id, state,
			r[0] / maxf(yi[0], 0.01), r[2] / maxf(yi[2], 0.01), r[1] / maxf(yi[1], 0.01)])


## 출처별 몫 (%): {이름: 몫}, 큰 것부터.
static func _share(t: Dictionary) -> String:
	var total := 0.0
	for k in t:
		total += float(t[k])
	var keys := t.keys()
	keys.sort_custom(func(a: Variant, b: Variant) -> bool: return float(t[a]) > float(t[b]))
	var parts: PackedStringArray = []
	for k in keys:
		if float(t[k]) > 0.0:
			parts.append("%s:%.1f" % [k, 100.0 * float(t[k]) / maxf(total, 1.0)])
	return "{" + ", ".join(parts) + "}"


func _print2(id: String, state: String, r: Array) -> void:
	print("[hero-dps2] hero=%s state=%s mode=single dps=%.1f share=%s" % [id, state, r[0], _share(r[3])])
	print("[hero-dps2] hero=%s state=%s mode=pack dps=%.1f kills=%.2f stun=%.2f share=%s" % [id, state, r[2], r[1], r[5], _share(r[4])])
