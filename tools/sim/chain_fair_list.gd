extends SceneTree
## 이어치기 공정함 목록 (메인 12-24): 열두 대장의 보통 이어치기에서 (1) 내닫기를 읽히면 둘째 타부터 예고가 얼마로 줄고 (2) 끝 타의 빈틈이
## 자료에 적힌 값에서 얼마로 줄어드나. 고치지 않고 적기만. godot --headless -s res://tools/sim/chain_fair_list.gd → [chain-fair] 줄.


func _initialize() -> void:
	for sid: String in DodgeBuild.STAGES:
		var st := DodgeBuild.stage(sid)
		var raw := BossDraw.apply(BossHpScale.for_hero(BossModePick.apply(st.boss), DodgeBuild.home_of(st.id)), 1, -1, DodgeBuild.smarts(st.id, 0, false), 0)
		var lv := BossLevels.apply(raw, 0)
		var got := BossSpeed.apply(lv)
		var f := got.boss_feel.frame
		var seen := {}
		var from: Array = raw.patterns.duplicate()
		var to: Array = got.patterns.duplicate()
		for i in raw.phases.size():
			from.append_array(raw.phases[i].patterns)
			to.append_array(got.phases[i].patterns)
		for i in to.size():
			var a: EnemyAttackData = to[i]
			var src: EnemyAttackData = from[i]
			if a.follow_up == null:
				continue
			var key := "%s %d %s" % [a.move_name, DodgeCalc.chain(a).size(), a.resource_name]
			if seen.has(key):
				continue
			seen[key] = true
			var tells := PackedStringArray()
			var d := a.follow_up
			var last := a
			while d:
				tells.append("%.2f>%.2f" % [d.windup, _read(d, f)])
				last = d
				d = d.follow_up
			var end := src
			while end and end.follow_up:
				end = end.follow_up
			print("[chain-fair] %s | %s | 둘째부터 예고(적힌>읽힘) %s | 빈틈 적힌 %.2f 게임 %.2f (쿨 %.2f) | 피했을 때만 %s | 앞서 붙은 사슬 %s" % [
				got.display_name, a.move_name if a.move_name != "" else String(a.resource_name), " ".join(tells), _open(end), _open(last), last.cooldown,
				a.follow_if_evaded, src.follow_up != null])
	quit()


func _open(d: EnemyAttackData) -> float:
	return d.miss_recovery if d.miss_recovery > 0.0 else d.recovery


func _read(d: EnemyAttackData, f: BossFrameData) -> float:
	if f == null or f.read_window <= 0.0 or d.kind == EnemyAttackData.Kind.SHOOT or d.strike_at_self or BossFrenzySkill.is_move(d) or BossFrameRead.keeps_tell(d, 0):
		return d.windup
	return minf(maxf(f.read_min_windup, f.chain_min_tell) if d.frame_hp_frac > 0.0 else f.read_min_windup, d.windup)
