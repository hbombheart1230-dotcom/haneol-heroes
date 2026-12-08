extends "res://tools/sim/game_autopilot.gd"
## 전장 사건 난이도 짝 (전장 사건 12-08: 사건 틀·화약통·적끼리 맞기·한산 포격). 측정 전용, 게임 코드는 그대로.
## 같은 씨앗·같은 러너에서 '켬'(데이터 그대로)과 '끔'(전장 사건·화약통을 무대 장치 목록에서 빼고 적끼리 맞기 비율 0)을 차례로 돈다.
## 끔은 자원 값을 판 동안만 바꾸고 판이 끝나면 되돌린다 (헤드리스는 스위치가 안 돎, 게임에 새 스위치 없음).
## HH_FF_SCALES=1.5_1.3 (선택): 켬을 적끼리 맞기 변형마다 따로 돈다. 값 = 문턱[-arm_px[-ordinary_chance]] (예 1.5-70-0.25, 워크플로가 값에 - . _ 만 받음)
##   → 영웅 칸 @on1.5, @on1.5-70-0.25 ….
## 나머지 env는 game_autopilot 그대로 (HH_AP_STAGE·HH_AP_SEED_BASE·HH_AP_SEED_N·HH_AP_MISS·HH_AP_PORTRAIT·HH_AP_DIFFICULTY).
## 줄 (판마다, 영웅 칸에 @on/@off):
##   [vs-game] <전장>/<영웅>@on miss ... (VsTally.line 그대로 → miss50)
##   [event] <전장>/<영웅>@on miss <m>% seed <s>: result <r> ev_strikes <n> ev_hero <n> ev_enemy <n> kegs <n> keg_hero <n> keg_enemy <n> ff <n>

var _ev := {}
## 이미 센 장치 노드 (판 끝에 살아 있는 것을 세고, 다음 판 장면 바꿈에 내려갈 때 또 세지 않게).
var _counted := {}
var _live: Array = []


func _initialize() -> void:
	node_added.connect(_track)
	super._initialize()


func _track(n: Node) -> void:
	if n is BattleEvent or n is PowderKegs:
		_live.append(n)
		n.tree_exiting.connect(_collect.bind(n))


## 장치 노드가 내려갈 때 (구역 넘기·판 끝) 쌓인 수를 더한다.
func _collect(n: Node) -> void:
	if _counted.has(n.get_instance_id()):
		return
	_counted[n.get_instance_id()] = true
	if n is BattleEvent:
		var b := n as BattleEvent
		_ev["strikes"] = int(_ev.get("strikes", 0)) + b.strikes
		_ev["hero"] = int(_ev.get("hero", 0)) + b.hero_hits_total
		_ev["enemy"] = int(_ev.get("enemy", 0)) + b.enemy_hits_total
	elif n is PowderKegs:
		var k := n as PowderKegs
		_ev["kegs"] = int(_ev.get("kegs", 0)) + k.blasts
		_ev["keg_hero"] = int(_ev.get("keg_hero", 0)) + k.hero_hits
		_ev["keg_enemy"] = int(_ev.get("keg_enemy", 0)) + k.enemy_hits


static func _is_new(h: StageHazardData) -> bool:
	return h is BattleEventData or h is PowderKegData


static func _old_only(list: Array[StageHazardData]) -> Array[StageHazardData]:
	var out: Array[StageHazardData] = []
	for h in list:
		if not _is_new(h):
			out.append(h)
	return out


## 끔: 무대·구역 장치 목록에서 새 장치를 빼고 적끼리 맞기 0. 되돌릴 값을 돌려준다.
func _turn_off(st: StageTheme) -> Array:
	var saved := [st.hazards.duplicate(), [], FriendlyFireData.get_default().damage_mult]
	st.hazards = _old_only(st.hazards)
	for z: ZoneData in st.zones:
		saved[1].append(z.hazards.duplicate())
		z.hazards = _old_only(z.hazards)
	FriendlyFireData.get_default().damage_mult = 0.0
	return saved


func _restore(st: StageTheme, saved: Array) -> void:
	st.hazards = saved[0]
	for i in st.zones.size():
		st.zones[i].hazards = saved[1][i]
	FriendlyFireData.get_default().damage_mult = saved[2]


func _hero_runs(st: StageTheme, hero: String, seeds: Array, misses: Array) -> void:
	var base_lab := "%s/%s" % [_stage, hero.get_file().get_basename()]
	print("[vs-game] start stage %s hero %s events on_off seeds %s miss %s difficulty %s" % [_stage, hero.get_file(), str(seeds),
		str(misses), plan().get("difficulty", "normal")])
	var ff := FriendlyFireData.get_default()
	var base := [ff.min_shot_scale, ff.arm_px, ff.ordinary_chance]
	var variants: Array = []  # [이름, 문턱, arm, 확률] — 빈 이름 = 데이터 그대로, "off" = 끔
	for v in OS.get_environment("HH_FF_SCALES").split("_", false):
		var p := v.split("-")
		variants.append([v, float(p[0]), float(p[1]) if p.size() > 1 else base[1], float(p[2]) if p.size() > 2 else base[2]])
	if variants.is_empty():
		variants.append(["", base[0], base[1], base[2]])
	variants.append(["off", base[0], base[1], base[2]])
	for m in misses:
		for s in seeds:
			for vs: Array in variants:
				var on: bool = vs[0] != "off"
				var saved := [] if on else _turn_off(st)
				ff.min_shot_scale = vs[1]
				ff.arm_px = vs[2]
				ff.ordinary_chance = vs[3]
				var tag := ("on" + str(vs[0])) if on else "off"
				var lab := "%s@%s" % [base_lab, tag]
				_ev = {}
				FriendlyFire.hits = 0
				var r: Dictionary = await _one(st, hero, int(s), float(m))
				ff.min_shot_scale = base[0]
				ff.arm_px = base[1]
				ff.ordinary_chance = base[2]
				if not on:
					_restore(st, saved)
				for n in _live:
					if is_instance_valid(n):
						_collect(n)
				_live.clear()
				print(VsTally.line("game", lab, float(m), int(s), r))
				print("[event] %s miss %d%% seed %d: result %s ev_strikes %d ev_hero %d ev_enemy %d kegs %d keg_hero %d keg_enemy %d ff %d" % [
					lab, roundi(float(m) * 100.0), int(s), str(r.get("result", "?")), int(_ev.get("strikes", 0)), int(_ev.get("hero", 0)),
					int(_ev.get("enemy", 0)), int(_ev.get("kegs", 0)), int(_ev.get("keg_hero", 0)), int(_ev.get("keg_enemy", 0)), FriendlyFire.hits])
