extends SceneTree
## 구루시마 사슬 답이 되는가 (메인 12-22 ⑤): 네 영웅 × 난이도 셋 × 내닫기 0·1·(자동 평타만) × 두 화면(세로 폰·폴드 안쪽) × 선 자리 둘.
## 답 창을 길게 열어 두고 실제로 끊은 시각을 재고, 진짜 창 길이와의 차이(여유)를 낸다. 반응 0.35초.
## godot --headless --path . --fixed-fps 60 -s res://tools/sim/chain_reach.gd   (HH_REACH_HERO=<id> 하나만)
## 줄: [chain-reach] hero mode dashes tap screen spot pushed far first_hit hits broke window slack

const HEROES: Array[StringName] = [&"yi_sun_sin", &"gwanggaeto", &"sejong", &"shin_saimdang"]


func _initialize() -> void:
	_run()


func _run() -> void:
	var one := OS.get_environment("HH_REACH_HERO")
	var real := (load("res://data/combat/pilsal_answer/kurushima_hook.tres") as PilsalAnswerData).time
	for hero in HEROES:
		if one != "" and String(hero) != one:
			continue
		for screen: Vector2i in [Vector2i(720, 1280), Vector2i(1170, 1280)]:
			root.size = screen
			for spot: Vector2 in [Vector2(0, 230), Vector2(-230, 60), Vector2(160, -240)]:
				for mode in 3:
					for plan: Array in [[0, true], [1, true], [0, false]]:
						var r := ChainRun.new()
						r.hero = hero
						r.mode = mode
						r.spot = spot
						r.dashes = plan[0]
						r.taps = plan[1]
						r.window = 14.0
						if await r.open(self):
							while r.step():
								await process_frame
						print("[chain-reach] hero %s mode %d dash %d tap %s screen %dx%d spot %d_%d pushed %.0f far %.0f bite %.2f first %.2f hits %d broke %s %.2f window %.2f slack %.2f room %.0f %s" % [hero, mode, r.dashes, r.taps,
							screen.x, screen.y, spot.x, spot.y, r.pushed, r.far, r.bite_t, r.first_hit, r.hits, r.result, r.end_t, real, real - r.end_t, r.room, r.where])
						await r.close(self)
	print("[chain-reach] done")
	quit()
