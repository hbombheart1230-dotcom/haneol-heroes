class_name SimWorld
extends RefCounted
## BossSim 손으로 굴리는 세계 한 틱 (BossSim에서 나눔, 동작 같음): 기술 박자 타격·소환물, 영웅 탄, 적·예고·화살과 접촉 피해.
## BossSim._tick_rakes·_tick_shots·_tick_world가 한 줄로 부른다.

## 견주기용 (시뮬 점검 2026-12-02): HH_SIM_OLD=1이면 점검 전 시뮬 그대로 (장판 안 돎·지운 노드 남음·트윈 안 돎·접촉 거리 body_radius×size_mult).
static var OLD: bool = OS.get_environment("HH_SIM_OLD") == "1"


## 기술 박자 타격 한 틱 (WaveRake): 손으로 굴리는 동안 물리 틱이 돌지 않아, 예전엔 첫 타 뒤 타들이 시뮬에서 빠졌다.
static func tick_rakes(s: BossSim) -> void:
	for c in s.suite.get_children():
		if c is WaveRake and not c.is_queued_for_deletion():
			c.set_physics_process(false)
			(c as WaveRake)._physics_process(BossSim.DT)
		elif BossSim.TICK_SUMMONS and (c is SummonCritter or c is OrbitGlyphs or c is DamageZone or c is PlumTree) and not c.is_queued_for_deletion():
			c.set_physics_process(false)  # 내 편 소환물·장판 (사임당 풀벌레, 세종 정음진 글자 고리, 먹 웅덩이)
			c._physics_process(BossSim.DT)
			if c.is_queued_for_deletion():
				c.free()


## 영웅 탄 한 틱: 움직이고, 적 피격 원(BossSim.HURT_R)에 닿으면 HitBox2D가 하듯 피해를 준다 (손으로 굴리면 영역 겹침이 갱신되지 않음).
static func tick_shots(s: BossSim, list: Array) -> void:
	for c in s.suite.get_children():
		if not (c is Projectile) or c.is_queued_for_deletion():
			continue
		var pr := c as Projectile
		pr._physics_process(BossSim.DT)
		if pr.is_queued_for_deletion() or pr.ignore_collisions:
			continue
		var seen: Dictionary = s._proj_hits.get_or_add(pr.get_instance_id(), {})
		for e in list:
			if is_instance_valid(e) and not seen.has(e) and not e.health.is_dead() \
					and pr.hit_reach(e.global_position) <= BossSim.HURT_R:  # 판정 원·캡슐 (Projectile.hit_reach)
				seen[e] = true
				pr._on_area_entered(e.get_node("HurtBox2D"))
				if pr.ignore_collisions:
					break


## 적·예고·화살 한 틱. 받은 피해를 공격 종류별로 센다.
static func tick_world(s: BossSim, list: Array, res: Dictionary) -> void:
	var player := s.player
	for d in s.suite.get_tree().get_nodes_in_group(TickDelay.GROUP):  # '몇 초 뒤 한 번' (순신 겹물결·만주 벽꽝 묶음 — 게임은 물리 틱, sim_parity #2·#5)
		if is_instance_valid(d) and not d.is_queued_for_deletion():
			(d as TickDelay).tick(BossSim.DT)
	for c in s.spawner.get_children():
		if c.is_queued_for_deletion():  # 손으로 굴리는 동안은 프레임이 끝나지 않아 지운 노드가 남아 있다
			continue
		var before := player.health.current
		var key := ""
		if c is Enemy and is_instance_valid(c) and c.has_meta(EnemyDeathPose.META) and not (c as Enemy).health.is_dead():  # 떠나는 기마 (EnemyRetreat.ride_off): 싸우지 않고 물러나기만
			(MetaRef.live(c, EnemyDeathPose.META) as EnemyRetreat)._process(BossSim.DT)
		elif c is Enemy and is_instance_valid(c) and not (c as Enemy).health.is_dead():
			var e := c as Enemy
			var kind: int = e.attack.data.kind if e.attack else -1
			e._physics_process(BossSim.DT)
			var dv := e.get_node_or_null("DrumVolley") as DrumVolley  # 북잡이의 북 (손으로 굴리는 동안 자식 틱이 안 돈다 — 어려움 성질 박자도)
			if dv:
				dv.tick(BossSim.DT)
			key = ("boss_" if e == s.boss else "minion_") + str(kind)
		elif c is EnemyFling or c is SpawnWarning or c is SpawnEntry.RiseDelay or c is BossStaging or c is BossMark or c is Lifetime or (c is GroundPatch and not OLD) or c is TideLinger:  # 함께 터질 표시·세운 것 수명·바닥 장판(느려짐)도 판 틱으로
			c._physics_process(BossSim.DT)
		elif c is EnemyArrow:
			if (c as EnemyArrow).step(BossSim.DT):
				c.free()
			key = "arrow"
		elif c is ArrowDeflect:  # 튕겨낸 탄도 판 틱으로 (손으로 굴리는 시뮬엔 물리 틱이 없다, 검토)
			if (c as ArrowDeflect).step(BossSim.DT):
				c.free()
		if player.health.current < before:
			res["by"][key] = int(res["by"].get(key, 0)) + before - player.health.current
			if res.has("hits"):  # 패턴 보고용 (물결 시뮬 결과에는 없다)
				res["hits"][key] = int(res["hits"].get(key, 0)) + 1
	# 접촉 피해 (시뮬레이션 영웅에는 감지 영역이 없어 손으로 잰다)
	var touch := 0
	for e in (list if s.contact else []):
		if is_instance_valid(e) and not e.health.is_dead() \
				and e.global_position.distance_to(player.global_position) <= BossSim.SENSOR + body_r(e):
			touch = maxi(touch, ContactRule.damage(e))  # 게임과 같은 접촉 규칙 (대장은 공격 중에만)
	if s.dash_frame and not OLD:
		touch = 0  # 게임: 내닫는 틀은 마지막 틀까지 접촉 0 (영웅 틱 뒤에 재서 마지막 틀을 놓쳤다, sim_parity #7)
	var hp := player.health.current
	player.apply_contact_damage(0.0, touch)
	if player.health.current < hp:
		res["by"]["contact"] = int(res["by"].get("contact", 0)) + hp - player.health.current


## 게임의 접촉 감지: 영웅 ContactSensor(30) 원이 적 몸 충돌 원(enemy.tscn CollisionShape2D, 늘 16 — 크기 배율은 그림만 키운다)과 겹침.
## 시뮬 점검 2026-12-02: 전엔 body_radius × size_mult (대장 38 → 접촉 68px, 게임 46px)라 시뮬이 더 많이 맞았다.
static var body_shake := 0.0  ## 관문만 (BotBlind size): 봇이 판단하는 동안 충돌체 크기의 답에 더한다. 충돌체는 안 건드린다


static func body_r(e: Enemy) -> float:
	return _body_r(e) + body_shake


static func _body_r(e: Enemy) -> float:
	if OLD:
		return e.body_radius * e.size_mult
	var cs := e.get_node_or_null("CollisionShape2D") as CollisionShape2D
	var c := cs.shape as CircleShape2D if cs else null
	return c.radius * absf(cs.global_scale.x) if c else e.body_radius * e.size_mult


## 게임 main.tscn의 Player/Camera2D 흉내 (시뮬 점검 2026-12-02): 게임은 카메라로 '화면 안'을 판단한다 — 우두머리·중간은 화면 밖에서
## 공격을 시작 못 함 (BossStaging.on_screen), 물결 등장 자리를 세로 화면에 맞춤 (SpawnPlace.fit_view), 탄이 화면 끝까지 (ScreenCull).
## 카메라가 없던 시뮬은 이 셋이 모두 꺼져 있었다. 부드러움은 끔 (틱마다 딱 붙음), 기본 확대는 무대 값 1.09.
const CAM_ZOOM := 1.09


## 화면 모양: 세로 폰(창 720×1280 = 보이는 세계 330×587)이 기본 — 메인 2026-12-02: 세로에서 시뮬과 진짜 게임이 같고, headless 기본
## 정사각(587×587)이면 게임이 더 쉬워진다 (sim_audit.md 3-5). HH_SIM_SQUARE=1이면 정사각 그대로.
## 판 프레임 전에 부른다 (BossSim.setup의 물리 프레임 await 앞 — 같은 프레임에서 바꾸면 창 크기가 늦게 먹을 수 있다, 점검 세션).
static func use_screen(tree: SceneTree) -> void:
	if tree and OS.get_environment("HH_SIM_SQUARE") != "1":
		if _screen_before == Vector2i.ZERO:
			_screen_before = tree.root.size
		tree.root.size = Vector2i(720, 1280)


## 판 정리 (BossSim.free_all): 바꾼 창 크기를 되돌린다 — 같은 gdUnit 프로세스의 뒤 스위트로 세로 화면이 새지 않게 (독립 검토 be41498c).
static func restore_screen(tree: SceneTree) -> void:
	if tree and _screen_before != Vector2i.ZERO:
		tree.root.size = _screen_before
	_screen_before = Vector2i.ZERO


## use_screen 전 창 크기 (ZERO = 바꾼 적 없음).
static var _screen_before := Vector2i.ZERO


static func attach_camera(p: Player) -> void:
	if OLD or p == null:
		return
	var cam := Camera2D.new()
	cam.name = "Camera2D"
	cam.zoom = Vector2.ONE * CAM_ZOOM
	p.add_child(cam)
	cam.make_current()
	cam.force_update_scroll()


## 무대 확대와 지도 끝 (게임 Arena.clamp_camera: 지도 그림이 있으면 그 사각형, 시뮬은 background_rect).
static func frame_camera(p: Player, st: StageTheme) -> void:
	var cam := p.get_node_or_null("Camera2D") as Camera2D if p else null
	if cam == null or st == null:
		return
	cam.zoom = Vector2.ONE * (st.camera_zoom if st.camera_zoom > 0.0 else CAM_ZOOM)
	if st.background_rect.has_area():
		var r := CameraBounds.limits(st.background_rect, st, cam.zoom.y, Feedback.feel_data())  # 게임과 같은 HUD 여백
		cam.limit_left = int(r.position.x)
		cam.limit_top = int(r.position.y)
		cam.limit_right = int(r.end.x)
		cam.limit_bottom = int(r.end.y)
	cam.force_update_scroll()


## 프레임 끝 흉내 (시뮬 점검 2026-12-02, 판 루프가 틱 맨 끝에 부른다 — 틱 중간이면 그 틱의 적 목록에 지운 노드가 남는다): 손으로 굴리는 판은 프레임이 끝나지 않아 queue_free된 적·벽·장판이 남아 있었다
## (자동 공격이 유령을 겨눔, 세울 수 상한에 유령이 셈, 시체 몸이 다른 적을 막음). 게임처럼 틱 끝에 지운다. 트윈(돌진 내딛기 0.15초 등)도
## 프레임 끝에 한 걸음 — 예전엔 돌지 않아 돌진하는 적이 제자리에서 '돌진 중'으로 남았다.
static func flush(s: BossSim) -> void:
	if OLD or not is_instance_valid(s.spawner):
		return
	var cam := s.player.get_node_or_null("Camera2D") as Camera2D if is_instance_valid(s.player) else null
	if cam:
		cam.force_update_scroll()  # 한 프레임 안이라 카메라가 스스로 안 따라온다 (다음 틱의 화면)
	for c in s.spawner.get_children():
		if c.is_queued_for_deletion():
			c.free()
	for tw in s.suite.get_tree().get_processed_tweens():
		if tw.is_valid() and tw.is_running():
			tw.custom_step(BossSim.DT)
