extends GdUnitTestSuite
## 걸어 둔 건너뛰기 (zone_hop.gd, Codex 0.4.3·50f41b3f 지적):
## 이어 내닫기면 진짜 마지막 dash_ended 뒤에 뛰고 (내닫는 중에 뛰면 새 배에서 남은 내닫기가 이어진다),
## 마지막 내닫기가 난간 반대쪽이면·쓰러졌으면·판이 끝났으면·구역이 바뀌었으면 낡은 뜻이라 뛰지 않는다.

const YI := preload("res://data/heroes/yi_sun_sin.tres")
const DT := 1.0 / 60.0


class FakeState extends RefCounted:
	var playing := true

	func is_playing() -> bool:
		return playing


class FakeMain extends Node:
	var player: Player
	var state := FakeState.new()

	func is_choosing() -> bool:
		return false


class SpyHop extends ZoneHop:  # 뛰기(트윈·장면)는 세지만 하지 않는다
	var hops := 0

	func _hop() -> void:
		hops += 1


func after_test() -> void:
	BossSim.reset_globals()


func _rig() -> Array:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = YI
	add_child(p)
	p.set_physics_process(false)
	var m: FakeMain = auto_free(FakeMain.new())
	m.player = p
	var z: SpyHop = auto_free(SpyHop.new())  # 트리 밖: _ready·물리 없이 신호만 잇는다
	z.main = m
	var zones: Array[ZoneData] = [ZoneData.new(), ZoneData.new(), ZoneData.new()]  # 난간 자리 없음 = exit_dir(위) 쪽이면 어디서나
	z.plan = ZonePlan.new(zones)
	z.state = ZoneHop.State.AWAIT
	p.dash_started.connect(z._on_dash_started)
	p.dash_ended.connect(z._on_dash_ended)
	return [p, z, m]


func _finish_dash(p: Player) -> void:
	for i in 30:
		p.compute_velocity(DT)
		if not p.is_dashing():
			break
	await get_tree().process_frame


func test_chained_dash_holds_the_hop_until_the_last_dash_ends() -> void:
	var r := _rig()
	var p: Player = r[0]
	var z: SpyHop = r[1]
	p.request_dash(Vector2.UP)
	assert_bool(z._wants_hop).is_true()
	p.request_dash(Vector2.UP)  # 내닫는 중 다시 = 이어 내닫기: 첫 내닫기의 dash_ended
	await get_tree().process_frame
	assert_bool(p.is_dashing()).is_true()
	assert_int(z.hops).is_equal(0)  # 아직 들고 있다
	assert_bool(z._wants_hop).is_true()
	await _finish_dash(p)
	assert_int(z.hops).is_equal(1)
	assert_bool(z._wants_hop).is_false()


func test_chaining_away_from_the_rail_drops_the_hop() -> void:
	var r := _rig()
	var p: Player = r[0]
	var z: SpyHop = r[1]
	p.request_dash(Vector2.UP)
	p.request_dash(Vector2.DOWN)  # 난간 반대쪽으로 이음
	await _finish_dash(p)
	assert_int(z.hops).is_equal(0)
	assert_bool(z._wants_hop).is_false()


func test_death_or_run_end_or_zone_change_drops_the_hop() -> void:
	for why in ["dead", "ended", "zone"]:
		var r := _rig()
		var p: Player = r[0]
		var z: SpyHop = r[1]
		var m: FakeMain = r[2]
		p.request_dash(Vector2.UP)
		match why:
			"dead":
				p.health.current = 0
			"ended":
				m.state.playing = false
			"zone":
				z.plan.current = 1
		await _finish_dash(p)
		assert_int(z.hops).override_failure_message(why).is_equal(0)
		assert_bool(z._wants_hop).override_failure_message(why).is_false()


func test_single_dash_toward_the_rail_hops_after_it_ends() -> void:
	var r := _rig()
	var p: Player = r[0]
	var z: SpyHop = r[1]
	p.request_dash(Vector2.UP)
	await _finish_dash(p)
	assert_int(z.hops).is_equal(1)


class ShotMain extends Node:  # _apply만 부를 가짜 main (무대·생성기 없음)
	var player: Player = null
	var spawner: EnemySpawner = null


## 구역을 바꾸면 날던 탄이 모두 사라진다: 영웅 Projectile(Area2D)과 적 EnemyArrow(Node2D, 일제 사격 포함) 둘 다.
## 탄이 화면 끝까지 날게 된 뒤 (feel/hades-move, Codex e0b4940e 지적) 적 화살이 새 구역에 남던 것.
func test_zone_change_clears_hero_and_enemy_shots() -> void:
	var m: ShotMain = auto_free(ShotMain.new())
	add_child(m)
	var shot := Projectile.new()
	var arrow := EnemyArrow.new()
	m.add_child(shot)
	m.add_child(arrow)
	var z: ZoneHop = auto_free(ZoneHop.new())  # 트리 밖: _apply만
	z.main = m
	z._apply(ZoneData.new(), true)
	assert_bool(shot.is_queued_for_deletion()).is_true()
	assert_bool(arrow.is_queued_for_deletion()).is_true()


## 구역을 바꾸면 늦게 터질 우두머리 표시(빠질 길 막기 띠 — 주인 공격이 친 뒤 0.15초 남는다)도 지운다 (Codex 9bacc8ea).
func test_zone_change_clears_pending_boss_marks() -> void:
	var m: ShotMain = auto_free(ShotMain.new())
	add_child(m)
	var mark := BossMark.new()
	mark.data = BossMarkData.new()
	mark._fire_left = 0.15
	m.add_child(mark)
	var z: ZoneHop = auto_free(ZoneHop.new())
	z.main = m
	z._apply(ZoneData.new(), true)
	assert_bool(mark.is_queued_for_deletion()).is_true()
	assert_bool(mark.struck).is_true()  # 지워지기 전 틱에도 터지지 않는다
