extends SceneTree
## 기 모으기(4번) 칸·단계별 정확한 값 (메인 12-08 '모으는 초랑 스킬 단계별 데미지 정확하게'). 추정 없이:
## - 개수·범위는 기술 자신의 함수(bolt_count·star_count·hits_for·rake_count·radius_for…)와 성장 사본(SkillGrowthData.scaled_def)으로,
## - 한 대상 피해는 실제 main 장면에서 앞에 적 하나를 세우고 그 기술을 그대로 쏘아 Health 피해를 센다 (판정·사슬·여운 포함, 같은 입력 같은 값).
## 칸 = ChargeScaling.stage_of 경계 c = 1/3·2/3·1 (누른 초 = 문턱 hold_threshold + c × full_charge_time).
## 줄: [ccalc] <영웅> <표지> lv=<vfx_level> st=<기술 단계> c=<모음> sec=<누른 초> dmg1=<한 대상 피해> hits1=<한 대상 맞은 번> ...<기술별 값>
## godot --headless --fixed-fps 60 --path . -s res://tools/probe/charge_calc.gd   (HH_CC_HEROES=gwanggaeto_sejong 로 줄이기)

const STAGE := {"yi_sun_sin": &"hansan_1592", "gwanggaeto": &"manchuria_395", "sejong": &"gyeongbokgung_1433",
	"shin_saimdang": &"chochungdo"}
const LEVELS := [0, 1, 3, 6, 9]  # SkillGrowthData.stage_from → 기술 단계 0~4
const TARGET := "res://data/enemies/heavy.tres"
const AT := Vector2(0, -180)
const RUN_FRAMES := 300
## 패를 다 붙인 끝판 (data/upgrades/<영웅>.tres·_major.tres의 그 기술 패, max_stacks만큼): [속성, 0=더하기 1=곱하기, 값, 겹, 대상 kit?]
const CARDS := {
	"gwanggaeto": [["max_bolts", 0, 1.0, 3, false], ["crackle_hits", 0, 1.0, 3, false], ["full_charge_time", 1, 0.75, 3, true],
		["chain_count", 0, 2.0, 1, false]],
	"sejong": [["max_stars", 0, 1.0, 3, false], ["line_width", 1, 1.3, 3, false], ["full_charge_time", 1, 0.75, 3, true],
		["star_burst_radius", 0, 70.0, 1, false]],
	"shin_saimdang": [["max_radius", 1, 1.2, 2, false], ["max_hold", 0, 0.5, 2, false], ["squeeze_hits", 0, 1.0, 3, false],
		["damage_mult", 0, 1.0, 1, false]],
	"yi_sun_sin": [["max_scale", 1, 1.3, 3, false], ["full_charge_time", 1, 0.75, 3, true], ["extra_waves", 0, 2.0, 1, false]],
}

var main: Node
var player: Player
var caster: SkillCaster
var spawner: EnemySpawner
var _dmg := 0
var _n := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings.cfg"
	var env := OS.get_environment("HH_CC_HEROES")
	var heroes := PackedStringArray()
	for h in ["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"]:  # 이름에 _가 들어 있어 나누지 않고 포함으로
		if env == "" or env.contains(h):
			heroes.append(h)
	for hero in heroes:
		await _open(hero)
		var kit := player.hero.kit
		var def := caster.def_of(SkillCaster.Slot.CHARGE)
		ChargeOptions.apply(def, OS.get_environment("HH_CHARGE_OPT"))  # 방안 (비면 지금 그대로)
		var keep := _snapshot(kit, def, hero)
		for lv in LEVELS:
			for c in [1.0 / 3.0, 2.0 / 3.0, 1.0]:
				await _one(hero, "base", kit, def, lv, c)
		_apply_cards(kit, def, hero)
		for lv in [6, 9]:
			for c in [1.0 / 3.0, 2.0 / 3.0, 1.0]:
				await _one(hero, "cards", kit, def, lv, c)
		_restore(kit, def, keep)
		main.queue_free()
		for i in 10:
			await process_frame
	print("[ccalc] done")
	quit()


func _one(hero: String, tag: String, kit: SkillKit, def: SkillDef, lv: int, c: float) -> void:
	def.vfx_level = lv
	var g := SkillGrowthData.get_default()
	var s := g.scaled_def(def)
	var meas := await _measure(c)
	var sec := kit.hold_threshold + c * kit.full_charge_time
	var mult := def.charge_scaling.damage_mult(c, lv) if def.charge_scaling else 1.0
	var head := "[ccalc] %s %s%s lv=%d st=%d c=%.3f sec=%.3f size=%.2f mult=%.2f dmg1=%d hits1=%d" % [hero, tag,
		"/" + OS.get_environment("HH_CHARGE_OPT") if OS.get_environment("HH_CHARGE_OPT") != "" else "", lv, g.stage_of(lv), c, sec,
		g.size_at(lv), mult, meas[0], meas[1]]
	print(head + " " + _fields(s, c))


## 기술별 개수·범위 (성장 사본 s의 함수·값 그대로).
func _fields(s: SkillDef, c: float) -> String:
	if s is LightningSkill:
		var l := s as LightningSkill
		var full := l.charge_scaling.is_full(c)
		return "bolts=%d bolt_dmg=%d crackle=%d splash=%.0f big=%s search=%.0f linger=%dx%d chain=%dx%d" % [l.bolt_count(c), l.damage,
			l.crackle_hits, l.splash_radius, ("%.0f" % (l.splash_radius * l.last_radius_mult)) if full else "-", l.search_radius,
			l.linger_pulses if full else 0, maxi(roundi(l.damage * l.linger_hit_ratio), 1), l.chain_count, roundi(l.damage * l.chain_ratio)]
	if s is ConstellationSkill:
		var k := s as ConstellationSkill
		return "stars=%d dmg=%d reach=%.0f width=%.0f splash=%.0f hold=%.2f twinkle=%d burst=%.0f" % [k.star_count(c), k.damage,
			k.reach, k.line_width, k.splash_radius, k.hold_for(c), k.twinkle_hits, k.star_burst_radius]
	if s is CanvasSkill:
		var v := s as CanvasSkill
		return "radius=%.0f hits=%d dmg=%d mult=%.1f hold=%.2f delay=%.2f" % [v.radius_for(c), v.hits_for(c), v.damage, v.damage_mult,
			v.hold_for(c), v.delay]
	if s is HaeilSkill:
		var h := s as HaeilSkill
		return "dmg=%d size=%.2f rake=%d len=%.0f width=%.0f waves=%d" % [h.charge_scaling.damage_at(h.min_damage, h.max_damage, c),
			h.size_at(c), h.rake_count(c), h.aim_length(c), h.aim_width(c), 1 + h.extra_waves]
	return ""


## 앞에 적 하나를 세우고 실제로 쏜다. 반환 [피해 합, 맞은 번].
func _measure(c: float) -> Array:
	for ch in spawner.get_children():
		if ch is Enemy:
			ch.free()
	for i in 90:
		await physics_frame
	var e := spawner.spawn_at(load(TARGET) as EnemyData, player.global_position + AT)
	e.set_physics_process(false)
	e.speed_mult = 0.0
	e.health.max = 9999999
	e.health.current = 9999999
	_dmg = 0
	_n = 0
	e.health.damaged.connect(func(_en: Node, _t: int, _a: int, _i: int, _m: float, applied: int) -> void:
		if applied > 0:
			_dmg += applied
			_n += 1)
	player.facing = Vector2.UP
	caster.aim.active = true
	caster.aim.dir = Vector2.UP
	caster.reset_cooldown(SkillCaster.Slot.CHARGE)
	for i in 3:
		await physics_frame
	caster.cast(SkillCaster.Slot.CHARGE, c)
	for i in RUN_FRAMES:
		await physics_frame
	return [_dmg, _n]


func _snapshot(kit: SkillKit, def: SkillDef, hero: String) -> Dictionary:
	var out := {"__lv": def.vfx_level}
	for m: Array in CARDS[hero]:
		var o: Object = kit if m[4] else def
		out[m[0]] = o.get(m[0])
	return out


func _apply_cards(kit: SkillKit, def: SkillDef, hero: String) -> void:
	for m: Array in CARDS[hero]:
		var o: Object = kit if m[4] else def
		var v: Variant = o.get(m[0])
		for i in int(m[3]):
			var f := float(v) + float(m[2]) if int(m[1]) == 0 else float(v) * float(m[2])
			v = roundi(f) if typeof(o.get(m[0])) == TYPE_INT else f
		o.set(m[0], v)
	caster.input.full_charge_time = kit.full_charge_time  # SkillCaster.apply_kit이 판 시작에 넣는 값


func _restore(kit: SkillKit, def: SkillDef, keep: Dictionary) -> void:
	def.vfx_level = keep["__lv"]
	for k: String in keep:
		if k == "__lv":
			continue
		if k == "full_charge_time":
			kit.set(k, keep[k])
			caster.input.full_charge_time = kit.full_charge_time
		elif k in def:
			def.set(k, keep[k])


func _open(hero: String) -> void:
	GameSettings.title_seen = true
	GameSettings.intro_seen = true
	GameSettings.stage_picked = true
	GameSettings.tutorial_done = true
	GameSettings.hero_picked = true
	GameSettings.opening_seen = true
	GameSettings.seen_stories = PackedStringArray(["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"])
	GameSettings.hero_id = StringName(hero)
	GameSettings.stage_id = STAGE[hero]
	GameSettings.tutorial_enabled = false
	GameSettings.story_enabled = false
	GameSettings.save_settings()
	SkillGrowthData.top_open = true
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 120:
		await physics_frame
	spawner = main.get_node("EnemySpawner") as EnemySpawner
	player = main.get_node("Player") as Player
	caster = player.get_node("SkillCaster") as SkillCaster
	spawner.active = false
	player.grant_invulnerability(99999.0)
	SkillGrowthData.top_open = true  # 판 시작(GrowthApply)이 닫은 4단계를 연다 (어려움·지옥 끝판)
	var aa := player.get_node_or_null("AutoAttack")
	if aa:
		aa.process_mode = Node.PROCESS_MODE_DISABLED  # 평타가 세운 적을 쳐서 한 대상 피해에 섞이지 않게
