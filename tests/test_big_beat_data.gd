extends GdUnitTestSuite
## 우두머리 큰 박자 데이터 규칙 (벤치마크 boss_benchmark_12-08): 30~50초마다, 쓰러짐 창 2~3초, 예고는 읽히게,
## 어디서든 시작 (trigger_range 넉넉히), 외침 글자는 한국말. 큰 박자를 가진 우두머리 목록도 여기서 지킨다.

const DIR := "res://data/enemies/"
## 큰 박자를 이미 가진 우두머리 (하나씩 늘린다 — 빠지면 시험이 잡는다).
const WITH_BEAT := ["boss_general", "waegun_commander", "noryang_shimazu", "myeongnyang_kurushima", "chochungdo2_mantis",
	"tsushima_pirate_chief", "four_garrisons_chief", "yodong_murongxi", "cc_frog", "silla_relief_chief",
	"jurchen_chieftain", "mukpodo_squirrel"]
const MIN_WINDUP := 0.8  ## 단타 0.6~0.9, 장판·돌진 1.0 안팎 — 큰 박자는 아래쪽 문턱만
const MAX_CHAIN := 6
## 빠른 작은 수 (제 몫 피해 frame_hp_frac 0~SMALL_FRAC): 예고 바닥 (와키자카 빠름 필살 잡기·빠른 두 타, 12-10).
const SMALL_MIN_WINDUP := 0.35
const SMALL_FRAC := 0.15


static func small(a: EnemyAttackData) -> bool:
	return a.frame_hp_frac > 0.0 and a.frame_hp_frac <= SMALL_FRAC


func _bosses() -> Dictionary:
	var out := {}
	for f in DirAccess.get_files_at(DIR):
		if not f.ends_with(".tres"):
			continue
		var d := load(DIR + f) as EnemyData
		if d and d.is_boss:
			out[String(d.id)] = d
	return out


func test_listed_bosses_have_beat() -> void:
	var bosses := _bosses()
	for id: String in WITH_BEAT:
		assert_bool(bosses.has(id)).override_failure_message(id).is_true()
		var d: EnemyData = bosses[id]
		assert_object(d.boss_feel.big_beat).override_failure_message(id).is_not_null()


func test_beat_rules() -> void:
	var list: Array = []
	for d: EnemyData in _bosses().values():
		list.append(d)
	var waki: EnemyData = _bosses().get("waegun_commander")
	for md: BossModeData in BossModePick.mode_set().modes:  # 와키자카 시험 설정 (빠름·아주 빠름 필살 사슬)
		var w := BossModePick.with_mode(waki, md)
		if w != waki:
			list.append(w)
	for d: EnemyData in list:
		var bb := d.boss_feel.big_beat if d.boss_feel else null
		if bb == null:
			continue
		var id := String(d.id)
		assert_float(bb.every).override_failure_message(id + " every").is_between(30.0, 50.0)
		assert_float(bb.down_time).override_failure_message(id + " down").is_between(2.0, 3.0)
		assert_str(bb.label).override_failure_message(id + " label").is_not_empty()
		assert_bool(bb.label.to_lower() == bb.label.to_upper() or bb.label.is_empty()).override_failure_message(id + " label latin").is_true()
		var a := bb.attack
		var n := 0
		while a != null:
			n += 1
			var lo := SMALL_MIN_WINDUP if small(a) else MIN_WINDUP  # 12-10 메인: 0.8 문턱은 큰 수만
			assert_float(a.windup).override_failure_message("%s step %d windup" % [id, n]).is_greater_equal(lo)
			assert_float(a.trigger_range).override_failure_message("%s step %d range" % [id, n]).is_greater_equal(1000.0)
			assert_bool(a.bypass_cap).override_failure_message("%s step %d cap" % [id, n]).is_true()
			assert_bool(d.sprite_sheet.has_anim(String(a.anim))).override_failure_message("%s step %d anim %s" % [id, n, a.anim]).is_true()
			assert_int(n).override_failure_message(id + " chain").is_less_equal(MAX_CHAIN)
			if n > MAX_CHAIN:
				break
			a = a.follow_up


## 난이도 배율 사본(StatBands)에도 큰 박자 사슬이 같은 배율로 들어간다.
func test_scaled_copy_scales_beat() -> void:
	var src := load("res://tests/data/galohan_19_2e.tres") as EnemyData  # 옛 갈로한 (3연 돌진 큰 박자, 피해 20) — 4기술 갈로한은 첫 수가 기마 에워싸기(피해 0)
	var m := {"hp": 1.0, "damage": 2.0, "move": 1.0, "attack_speed": 1.0}
	var feel := StatBands._feel(src.boss_feel, m, {})
	assert_object(feel.big_beat).is_not_same(src.boss_feel.big_beat)
	assert_int(feel.big_beat.attack.damage).is_equal(src.boss_feel.big_beat.attack.damage * 2)
	assert_int(feel.big_beat.attack.follow_up.damage).is_equal(src.boss_feel.big_beat.attack.follow_up.damage * 2)
	assert_int(src.boss_feel.big_beat.attack.damage).is_equal(20)  # 원본은 그대로
