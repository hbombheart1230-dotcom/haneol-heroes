class_name BossSim
extends RefCounted
## 보스전 헤드리스 시뮬레이션 (영웅·보스는 아무나, 기본은 한산 순신) (tests/test_boss_sim.gd 가 쓴다, test_measured_sim 방식).
## 결정적으로 (같은 씨앗 = 프로세스·실행 순서와 상관없이 같은 [boss-sim] 줄):
##  - 한 물리 프레임 안에서 고정 틱(DT)으로 끝까지 돈다 (move_and_slide가 물리 프레임 밖에서는 실제 프레임 delta를 씀).
##  - 시계는 시뮬 시간 (EnemyAttack.clock · DashStyleRunner.clock), 기술 멈춤 끔, Engine.time_scale 1 고정.
##  - 적 버릇 씨앗(ai_seed)은 나온 차례, 생성기 난수·전역 난수는 씨앗으로. 전역 상태는 판 앞뒤로 비우고, 영웅·보스 데이터는 디스크에서 새로 읽는다.
## 영웅 한 명과 보스(+ 단계 부하)를 실제 노드로 굴린다. 영웅 탄(Projectile)은 손으로 맞춘다. 영웅 조작 셋:
##   IDLE 제자리·자동 공격만 / TAP 보스에게 붙어 탭 연타만 (피하지 않음)
##   DODGE  : 예고 동안 제자리에서 치다가 끝 무렵(REACT) 대시로 빠지고, 틈에 다시 붙어 탭 연타
## 결과 사전: time, won, lost, damage, by (공격 종류별 받은 피해), boss_hp, phase, windups (보스 예고 시작 [시각, 종류]),
## strikes (실제로 친 공격 종류 차례), struck (그 공격 데이터, 이어치기 확인용), gaps (보스 타격 → 다음 예고 간격), max_minions (동시 부하 최대).
## 판 꾸리기는 SimBuild, 세계 한 틱(기술 박자·탄·적·접촉)은 SimWorld (나눔, 동작 같음).

enum Bot { IDLE, TAP, DODGE }

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const PROJECTILE_SCENE := preload("res://scenes/projectile.tscn")
## 다른 시험이 같은 리소스를 바꿔 놓아도 영향받지 않게 매번 디스크에서 새로 읽는다.
const YI_PATH := "res://data/heroes/yi_sun_sin.tres"
const DT := 1.0 / 60.0
const TAP_GAP := 0.2
## 사람 반응: 예고가 이만큼 남았을 때 대시 (예고 0.8~1.0초 중 앞 0.5초는 보고 판단하는 시간).
const REACT := 0.32
## 영웅 접촉 감지 반경 (main.tscn ContactSensor).
const SENSOR := 30.0

var suite: Node
var player: Player
var atk: AutoAttack
var caster: SkillCaster
var spawner: EnemySpawner
var boss: Enemy
## 함께 싸우는 다른 우두머리 (중간 우두머리 무리). boss가 쓰러지면 다음 살아 있는 하나가 boss가 되고, 모두 쓰러지면 이김.
var group: Array = []
## 봇이 쫓고 치는 상대 (무리 싸움에서 가까운 살아 있는 하나, _pick_aim). 박자 재기(막힘·예고)는 그대로 boss로 잰다.
var aim: Enemy
## 시뮬 시간(초)과 나온 적 수 (ai_seed).
var _t: float = 0.0
var _spawned: int = 0
## false면 접촉 피해를 세지 않는다 (예고 공격만의 박자를 볼 때).
var contact := true
## 이번 틀에 영웅이 내닫는 중이었나 (영웅 틱 전에 잼): 게임은 내닫기 마지막 틀까지 접촉 피해 0 (player.gd dash_frame, sim_parity #7).
var dash_frame := false
## 난이도 단계 (0 보통·1 어려움·2 지옥, B6): 게임 StageApply와 같은 길 — 생성기 difficulty_level(잡몹 성질),
## 중간 우두머리 성질(MidBossTraits.for_level), 우두머리 뽑기(BossDraw.apply, 판 씨앗으로 고정). setup 전에 정한다.
var level := 0
## 지도 칸 (RunPick.map_step)과 원정 (2026-12-01 사다리): 똑똑함 단계 = SmartsLadder.smarts(level, map_step, expedition).
## setup 전에 정한다. 수치 단계(SmartsLadder.tier)는 RunSim.veteran이 건다.
var map_step := 0
var expedition := false


## 원정 (게임 RunPick.is_expedition): 영웅 캠페인에 이 전장이 없다 (다른 영웅의 전장). 2026-12-02 시뮬 맞추기 #5.
static func is_away(hero: HeroData, stage_id: StringName) -> bool:
	return hero != null and hero.campaign != null and not hero.campaign.has(stage_id)


## 게임처럼 그 전장의 지도 칸·원정을 넣는다 (setup 전에). 보스·중간 우두머리만 따로 세우는 시험용.
func on_stage(stage_id: String, hero: HeroData) -> void:
	var st := load("res://data/stages/%s.tres" % stage_id) as StageTheme
	map_step = StageSim.map_step_of(st) if st else 0
	expedition = expedition or is_away(hero, StringName(stage_id))


func smarts() -> int:
	var l := SmartsLadder.get_default()
	return l.smarts(level, map_step, expedition) if l else level
## 봇의 4번 기 모으기 (SimCharge, 켬/끔은 SimCharge.ENABLED).
var charge := SimCharge.new()
## DODGE가 놓치는 예고 비율 (0 = 다 피함, SLOPPY_MISS = 서툰 사람). 예고마다 한 번 정한다.
var miss_rate := 0.0
## 서툰 사람이 놓치는 예고 비율 — 모든 서툰 봇 시험이 이 값을 쓴다. 사용자 2026-12-01: 0.3 → 0.2
## ("서툰 봇이 사람보다 너무 서툴렀다", 새 보통 기준 '물결 1~4 통과'는 그대로).
const SLOPPY_MISS := 0.2
var _missed := {}
## 영웅 데이터 경로, 붙는 거리(px), 탭을 시작하는 보스 거리(px). 원거리 영웅은 멀리 선다 (use_hero).
var hero_path := YI_PATH
## 있으면 hero_path 대신 이 영웅 데이터 (판 안에서 성장한 영웅 사본, tests/grown_heroes.gd).
var hero_override: HeroData
## 판 시작 체력 비율 (성장한 영웅 사본이 물결에서 깎인 채 우두머리·중간 우두머리에 들어가는 것, GrownHeroes가 준다). 1 = 가득.
var start_hp_ratio := 1.0
## [sim-screen] 줄을 프로세스에 한 번만.
static var _screen_said := false
var want := 90.0
var tap_range := 170.0
## true면 모으기 기술을 쿨타임마다 다 모아 우두머리 쪽으로 쓴다 (보고용, 기본은 탭만: 기존 균형 시험은 그대로).
var use_charge := false
## 탄이 이미 맞힌 적 (관통 탄은 같은 적을 한 번만).
var _proj_hits := {}
## 판 전부터 있던 suite 자식 (판이 끝나면 그 밖의 것은 다 지운다: 탄·기술 노드가 지운 생성기를 부르지 않게).
var _kept := {}


func _init(p_suite: Node) -> void:
	suite = p_suite


## 전역 상태 비우기 (판 앞뒤, after_test).
static func reset_globals() -> void:
	EnemyAttack.active_windups = 0
	EnemyAttack.volley_windups = 0
	WindupReserve.clear()
	EnemyAttack.clock = Callable()
	GameTime.clock = Callable()
	DashStyleRunner.clock = Callable()
	AttackTokens.clear()
	VolleyBeat.reset()  # 일제 사격 명중 수 (같은 프로세스의 앞 싸움이 넘어오지 않게)
	SkillHitStop.reset()
	HardHit.reset()  # 광개토 묵직함 간격 (앞 씨앗의 판 시각이 넘어오지 않게)
	CritterSwarm.reset()  # 풀벌레 무리 연출 수 (앞 판이 넘어오지 않게)
	ArrowDeflect.reset()  # 일제 사격 튕겨내기 수
	TraitLink.reset()  # 중장 성질의 고리 (앞 판 시각이 넘어오지 않게)
	CommanderMoves.reset()  # 적장 행동 벌주기 틈 (앞 판 시각이 넘어오지 않게)
	CommanderMovesActs.reset()  # 적장 행동 수
	GameTime.reset_all()  # 묶기 설정·멈춤 기록까지 (앞 시험의 Feedback이 남긴 것 없이)
	Engine.time_scale = 1.0
	GrowthApply.reset()  # 판 밖 성장 0 기준
	SimHuman.reset()  # 사람 닮은 봇이 알아챈 때 (예고별)
	CritterSwat.reset()  # 풀벌레 한 방 몫·지운 수 (앞 싸움이 넘어오지 않게)
	EnemyLeap.reset()  # 뛰기·땅굴 예고 동시 상한 셈
	EnemyFling.reset()  # 졸병 날리기 주사위·간격 (앞 판의 난수 흐름·시각이 넘어오지 않게, 통합 18.7)
	BossShake.reset(); EnemySpriteFrame.reset(); EnemySprite.step_clock = Callable()  # 그리기 프레임 줄·잡몹 그림 걸음 번호 (앞 판의 적·연결이 남지 않게)
	SynergyState.reset(); SynergyState.level = 0; BladeBite.reset(); SkillMultiHit.reset(); FriendlyFire.clear_cache(); FriendlyFire.hits = 0  # 짝·갈래 규칙, 칼 박힘·연타 끝 멈춤 시각, 편 맞힘 적 목록 (앞 판 시각이 둘째 판에 남아 같은 씨앗이 갈렸다, 12-20)
	SkillGrowthData.mode = -1; InputSensitivity.pin_normal()  # 기술 맨 위 단계 난이도 상한 (setup이 level로 다시 넣는다); 내닫기 감도·기 모으기 시작은 봇·시뮬 늘 보통


## 물리 프레임 하나를 기다린 뒤 (await 필요) 그 프레임 안에서 판을 꾸린다. 이어서 run을 await 없이 부른다.
func setup(boss_data: EnemyData, s: int, boss_at: Vector2 = Vector2(0, -300)) -> void:
	reset_globals()
	SynergyState.level = maxi(level, 0)  # 짝패 여는 난이도 (게임 StageApply와 같게)
	SkillGrowthData.mode = maxi(level, 0)  # 기술 맨 위 단계 (보통 3단계까지, 게임 StageApply와 같게)
	SimWorld.use_screen(suite.get_tree())  # 세로 폰 화면 (판 프레임 전에)
	await suite.get_tree().physics_frame
	SimBuild.build(self, boss_data, s, boss_at)  # 판 시각 시계·영웅·생성기·우두머리
	if not _screen_said and spawner:
		_screen_said = true
		print("[sim-screen] view half %s" % str(SpawnPlace.view_half(spawner)))  # 세로면 (330, 587) 근처 (점검 세션 확인법)


func _on_spawned(n: Node) -> void:
	if n is Enemy:
		_spawned += 1
		(n as Enemy).ai_seed = _spawned


## 영웅 바꾸기 (setup 전에): 경로, 붙는 거리, 탭 거리.
func use_hero(path: String, p_want: float, p_tap: float) -> void:
	hero_path = path
	want = p_want
	tap_range = p_tap


func free_all() -> void:
	for c in suite.get_children():
		if not _kept.has(c) and c != spawner and c != caster and c != player:
			c.free()
	for n in [spawner, caster, player]:
		if is_instance_valid(n):
			n.free()
	SimWorld.restore_screen(suite.get_tree())  # 세로 화면을 되돌림 (뒤 스위트로 새지 않게)
	reset_globals()


func enemies() -> Array:
	var out: Array = []
	if not is_instance_valid(spawner):  # 판이 끝난 뒤 남은 기술 타이머가 부를 때
		return out
	for c in spawner.get_children():
		if c is Enemy and is_instance_valid(c) and not (c as Enemy).health.is_dead():
			out.append(c)
	return out


## limit초 동안 (또는 승패까지) 굴린다.
func run(bot: Bot, limit: float = 150.0) -> Dictionary:
	var res := {"time": 0.0, "won": false, "lost": false, "damage": 0, "by": {}, "boss_hp": 0, "phase": 0,
		"windups": [], "strikes": [], "struck": [], "hits": {}, "boss_stun": 0.0, "boss_windup": 0.0,
		"boss_recover": 0.0, "boss_idle": 0.0, "dist": 0.0, "gaps": [], "gaps_free": [], "max_minions": 0, "max_threats": 0}
	var tap_t := 0.0
	var boss_state := EnemyAttack.State.READY
	var strike_ss := INF  # 지난 틱 rb.attack.since_strike() (친 틱을 잡는다)
	var last_strike := -1.0
	var stun_gap := 0.0  # 이번 간격 동안 보스가 칠 수 없던 시간 (막힘에서 뺀다, FightRhythm.cant_act)
	var stage_gap := 0.0  # 그 가운데 무대 무적 박자만 (맨 간격·묶임에서 뺀다, FightRhythm.staged)
	var rhythm_of: Enemy = boss  # 지금 박자를 재는 상대 (아래 rb)
	var t0 := _t; var on_hurt := SimCounters.count_hurt(player, res)  # damage = 싸움 동안 맞은 합
	var ctr := SimCounters.new()  # B6 칸: 제어 시간·멈춤 최장
	floor_bot.reset()
	var walks0 := floor_bot.walks
	while _t - t0 < limit and not player.is_dead() and is_instance_valid(boss) and not boss.health.is_dead():
		_t += DT
		var t := _t - t0
		Engine.time_scale = 1.0
		for c in spawner.get_children():  # 새로 나온 부하·예고·화살도 손으로 굴린다
			c.set_physics_process(false)
		var list := enemies()
		aim = _pick_aim()
		var dodged := bot == Bot.DODGE and _dodge(list)  # 예고 피하는 내닫기가 먼저 (장판에서 걷는 중에도)
		var hz := bot != Bot.IDLE and not dodged and _extra_dodge()  # 무대 장치(포격 줄)·보이는 장판 (StageSim, SimFloor)
		if bot != Bot.IDLE and not hz and not dodged:
			_steer(bot, list)
		var charging := bot != Bot.IDLE and charge.tick(self, list, miss_rate > 0.0, DT, hz or _standing_danger())  # 모으는 동안은 탭 안 함
		dash_frame = player.is_dashing()  # 마지막 내닫기 틀도 접촉 무적 (게임 player.gd와 같게)
		player._physics_process(DT)
		caster.tick(DT, _t)
		caster.finisher_cue.tick(caster, DT)  # 발밑 마무리 고리 (게임은 SkillCaster._physics_process): 흩어짐 성질이 본다
		tap_t -= DT
		var may := SimHuman.may_hit(aim as Enemy, EnemyAttack.now_sec())  # 사람 봇 7번: 필살 셈엔 창을 읽고 친다 (끄면 늘 true)
		if bot != Bot.IDLE and not charging and may and tap_t <= 0.0 and player.global_position.distance_to(aim.global_position) <= tap_range:
			tap_t = TAP_GAP
			caster.combo_tap()
		if use_charge and may and bot != Bot.IDLE and caster.is_ready(SkillCaster.Slot.CHARGE) 				and player.global_position.distance_to(aim.global_position) <= tap_range:
			player.facing = (aim.global_position - player.global_position).normalized()
			caster.cast(SkillCaster.Slot.CHARGE, 1.0)
		atk.tick(DT, list)
		_tick_shots(list)
		_tick_rakes()  # 기술 박자 타격 (WaveRake: 낙뢰·화폭·해일검기·쿵-쿵-쾅·꽃잎)
		_tick_world(list, res)
		FormationSpawn.tick_all(spawner, DT)  # 부른 대형도 겨누고 쏜다 (대형이 없으면 아무것도 안 함)
		SpawnGrace.tick(spawner, DT)  # 새로 나온 대장의 접촉 유예 풀기 (게임은 spawner.tick 안, 우두머리 판은 spawner.tick을 안 돌려 유예가 안 풀렸다 — 시뮬 점검 2026-12-02)
		if spawner.call_queue:  # 공용 부르기 줄 (우두머리 대형 부르기·광폭 부르기): 생성기 tick을 안 돌리는 우두머리 판에서도 차례가 온다
			spawner.call_queue.tick(DT)
		_sample(list)
		_tick_extra(res)
		if not res.has("frenzy_at") and is_instance_valid(boss) and BossFrenzy.on(boss):  # 광폭이 켜진 시각 (광폭 전·광폭 구간 띠)
			res["frenzy_at"] = snappedf(t, 0.01)
		ctr.tick_hero(player, DT)
		ctr.tick_boss(boss, DT)
		if not is_instance_valid(boss) or boss.health.is_dead():
			var nxt := _next_alive()
			if nxt == null:
				break
			boss = nxt
			boss_state = EnemyAttack.State.READY
			last_strike = t  # 넘긴 순간부터 새 우두머리의 간격 (앞 우두머리의 마지막 타부터 재면 죽음·넘김이 막힘으로 잡힌다 — 한산 셋 광개토 씨앗 11, 탐침 2026-12-02)
			stun_gap = 0.0; stage_gap = 0.0
		var rb := boss  # 박자를 재는 상대: 혼자면 boss, 무리면 봇이 맞붙은 aim (멀리 있는 이끄는 우두머리가 안 치는 건 막힘이 아니다 — 세종 셋 씨앗 23 9~12초, 2026-12-03)
		if not group.is_empty() and is_instance_valid(aim) and not aim.health.is_dead():
			rb = aim
		if rb != rhythm_of:  # 상대를 바꾼 순간부터 새 간격 (우두머리 넘김과 같게)
			rhythm_of = rb
			strike_ss = INF
			boss_state = EnemyAttack.State.READY
			last_strike = t
			stun_gap = 0.0; stage_gap = 0.0
		var st := rb.attack.state if rb.attack else EnemyAttack.State.READY
		if st == EnemyAttack.State.WINDUP and boss_state != EnemyAttack.State.WINDUP:
			res["windups"].append([snappedf(t, 0.01), rb.attack.data.kind])
			if last_strike >= 0.0: FightRhythm.add_gap(res, t - last_strike, stun_gap, stage_gap)
		# 친 틱 = 마지막 타 뒤 시간이 0으로 (회복만 보면 같은 틱에 끊긴 타 — 미룬 휘청·기세 무력화 — 를 놓쳐 '같은 공격 두 번', 19.2d)
		var ss := rb.attack.since_strike() if rb.attack else INF
		var struck_now := ss < strike_ss and boss_state == EnemyAttack.State.WINDUP
		strike_ss = ss
		if struck_now:
			last_strike = t
			stun_gap = 0.0; stage_gap = 0.0
			var hit_d: EnemyAttackData = rb.attack.last_struck if rb.attack.last_struck else rb.attack.data  # 친 공격 (털기 뒤 Brace가 같은 틱에 data를 되돌려도)
			res["strikes"].append(hit_d.kind)
			res["struck"].append(hit_d)
		boss_state = st
		# 패턴 보고 (tests/test_boss_pattern_report.gd): 보스가 휘청·멈춤/예고/회복/쉼에 쓴 시간, 영웅과 거리
		stun_gap += DT if FightRhythm.cant_act(rb) else 0.0; stage_gap += DT if FightRhythm.staged(rb) else 0.0  # 광폭 외침 7초 (묵포공 씨앗 11)
		if rb.is_stunned():
			res["boss_stun"] += DT
		elif st == EnemyAttack.State.WINDUP:
			res["boss_windup"] += DT
		elif st == EnemyAttack.State.RECOVER:
			res["boss_recover"] += DT
		else:
			res["boss_idle"] += DT
		res["dist"] += player.global_position.distance_to(boss.global_position) * DT
		var minions := list.filter(func(e: Enemy) -> bool: return not _fixture(e.data)).size() - 1  # 깃발·목책은 부하가 아니다
		res["max_minions"] = maxi(res["max_minions"], minions)
		res["minion_sum"] = float(res.get("minion_sum", 0.0)) + maxi(minions, 0) * DT  # 평균 부하 수 (주기 소환 비교)
		res["max_threats"] = maxi(res["max_threats"], EnemyAttack.active_windups)
		SimWorld.flush(self)  # 프레임 끝: 지운 노드·트윈 (SimWorld.flush)
	res["time"] = snappedf(_t - t0, 0.1)
	ctr.write(res)
	res["charges"] = charge.casts
	res["floor_walks"] = floor_bot.walks - walks0  # 장판에서 걸어 나간·버틴 틱 (SimFloor)
	charge.stop(self)  # 쥔 모으기를 판 밖으로 가져가지 않는다
	res["lost"] = player.is_dead()
	res["won"] = (not is_instance_valid(boss) or boss.health.is_dead()) and _next_alive() == null
	SimCounters.end_hurt(player, res, on_hurt)
	res["boss_hp"] = boss.health.current if is_instance_valid(boss) else 0
	res["phase"] = boss.phase_index if is_instance_valid(boss) else -1
	var cd: Node = boss.get_meta(BossChaseDash.META) if is_instance_valid(boss) and boss.has_meta(BossChaseDash.META) else null
	res["chase"] = (cd as BossChaseDash).dashes if cd else 0  # 따라붙는 내닫기 횟수 (보고)
	return res


## 내 편 소환물·장판도 굴린다 (기본 켬, HH_TICK_SUMMONS=0이면 끔 — 보고용): 예전엔 손으로 굴리는 동안 물리 틱이 돌지 않아
## 사임당 풀벌레·세종 정음진 고리·먹 웅덩이가 시뮬에서 피해를 하나도 주지 않았다. 사용자 결정 (가): 우두머리 시간 기준 = 연타 + 소환물.
static var TICK_SUMMONS: bool = OS.get_environment("HH_TICK_SUMMONS") != "0"


## 기술 박자 타격·내 편 소환물 한 틱 (SimWorld).
func _tick_rakes() -> void:
	SimWorld.tick_rakes(self)


## 영웅 탄 한 틱: 움직이고, 적 피격 원(22px)에 닿으면 HitBox2D가 하듯 피해를 준다 (손으로 굴리면 영역 겹침이 갱신되지 않음).
const HURT_R := 22.0


func _tick_shots(list: Array) -> void:
	SimWorld.tick_shots(self, list)


## 우두머리전에도 무대 장치를 굴리고(포격) 그 줄을 비킨다 (StageSim이 덮어쓴다). 기본은 없음.
func _tick_extra(_res: Dictionary) -> void:
	pass


func _extra_dodge() -> bool:
	return floor_bot.escape(player, DT)  # 보이는 지속 장판에서 걸어 나가기 (SimFloor)


## 봇의 장판 눈 (SimFloor, HH_FLOOR_ESCAPE=0이면 끔).
var floor_bot := SimFloor.new()


## 매 틱 재기 (RunSim이 덮어써 잡몹 경직·공격 시작을 센다). 기본은 아무것도 안 한다.
func _sample(_list: Array) -> void:
	pass


## 적·예고·화살·접촉 한 틱, 받은 피해를 공격 종류별로 센다 (SimWorld).
func _tick_world(list: Array, res: Dictionary) -> void:
	SimWorld.tick_world(self, list, res)


## 영웅 조작: 위험한 예고가 곧 끝나면 대시로 빠지고, 아니면 보스에게 붙는다 (DODGE는 보스가 칠 때 붙지 않는다).
func _steer(bot: Bot, list: Array) -> void:
	var p := player.global_position
	if bot == Bot.DODGE and _dodge(list):
		return
	var tgt := aim if is_instance_valid(aim) else boss
	var to_boss := tgt.global_position - p
	var busy := tgt.attack != null and tgt.attack.state == EnemyAttack.State.WINDUP and not bool(_missed.get(tgt.attack, false))  # 못 본 예고는 없는 셈
	if bot == Bot.DODGE and busy:
		player.set_move_input(Vector2.ZERO)  # 예고 중엔 그 자리에서 계속 치다가 끝 무렵 대시 (위)
	elif to_boss.length() > SimHuman.hold_dist(tgt as Enemy, want, tap_range):  # 사람 봇 7번: 셈 동안 창 거리에서 기다림
		player.set_move_input(to_boss.normalized())
	elif SimHuman.reading(tgt as Enemy) and to_boss.length() < SimHuman.hold_dist(tgt as Enemy, want, tap_range) - 30.0:  # 너무 붙었으면 (자동 평타 거리) 물러남 — 7번만
		player.set_move_input(-to_boss.normalized())
	else:
		player.set_move_input(Vector2.ZERO)
		player.facing = to_boss.normalized()


## 영웅이 밟으면 다치는 장치 위인지 (우두머리전엔 장치가 없다, StageSim이 덮어씀).
func _standing_danger() -> bool:
	return false


## 곧 끝나는 위험한 예고가 있으면 그 밖으로 대시하고 true (DODGE·StageSim이 같이 쓴다).
func _dodge(list: Array) -> bool:  # 예고를 보고 피하는 대시 (SimDodge, 줄 수 나눔)
	return SimDodge.dodge(self, list)


## 결과 한 줄 (로그용).
static func line(name: String, r: Dictionary) -> String:
	return "[boss-sim] %s: %s in %.1fs, damage %d, boss hp %d, phase %d, minions max %d, by %s, gaps %s" % [
		name, "WIN" if r["won"] else ("LOSE" if r["lost"] else "TIMEOUT"), r["time"], r["damage"], r["boss_hp"],
		r["phase"], r["max_minions"], str(r["by"]), str(r["gaps"].slice(0, 12))]


## 부하로 세지 않는 붙박이: 움직이지 않으면서 깃발(aura)이거나 공격이 없는 것 (경복궁 목책 — 6초 뒤 사라지는 벽, 12-04).
## 깃발·붙박이·세운 벽(경복궁 목책: 움직이지 않고 자동 공격 과녁 아님, 수명 있는 것)은 부하가 아니다 —
## 2026-12-04 목책을 평타가 안 부수게 하자 오래 서서 부하 상한 16을 넘겨 셈 (v05 시마즈 널판과 같은 까닭, 메인 OK).
static func _fixture(d: EnemyData) -> bool:
	return d.move_speed <= 0.0 and (d.aura or (d.attack == null and d.patterns.is_empty()) or d.lifetime > 0.0 or d.get("auto_target") == false)


## 쫓을 상대: 혼자 싸우면 boss. 무리면 살아 있는 우두머리 중 가장 가까운 하나 — 사람은 눈앞의 적을 친다.
## 예전엔 무리 차례(이끄는 우두머리 → 명궁 → …)대로만 쫓고 그 하나가 닿을 때만 쳐서, 물러나며 쏘는 명궁을 판 끝까지 쫓다가
## 곁의 뿔나팔·무당은 안 치고 120초에 끊겼다 (경복궁·만주 셋, 탐침 probe/trio-trace 2026-12-03). 지금 상대보다 0.75배 넘게 가까울 때만 바꿔 흔들리지 않게.
func _pick_aim() -> Enemy:
	if group.is_empty():
		return boss
	var p := player.global_position
	var best: Enemy = aim if is_instance_valid(aim) and not aim.health.is_dead() else null
	var best_d := p.distance_to(best.global_position) * AIM_SWITCH if best else INF
	for e in [boss] + group:
		if is_instance_valid(e) and not (e as Enemy).health.is_dead() and p.distance_to((e as Enemy).global_position) < best_d:
			best = e
			best_d = p.distance_to(best.global_position)
	return best if best else boss


const AIM_SWITCH := 0.75


## 무리 가운데 아직 살아 있는 다음 우두머리 (없으면 null).
func _next_alive() -> Enemy:
	for e in group:
		if is_instance_valid(e) and not (e as Enemy).health.is_dead():
			return e
	return null
