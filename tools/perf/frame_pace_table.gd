extends SceneTree
## 화면 박자 흉내 표 (40): 예전(시계만 보는 60 상한)과 화면 박자 맞춤을 같은 조건에서. 폰 값이 아니다.
## godot --headless --path . -s res://tools/perf/frame_pace_table.gd


func _initialize() -> void:
	print("| 화면 | 틀 일 | 방식 | 고르지 않은 그림 | 가장 나쁜 1초 | 가장 긴 간격 | 낸 뒤 보일 때까지 |")
	print("|---|---:|---|---:|---:|---:|---:|")
	for hz in [119.88, 119.98, 120.02]:
		for work in [6.0, 12.0, 15.0, 22.0]:
			for paced in [false, true]:
				var s := [0.0, 0.0, 0, 0.0]
				for i in 5:
					var r := FramePaceSim.run(paced, hz, work, 11 + i)
					s = [s[0] + r["odd"] / 5.0, maxf(s[1], r["worst"]), maxi(s[2], r["late"]), s[3] + r["delay_ms"] / 5.0]
				print("| %.2fHz | %.0fms | %s | %.1f%% | %.0f%% | %d번 | %.1fms |" % [hz, work, "맞춤" if paced else "예전", s[0] * 100.0, s[1] * 100.0, s[2], s[3]])
	quit()
