extends PilsalWindowRig
## 광폭마다 절정은 꼭 한 번 (메인 12-23): 24%에서 광폭에 들면 외침 뒤 평소 공격 하나를 치고, 30%에서 들면 25%에서 (12-23 절정 줄 15 → 25%).
## 대장마다 제 절정 줄(clock.frenzy_line, 소다 40%)에서 5%p 위·1%p 아래로 잰다.
## 둘은 같은 종류 (그 난이도의 평소 절정, 보통 = 내닫기로 피하는 작은 필살).


func test_one_climax_per_frenzy_even_from_below_the_line() -> void:
	var kind := {}  # 대장 → 평소 절정(20%에서 듦)이 작은 필살이었나
	for off: float in [0.05, -0.01]:
		var bad := PackedStringArray()
		var seen := 0
		for d in _bosses():
			var b := _open(d, false, false)
			var bb := BossBigBeat.of(b)
			b.set_meta(BossBigBeat.COUNT, 1)  # 첫 필살은 지났다
			bb.clock.pending = false
			bb.clock.owed = 0
			bb.clock.frenzy_repeat = 0.0  # 절정만 본다 (27초 되풀이는 test_frenzy_onslaught)
			seen += 1
			var line := bb.clock.frenzy_line
			_hurt_to(b, line + off)
			for i in 1200:  # 외침이 켜졌다 끝날 때까지
				_step(b)
				if BossFrenzy.on(b) and not b.has_meta(BossFrenzy.PENDING) and not BossFrenzyRoar.roaring(b) and b.phase_invuln <= 0.0:
					break
			var hits0 := b.attack.strikes
			var arms := 0
			var first_after := -1
			var small := false
			var was := int(b.get_meta(BossBigBeat.COUNT, 0))
			if was != 1:
				bad.append("%s 외침 전·중에 필살 %d" % [d.id, was])
			for i in 60 * 45:
				player.health.current = player.health.max
				b.health.current = maxi(b.health.current, 1)
				if off > 0.0 and i == 60 * 6:
					if int(b.get_meta(BossBigBeat.COUNT, 0)) != was:
						bad.append("%s %.0f%% 전에 필살" % [d.id, line * 100.0])
					_hurt_to(b, line - 0.01)
				_step(b)
				var n := int(b.get_meta(BossBigBeat.COUNT, 0))
				if n > was:
					arms += 1
					was = n
					if arms == 1:
						first_after = b.attack.strikes - hits0
						small = b.has_meta(BossPilsalAnswer.SMALL)
			if arms != 1:
				bad.append("%s 절정 %d번" % [d.id, arms])
			elif off > 0.0:
				kind[d.id] = small
			elif first_after < 1 or small != kind.get(d.id):
				bad.append("%s 친 수 %d 작은 필살 %s (평소 %s)" % [d.id, first_after, small, kind.get(d.id)])
			_drop()
		print("[window-climax] %.2f: %d 대장, 작은 필살 %d" % [off, seen, kind.values().count(true)])
		assert_int(seen).is_greater_equal(10)
		assert_array(bad).override_failure_message("%.2f: %s" % [off, ", ".join(bad)]).is_empty()
