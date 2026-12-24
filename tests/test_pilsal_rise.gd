extends GdUnitTestSuite
## 필살 고조 (메인 승인 12-16): 12대장 필살 사슬은 앞 타 작게·마지막 타 크게 (≥ 큰 수 32%), 피해 없는 첫 칸(부르기·자세)은
## 외침 박자로 접어 첫 타가 진짜 공격, 마지막 타는 긴 예고(1.6~2.0초, 내닫기 읽기로 안 줄임) + 늦은 다시 겨눔 — 피하기 시험 틀이 아니어도.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const BOSSES := ["waegun_commander", "myeongnyang_kurushima", "noryang_shimazu", "boss_general", "yodong_murongxi",
	"silla_relief_chief", "jurchen_chieftain", "tsushima_pirate_chief", "four_garrisons_chief", "cc_frog",
	"chochungdo2_mantis", "mukpodo_squirrel"]
const GALOHAN := preload("res://data/enemies/boss_general.tres")

var player: Player
var sp: EnemySpawner


func before_test() -> void:
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector2(0, 150)
	player.health.max = 110
	player.health.current = 110
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)


func after_test() -> void:
	EnemyAttack.active_windups = 0


static func _links(bb: BigBeatData) -> Array[EnemyAttackData]:
	var out: Array[EnemyAttackData] = []
	var x := bb.start_attack()
	while x and out.size() < 8:
		out.append(x)
		x = x.follow_up
	return out


func test_every_chain_rises_to_a_big_last_hit() -> void:
	for id: String in BOSSES:
		var d := load("res://data/enemies/%s.tres" % id) as EnemyData
		var f := d.boss_feel.frame
		var ls := _links(d.boss_feel.big_beat)
		var last := BossFrame.chain_frac(f, ls[-1])
		assert_float(last).override_failure_message("%s last %.2f" % [id, last]).is_greater_equal(f.big_hit_frac)
		var prev := 0.0
		for x in ls.slice(0, ls.size() - 1):
			var c := BossFrame.chain_frac(f, x)
			assert_float(c).override_failure_message("%s early %.2f" % [id, c]).is_greater(prev)  # 앞 타는 커지며 오르고
			assert_float(c).is_less(last)  # 마지막보다 작다
			prev = c
		assert_float(f.pilsal_final_windup).override_failure_message("%s final %.2f" % [id, f.pilsal_final_windup]).is_between(1.6, 2.0)
		assert_float(f.pilsal_reaim_at).is_greater(0.0)


func test_first_link_is_a_real_attack() -> void:  # 피해 없는 부르기·자세는 접힌다 (갈로한·오시와케·이만주·죽림공)
	for id: String in BOSSES:
		var bb := (load("res://data/enemies/%s.tres" % id) as EnemyData).boss_feel.big_beat
		var first := bb.start_attack()
		assert_bool(first.damage > 0 or first.frame_hp_frac > 0.0).override_failure_message(id).is_true()
		if bb.fold_head:
			assert_object(first).is_same(bb.attack.follow_up)
			assert_int(bb.attack.damage).is_equal(0)


func test_galohan_arms_the_ride_and_its_last_hit_is_long() -> void:
	var b: Enemy = sp.spawn_at(GALOHAN, Vector2.ZERO)
	b.set_physics_process(false)
	b.phase_invuln = 0.0
	b.attack.state = EnemyAttack.State.READY
	b.attack.hold_left = 0.0
	b.attack._cooldown = 0.0
	var bb := BossBigBeat.attach(b, GALOHAN.boss_feel.big_beat)
	b.health.current = int(b.health.max * 0.69)
	bb.tick(0.05)
	assert_int(bb.state).is_equal(BossBigBeat.State.RUN)
	var ride := GALOHAN.boss_feel.big_beat.start_attack()
	assert_object(b.attack.data).is_same(ride)  # 말발굽 칸을 건너 곧장 돌진
	assert_bool(BossPilsalDodge.last(b, ride)).is_true()  # 피하기 시험 틀이 아니어도 마지막 칼
	assert_bool(BossPilsalDodge.final(b, ride)).is_false()  # 피하기 판정·잡기는 여전히 피하기 틀만
	b.attack._timer = ride.windup
	BossPilsalDodge.on_windup(b)
	assert_float(b.attack._timer).is_equal_approx(GALOHAN.boss_feel.frame.pilsal_final_windup, 0.001)


## 둘레 어둠에 네모난 테가 서지 않는다 (12-24): 끝에서 안쪽으로 이음매 없이, 어두움의 양은 예전 띠와 같게.
func test_rim_has_no_straight_step() -> void:
	var share := BossPilsalLookData.data().edge_share
	var last := BossPilsalSky.rim_at(Vector2(0.0, 0.5), share)
	assert_float(last).is_equal_approx(1.0, 0.001)
	var sum := 0.0
	for i in range(1, 501):
		var a := BossPilsalSky.rim_at(Vector2(i / 1000.0, 0.5), share)
		assert_float(last - a).is_between(0.0, 0.012)  # 화면의 1000분의 1마다 아주 조금씩만
		sum += a / 1000.0
		last = a
	assert_float(last).is_equal(0.0)
	assert_float(sum).is_equal_approx(share * 0.75, 0.01)
	assert_float(BossPilsalSky.rim_at(Vector2(-0.05, 0.5), share)).is_equal(1.0)  # 흔들려도 끝이 안 드러난다
	assert_int(BossPilsalSky.rim(share).get_width()).is_equal(BossPilsalSky.RIM_PX)
