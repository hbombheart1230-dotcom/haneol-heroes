class_name ZoneHop
extends Node
## 구역 건너뛰기 (StageTheme.zones, 하데스의 섬 건너뛰기): 구역의 마지막 물결을 깨면 다음 물결·우두머리를 붙잡아 두고
## (spawner.hold_check), 강화 고르기가 끝나면 다음 구역 쪽 화살·안내를 띄운다. 그쪽으로 내닫으면 내닫기가 끝난 뒤
## 뛰어오름 → 먹 덮기 → 구역 바꾸기(색·걸을 곳·내려앉을 자리, 남은 탄 지움) → 내려앉기 → 이어서 물결. 조작은 늘리지 않는다.
## 붙이기: ZoneHop.attach(main) (main이 hold_check를 정한 뒤). 구역이 둘 미만인 무대에서는 아무것도 하지 않는다.

signal hopped(zone_index: int)
## 먹이 다 덮인 사이 새 구역으로 바뀐 순간 (영웅 걸을 곳·자리가 바뀐 뒤, 화면은 가려짐): 같이 싸우는 영웅 등이 따라 옮긴다.
signal entered(zone: ZoneData)

enum State { FIGHT, AWAIT, HOP }

const DEFAULT_FEEL_PATH := "res://data/stages/zones/zone_hop_feel.tres"

var main: Node
var plan := ZonePlan.new()
## 다음 구역 배 그림을 뒤에서 읽어 둔다 (ZonePreload, 물결 전환 멈칫).
var preload_tex := ZonePreload.new()
var feel: ZoneHopFeel = default_feel()
var state: State = State.FIGHT
var view: ZoneHopView
var _stage: StageTheme
var _wants_hop := false
## 건너뛰기를 걸어 둔 구역 (그 사이 구역이 바뀌면 낡은 뜻이라 버린다).
var _hop_zone := -1
var _tween: Tween
## 건너뛰기 전 카메라 부드러움 (내려오는 동안 끄고 착지 뒤 되돌림).
var _cam_smooth := true
## 넘어가는 동안 멈춰 둔 조작 노드와 원래 process_mode (터치·기술·부르기 단추: 공중에서 치거나 부르지 않게).
var _frozen := {}
var _fx: ZoneHopFx
## 넘는 자리 문 층 (문이 있는 전장만, _apply가 넣는다).
var gate: ZoneGate


static func attach(m: Node) -> ZoneHop:
	var z := ZoneHop.new()
	z.main = m
	m.add_child(z)
	var sp: EnemySpawner = m.spawner
	if sp:
		var prev: Callable = sp.hold_check
		sp.hold_check = func() -> bool: return (prev.is_valid() and bool(prev.call())) or z.holding()
	return z


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	view = ZoneHopView.new()
	main.add_child(view)
	var p := _player()
	if p:
		p.dash_started.connect(_on_dash_started)
		p.dash_ended.connect(_on_dash_ended)


## 다음 물결을 붙잡아 두는 중 (화살을 기다림·넘어가는 중). 구역 끝 물결을 깬 바로 그 프레임부터 (생성기가 먼저 돌아도
## 다음 물결 알림이 새지 않게 상태를 기다리지 않고 바로 본다).
func holding() -> bool:
	return plan.active() and (state != State.FIGHT or _zone_cleared())


func _zone_cleared() -> bool:
	var sp: EnemySpawner = main.spawner
	var w := sp.waves if sp else null
	return w != null and w.index >= 0 and (w.phase == WaveRunner.Phase.GAP or w.phase == WaveRunner.Phase.BOSS_WAIT) 		and plan.ends_zone(w.index)


func _physics_process(_delta: float) -> void:
	var st: StageTheme = main.run_config.stage if main.run_config else null
	if st != _stage:
		_reset(st)
	if not plan.active():
		return
	if _wants_hop and not (_hop_allowed(_player()) and _hop_zone == plan.current):  # 기다리는 사이 무효가 되면 바로 버린다
		_wants_hop = false
	var sp: EnemySpawner = main.spawner
	var w := sp.waves if sp else null
	if state == State.FIGHT and w and w.index >= 0 and (w.phase == WaveRunner.Phase.GAP or w.phase == WaveRunner.Phase.BOSS_WAIT) \
			and plan.ends_zone(w.index):
		state = State.AWAIT
	var p := _player()
	var show: bool = state == State.AWAIT and p != null and not main.is_choosing() and main.state.is_playing()
	view.show_arrow(show, p.global_position if p else Vector2.ZERO, _exit_dir(p.global_position) if p else Vector2.UP,
		plan.prompt(), feel, plan.nearest_exit(p.global_position) if p else Vector2.INF)


## 영웅에서 넘어갈 쪽 (가까운 난간 자리, 없으면 구역 exit_dir).
func _exit_dir(from: Vector2) -> Vector2:
	var e := plan.nearest_exit(from)
	if e == Vector2.INF or from.distance_squared_to(e) < 1.0:
		return plan.zone().exit_dir.normalized() if plan.zone() else Vector2.UP
	return (e - from).normalized()


func _reset(st: StageTheme) -> void:
	_stage = st
	preload_tex.clear()
	var list: Array[ZoneData] = st.zones if st else []
	plan = ZonePlan.new(list)
	feel = st.zone_hop if st and st.zone_hop else default_feel()
	state = State.FIGHT
	_wants_hop = false
	if main and main.get("spawner"):
		main.spawner.ice = null  # 앞 전장의 얼음이 남지 않게 (구역 없는 전장)
	if plan.active():
		_apply(plan.zone(), false)
		preload_tex.request(ZoneLook.path_of(plan.next_zone(), _stage))  # 다음 배 그림은 뒤에서 (넘길 때 멈칫 없게)


## 내닫기마다 (이어 내닫기 포함) 새로 정한다: 마지막 내닫기가 난간 쪽일 때만 건너뛴다 (난간 쪽 → 반대쪽으로 이으면 버림, Codex 50f41b3f).
func _on_dash_started(dir: Vector2) -> void:
	var p := _player()
	_wants_hop = _hop_allowed(p) and plan.is_hop_dash(p.global_position, dir, feel.dash_angle)  # 난간 자리 가까이서 그쪽으로 (ZonePlan)
	_hop_zone = plan.current  # 내닫기가 끝나면 뛰어오른다 (내닫기 자세·거리는 그대로)


## 건너뛸 수 있는 때: 기다리는 중·살아 있는 영웅·판이 도는 중·강화 고르기 아님·다음 구역 있음.
func _hop_allowed(p: Player) -> bool:
	return state == State.AWAIT and p != null and not p.is_dead() and not main.is_choosing() and main.state.is_playing() 		and plan.zone() != null and plan.next_zone() != null


func _on_dash_ended() -> void:
	if _wants_hop and state == State.AWAIT:
		_try_hop.call_deferred()  # 이어 내닫기면 이 신호 바로 뒤 둘째 내닫기가 시작된다: 그 뒤에 본다


## 걸어 둔 건너뛰기: 아직 내닫는 중(이어 내닫기)이면 진짜 마지막 dash_ended까지 들고 있는다
## (내닫는 중에 뛰면 착지 뒤 남은 내닫기가 새 배에서 이어진다, Codex 0.4.3 지적).
func _try_hop() -> void:
	var p := _player()
	var ok := _wants_hop and _hop_allowed(p) and _hop_zone == plan.current  # 쓰러짐·판 끝·구역 바뀜이면 낡은 뜻
	if ok and p.is_dashing():
		return
	_wants_hop = false
	if ok:
		_hop()


func _hop() -> void:
	var p := _player()
	var nxt := plan.next_zone()
	if p == null or nxt == null:
		return
	state = State.HOP
	view.show_arrow(false, Vector2.ZERO, Vector2.UP, "", feel)
	var exit := _exit_dir(p.global_position)
	view.cover_dir = exit
	var rail := plan.nearest_exit(p.global_position)  # 난간을 넘어 바다 위로: 난간 자리를 지나 exit 쪽으로
	p.grant_invulnerability(feel.approach_max + feel.rise_time + feel.cover_time + feel.land_time + 0.6)
	var cam0 := p.get_node_or_null("Camera2D") as Camera2D
	_cam_smooth = cam0.position_smoothing_enabled if cam0 else true
	p.set_physics_process(false)
	p.halt()
	var caster := main.get_node_or_null("Player/SkillCaster") as SkillCaster
	if caster:
		caster.cancel_runs()  # 남은 유성 등이 새 구역에서 늦게 치지 않게
		caster.dash_auto.walk.reset()  # 걸음 기운·꼬리도 새 구역으로 안 가져간다
	get_tree().call_group(AllyHero.GROUP, &"hold_for_hop", true)  # 같이 싸우는 동료의 기술도 같은 때
	var tc := main.get_node_or_null("TouchController") as TouchController
	if tc:  # 넘는 동안 TouchController가 꺼져 손 떼기를 못 받으니, 뛰기 전에 진행 중인 터치를 모두 잊는다:
		# 넘는 중 손을 떼면 착지 뒤에도 손가락이 눌린 채로 남아 영웅이 혼자 걸었다 (시험판 10). 기다리던 취소 발동도 버린다 (Codex 541a9e29).
		tc.cancel_all()
	_freeze_input(true)
	get_tree().call_group(PlayerGroundFx.GROUP, &"hop_off")
	var art := p.get_node_or_null("PlayerView") as Node2D
	var pv := art as PlayerView
	if pv and pv.has_anim(String(feel.leap_anim)):  # 달려 멀리뛰기 (넘어가는 내내, 내려앉으면 on_land)
		pv.play_oneshot(String(feel.leap_anim), feel.approach_max + feel.rise_time + feel.cover_time + feel.land_time, feel.leap_from, feel.leap_speed)
	var start := p.global_position
	var from := rail if rail != Vector2.INF else start  # 표시된 난간 자리에서 뛴다
	var to := from + exit * feel.rise_dist
	var run := minf(start.distance_to(from) / maxf(feel.approach_speed, 1.0), feel.approach_max)
	_fx = ZoneHopFx.new(feel.fx)
	var last := [0.0]
	if _tween:
		_tween.kill()
	_tween = create_tween()
	if run > 0.01:  # 난간 자리로 달려간다 (도움닫기)
		_tween.tween_method(func(t: float) -> void: p.global_position = start.lerp(from, t), 0.0, 1.0, run)
	_tween.tween_callback(func() -> void:
		_fx.takeoff(from, exit)  # 난간에서 발 구를 때: 갑판 먼지·먹 튐·발 구름·바람 소리 (ZoneHopFxData)
		_smash_gate(from, exit)
		_fx.break_beat(from, exit, get_tree()))  # 부수는 한 박자: 큰 정지·떨림·소리 (ZoneHopFxData.break_*)
	_tween.tween_method(func(t: float) -> void:
		p.global_position = from.lerp(to, t)
		if art:
			art.position.y = -sin(t * PI * 0.5) * feel.rise_height
		_fx.air(t, (t - last[0]) * feel.rise_time, p.global_position, p.global_position + (art.position if art else Vector2.ZERO), exit)
		last[0] = t
		view.cover = clampf((t - feel.cover_from) / maxf(1.0 - feel.cover_from, 0.01), 0.0, 1.0), 0.0, 1.0, feel.rise_time)
	_tween.tween_callback(func() -> void: _enter(p, exit))
	_tween.tween_interval(feel.cover_time)
	_tween.tween_method(func(t: float) -> void:
		var land := plan.zone().entry
		p.global_position = land - exit * feel.land_dist * (1.0 - t)
		if art:
			art.position.y = -cos(t * PI * 0.5) * feel.land_height
		view.cover = clampf(1.0 - t / maxf(feel.uncover_by, 0.01), 0.0, 1.0), 0.0, 1.0, feel.land_time)
	_tween.tween_callback(func() -> void:
		_fx.land(p.global_position, exit, get_tree())  # 큰 먹 번짐·나무 조각·흔들림·멈춤·진동·착지음과 북
		_landed(p, art))


## 뛰어오르는 순간 가까운 문을 부순다 (ZoneGate, 없으면 아무 일 없음). 도움닫기가 있든 없든 (난간 자리에 서서 뛰어도) 부른다.
func _smash_gate(at: Vector2, dir: Vector2) -> void:
	if is_instance_valid(gate):
		gate.smash(at, dir)


## 먹이 다 덮인 사이: 구역을 바꾸고 영웅을 내려앉을 자리 뒤 하늘로.
func _enter(p: Player, exit: Vector2) -> void:
	var z := plan.advance()
	if z == null:
		return
	_apply(z, true)
	preload_tex.request(ZoneLook.path_of(plan.next_zone(), _stage))
	ImpactFx.clear_flash(Feedback.instance)  # 걷히던 번짐이 새 구역 첫 장면에 남지 않게
	ZoneHopFx.clear_zoom(Feedback.instance)  # 남은 줌 없이 새 구역으로
	p.global_position = z.entry - exit * feel.land_dist
	for c in p.get_tree().get_nodes_in_group(CritterSkill.GROUP):  # 사임당 풀벌레는 영웅을 따라 넘어온다
		if c is Node2D:
			(c as Node2D).global_position = z.entry + Vector2(FightRng.range_f(-60, 60), FightRng.range_f(-40, 40))
	var cam := p.get_node_or_null("Camera2D") as Camera2D
	if cam:
		cam.position_smoothing_enabled = false  # 내려오는 동안 화면이 영웅에 붙어 있게 (착지 뒤 따라잡느라 미끄러져 보이지 않게)
		cam.reset_smoothing()
	view.title(z.title, feel.title_time)
	entered.emit(z)


func _landed(p: Player, art: Node2D) -> void:
	if art:
		art.position.y = 0.0
	p.halt()  # 내닫기 끝 미끄러짐이 건너뛰는 동안 남아 착지 뒤 끌고 가던 것
	var cam := p.get_node_or_null("Camera2D") as Camera2D
	if cam:
		cam.reset_smoothing()
		cam.position_smoothing_enabled = _cam_smooth
	p.set_physics_process(true)
	_freeze_input(false)
	get_tree().call_group(AllyHero.GROUP, &"hold_for_hop", false)
	var pv := art as PlayerView
	if pv:
		pv.on_land()
	view.cover = 0.0
	state = State.FIGHT
	hopped.emit(plan.current)


## 대장 바로 (시험판, BossRush): 넘기 연출 없이 마지막 구역(우두머리 구역)에 바로 선다.
## 이 전장으로 아직 안 세웠을 때만 _reset (이미 세웠으면 구역 상태를 두 번 만들지 않는다).
func jump_last() -> void:
	var st: StageTheme = main.run_config.stage if main.run_config else null
	if st != _stage:
		_reset(st)
	if not plan.active():
		return
	plan.current = plan.zones.size() - 1
	_apply(plan.zone(), true)
	var p := _player()
	if p:
		p.global_position = plan.zone().entry


## 구역 입히기: 배경 색, 걸을 수 있는 곳, (넘어올 때) 남은 탄 지우기.
func _apply(z: ZoneData, clear_shots: bool) -> void:
	var arena := main.get_node_or_null("Arena") as Arena
	ZoneLook.apply(arena, z, _stage, preload_tex)  # 구역 배 그림·소품·막는 것·빛 (배 그림은 미리 읽은 것)
	if arena and arena.map:
		_wash_layer(arena).show_wash(z.wash, arena.map.drawn_rect())
	if arena and arena.vignette and _stage:  # 가장자리 먹 (구역마다 짙어지는 초충도 먹 번짐)
		arena.vignette.set_shape(z.vignette_bleed if z.vignette_bleed >= 0.0 else _stage.vignette_bleed,
			z.vignette_reach if z.vignette_reach >= 0.0 else _stage.vignette_reach)
		arena.vignette.set_strength(z.vignette if z.vignette >= 0.0 else _stage.vignette)
	if arena:  # 넘는 자리 문 (ZoneHopFeel.gate): 문이 있는 전장만 층을 만든다 (없으면 있던 층만 비움)
		gate = ZoneGate.layer(arena) if feel and feel.gate else arena.get_node_or_null(ZoneGate.NAME) as ZoneGate
		if gate:
			gate.show_for(z, feel.gate if feel else null, plan.next_zone() != null)
	var area: PackedVector2Array = z.walk_area if z.walk_area.size() >= 3 else (_stage.walk_area if _stage else PackedVector2Array())
	var p := _player()
	if p:
		p.walk_area = area
	if main.get("breakables"):  # 깨는 물건·탕약: 새 구역 걸을 수 있는 곳 안으로 (시험판 13 초충도 2구역)
		(MetaRef.valid(main.breakables) as BreakableField).refit()
	if main.spawner:
		main.spawner.zone_gen += 1  # 넘기기 전 구역의 대기 부르기는 버린다 (BossCalls)
		main.spawner.walk_area = area
		main.spawner.pockets.prepare_soon()  # 새 구역 주머니 지도를 가림 동안 일꾼 스레드에서 (첫 등장 틀에 만들면 끊김)
		main.spawner.boss_point = z.boss_at if z.has_boss_at else Vector2.INF  # 우두머리 자리 (한산 대장선 누각 계단 위)
		main.spawner.ice = z.ice  # 얼음 바닥 (요동 구역 1): 적만 미끄러짐
	if clear_shots:
		for n in main.find_children("*", "Node2D", true, false):  # 날아가던 탄: 영웅 Projectile(Area2D)·적 EnemyArrow(Node2D, 일제 사격 포함)
			if n is Projectile or n is EnemyArrow or n is GroundPatch or n is TideLinger:  # 남은 바닥(느려짐·독)도 옛 구역 것 (12-24)
				n.queue_free()
			elif n is BossMark:  # 늦게 터질 우두머리 표시(빠질 길 막기 띠 등): 옛 구역 자리에 남지 않게 (Codex 9bacc8ea)
				(n as BossMark).struck = true
				n.queue_free()
	# 무대 장치를 이 구역 것으로 새로 (ZoneData.hazards, 비면 무대 것): 예고 중이던 포격선이 새 구역에서 터지지 않게,
	# 첫 구역도 — ZoneLook이 막는 것을 다시 지어 엄폐 기둥이 더한 원이 지워지므로 장치를 다시 세워 원을 되살린다.
	if arena and arena.hazards and _stage:
		arena.hazards.zone = plan.current
		arena.hazards.setup(z.hazards_in(_stage))


## 배경 지도 바로 위 색 덮개 (지도 셰이더가 modulate를 쓰지 않아 따로 그린다): 소품·빛·적 아래.
func _wash_layer(arena: Arena) -> ZoneWash:
	var w := arena.get_node_or_null("ZoneWash") as ZoneWash
	if w == null:
		w = ZoneWash.new()
		w.name = "ZoneWash"
		arena.add_child(w)
		arena.move_child(w, arena.edge.get_index() + 1 if arena.edge else arena.map.get_index() + 1)
	return w


func _freeze_input(on: bool) -> void:
	if not on:
		for n in _frozen.keys():  # 열쇠 노드가 지워졌으면 사전을 바로 돌면 끝없이 돈다 — 목록을 떠서, 형 없이 (12-23)
			if is_instance_valid(n):
				n.process_mode = _frozen[n]
		_frozen.clear()
		return
	var list: Array = [main.get_node_or_null("TouchController"), main.get_node_or_null("Player/SkillCaster")]
	if main.hud:
		list.append_array(main.hud.find_children("*", "Control", true, false).filter(func(n: Node) -> bool: return n is HomeSummonButton))
	for n in list:
		if n:
			_frozen[n] = n.process_mode
			n.process_mode = Node.PROCESS_MODE_DISABLED


func _player() -> Player:
	return MetaRef.valid(main.get("player") if main else null) as Player


## 처음 쓸 때 읽는다 (preload면 자료 → 그 스크립트 → … → 여기로 도는 읽기 고리: 편집기 가져오기 오류 133줄, 12-24. tools/ci/preload_cycles.py)
static var _feel_kept: ZoneHopFeel


static func default_feel() -> ZoneHopFeel:
	if _feel_kept == null:
		_feel_kept = load(DEFAULT_FEEL_PATH)
	return _feel_kept
