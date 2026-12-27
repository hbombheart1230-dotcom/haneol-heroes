extends SceneTree
## 패를 받았는데 약해지는 칸 찾기 (31, 메인 12-25): 기술마다 0장, 넓게 1~4장, 많이 1~4장을 SECS초 동안 되풀이해 쓴 피해.
## 진짜 main 장면, 진짜 적 (걷고 치고 턴다), 졸병은 체력이 끝없고 대장은 틀마다 가득 채운다. 영웅은 무적으로 제자리. 어려움 단계 (네 장까지 열림).
## 자리: 떼 = 졸병 열넷 · 섞임 = 대장 하나 + 졸병 열넷. 벌레만은 매화를 끼운 것도 잰다 (모아 터뜨리기).
## godot --headless --fixed-fps 60 --path . -s res://tools/audit/card_loss_probe.gd,  HH_LOSS_HERO=sejong · HH_LOSS_SLOT=tap-dash · HH_LOSS_CARDS=0-4 (장 수) · HH_AP_SEEDS=11_23
## HH_LOSS_MODE=0: 보통 (한 줄 세 장이면 가득).
## HH_LOSS_FOES=40: 졸병 수 (멀수록 넓게 서서 걸어온다, 기본 14 = 넓은 기술은 이미 다 닿는다).
## HH_LOSS_PLAN=charge-counter-dash: 여러 기술을 HH_LOSS_GAP초(기본 3) 사이로 이어 쓴다 (칸의 패만 바뀐다). HH_LOSS_PLUS=critter_more.3: 늘 같이 끼우는 패. HH_LOSS_SET=counter.break_share.0: 기술 값 바꿔 재기.
## HH_LOSS_RUN=1: 영웅이 서 있지 않고 걷다가 기술을 낸 0.3초 뒤 내달린다 (한 번은 저쪽, 한 번은 이쪽. 32 변형을 움직이며 견줌).
## HH_LOSS_ONLY=canvas_clamp-plum_rain: 변형 견줌에서 이 변형만 (씨앗을 많이 돌릴 때).
## HH_LOSS_ROAD=1: 시전마다 대장을 길 한가운데에 다시 세운다 (벽력돌파·파도격: 한 대의 피해가 같은지). 기본은 영웅 둘레 아무 쪽이고, 영웅이 제자리에서 같은 길로만 쏘아 대장이 뛰어넘으면 빗나간다.
## HH_LOSS_BOSS=elite_warrior: 대장 자리에 이 적 하나 (중장 재기).
## HH_LOSS_ROW=wide: 이 줄의 패만. HH_LOSS_MIXED=1: 섞임 자리만 (떼와 대장을 한 싸움에서).
## HH_LOSS_PORTRAIT=1: 폰 세로 화면 (720x1280). 없으면 headless 창이 정사각(가로 1174)이라 화면 안만 맞는 기술의 값이 폰과 다르다. [card-loss-view]가 잰 화면.
## 줄: [card-loss] <영웅> <칸> <자리> <패> <장> seed <씨앗>: 떼 a 대장 b 보임 a' 보임대장 b' (맞는 순간 화면에 보이던 적의 몫) 타 c 쓴 번 d 늦춤 e 초 f  (e = 한때 가장 많이 늦춰진 적 수, f = 늦춰진 적·초)

const SLOTS := {&"tap": SkillCaster.Slot.TAP, &"dash": SkillCaster.Slot.DASH, &"charge": SkillCaster.Slot.CHARGE, &"counter": SkillCaster.Slot.COUNTER}
## 되풀이 간격 (초): 4타 마무리·내닫기·기 모으기·반격이 실제로 나오는 간격쯤 (card_real_probe의 DUELS와 같은 값).
const EVERY := {&"tap": 1.7, &"dash": 3.0, &"charge": 5.0, &"counter": 6.0}
const SECS := 10.0
const SOLDIER := "res://data/enemies/waegun_soldier.tres"

## 일부러 앞 차례보다 낮게 두는 칸 (메인 12-27): "영웅 칸/기술/자리 앞줄>뒷줄" → 이 비율까지는 봐준다. 그보다 더 내려가면 여전히 [guard-fail].
## 풀벌레 부르기 혼자 대장 하나만 때릴 때뿐이다. 풀벌레는 대장에게 혼자서는 약하고, 모아서 매화로 터뜨릴 때 세다 (사용자 규칙).
## 두 장째는 한 마리가 무는 몫이 반 (focus_bite_k 0.5), 완성은 대장 몸에 다섯까지만 앉고 작은 나비가 없다 (full_boss_k 1.0). 떼와 매화를 낀 자리는 봐주지 않는다.
const LOW_ON_PURPOSE := {
	"shin_saimdang tap/tap/대장 1m0>2m0": 0.85,  # 잰 값 0.91
	"shin_saimdang tap/tap/대장 4m0>4m4": 0.58,  # 잰 값 0.63
}

var hero := &""
var _slot_now := &""
var main: Node
var player: Player
var caster: SkillCaster
var spot := Vector2.ZERO
var _clock := 0.0
var _fights := 0  ## 지금까지 싸움 수
var _foes_now := -1  ## 두 줄 셈 재기에서 졸병 수 (-1 = 환경값)
var _guard := {}  ## 칸/기술/자리 → 차례(패 장 수)마다 총 피해 (씨앗 합)
var _deck_i := 0
var _last_total := 0
var _born := 0  ## 이 싸움에서 태어난 적 번호 (ai_seed)


func _initialize() -> void:
	_run()


func _env(k: String, d: String) -> String:
	return OS.get_environment(k) if OS.get_environment(k) != "" else d


func _run() -> void:
	var nf := int(_env("HH_LOSS_FOES", "14"))
	print("[card-loss-head] 졸병 %d마리%s (0이면 대장만: 떼 줄은 0이 맞다)" % [nf, " · 한 줄" if _env("HH_LOSS_LINE", "") != "" else ""])
	GameSettings.settings_path = OS.get_user_data_dir() + "/card_loss_%d.cfg" % OS.get_process_id()
	GameTime.clock = func() -> int: return int(_clock)
	EnemyAttack.clock = func() -> float: return _clock / 1000.0
	node_added.connect(func(n: Node) -> void:  # 씨앗 없는 적은 첫 공격 대기와 버릇을 돌릴 때마다 새로 뽑아, 같은 씨앗인데 값이 달랐다 (12-25)
		if n is Enemy and (n as Enemy).ai_seed < 0:
			_born += 1
			(n as Enemy).ai_seed = _born)
	hero = StringName(_env("HH_LOSS_HERO", "shin_saimdang"))
	var h := load("res://data/heroes/%s.tres" % hero) as HeroData
	var seeds := Array(_env("HH_AP_SEEDS", "11").split("_")).map(func(s: String) -> int: return int(s))
	var counts := Array(_env("HH_LOSS_CARDS", "0-1-2-3-4").split("-")).map(func(s: String) -> int: return int(s))
	for s: String in _env("HH_LOSS_SLOT", "tap-dash-charge-counter").split("-"):
		var slot := StringName(s)
		var decks: Array = [[&"", 0]] if 0 in counts else []
		if _env("HH_LOSS_PAIR", "") != "":  # 짝패 견줌 (32): 두 칸 모두 줄 가득 · 거기에 짝패 한 장
			decks = [[&"rows", 1], [StringName(_env("HH_LOSS_PAIR", "")), 1]]
		elif _env("HH_LOSS_ROWS", "") != "":  # 두 줄 셈 (재기 전용): HH_LOSS_ROWS=0m0-2m0-4m0-3m3-4m4-0m1 = 넓게m많이 장 수를 정확히 끼운다
			decks = []
			for wm: String in _env("HH_LOSS_ROWS", "").split("-", false):
				decks.append([StringName("w" + wm.replace("m", ":")), 1])
		elif _env("HH_LOSS_FORMS", "") != "":  # 변형 견줌 (32): 완성(줄 가득) 그대로 · 쓸어버리기 · 몰아치기
			decks = [[&"rows", 1]]
			var only := _env("HH_LOSS_ONLY", "").split("-", false)
			for fc in FormSides.cards(h, slot):
				if only.is_empty() or String(fc.id) in only:
					decks.append([fc.id, 1])
		else:
			for u: UpgradeDef in h.upgrade_pool.upgrades:
				if u.row != &"" and _env("HH_LOSS_ROW", String(u.row)) == String(u.row) and u.weight > 0.0 and u.mods[0].target == slot:
					for n: int in counts:
						if n > 0:
							decks.append([u.id, n])
		var plans := {s: [slot]}
		if _env("HH_LOSS_PAIR", "") != "":
			plans = {"짝": _pair_slots()}
		elif _env("HH_LOSS_PLAN", "") != "":
			var p := Array(_env("HH_LOSS_PLAN", "").split("-")).map(func(x: String) -> StringName: return StringName(x))
			plans = {"+".join(p): p}
		elif hero == &"shin_saimdang" and slot == &"tap":
			plans["tap+counter"] = [slot, &"counter"]
		for deck: Array in decks:
			_slot_now = slot
			_deck_i = decks.find(deck)
			await _open(deck[0], deck[1])
			for plan: String in plans:
				var targets: Array = [[false, 14, "떼"], [true, 14, "섞임"], [true, 0, "대장"]] if _env("HH_LOSS_ROWS", "") != "" else [[false, -1, "떼"], [true, -1, "섞임"]]
				if _env("HH_LOSS_MIXED", "") != "":  # 섞임만 (test/32)
					targets = targets.filter(func(t: Array) -> bool: return t[2] == "섞임")
				for tg: Array in targets:
					_foes_now = tg[1]
					for sd: int in seeds:
						print("[card-loss] %s %s %s %s %d seed %d: %s" % [hero, plan, tg[2], deck[0] if deck[1] > 0 else "없음", deck[1], sd, await _fight(plans[plan], tg[0], sd)])
						var gk := "%s/%s/%s" % [s, plan, tg[2]]  # 안 약해짐 확인 (HH_LOSS_GUARD): 같은 칸·자리의 차례마다 씨앗 합
						if not _guard.has(gk):
							_guard[gk] = []
						var rows: Array = _guard[gk]
						if rows.size() <= _deck_i:
							rows.append(0)
						rows[_deck_i] += _last_total
			main.free()
			await _frame(2)
	var worst := _guard_check(float(_env("HH_LOSS_GUARD", "0")))
	print("[card-loss-done] %s PLUS=%s SET=%s PLAN=%s GAP=%s" % [hero, _env("HH_LOSS_PLUS", ""), _env("HH_LOSS_SET", ""), _env("HH_LOSS_PLAN", ""), _env("HH_LOSS_GAP", "")])
	await _frame(3)  # 끝내기 전에 지운 노드가 정리되도록 (종료 때 heap 오류 의심)
	quit(1 if worst else 0)


## HH_LOSS_GUARD=0.97: 앞 차례보다 총 피해가 이 비율 아래로 내려간 칸이 있으면 [guard-fail]을 찍고 true (패를 고르면 어느 자리에서도 약해지지 않는다, 32).
func _guard_check(k: float) -> bool:
	if k <= 0.0:
		return false
	var bad := false
	var steps := _env("HH_LOSS_ROWS", "").split("-", false)
	for gk: String in _guard:
		var rows: Array = _guard[gk]
		for i in range(1, rows.size()):
			var ratio := float(rows[i]) / maxf(float(rows[i - 1]), 1.0)
			if rows[i - 1] < 300:  # 총 피해가 너무 작은 칸(대장 하나 파도격 등)은 몇 타 차이로 흔들려 뺀다
				print("[guard-skip] %s 차례 %d: 앞 총 %d 너무 작음" % [gk, i, rows[i - 1]])
				continue
			print("[guard] %s 차례 %d 총 %d (앞의 %.2f)" % [gk, i, rows[i], ratio])
			var low := float(LOW_ON_PURPOSE.get("%s %s %s>%s" % [hero, gk, steps[i - 1], steps[i]], k)) if i < steps.size() else k
			if ratio < k and ratio >= low:
				print("[guard-known] %s 차례 %d: %.2f (일부러, 봐주는 끝 %.2f)" % [gk, i, ratio, low])
			elif ratio < k:
				print("[guard-fail] %s 차례 %d: %.2f < %.2f" % [gk, i, ratio, k])
				bad = true
	return bad


func _frame(n: int = 1) -> void:
	for i in n:
		_clock += 1000.0 / 60.0
		await process_frame


## 짝패의 두 칸 (HH_LOSS_PAIR=<카드 id>).
func _pair_slots() -> Array[StringName]:
	var out: Array[StringName] = []
	var h := load("res://data/heroes/%s.tres" % hero) as HeroData
	for u: UpgradeDef in h.major_pool.upgrades:
		if String(u.id) == _env("HH_LOSS_PAIR", ""):
			for p in u.pair:
				out.append(p)
	return out


func _open(id: StringName, n: int) -> void:
	seed(4)
	GameSettings.hero_stages = {}
	SkillGrowthData.mode = int(_env("HH_LOSS_MODE", "1"))
	SkillGrowthData.top_open = true
	main = await ShotStage.open(self, (load("res://data/heroes/%s.tres" % hero) as HeroData).home_stage, hero)
	for m in main.find_children("*", "Node", true, false):
		if m is StageHazards or m is BattleEvent or m is AllyShow:
			m.process_mode = Node.PROCESS_MODE_DISABLED
	player = main.get_node("Player") as Player
	player.grant_invulnerability(99999.0)
	caster = player.get_node("SkillCaster") as SkillCaster
	caster.hit_stop_enabled = false
	caster.auto_finish_on = false
	(player.get_node("AutoAttack") as AutoAttack).set_physics_process(false)
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	sp.max_alive = 999
	sp.waves.phase = WaveRunner.Phase.BOSS
	if _env("HH_LOSS_PORTRAIT", "") != "":  # 폰 세로 화면: 화면 안만 맞는 기술은 창 크기에 값이 달라진다. 장면을 연 뒤에 (앞에 걸면 headless 창이 정사각으로 되돌린다)
		root.size = Vector2i(720, 1280)
	await _frame(60)
	print("[card-loss-view] ", CameraView.rect(root).size)
	SkillGrowthData.mode = int(_env("HH_LOSS_MODE", "1"))
	spot = ShotStage.brazier_spot(main) + Vector2(0, 220)
	var b := main.build as RunBuild
	if _env("HH_LOSS_FORMS", "") != "" and n > 0:
		var slot := StringName(_env("HH_LOSS_SLOT", "tap").split("-")[0]) if _slot_now == &"" else _slot_now
		for sl: StringName in (_pair_slots() if _env("HH_LOSS_PAIR", "") != "" else [slot]):
			for row: StringName in [&"wide", &"many"]:  # 줄 가득 = 완성이 저절로 붙는다
				var c := b.hero.upgrade_pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.row == row and u.weight > 0.0 and u.mods[0].target == sl)[0] as UpgradeDef
				for i in SkillRows.full():
					b.apply(c)
		if id != &"rows":
			for u: UpgradeDef in b.hero.major_pool.upgrades:
				if u.id == id:
					b.apply(u)
	elif String(id).begins_with("w") and _env("HH_LOSS_ROWS", "") != "":
		var wm := String(id).substr(1).split(":")
		var sl2 := _slot_now
		for pair: Array in [[&"wide", int(wm[0])], [&"many", int(wm[1])]]:
			var cs := b.hero.upgrade_pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.row == pair[0] and u.weight > 0.0 and u.mods[0].target == sl2)
			for i in int(pair[1]):
				b.apply(cs[0])
		var sk := player.hero.kit.get(sl2) as SkillDef
		var sc := SkillGrowthData.get_default().scaled_def(sk)
		print("[rows-check] %s %s 넓게 %d 많이 %d (원함 %s) 닿는 끝 %.0f 각 %.0f 칼 피해 %d~%d" % [hero, sl2, SkillRows.count(sk, &"wide"), SkillRows.count(sk, &"many"), id, float(sc.get("radius")), float(sc.get("cone_deg")), int(sc.get("min_damage")) if "min_damage" in sc else int(sc.get("damage")), int(sc.get("max_damage")) if "max_damage" in sc else int(sc.get("damage"))])
	else:
		for u: UpgradeDef in b.hero.upgrade_pool.upgrades:
			if u.id == id:
				for i in n:
					b.apply(u)
	for plus in _env("HH_LOSS_PLUS", "").split("-", false):
		var part := plus.split(".")
		for u: UpgradeDef in b.hero.upgrade_pool.upgrades:
			if u.id == StringName(part[0]):
				for i in int(part[1]):
					b.apply(u)
	for change in _env("HH_LOSS_SET", "").split("-", false):
		if _env("HH_LOSS_SETDECK", "") != "" and _env("HH_LOSS_SETDECK", "") != String(id):  # SETDECK=<패 id>: 그 패에만 값을 바꾼다 (완성 줄 가득과 견줄 때)
			continue
		var c := change.split(".", true, 2)
		(player.hero.kit.get(c[0]) as SkillDef).set(c[1], float(c[2]))
	SynergyState.announce.clear()


## 길 꼴 기술의 길 한가운데 (HH_LOSS_ROAD): 벽력돌파는 내달려 온 뒤쪽, 파도격은 바라보는 앞.
func _on_road() -> Vector2:
	return Vector2(-110, 25) if hero == &"gwanggaeto" else Vector2(170, 0)


## 움직이는 영웅의 자리: 기술을 낸 0.3초 뒤 0.2초에 260을 내달려 건너편으로, 그 사이에는 위아래로 걷는다.
func _strafe(f: int, every: float) -> Vector2:
	var t := f / 60.0
	var turn := int(t / every)
	var k := clampf((fmod(t, every) - 0.3) / 0.2, 0.0, 1.0)
	var side := lerpf(-1.0, 1.0, k) * (1.0 if turn % 2 == 0 else -1.0)
	return Vector2(130.0 * side, 70.0 * sin(t * 2.4))


## 맞는 순간 몸(발에서 머리까지)이 화면에 조금이라도 걸쳤나 (StrongestFoe.peeks와 같은 셈. 31에서도 돌게 여기 따로 둔다).
func _peeks(e: Enemy) -> bool:
	var tall := e.data.sprite_offset * e.size_mult * e.art_mult * 2.0
	return CameraView.rect(root).intersects(Rect2(e.global_position, Vector2.ZERO).expand(e.global_position + tall).grow(e.body_radius * e.size_mult))


func _clear() -> void:
	for d in get_nodes_in_group(TickDelay.GROUP):  # 앞 싸움이 걸어 둔 것 (거듭 번짐)이 다음 싸움에 떨어지지 않게
		d.free()
	for e in get_nodes_in_group(Enemy.GROUP):
		e.free()
	for n in main.find_children("*", "Node2D", true, false):
		if is_instance_valid(n) and (n is DamageZone or n is SummonCritter or n is WaveRake or n is OrbitGlyphs or n is Projectile or n is PlumTree):
			n.queue_free()


func _fight(plan: Array, with_boss: bool, sd: int) -> String:
	_clear()
	await _frame(90)
	_clear()
	await _frame(2)
	ShotStage.move_hero(main, spot)
	player.facing = Vector2.RIGHT
	seed(sd)
	VfxRng.seed_for_test(sd)
	FightRng.seed_run(sd)
	CritterSwat.reset()
	BossShake.reset()
	_fights += 1
	_clock = 2600000.0 * _fights  # 앞으로만 간다 (되감으면 앞 싸움이 적어 둔 때가 미래가 된다). 2.6초의 배수라 일제 사격 박자에서도 늘 같은 자리
	_born = sd * 1000
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	sp.rng.seed = sd
	if Feedback.instance:  # 흔들린 화면 중심을 적 자리가 쓴다 (game_autopilot과 같게)
		Feedback.instance._rng.seed = sd + 31
		Feedback.instance._shake_rng.seed = sd + 37
	var log := {"crowd": 0, "boss": 0, "seen_crowd": 0, "seen_boss": 0, "n": 0, "f": 0, "big": [], "pile": []}  # big = 대장이 큰 한 방(100 이상)을 맞은 초, pile = 매화를 쓸 때 대장에 쌓인 벌레 힘
	var turn := randf() * TAU
	var foes := int(_env("HH_LOSS_FOES", "14")) if _foes_now < 0 else _foes_now
	var body: Array[Enemy] = []
	var boss: Enemy = null
	for i in foes + (1 if with_boss else 0):
		var is_boss := with_boss and i == foes
		var d := (load(("res://data/enemies/%s.tres" % _env("HH_LOSS_BOSS", "boss_general")) if is_boss else SOLDIER) as EnemyData).duplicate() as EnemyData
		d.xp = 0
		var e := sp.spawn_at(d, spot + ((_on_road() if _env("HH_LOSS_ROAD", "") != "" else Vector2.from_angle(turn) * 150.0) if is_boss else (Vector2.RIGHT * (110.0 + 55.0 * i) if _env("HH_LOSS_LINE", "") != "" else (Vector2.RIGHT.rotated(deg_to_rad(-60.0 + 120.0 * fmod(i * 0.618, 1.0))) * (150.0 + 300.0 * float(i) / maxf(foes - 1, 1)) if _env("HH_LOSS_FAN", "") != "" else Vector2.from_angle(turn + i * 2.39996) * (90.0 + 18.0 * i)))))
		if e == null:
			continue
		body.append(e)
		if is_boss:  # 대장은 제 체력 그대로 틀마다 채운다 (큰 나비 한 방의 상한이 최대 체력의 몫이라)
			boss = e
		else:
			e.health.max = 99999999
			e.health.current = 99999999
		var side := "boss" if is_boss else "crowd"
		e.health.damaged.connect(func(_e: Node, _k: int, a: int, _i: int, _m: float, _p: int) -> void:
			log["n"] += 1
			log[side] += a
			if _peeks(e):
				log["seen_" + side] += a
			if is_boss and a >= 100:
				log["big"].append("%.2f" % (log["f"] / 60.0)))
	await _frame(20)
	for s in caster._cd:
		caster._cd[s] = 0.0
	var next := plan.map(func(_p: StringName) -> float: return 0.0)
	for i in next.size():
		next[i] = i * float(_env("HH_LOSS_GAP", "3"))  # 매화는 벌레가 모인 뒤부터
	var casts := 0
	var slow_top := 0
	var slow_sum := 0
	var full := 0  # 첫 매화 뒤 4~9초에 대장의 쌓임이 문턱을 넘어 있던 틀 (매화를 언제 눌러도 큰 나비가 나올 몫, 누르는 때와 상관없이)
	for f in roundi(SECS * 60.0):
		log["f"] = f
		for i in plan.size():
			if f / 60.0 >= next[i]:
				next[i] += float(EVERY[plan[i]])
				casts += 1
				if plan[i] == &"counter" and is_instance_valid(boss):
					log["pile"].append("%.1f" % CritterPile.strength(CritterPile.on_body(self, player, boss), player))
				if plan[i] == &"dash":
					player.set("_dash_start_pos", player.global_position + Vector2(-260, 60).normalized() * player.hero.dash_distance)
				if _env("HH_LOSS_ROAD", "") != "" and is_instance_valid(boss):
					boss.global_position = spot + _on_road()
				caster.cast(SLOTS[plan[i]], 1.0 if plan[i] == &"charge" else 0.0, 1.0, 0.0)
		await _frame()
		player.global_position = spot + (_strafe(f, float(EVERY[plan[0]])) if _env("HH_LOSS_RUN", "") != "" else Vector2.ZERO)
		if is_instance_valid(boss):
			boss.health.current = boss.health.max
			if f >= 240 and f < 540 and hero == &"shin_saimdang" and CritterPile.strength(CritterPile.on_body(self, player, boss), player) >= 3.0:
				full += 1
		var slowed := body.filter(func(e: Enemy) -> bool: return is_instance_valid(e) and e._slow_left > 0.0).size()
		slow_top = maxi(slow_top, slowed)
		slow_sum += slowed
	_last_total = int(log["crowd"]) + int(log["boss"])
	return "떼 %d 대장 %d 보임 %d 보임대장 %d 타 %d 쓴 번 %d 늦춤 %d 초 %.1f 나비 %s 쌓임 %s 찬 틀 %d/300" % [log["crowd"], log["boss"], log["seen_crowd"], log["seen_boss"], log["n"], casts, slow_top, slow_sum / 60.0, "/".join(log["big"]), "/".join(log["pile"]), full]
