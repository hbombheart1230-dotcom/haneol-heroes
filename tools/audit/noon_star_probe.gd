extends "res://tools/audit/card_loss_probe.gd"
## 세종 짝패 '정오의 별'의 몫 (32): 해시계 완성 + 유성 1장으로, 짝 없음 / 짝 있음을 같은 씨앗·같은 싸움으로 견준다 (해시계만 6초마다, 10초).
## 진짜 적 (걷고 치고 턴다). 자리: 떼 = 졸병 열넷 · 섞임 = 대장 + 졸병 열넷 · 혼자 = 대장 하나.
## HH_PAIR=letters 면 '별이 된 글자' (성좌진 완성 + 정음진 1장, 다 모아 놓음).
## godot --headless --fixed-fps 60 --path . -s res://tools/audit/noon_star_probe.gd,  HH_AP_SEEDS=11_23
## 줄: [noon] <자리> <없음|있음> <씨앗>:<떼 피해>/<대장 피해> … (기록 끝 40줄만 남아도 다 보이게 한 줄에)

## 짝패마다 [부르는 칸, 불리는 칸, 패].
const PAIRS := {"noon": [&"counter", &"dash", &"pair_noon"], "letters": [&"charge", &"tap", &"pair_letters"]}

var _foes := "14"
var _pair: Array = []


func _env(k: String, d: String) -> String:
	return _foes if k == "HH_LOSS_FOES" else super._env(k, d)


func _run() -> void:
	GameSettings.settings_path = OS.get_user_data_dir() + "/noon_probe_%d.cfg" % OS.get_process_id()
	GameTime.clock = func() -> int: return int(_clock)
	EnemyAttack.clock = func() -> float: return _clock / 1000.0
	node_added.connect(func(n: Node) -> void:
		if n is Enemy and (n as Enemy).ai_seed < 0:
			_born += 1
			(n as Enemy).ai_seed = _born)
	hero = &"sejong"
	_pair = PAIRS[_env("HH_PAIR", "noon")]
	var seeds := Array(_env("HH_AP_SEEDS", "11_23_37_41_53_61_73_89").split("_")).map(func(s: String) -> int: return int(s))
	for pair: bool in [false, true]:
		await _open(&"", 0)
		_wear(pair)
		for place: Array in [["떼", false, "14"], ["섞임", true, "14"], ["혼자", true, "0"]]:
			_foes = place[2]
			var row := PackedStringArray()
			for sd: int in seeds:
				var got := (await _fight([_pair[0]], place[1], sd)).split(" ")
				row.append("%d:%s/%s" % [sd, got[1], got[3]])
			print("[noon] %s %s %s" % [place[0], "있음" if pair else "없음", " ".join(row)])
		main.free()
		await _frame(2)
	print("[noon-done]")
	await _frame(3)
	quit(0)


func _wear(pair: bool) -> void:
	SynergyState.reset()
	var b := main.build as RunBuild
	for slot: StringName in [_pair[0], _pair[1]]:
		for row: StringName in [&"wide", &"many"]:
			var c := b.hero.upgrade_pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.row == row and u.weight > 0.0 and u.mods[0].target == slot)[0] as UpgradeDef
			for i in SkillRows.full() if slot == _pair[0] else (1 if row == &"wide" else 0):
				b.apply(c)
	if pair:
		b.apply(b.hero.major_pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.id == _pair[2])[0])
	SynergyState.announce.clear()
