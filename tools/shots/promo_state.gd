extends RefCounted
## 광고·스토어 촬영의 '이 장면의 상태' (33, docs 없이 promo_shots.py 표가 정본): 찍기 시작하는 순간 패를 채우고, 정한 때에 기술·아군을 부른다.
## 모두 판에서 실제로 나올 수 있는 상태만: 패는 줄마다 그 난이도의 끝까지만, 변형은 두 줄이 다 찬 기술에만, 짝패는 두 기술이 다 끝났을 때만.
## env (capture.yml은 글자·숫자·. _ - 만 받는다):
##   HH_SHOT_BUILD=charge.3.3.sweep-tap.3.3.focus-pair_wave   기술.넓게.많이[.sweep|focus] 를 - 로 잇고, 한 낱말이면 짝패 id
##   HH_SHOT_CAST=charge   찍는 동안 이 기술을 저절로 (tap|dash|charge|counter), HH_SHOT_CAST_AT=0.6 (첫 때, 초), HH_SHOT_CAST_EVERY=0 (0 = 한 번)
##   HH_SHOT_THEN=charge   CAST가 나가고 HH_SHOT_THEN_GAP=1.0초 뒤 이 기술도 한 번 (두 기술이 이어지는 장면)
##   HH_SHOT_THICK=9       앞쪽(좌우 45도, HH_SHOT_REACH=300px)에 적이 이만큼 모인 쪽을 보고, 모일 때까지 2.5초 기다렸다 CAST
##   HH_SHOT_STAY=1.8      CAST가 나간 뒤 이 초 동안 봇이 손을 뗀다 (제자리에서 끝까지 휘두르는 기술: 칼바람은 떠나면 막타를 그림자가 침)
##   HH_SHOT_SOLO=1        CAST에 적은 기술만 나가게 (나머지는 식는 중으로 둠): 두 기술이 겹쳐 영웅을 가리지 않게
##   HH_SHOT_ALLY=0.5      찍기 시작하고 이 초에 아군 단추를 누른다
##   HH_SHOT_SUMMON=0.5    이 초에 함께 싸우기 단추를 누른다 (원정: 다른 영웅의 전장에서만 있다)

const SLOTS := {"tap": SkillCaster.Slot.TAP, "dash": SkillCaster.Slot.DASH, "charge": SkillCaster.Slot.CHARGE, "counter": SkillCaster.Slot.COUNTER}

var _cast := OS.get_environment("HH_SHOT_CAST")
var _next := _num("HH_SHOT_CAST_AT", 0.6)
var _every := _num("HH_SHOT_CAST_EVERY", 0.0)
var _ally := _num("HH_SHOT_ALLY", -1.0)
var _help := _num("HH_SHOT_SUMMON", -1.0)
var _then := OS.get_environment("HH_SHOT_THEN")
var _then_t := INF
var _thick := int(_num("HH_SHOT_THICK", 0.0))
var _reach := _num("HH_SHOT_REACH", 300.0)
var _solo := OS.get_environment("HH_SHOT_SOLO") == "1"
var _stay := _num("HH_SHOT_STAY", 0.0)
var stay_left := 0.0  ## 봇이 손을 떼고 있을 남은 초
var fired := false  # CAST가 한 번이라도 나갔나
var _aim_left := 0.0
var _t := 0.0


static func _num(name: String, def: float) -> float:
	var v := OS.get_environment(name)
	return float(v) if v != "" else def


## 찍기 시작하는 순간 한 번.
func begin(m: Node) -> void:
	var b := m.build as RunBuild
	for part in OS.get_environment("HH_SHOT_BUILD").split("-", false):
		var p := part.split(".")
		if p.size() == 1:
			_pair(b, StringName(part))
		else:
			_fill(b, p)
	if clean_on() and _cast != "":  # 광고: 정한 때에 바로 나가게 (앞에서 쓴 기술이 식는 중이면 몇 초 밀린다)
		(m.get_node("Player/SkillCaster") as SkillCaster)._cd[SLOTS[_cast]] = 0.0
	b.pending_forms.clear()  # 변형을 적지 않은 기술: 찍는 도중에 고르기 화면이 열리지 않게


func _fill(b: RunBuild, p: PackedStringArray) -> void:
	var slot := StringName(p[0])
	var sk := b.target_of(slot) as SkillDef
	if sk == null:
		push_error("[promo] 없는 기술 %s" % slot)
		return
	for row: StringName in [&"wide", &"many"]:
		var want := mini(int(p[1 if row == &"wide" else 2]) if p.size() > 2 else 0, SkillRows.full())
		for u in b.hero.upgrade_pool.upgrades:
			if u and u.row == row and u.weight > 0.0 and u.mods[0].target == slot:
				while SkillRows.count(sk, row) < want:
					b.apply(u)
				break
	if p.size() > 3 and SkillRows.done(sk) and not b.form_taken.has(slot):
		var two := FormSides.cards(b.hero, slot)
		if two.is_empty():
			push_error("[promo] 변형 없음 %s" % slot)
		else:
			b.apply(two[0] if p[3] == "sweep" else two[1])
	print("[promo] %s wide %d many %d form %s" % [slot, SkillRows.count(sk, &"wide"), SkillRows.count(sk, &"many"), str(b.form_taken.get(slot, ""))])


func _pair(b: RunBuild, id: StringName) -> void:
	for u in b.hero.major_pool.upgrades:
		if u and u.id == id and not u.pair.is_empty():
			if u.pair.all(func(s: StringName) -> bool: return SkillRows.done(b.target_of(s) as SkillDef)):
				b.apply(u)
				print("[promo] pair %s" % id)
			else:
				push_error("[promo] 짝패 %s: 두 기술이 아직 안 끝남" % id)
			return
	push_error("[promo] 없는 짝패 %s" % id)


## 찍는 동안 물리 틱마다.
func tick(m: Node, caster: SkillCaster, foes: Array, dt: float) -> void:
	_t += dt
	stay_left -= dt
	if _aim_left > 0.0:
		_aim_left -= dt
		if _aim_left <= 0.0:
			caster.aim.active = false
	if _ally >= 0.0 and _t >= _ally:
		var btn := m.find_children("*", "AllyCallButton", true, false)
		if not btn.is_empty() and (btn[0] as AllyCallButton).call_ally():
			print("[promo] ally at %.2f" % _t)
			_ally = -1.0
	if _help >= 0.0 and _t >= _help and m.hud and m.hud.summon_button:
		m.hud.summon_button.summon()
		print("[promo] summon at %.2f" % _t)
		_help = -1.0
	if _solo:
		for k: String in SLOTS:
			if k != _cast and k != _then:
				caster._cd[SLOTS[k]] = maxf(caster.cooldown_left(SLOTS[k]), 0.2)
	if _t >= _then_t:
		_then_t = INF
		_cast = _then
		_next = _t
		_every = 0.0
	if _cast == "" or _t < _next or not SLOTS.has(_cast):
		return
	var slot: SkillCaster.Slot = SLOTS[_cast]
	if not caster.is_ready(slot) or foes.is_empty():
		return
	var thick := _thickest(m.player, foes) if _thick > 0 else Vector2.ZERO
	if _thick > 0 and thick.length() < _thick and _t < _next + 2.5:
		return
	_face(m.player, caster, foes, thick.normalized())
	if slot == SkillCaster.Slot.COUNTER:
		caster.open_counter(1.0)  # 피한 뒤 열리는 틈과 같은 길
	caster.cast(slot, 1.0 if slot == SkillCaster.Slot.CHARGE else 0.0)
	fired = true
	stay_left = _stay
	print("[promo] cast %s at %.2f thick %.0f" % [_cast, _t, thick.length()])
	_next = _t + _every if _every > 0.0 else INF
	if _then != "" and _cast != _then:
		_next = INF
		_then_t = _t + _num("HH_SHOT_THEN_GAP", 1.0)


## 적이 가장 빽빽한 쪽 (방향 × 그쪽 적 수).
func _thickest(p: Player, foes: Array) -> Vector2:
	var best := Vector2.ZERO
	for i in 16:
		var dir := Vector2.from_angle(TAU * i / 16.0)
		var n := 0
		for e: Enemy in foes:
			var to := e.global_position - p.global_position
			if to.length() < _reach and absf(dir.angle_to(to)) < PI / 4.0:
				n += 1
		if n > best.length() + 0.5:
			best = dir * n
	return best


## 가까운 적 여섯의 가운데로 (떼에 맞게 나가야 장면이 된다). to가 있으면 그쪽으로.
func _face(p: Player, caster: SkillCaster, foes: Array, to := Vector2.ZERO) -> void:
	var near := foes.duplicate()
	near.sort_custom(func(a: Enemy, b: Enemy) -> bool:
		return a.global_position.distance_squared_to(p.global_position) < b.global_position.distance_squared_to(p.global_position))
	var mid := Vector2.ZERO
	var n := mini(near.size(), 6)
	for i in n:
		mid += (near[i] as Enemy).global_position / n
	var dir := to if to != Vector2.ZERO else (mid - p.global_position).normalized()
	if dir == Vector2.ZERO:
		return
	p.facing = dir
	caster.aim.active = true
	caster.aim.dir = dir
	_aim_left = 0.3


## 광고 촬영: HH_SHOT_CLEAN=1 = 화면 글씨·숫자·단추를 모두 끔 (HUD는 가려질 뿐 돈다), HH_SHOT_ZOOM=1.5 = 평소 카메라의 몇 배로 당김.
const HIDE := ["EnemyBars", "HeroHpBar"]


static func clean_on() -> bool:
	return OS.get_environment("HH_SHOT_CLEAN") == "1"


## 찍기 시작하는 순간 한 번.
static func clean(m: Node) -> void:
	if not clean_on():
		return
	var z := OS.get_environment("HH_SHOT_ZOOM")
	var cam := m.get_node("Player").get_node_or_null("Camera2D") as Camera2D
	if cam and z != "":
		cam.zoom *= float(z)
		cam.set_meta(&"base_zoom", cam.zoom)  # 마무리 줌이 여기로 돌아온다
	hush(m)
	var late := func() -> void:  # 그 칸에 막 생긴 글도 그려지기 전에
		if is_instance_valid(m) and m.is_inside_tree():
			hush(m)
	RenderingServer.frame_pre_draw.connect(late)
	# 풀지 않으면 꺼질 때 스크립트가 먼저 사라져 죽는다 (종료코드 134, 12-29 견줌)
	m.tree_exiting.connect(func() -> void: RenderingServer.frame_pre_draw.disconnect(late), CONNECT_ONE_SHOT)
	print("[promo] clean zoom %s" % (str(cam.zoom) if cam else "-"))


## 매 틱: 새로 생긴 글 층도 끈다 (어둠·비네트 층은 둔다).
static func hush(m: Node) -> void:
	if not clean_on():
		return
	(m.get_node("HUD") as CanvasLayer).visible = false
	FxLayer.numbers_hidden = true
	for l in m.get_node("Feedback").get_children():  # 승리 도장·붓글씨 층
		if l is CanvasLayer:
			(l as CanvasLayer).visible = false
	for e in m.spawner.get_children():
		var g := e.get_node_or_null("GuardIcon") as CanvasItem
		if g:
			g.self_modulate.a = 0.0
	for n: String in HIDE:
		var c := m.get_node_or_null(n) as CanvasItem
		if c:
			c.visible = false
	for l in m.find_children("*", "SkillCutin", true, false):
		(l as CanvasLayer).visible = false
	for k: String in ["BigBeatCueView", "AnswerMark", "HeroLineView", "HeroLineCutin"]:  # 필살 안내: 띠 글(판 밖 층에 걸린다)·답 표식
		for c in m.get_tree().root.find_children("*", k, true, false):
			c.set(&"visible", false)
	for c in m.find_children("*", "PilsalChainView", true, false):  # 사슬의 칠 자리 화살표
		(c as PilsalChainView)._top.visible = false
	for c in m.find_children("*", "PilsalBodyGold", true, false):  # 몸의 금빛 테: 원래 먹 테로
		c.call(&"_restore")
