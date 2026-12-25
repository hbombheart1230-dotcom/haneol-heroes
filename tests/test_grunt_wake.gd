extends GdUnitTestSuite
## 졸병 무리의 안전장치 (GruntTurns.wake, 12-26): 누구를 들이고 누구와 바꾸나.

const HERO := Vector2(1000, 1000)

var sd: GruntSquadData
var a: GruntSquads.Squad
var b: GruntSquads.Squad


## 두 무리: a는 영웅 곁, b는 줄의 거리 맞은쪽. 모두 칠 준비가 됐다.
func before_test() -> void:
	AttackTokens.clear()
	sd = GruntSquadData.get_default().duplicate()
	sd.most = PackedFloat32Array([1.0])
	for i in 8:
		var at := HERO + (Vector2(110, 0) if i < 4 else Vector2(-265, 0)).rotated((i % 4 - 1.5) * 0.27)
		GruntSquads.report(i, sd, 0.0, HERO, PackedVector2Array(), at, 0.0, 0)
	a = GruntSquads.squad_of(0)
	b = GruntSquads.squad_of(7)
	assert_object(a).is_not_same(b)


func after_test() -> void:
	AttackTokens.clear()


## 막 물러난 무리가 더 가까워도 기다리던 무리가 들어온다.
func test_the_one_that_waited_goes_in_not_the_one_that_just_left() -> void:
	GruntTurns.enter(a, false, sd, 5.0)
	GruntSquads.hush(3.0)
	assert_bool(GruntTurns.wake(sd, 5.0)).is_true()
	assert_bool(b.inside).is_true()
	assert_bool(a.inside).is_false()


## 더 들일 수 없으면 quiet_swap초 뒤에 바꾸되, 막 들어온 무리는 내보내지 않는다.
func test_a_swap_waits_for_the_group_that_just_came_in() -> void:
	sd.most = PackedFloat32Array([0.0])
	GruntTurns.enter(a, true, sd, 5.0)
	GruntSquads.hush(5.1 - sd.quiet_swap)
	assert_bool(GruntTurns.wake(sd, 5.1)).is_false()
	assert_bool(a.inside and not b.inside).is_true()
	assert_bool(GruntTurns.wake(sd, 5.0 + sd.in_min + 0.01)).is_true()
	assert_bool(b.inside and not a.inside).is_true()


## 협공 동안 (stand_by를 매 틱 부르는 동안)은 아무 무리도 드나들지 않고, 끝나면 이어서 돈다.
func test_no_squad_goes_in_while_standing_by() -> void:
	var went := [false, false]
	for part in 2:
		for i in 120:
			var now := 1.0 + part * 2.0 + i / 60.0
			if part == 0:
				GruntSquads.stand_by(now)
			for k in 8:
				GruntSquads.report(k, sd, now, HERO, PackedVector2Array(), (GruntSquads._men[k] as GruntSquads.Man).at, 0.0, 0)
			went[part] = went[part] or a.inside or b.inside
	assert_bool(went[0]).is_false()
	assert_bool(went[1]).override_failure_message("끝난 뒤에는 들어온다").is_true()


## 협공 전에 막 들어와 못 쳐 본 무리는 협공이 끝나도 곧장 내보내지 않는다 (멈춘 동안은 나이를 안 먹는다, 독립 검토 12-26).
func test_a_squad_already_inside_keeps_its_turn() -> void:
	GruntTurns.enter(a, true, sd, 0.5)
	var out_at := 0.0
	for i in 600:
		var now := 0.5 + i / 60.0
		if i < 300:
			GruntSquads.stand_by(now)
		for k in 8:
			GruntSquads.report(k, sd, now, HERO, PackedVector2Array(), (GruntSquads._men[k] as GruntSquads.Man).at, 0.0, 0)
		if out_at == 0.0 and not a.inside:
			out_at = now
	assert_float(out_at if out_at > 0.0 else INF).override_failure_message("멈춤이 끝난 5.5초 뒤 제 차례를 거의 다 쓴다: %.2f" % out_at).is_greater(5.5 + sd.in_max * 0.8)
