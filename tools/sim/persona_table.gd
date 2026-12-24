extends SceneTree
## 봇 집단 스물네 사람의 버릇 한 줄씩 (재는 사람을 고를 때: 한쪽으로 몰리지 않게). godot --headless -s res://tools/sim/persona_table.gd


func _initialize() -> void:
	for i in BotPersona.N:
		var p := BotPersona.sample(i)
		print("[persona] %d dash_atk %s g %.2f s %.2f react %.2f miss %.2f walk %.2f cards %s dash_at %s wait_out %s ear %s" % [i, p["dash_atk"], p["g"], p["s"],
			BotPersona.axis(i, "react_mu"), p["miss"], p["walk_p"], p["cards"], p["dash_at"], p["wait_out"], BotCue.ears(i)])
	quit()
