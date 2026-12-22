extends PilsalWindowRig
## '휘청! 필살이 끊겼다'(12-23)와 필살 끝까지 단계·광폭 미룸(23.1)이 함께: 필살 중 문턱을 넘은 것만으로는 글이 안 뜨고,
## 정말 휘청으로 끊긴 때만 뜬다. 어느 쪽이든 미룬 단계·광폭은 그 뒤에 온다. 답이 있는 모든 우두머리.


func test_only_a_real_stagger_says_cut() -> void:
	for to: float in [0.3, 0.6]:
		for stagger: bool in [false, true]:
			var bad := PackedStringArray()
			var seen := 0
			var words := 0
			for d in _bosses():
				if to >= 0.5 and (d.phases.is_empty() or to > (d.phases[0] as BossPhaseData).hp_frac):
					continue  # 구루시마 단계는 50% 하나
				var b := _open(d)
				var bb := BossBigBeat.of(b)
				for i in 60 * 14:  # 답 창을 그냥 보내 필살 칼이 시작될 때까지
					if BossBigBeat.started(b):
						break
					_step(b)
				if not BossBigBeat.started(b):
					bad.append("%s 필살이 시작 안 함" % d.id)
					_drop()
					continue
				seen += 1
				var last_only := b.attack.data.follow_up == null
				_hurt_to(b, to)
				if stagger:
					BossBreak.open(b)  # 예고 중이면 그 칼을 친 뒤에 걸린다 (SwingThrough)
				var said := false
				var early := false
				var moved := false
				for i in 60 * 25:
					_step(b)
					if bb.state == BossBigBeat.State.RUN and (b.phase_invuln > 0.0 or BossFrenzyRoar.roaring(b)):
						early = true
					said = said or _word(b) == BreakSlump.DATA.cut_word
					if b.phase_invuln > 0.0 or BossFrenzyRoar.roaring(b):
						moved = true
						break
				if early or not moved:
					bad.append("%s 넘김 일찍 %s 넘어감 %s" % [d.id, early, moved])
				if said != (stagger and not last_only):
					bad.append("%s 글 %s (휘청 %s, 칼 하나짜리 %s)" % [d.id, said, stagger, last_only])
				words += int(said)
				_drop()
			print("[cut-word] %.1f 휘청 %s: %d 대장, 글 %d" % [to, stagger, seen, words])
			assert_int(seen).is_greater_equal(9)
			if stagger:
				assert_int(words).is_greater(0)
			assert_array(bad).override_failure_message("%.1f 휘청 %s: %s" % [to, stagger, ", ".join(bad)]).is_empty()


func _word(b: Enemy) -> String:
	var v := BigBeatCueView.of(b)
	return v.stagger_word if v else ""
