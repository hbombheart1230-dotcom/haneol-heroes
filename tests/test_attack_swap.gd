extends GdUnitTestSuite
## 같은 공격 연속 금지 문 (AttackSwap, 메인 12-08 18.5): 고르는 적은 바로 전과 같은 종류로 못 바꿔 끼우고, 되돌리기는 고르기로 피하고,
## scripts/ 안에서 싸움 중 EnemyAttack.data를 이 문 밖에서 바꾸는 줄이 없다 (남은 우회 길 없게).

## EnemyAttack.data를 바꾸는 줄로 보는 꼴 (e.attack.data = …, a.data = …).
const WRITE := "(\\battack\\.data|\\ba\\.data)\\s*=[^=]"
## 문 밖이어도 되는 곳 (까닭): EnemyAttack 자신의 고르기·이어치기, 문 자체, 판 시작 때 공격 정하기, 영웅·동료 쪽 공격 (적 아님).
const ALLOWED := {
	"res://scripts/combat/enemy_attack.gd": "고르기(BossPatternPicker)·이어치기(follow_up) 자신",
	"res://scripts/combat/attack_swap.gd": "문",
	"res://scripts/combat/stage_knobs.gd": "나올 때 공격 정하기 (싸움 중 바꾸기 아님)",
	"res://scripts/run/ally_hero.gd": "동료 영웅 (적 공격 아님)",
	"res://scripts/run/run_build.gd": "영웅 공격 (적 공격 아님)",
}


func _atk(kind: EnemyAttackData.Kind) -> EnemyAttackData:
	var d := EnemyAttackData.new()
	d.kind = kind
	return d


func test_choosing_enemy_cannot_swap_to_same_kind() -> void:
	var slam := _atk(EnemyAttackData.Kind.SLAM)
	var pull := _atk(EnemyAttackData.Kind.PULL)
	var a := EnemyAttack.new(slam)
	a.set_patterns([slam, pull])
	a.last_kind = int(EnemyAttackData.Kind.PULL)
	var before := a.data
	assert_bool(AttackSwap.to(a, _atk(EnemyAttackData.Kind.PULL))).is_false()
	assert_object(a.data).is_same(before)  # 막히면 그대로
	var shock := _atk(EnemyAttackData.Kind.SHOCKWAVE)
	assert_bool(AttackSwap.to(a, shock)).is_true()
	assert_object(a.data).is_same(shock)


func test_single_attack_grunt_is_not_blocked() -> void:
	var thrust := _atk(EnemyAttackData.Kind.THRUST)
	var a := EnemyAttack.new(thrust)
	a.last_kind = int(EnemyAttackData.Kind.THRUST)
	var jab := _atk(EnemyAttackData.Kind.THRUST)
	assert_bool(AttackSwap.to(a, jab)).is_true()  # 공격 하나뿐인 졸병: 늘 같은 공격 (고르기 없음)


func test_restore_avoids_repeat_by_picking() -> void:
	var slam := _atk(EnemyAttackData.Kind.SLAM)
	var pull := _atk(EnemyAttackData.Kind.PULL)
	var a := EnemyAttack.new(slam)
	a.set_patterns([slam, pull])
	a.last_kind = int(EnemyAttackData.Kind.SLAM)  # 답 공격이 내려치기였다
	AttackSwap.restore(a, slam)  # 되돌릴 원래 공격도 내려치기 → 고르기로 다른 종류
	assert_int(int(a.data.kind)).is_not_equal(int(EnemyAttackData.Kind.SLAM))
	a.last_kind = int(EnemyAttackData.Kind.PULL)
	AttackSwap.restore(a, slam)
	assert_object(a.data).is_same(slam)


## 남은 우회 길 없음: scripts/ 안의 EnemyAttack.data 바꾸기는 모두 ALLOWED 파일 안에만.
func test_no_attack_write_outside_the_gate() -> void:
	var re := RegEx.create_from_string(WRITE)
	var bad: Array[String] = []
	for path in _gd_files("res://scripts"):
		if ALLOWED.has(path):
			continue
		var lines := FileAccess.get_file_as_string(path).split("\n")
		for i in lines.size():
			var ln := lines[i].strip_edges()
			if ln.begins_with("#"):
				continue
			if re.search(ln):
				bad.append("%s:%d %s" % [path, i + 1, ln])
	assert_array(bad).override_failure_message("문(AttackSwap) 밖 공격 바꾸기: %s" % str(bad)).is_empty()


func _gd_files(dir: String) -> Array[String]:
	var out: Array[String] = []
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for sub in DirAccess.get_directories_at(dir):
		out.append_array(_gd_files(dir.path_join(sub)))
	return out
