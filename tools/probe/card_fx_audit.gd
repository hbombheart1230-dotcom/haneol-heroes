extends "res://tools/shots/skill_gif.gd"
## 패 그림 감사 (12-18 메인 '패를 먹고 늘어나는 효과 정리'): 한 영웅의 네 칸마다 단계 0·9, 그 칸 패 하나씩(최대 겹),
## 갈래 변형·큰 변형, 갈래 규칙을 차례로 켜고 같은 장면에서 한 번 써서 — 새로 생긴 그림 노드(종류·수)·화면 덮음(쓰기 직전 화면과 다른
## 픽셀 %, 화면 고정·흔들림 끔)·덮음 합(%·초)·마지막 그림이 사라진 시각·그리기 호출을 AUD 줄로 낸다.
## godot --path . --resolution 720x1280 -s res://tools/probe/card_fx_audit.gd -- <영웅 id> tap 0 2.5 <아무 폴더> 1.0

const SLOTS := {&"tap": SkillCaster.Slot.TAP, &"dash": SkillCaster.Slot.DASH, &"charge": SkillCaster.Slot.CHARGE,
	&"counter": SkillCaster.Slot.COUNTER}

var _base: Image
var _born := {}
var _alive := 0
var _last_gone := 0.0
var _t := 0.0
var _cam: Camera2D


func _shoot(_slot: SkillCaster.Slot, _out: String, seconds: float, _scale: float) -> void:
	_cam = Feedback.instance.camera
	Feedback.instance.camera = Camera2D.new()  # 흔들림·밀침은 가짜 화면에
	node_added.connect(_on_added)
	var pool := player.hero.upgrade_pool
	var cards: Array[UpgradeDef] = []
	for u in pool.upgrades:
		if u:
			cards.append(u)
	for br in pool.branches:
		if br.reward:
			cards.append(br.reward)
	if player.hero.major_pool:
		cards.append_array(player.hero.major_pool.upgrades)
	await _one(SkillCaster.Slot.TAP, "warmup", 0, [], 0, seconds, 1, true)
	var only := OS.get_environment("HH_AUD_SLOTS")  # 예: tap-counter (비우면 넷 다)
	for sname in SLOTS:
		if only != "" and not (String(sname) in only.split("-")):
			continue
		var slot: int = SLOTS[sname]
		for lv in [0, 3, 9]:
			await _one(slot, "L%d" % lv, lv, [], 0, seconds)
		for c in cards:
			if c.mods.size() > 0 and c.mods[0].target == sname:  # 판 안처럼: 그 칸 패 최대 겹 + 모습 단계 3 (패 셋쯤 먹은 판)
				await _one(slot, String(c.id), 3, [c], c.max_stacks, seconds)
	for br in pool.branches:
		if br.rule and only == "":
			var stacks := {}
			for u in pool.upgrades:
				if u and u.branch == br.id and u != br.reward:
					stacks[u.id] = 1
			BranchRules.refresh(pool, stacks)
			await _one(SkillCaster.Slot.TAP, "rule:" + String(br.rule.id), 3, [], 0, seconds, 4)
			BranchRules.refresh(pool, {})
	print("AUDDONE")


## 한 판: 패를 n겹 켜고 (되돌릴 값 적어 둠), 같은 장면으로 되돌린 뒤 한 번 써서 잰다. casts = 여러 번 (규칙은 쌓여야 보임).
func _one(slot: int, tag: String, lv: int, cs: Array, n: int, seconds: float, casts: int = 1, quiet: bool = false) -> void:
	var undo: Array = []
	var def := caster.def_of(slot)
	var lv0 := def.vfx_level
	for c: UpgradeDef in cs:
		for m in c.mods:
			var d: Object = caster.def_of(SLOTS[m.target]) if SLOTS.has(m.target) else null
			if d == null:
				continue
			undo.append([d, m.property, d.get(m.property)])
			for k in maxi(n, 1):
				d.set(m.property, m.apply_to(d.get(m.property)))
	def.vfx_level = lv
	await _reset_scene(slot)
	for e in spawner.get_children():  # 적은 숨김 (맞음·날아감 빼고 그림만 덮음으로)
		if e is Enemy:
			(e as Enemy).visible = false
	_cam.top_level = true
	_cam.position_smoothing_enabled = false
	_cam.global_position = player.global_position
	_cam.offset = Vector2.ZERO
	GameTime.set_base(1.0)
	for i in 6:
		await RenderingServer.frame_post_draw
	_base = root.get_texture().get_image()
	_born.clear()
	_alive = 0
	_last_gone = 0.0
	_t = 0.0
	var peak := 0.0
	var area := 0.0
	var big := 0.0
	var dsum := 0.0
	var dmax := 0
	var nf := 0
	var t_prev := Time.get_ticks_usec()
	var gap := seconds / casts
	var next := 0.0
	var done := 0
	while _t < seconds:
		if done < casts and _t >= next:
			caster.reset_cooldown(slot)
			if slot == SkillCaster.Slot.TAP:
				caster.finisher_bite = FinisherBite.for_hero(player.hero)
				FinisherBite.on_cast(player, caster.finisher_bite, caster.hit_stop_enabled)
				caster.cast(slot, 1.0)
				caster.finisher_bite = null
			else:
				caster.cast(slot, 1.0)
			done += 1
			next += gap
		await RenderingServer.frame_post_draw
		var u := Time.get_ticks_usec()
		var dt := (u - t_prev) / 1_000_000.0 * Engine.time_scale
		t_prev = u
		_t += dt
		var cov := _cover(root.get_texture().get_image())
		peak = maxf(peak, cov)
		area += cov * dt
		if cov > 15.0:
			big += dt
		var dc := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		dsum += dc
		dmax = maxi(dmax, dc)
		nf += 1
	if quiet:
		for x in undo:
			(x[0] as Object).set(x[1], x[2])
		def.vfx_level = lv0
		_cam.top_level = false
		return
	var kinds: PackedStringArray = []
	var tot := 0
	for k in _born:
		kinds.append("%s×%d" % [k, _born[k]])
		tot += int(_born[k])
	print("AUD %s %s %s vl %d lvl %d stacks %d | fx %d | peak %.1f%% | cover_s %.1f | big_s %.2f | last_gone %.2f | draws %.0f/%d | %s" % [
		player.hero.id, SLOTS.find_key(slot), tag, def.vfx_level, lv, n, tot, peak, area, big, _last_gone,
		dsum / maxf(nf, 1), dmax, " ".join(kinds)])
	for x in undo:
		(x[0] as Object).set(x[1], x[2])
	def.vfx_level = lv0
	_cam.top_level = false


func _on_added(nd: Node) -> void:
	if nd is Enemy or nd.get_parent() is Enemy or _base == null:
		return
	var s: Script = nd.get_script()
	if s == null:
		return
	var nm: String = s.get_global_name()
	if nm == "":
		nm = s.resource_path.get_file().get_basename()
	if nm in ["TickDelay", "HealthBar", "DamageNumber"] or nm.begins_with("Enemy"):
		return
	var vd: Variant = nd.get("data")
	if vd is Resource and (vd as Resource).resource_path != "":
		nm += "(" + (vd as Resource).resource_path.get_file().get_basename() + ")"
	_born[nm] = int(_born.get(nm, 0)) + 1
	_alive += 1
	nd.tree_exiting.connect(func() -> void:
		_alive -= 1
		_last_gone = maxf(_last_gone, _t))


## 쓰기 직전 화면과 RGB 차이가 큰 픽셀 비율 (%; 8px 격자).
func _cover(img: Image) -> float:
	var hit := 0
	var tot := 0
	for y in range(0, mini(img.get_height(), _base.get_height()), 8):
		for x in range(0, mini(img.get_width(), _base.get_width()), 8):
			var a := img.get_pixel(x, y)
			var b := _base.get_pixel(x, y)
			tot += 1
			if absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) > 0.25:
				hit += 1
	return 100.0 * hit / maxf(tot, 1)
