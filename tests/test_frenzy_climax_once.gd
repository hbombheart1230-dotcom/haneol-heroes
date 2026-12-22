extends PilsalWindowRig
## 광폭마다 절정은 꼭 한 번 (메인 12-23): 14%에서 광폭에 들면 외침 뒤 평소 공격 하나를 치고 답이 있는 큰 필살로, 20%에서 들면 15%에서.
func test_one_climax_per_frenzy_even_from_below_the_line() -> void:
	for from: float in [0.14, 0.2]:
		var bad := PackedStringArray()
		var seen := 0
		for d in _bosses():
			var b := _open(d, false, false)
			var bb := BossBigBeat.of(b)
			b.set_meta(BossBigBeat.COUNT, 1)  # 첫 필살은 지났다
			bb.clock.pending = false
			seen += 1
			_hurt_to(b, from)
			for i in 1200:  # 외침이 켜졌다 끝날 때까지
				_step(b)
				if BossFrenzy.on(b) and not b.has_meta(BossFrenzy.PENDING) and not BossFrenzyRoar.roaring(b) and b.phase_invuln <= 0.0:
					break
			var hits0 := b.attack.strikes
			var arms := 0
			var first_after := -1
			var had_answer := false
			var was := int(b.get_meta(BossBigBeat.COUNT, 0))
			if was != 1:
				bad.append("%s 외침 전·중에 필살 %d" % [d.id, was])
			for i in 60 * 45:
				player.health.current = player.health.max
				b.health.current = maxi(b.health.current, 1)
				if from > 0.15 and i == 60 * 6:
					if int(b.get_meta(BossBigBeat.COUNT, 0)) != was:
						bad.append("%s 15%% 전에 필살" % d.id)
					_hurt_to(b, 0.14)
				_step(b)
				var n := int(b.get_meta(BossBigBeat.COUNT, 0))
				if n > was:
					arms += 1
					was = n
					if arms == 1:
						first_after = b.attack.strikes - hits0
						had_answer = _waiting(b)
			if arms != 1:
				bad.append("%s 절정 %d번" % [d.id, arms])
			elif from < 0.15 and (first_after < 1 or not had_answer):
				bad.append("%s 친 수 %d 답 %s" % [d.id, first_after, had_answer])
			_drop()
		print("[window-climax] %.2f: %d 대장" % [from, seen])
		assert_int(seen).is_greater_equal(10)
		assert_array(bad).override_failure_message("%.2f: %s" % [from, ", ".join(bad)]).is_empty()
