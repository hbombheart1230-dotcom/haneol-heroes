extends GdUnitTestSuite
## 탐침 (통합에 넘기지 않음): 사람이 걷기 → 파란 칸 → 긴 내닫기를 되풀이해 우두머리를 계속 따돌릴 수 있나.
## 영웅은 늘 우두머리 반대쪽으로 걷고, 내닫기 칸이 있으면 그쪽으로 내닫는다 (파란 칸이면 긴 내닫기). 긴 내닫기 켬/끔.

const YI := "res://data/heroes/yi_sun_sin.tres"
const IDS := ["boss_general", "waegun_commander", "jurchen_chieftain"]


func after_test() -> void:
	WalkChargeData.get_default().enabled = true
	BossSim.reset_globals()


func test_probe() -> void:
	for id in IDS:
		for walk_on in [true, false]:
			for dash_every in [0.0, 1.0]:  # 0 = 칸이 있으면 바로, 1 = 1초마다 (걸어서 칸을 채우는 사람)
				var d := ResourceLoader.load("res://data/enemies/%s.tres" % id, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData
				var sim := BossSim.new(self)
				sim.use_hero(YI, 90.0, 170.0)
				await sim.setup(d, 11)
				sim.run(BossSim.Bot.DODGE, 6.0)
				sim.player.global_position = sim.boss.global_position + Vector2(0, 500)
				if sim.boss.attack:
					sim.boss.attack.cancel()
				var wd := WalkChargeData.get_default().duplicate() as WalkChargeData
				wd.enabled = walk_on
				sim.caster.dash_auto.walk.data = wd  # 이 영웅만 (공용 tres를 바꾸지 않음)
				var bounds := Rect2(sim.boss.global_position - Vector2(700, 1100), Vector2(1400, 2200))  # 배 한 척 크기 상자 (벽)
				sim.player.walk_area = PackedVector2Array()
				sim.player.arena_rect = bounds
				var longs := [0]
				sim.caster.dash_auto.walk.long_started.connect(func(_a: Vector2, _b: Vector2) -> void: longs[0] += 1)
				var t := 0.0
				var since := 0.0
				var line := ""
				var hp := sim.player.health.current
				while t < 20.0 and is_instance_valid(sim.boss) and not sim.player.is_dead():
					var away := (sim.player.global_position - sim.boss.global_position).normalized()
					var to_mid := (bounds.get_center() - sim.player.global_position)
					if to_mid.length() > 450.0:  # 벽이 가까우면 우두머리를 피해 옆으로 돌아 (사람이 원을 그리며 도는 것)
						away = (away.orthogonal() * signf(away.orthogonal().dot(to_mid) + 0.001) + to_mid.normalized() * 0.4).normalized()
					sim.player.set_move_input(away)
					since += 0.1
					if since >= dash_every and sim.player.dash.charges > 0 and not sim.player.is_dashing():
						sim.player.request_dash(away)
						since = 0.0
					sim.run(BossSim.Bot.IDLE, 0.1)
					t += 0.1
					if fmod(t + 0.001, 2.0) < 0.1:
						line += " %.0f" % sim.player.global_position.distance_to(sim.boss.global_position)
				print("[kite] %-18s long=%s dash_every=%.0f: gap every 2s%s | longs %d hurt %d" % [id, walk_on, dash_every, line, longs[0], hp - sim.player.health.current])
				sim.free_all()
