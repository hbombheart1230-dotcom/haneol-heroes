extends SceneTree
## 대장마다 '닿는 수가 하나도 안 남는 거리' (12-25 메인, 자료만 — 판을 돌리지 않는다): 바로 전 종류를 빼고, 다시 쓰기(reuse_after)가 있는 수는
## 모두 기다리는 중이라고 치고 (가장 나쁜 때) 게임의 고르기(BossPatternPicker.pick)에 거리를 넣어 본다. 고른 것이 그 거리에 닿지 않으면 빈 거리다.
## 걷는 대장은 그 수가 닿는 데까지 걸어가므로 걷는 시간을 적고, 거인(FixedGiantData)은 못 걸으니 기다리는 시간 = 남은 다시 쓰기다.
## 줄: [reach-gap] 대장 | 단계 | 거인? | 바로 전 | 빈 거리 | 고르는 수(닿는 거리) | 걸어서 초
## godot --headless -s res://tools/probe/boss_reach_gaps.gd

const BOSSES := ["waegun_commander", "myeongnyang_kurushima", "noryang_shimazu", "boss_general", "yodong_murongxi", "silla_relief_chief",
	"jurchen_chieftain", "tsushima_pirate_chief", "four_garrisons_chief", "cc_frog", "chochungdo2_mantis", "mukpodo_squirrel"]
const FAR := 600  ## 세로 화면 반 높이 (587px) 안만 본다
const STEP := 10


func _initialize() -> void:
	for id: String in BOSSES:
		var d := load("res://data/enemies/%s.tres" % id) as EnemyData
		var giant := d.boss_feel != null and d.boss_feel.fixed_giant != null and d.boss_feel.fixed_giant.repick_after > 0.0  # 0 = 깡충 뛰어 다가가는 거인 (오이당)
		var lists := [["보통 처음", d.patterns]]
		for i in d.phases.size():
			if d.phases[i] and not d.phases[i].patterns.is_empty():
				lists.append(["단계 %d" % (i + 2), d.phases[i].patterns])
		if d.boss_feel and d.boss_feel.extra_phase and not d.boss_feel.extra_phase.patterns.is_empty():
			lists.append(["지옥 단계", d.boss_feel.extra_phase.patterns])
		var seen := {}
		for l: Array in lists:
			var key := str((l[1] as Array).map(func(a: EnemyAttackData) -> String: return "%s%s%s%s" % [_name(a), a.trigger_range, a.min_range, a.reuse_after]))
			if seen.has(key):
				continue  # 앞 단계와 같은 목록
			seen[key] = true
			_list(d, l[0], l[1], giant)
	quit()


func _name(a: EnemyAttackData) -> String:
	return a.move_name if a.move_name != "" else String(a.resource_name)


## 이 목록에서 마지막으로 친 것이 될 수 있는 꼴: 수마다 이어치기 끝까지 (피하면 이어지는 것도 있어 칸마다).
func _lasts(list: Array) -> Dictionary:
	var out := {}
	for a: EnemyAttackData in list:
		var x := a
		for i in 8:
			if x == null:
				break
			var k := BossPatternPicker.shape_of(x)
			if not out.has(k):
				out[k] = _name(x)
			x = x.follow_up
	return out


func _list(d: EnemyData, phase: String, list: Array, giant: bool) -> void:
	var lasts := _lasts(list)
	var used := {}
	for a: EnemyAttackData in list:
		if a.reuse_after > 0.0:
			used[BossPatternPicker.key_of(a)] = 0.0
	var any := false
	for last: int in lasts:
		var from := -1
		var got := ""
		for r in range(0, FAR + STEP * 2, STEP):  # 끝을 하나 넘겨 열린 빈 거리를 닫는다
			var p := BossPatternPicker.pick(list, last, r, 0.5, used, 0.0) if r <= FAR else null
			var miss := p != null and r > p.trigger_range
			var g := "%s(%.0f)" % [_name(p), p.trigger_range] if miss else ""
			if miss and from < 0:
				from = r
				got = g
			elif from >= 0 and (not miss or g != got):
				any = true
				var walk := (minf(r - STEP, FAR) - float(got.get_slice("(", 1))) / maxf(d.move_speed, 1.0)
				print("[reach-gap] %s | %s | %s | 바로 전 %s | %d~%d | %s | %s" % [d.display_name, phase, "거인" if giant else ("걸음 %.0f" % d.move_speed if d.boss_feel == null or d.boss_feel.fixed_giant == null else "깡충 거인"), lasts[last],
					from, r - STEP, got, "못 걸음, 기다림 %.0f초까지" % _wait(list) if giant else "걸어서 %.1f초까지" % walk])
				from = r if miss else -1
				got = g
	if not any:
		print("[reach-gap] %s | %s | %s | 빈 거리 없음 (0~%d)" % [d.display_name, phase, "거인" if giant else ("걸음 %.0f" % d.move_speed if d.boss_feel == null or d.boss_feel.fixed_giant == null else "깡충 거인"), FAR])


func _wait(list: Array) -> float:
	var w := 0.0
	for a: EnemyAttackData in list:
		w = maxf(w, a.reuse_after)
	return w
