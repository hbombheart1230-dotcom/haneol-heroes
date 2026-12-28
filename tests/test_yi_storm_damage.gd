extends GdUnitTestSuite
## 순신 칼바람 피해·타 수 재기 (12-27 메인): 같은 자리·같은 씨앗에서 0장·넓게 0·2·4·많이 2, 떼(졸병 12)·대장. 값 확인은 하지 않고 [storm-dmg] 줄만 낸다.

const Lib := preload("res://tests/card_damage_lib.gd")
const STATES := [["0", 0, 0], ["넓게1", 1, 0], ["넓게2", 2, 0], ["넓게3", 3, 0], ["넓게4", 4, 0], ["많이1", 0, 1], ["많이2", 0, 2], ["많이3", 0, 3], ["많이4", 0, 4], ["완성", 4, 4]]


@warning_ignore("unused_parameter")
func test_print_storm_damage_table(timeout := 1800000) -> void:
	for st: Array in STATES:
		for target in ["떼", "앞떼", "대장"]:
			var sum := 0.0
			var hits := 0
			Lib.BINS = [0, 0, 0]
			for sd: int in Lib.SEEDS:
				var r: Array = await Lib.one(self, "yi_sun_sin", 1, "charge", st[1], st[2], target, sd)
				sum += r[0]
				hits += r[1]
			print("[storm-dmg] state=%s target=%s dmg=%.1f hits=%.1f bins=%.1f/%.1f/%.1f" % [st[0], target, sum / Lib.SEEDS.size(), float(hits) / (Lib.CASTS * Lib.SEEDS.size()), float(Lib.BINS[0]) / (Lib.CASTS * Lib.SEEDS.size()), float(Lib.BINS[1]) / (Lib.CASTS * Lib.SEEDS.size()), float(Lib.BINS[2]) / (Lib.CASTS * Lib.SEEDS.size())])
	BossSim.reset_globals()
	assert_bool(true).is_true()
