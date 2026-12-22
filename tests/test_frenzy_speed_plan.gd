extends GdUnitTestSuite
## 광폭 뒤 빠르기가 데이터에서 얼마나 걸리나 (12-22 메인, 읽기만): 우두머리 열둘을 게임 길(DodgeBuild = StageApply 차례, 보통·주인 영웅)로
## 만들고, 공격 목록·단계 목록의 공격마다 광폭 때 옮겨질 값(BossSpeedAfter.shift)을 전과 견준다. [frenzy-plan] 줄.
##  - unmarked = 표시(PRE/POST)가 없어 광폭에도 안 바뀌는 공격 (이름)
##  - floor = 뒤 예고가 단계 배율(아주 빠르게 .72)만큼 줄지 못하고 바닥에 걸린 공격 수 (틀 read_min_windup·chain_min_tell)
##  - cycle = 예고 + max(회복, 쿨) 평균 (이어치기 틈은 follow_gap), 뒤/전 비
##  - move = 외침 뒤 걷기 배 (BossSpeedAfter.MOVE), roar = 틀 frenzy_invuln, hold = 외침 뒤 더 쉼.


func _cycle(a: EnemyAttackData) -> float:
	return a.windup + maxf(a.recovery, a.follow_gap if a.follow_up else a.cooldown)


func test_report_frenzy_plan() -> void:
	var n := 0
	for sid: String in DodgeBuild.STAGES:
		var st := DodgeBuild.stage(sid)
		var hero := DodgeBuild.home_of(st.id)
		var b := DodgeBuild.boss(st, hero, 0)
		var all: Array = []
		for p in b.patterns:
			_walk(p, all)
		for ph in b.phases:
			if ph:
				for p in ph.patterns:
					_walk(p, all)
		var unmarked: Array[String] = []
		var floor_n := 0
		var w0 := 0.0
		var w1 := 0.0
		var c0 := 0.0
		var c1 := 0.0
		var spd := BossSpeed.chosen_after()
		for a: EnemyAttackData in all:
			if not a.has_meta(BossSpeedAfter.POST):
				unmarked.append(String(a.resource_name if a.resource_name != "" else a.draw_name))
				continue
			var s := BossSpeedAfter.shift(a)
			w0 += a.windup
			w1 += s.windup
			c0 += _cycle(a)
			c1 += _cycle(s)
			if spd and s.windup > a.windup * spd.windup_mult + 0.01:
				floor_n += 1
		var m := maxf(all.size() - unmarked.size(), 1)
		var f := b.boss_feel.frame if b.boss_feel else null
		print("[frenzy-plan] boss=%s attacks=%d windup %.2f->%.2f (x%.2f) cycle %.2f->%.2f (x%.2f) floor=%d move=x%.2f roar=%.1f hold_extra=%.2f unmarked=%s" % [
			b.id, all.size(), w0 / m, w1 / m, w1 / maxf(w0, 0.001), c0 / m, c1 / m, c1 / maxf(c0, 0.001), floor_n,
			float(b.get_meta(BossSpeedAfter.MOVE, 1.0)), f.frenzy_invuln if f else -1.0, f.frenzy_hold_extra if f else -1.0, ",".join(unmarked)])
		n += 1
	assert_int(n).is_equal(DodgeBuild.STAGES.size())


func _walk(a: EnemyAttackData, out: Array) -> void:
	while a and not out.has(a):
		out.append(a)
		a = a.follow_up
