extends GdUnitTestSuite
## 순신 변형 여덟의 배율표 (메인 12-28): 완성 한 번 + 변형을 게임대로, 대장만 / 떼만. 같은 씨앗·같은 자리에서 완성(변형 없음) 대비.
## 대장 = 서 있는 하나, 떼 = 다가오는 졸병 물결(가까이 오면 먼 데서 다시 걸어옴), 20초 되풀이. 완성 = 줄 둘이 다 찬 것 (순신은 따로 바탕 패 없음).
## 몰아치기(focus) 대장 1.2~1.3·떼 0.7~0.85, 쓸어버리기(sweep) 떼 1.2~1.3·대장 0.7~0.85, 여유 ±0.05. [yi-form-dmg] 줄과 벗어난 것 표시를 낸다 (값 확인은 안 함).

const Lib := preload("res://tests/card_damage_lib.gd")
const FORMS := {
	"tap": [["sign_storm", "sweep"], ["major_whirl", "focus"]],
	"dash": [["major_tide", "sweep"], ["major_trail", "focus"]],
	"charge": [["major_triple", "sweep"], ["major_lance", "focus"]],
	"counter": [["major_radial", "sweep"], ["major_follow", "focus"]]}
const ONLY := "charge"  ## 비우면 네 칸 전부 (값을 고친 칸만 다시 잴 때 칸 이름)
const ZERO := false  ## 0장(패 없음) 대비 줄도 낼 때만 (오래 걸림)
const SECS := 20.0  ## 한 번 쓴 값이 아니라 20초 동안 쓸 수 있을 때마다 (메인 12-28)
const GOOD := {"sweep": {"떼": Vector2(1.15, 1.35), "대장": Vector2(0.65, 0.9)}, "focus": {"대장": Vector2(1.15, 1.35), "떼": Vector2(0.65, 0.9)}}


func _mean(slot: String, target: String, form: StringName, base: bool, secs: float) -> float:
	var sum := 0.0
	for sd: int in Lib.SEEDS:
		var r: Array = await Lib.one(self, "yi_sun_sin", 0, slot, SkillRows.full(), SkillRows.full(), target, sd, form, base, secs)
		sum += r[0]
	return sum / Lib.SEEDS.size()


func _slot(slot: String, secs: float) -> void:
	if ONLY != "" and ONLY != slot:
		assert_bool(true).is_true()
		return
	var table: Dictionary = {}
	for target in ["떼", "대장"]:
		table[target] = await _mean(slot, target, &"", true, secs)
	for f: Array in FORMS[slot]:
		for target in ["떼", "대장"]:
			var got := await _mean(slot, target, StringName(f[0]), false, secs)
			var k: float = got / maxf(table[target], 1.0)
			var range_v: Vector2 = GOOD[f[1]][target]
			print("[yi-form-dmg] mode=%s slot=%s form=%s side=%s target=%s base=%.1f form_dmg=%.1f ratio=%.2f %s" % ["20s" if secs > 0.0 else "once", slot, f[0], f[1], target, table[target], got, k, "OK" if k >= range_v.x and k <= range_v.y else "벗어남(%.2f~%.2f)" % [range_v.x, range_v.y]])
	for target in ["떼", "대장"] if ZERO else []:  # 0장(패 없음) 대비: 변형이 0장 기본보다 약해지는 자리가 없는지 (12-28 메인)
		var z := 0.0
		for sd: int in Lib.SEEDS:
			var r: Array = await Lib.one(self, "yi_sun_sin", 0, slot, 0, 0, target, sd, &"", false, secs)
			z += r[0]
		z /= Lib.SEEDS.size()
		for f: Array in FORMS[slot]:
			var got := await _mean(slot, target, StringName(f[0]), false, secs)
			print("[yi-form-dmg] zero mode=%s slot=%s form=%s target=%s zero=%.1f form_dmg=%.1f vs_zero=%.2f" % ["20s" if secs > 0.0 else "once", slot, f[0], target, z, got, got / maxf(z, 1.0)])
	assert_float(float(table["대장"])).is_greater(0.0)


@warning_ignore("unused_parameter")
func test_tap_forms_once(timeout := 1800000) -> void:
	await _slot("tap", 0.0)


@warning_ignore("unused_parameter")
func test_tap_forms_20s(timeout := 1800000) -> void:
	await _slot("tap", SECS)


@warning_ignore("unused_parameter")
func test_dash_forms_once(timeout := 1800000) -> void:
	await _slot("dash", 0.0)


@warning_ignore("unused_parameter")
func test_dash_forms_20s(timeout := 1800000) -> void:
	await _slot("dash", SECS)


@warning_ignore("unused_parameter")
func test_charge_forms_once(timeout := 1800000) -> void:
	await _slot("charge", 0.0)


@warning_ignore("unused_parameter")
func test_charge_forms_20s(timeout := 1800000) -> void:
	await _slot("charge", SECS)


@warning_ignore("unused_parameter")
func test_counter_forms_once(timeout := 1800000) -> void:
	await _slot("counter", 0.0)


@warning_ignore("unused_parameter")
func test_counter_forms_20s(timeout := 1800000) -> void:
	await _slot("counter", SECS)
