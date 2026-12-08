class_name ApVariants
extends RefCounted
## 자동 조작 같은 러너 짝 비교 (측정 전용): 캐시된 전장·적 자원을 판마다 고쳐 같은 씨앗을 번갈아 돈다 (다음 판 앞에 원래대로).
## HH_AP_VARIANTS = a-b-c (빈 칸 = 하나도 안 바꿈). 게임 값 파일은 안 바꾼다.
## 메인 정정 12-07 (사용자 "3물결은 그대로, 우두머리만 올리면 됌, 특히 광폭"): 우두머리 영리함 손잡이, 짝 하나에 변수 하나. 능력치 그대로.
##   base     그대로
##   fz_gap   광폭 뒤 공격 사이 쉬는 틈 ×0.8 (cooldown_mult·cooldown_mult_normal, 바닥 gap_min 그대로)
##   fz_rec   광폭 뒤 치고 난 뒤 틈 ×0.8 (recovery_mult, 바닥 end_recovery_min 그대로)
##   fz_sum   광폭 중 부르기 더 자주 (summon_every·summon_every_hard ×2/3, 화면 상한 alive_cap 그대로)
##   fz_mid   광폭 외침 때 부르는 중간 우두머리 +1 (mid_by_level 모든 난이도)
##   bs_pre   광폭 전 단계(hp_frac > 광폭 문턱) 공격 틈 cooldown_mult ×0.85
##   fz_long  광폭 문턱 체력 25%→40% (광폭 싸움이 더 길게, 체력·피해 그대로)
##   combo1   fz_rec + fz_long (조합 1안: 짝 결과에서 움직인 손잡이만)
##   k_a·k_ad  빠져나오기 A (부르기 D 없이·있이), k_b 거리 맞추기 B, k_c·k_cd 회피 C (D 없이·있이), k_e 광폭 중간 우두머리 E (mid_next_by_level 0·1·2)
##   (메인 12-08 사용자 승인, feat/boss-smarts — 데이터는 data/combat/boss_*.tres, 이 짝에서만 우두머리에 단다)
##   sb_<tier>_<stat>_<k>  능력치 배율 기울기 짝 (설계 stat_bands 12-07, 메인 12-08): StatBands.table에 모든 전장·난이도 줄 하나.
##     tier elite·mid·boss·frenzy (졸병 없음), stat hp·dmg·as·mv, 예 sb_boss_dmg_1.25. 데이터 파일은 그대로.
##   dash_first  게임 그대로, 사람 봇만 빠지고 치기형 (SimDashFirst, 사용자 12-08)
## 이어치기(chain_once)는 보통에 쓰지 않음 (사용자 12-04) — 어려움 이상은 이미 켜져 있어 손잡이에서 뺌.

## 승급 사본 → 원래 자리의 적 (nopromo).
const PROMO_BACK := [
	["res://data/enemies/fg_forest_brave.tres", "res://data/enemies/jurchen_elite_captain.tres"],
	["res://data/enemies/fg_horn_driver.tres", "res://data/enemies/jurchen_elite_captain.tres"],
	["res://data/enemies/fg_hunt_bowman.tres", "res://data/enemies/fg_soldier.tres"],
	["res://data/enemies/fg_driver_elite.tres", "res://data/enemies/fg_soldier.tres"],
	["res://data/enemies/fg_clan_chief.tres", "res://data/enemies/fg_driver.tres"],
	["res://data/enemies/my_raid_warrior.tres", "res://data/enemies/waegun_captain.tres"],
	["res://data/enemies/my_gun_leader.tres", "res://data/enemies/waegun_soldier.tres"],
	["res://data/enemies/my_ronin_elite.tres", "res://data/enemies/waegun_soldier.tres"],
	["res://data/enemies/my_vice_admiral.tres", "res://data/enemies/myeong_ronin.tres"],
	["res://data/enemies/ny_drum_signal.tres", "res://data/enemies/waegun_soldier.tres"],
	["res://data/enemies/ny_fire_warrior.tres", "res://data/enemies/waegun_captain.tres"],
	["res://data/enemies/ny_twin_blade.tres", "res://data/enemies/waegun_soldier.tres"],
	["res://data/enemies/ny_ironclad_elite.tres", "res://data/enemies/waegun_captain.tres"],
	["res://data/enemies/ny_flagship_captain.tres", "res://data/enemies/noryang_ironclad.tres"],
	["res://data/enemies/cc2_bamboo_mantis.tres", "res://data/enemies/cc_mantis_captain.tres"],
	["res://data/enemies/cc2_hopper_leader.tres", "res://data/enemies/cc_mantis_captain.tres"],
	["res://data/enemies/cc2_frog_elite.tres", "res://data/enemies/cc2_mouse.tres"],
	["res://data/enemies/cc2_old_frog.tres", "res://data/enemies/cc2_frog.tres"],
	["res://data/enemies/mk_ink_mantis.tres", "res://data/enemies/cc_mantis_captain.tres"],
	["res://data/enemies/mk_beetle_drummer.tres", "res://data/enemies/cc_mantis_captain.tres"],
	["res://data/enemies/mk_squirrel_elite.tres", "res://data/enemies/mk_mouse.tres"],
	["res://data/enemies/mk_mantis_chief.tres", "res://data/enemies/mk_squirrel.tres"],
]

const ALL := ["base", "fz_gap", "fz_rec", "fz_sum", "fz_mid", "bs_pre", "fz_long", "combo1", "dash_first", "k_a", "k_ad", "k_b", "k_c", "k_cd", "k_e", "spd_old", "nojump", "nothrow", "nodev", "nob3", "nocry", "nogroup", "nopromo", "noguest"]

static var _base := {}


static func list() -> PackedStringArray:
	var v := str(OS.get_environment("HH_AP_VARIANTS")).split("-", false)
	return v if not v.is_empty() else PackedStringArray([""])


static func apply(_hero_path: String, st: StageTheme, v: String) -> void:
	if v != "":
		SimDashFirst.ON = v == "dash_first" or OS.get_environment("HH_HUMAN_PROFILE") == "dash_first"  # 사람 봇 빠지고 치기형 (메인 12-08) — 게임 값은 그대로
	if v == "" or st == null or v == "dash_first":
		_restore()
		return
	_restore()
	if v.begins_with("sb_"):
		_band(v)
		return
	assert(v in ALL, "모르는 변형 " + v)
	var feel: BossFeelData = st.boss.boss_feel if st.boss else null
	var fz: BossFrenzyData = feel.frenzy if feel else null
	if v == "noguest":  # 떠도는 적장 짝 (12-08): 이 전장 손님 표 끔
		if st.waves:
			_keep(st.waves, "guests")
			st.waves.guests = null
		print("[vs-variant] ns noguest")
		return
	if v == "nopromo":  # 승급 재사용 짝 (12-08): 이 전장 물결·중간 셋의 승급 사본을 원래 적으로 되돌림
		var back := {}
		for pr in PROMO_BACK:
			back[load(pr[0])] = load(pr[1])
		for w: WaveData in (st.waves.waves if st.waves else []):
			for prop in ["enemies", "elite_group"]:
				var arr: Array = w.get(prop)
				if arr.any(func(x: EnemyData) -> bool: return back.has(x)):
					_keep(w, prop)
					var out: Array[EnemyData] = []
					for x: EnemyData in arr:
						out.append(back.get(x, x))
					w.set(prop, out)
		print("[vs-variant] ns nopromo")
		return
	if v == "nogroup":  # 대마도 무리 뛰어내리기 짝 (12-08): 박자 끔 (누더기 왜구 찌르기만)
		var w := load("res://data/enemies/tsushima_wako.tres") as EnemyData
		_keep(w, "group_charge")
		w.group_charge = null
		print("[vs-variant] ns nogroup")
		return
	if v == "nocry":  # 신라 떼 함성 돌격 짝 (12-08): 고참 외침 끔
		var vet := load("res://data/enemies/silla_wae_veteran.tres") as EnemyData
		_keep(vet, "group_charge")
		vet.group_charge = null
		print("[vs-variant] ns nocry")
		return
	if v == "nob3":  # 3묶음 짝 (12-08): 요동 창·공병·기병, 신라 창 장·뛰는 졸병을 예전으로
		var old := (load("res://data/enemies/yodong_soldier.tres") as EnemyData).attack
		var old_s := (load("res://data/enemies/silla_wae_soldier.tres") as EnemyData).attack
		for pr in [["res://data/enemies/yodong_spear.tres", old], ["res://data/enemies/yodong_sapper.tres", old], ["res://data/enemies/silla_wae_jumper.tres", old_s]]:
			var d := load(pr[0]) as EnemyData
			_keep(d, "attack")
			d.attack = pr[1]
		for path in ["res://data/enemies/yodong_rider.tres", "res://data/enemies/silla_spear.tres"]:
			var r := load(path) as EnemyData
			for o: Object in [r] + Array(r.phases):
				var pats: Array = o.get("patterns")
				if pats.is_empty():
					continue
				_keep(o, "patterns")
				var keep: Array[EnemyAttackData] = []
				for x: EnemyAttackData in pats:
					if x.draw_name != "말 위 회전 베기" and x.draw_name != "3단 찌르기":
						keep.append(x)
				o.set("patterns", keep)
		print("[vs-variant] ns nob3")
		return
	if v == "nodev":  # 2장 정예 장치 짝 (12-08): 낭인 발도 일섬 빼기, 철갑 정면 막기·느린 돌기 끔
		var r := load("res://data/enemies/tsushima_ronin.tres") as EnemyData
		for o: Object in [r] + Array(r.phases):
			var pats: Array = o.get("patterns")
			if pats.is_empty():
				continue
			_keep(o, "patterns")
			var keep: Array[EnemyAttackData] = []
			for x: EnemyAttackData in pats:
				if x.draw_name != "발도 일섬":
					keep.append(x)
			o.set("patterns", keep)
		var b := (load("res://data/enemies/noryang_ironclad.tres") as EnemyData).behaviour
		for kv in [["front_guard_deg", 0.0], ["guard_opens_on_attack", false], ["turn_rate_deg", 0.0]]:
			_keep(b, kv[0])
			b.set(kv[0], kv[1])
		print("[vs-variant] ns nodev")
		return
	if v == "nothrow":  # 대마도 왜구 던지기 짝 (중간·정예 12-08): 삿갓·모래빛 왜구를 예전 찌르기로
		for path in ["res://data/enemies/tsushima_wako_a.tres", "res://data/enemies/tsushima_wako_c.tres"]:
			var t := (load(path) as EnemyData).attack as EnemyAttackData
			for kv in [["kind", EnemyAttackData.Kind.THRUST], ["trigger_range", 170.0], ["windup", 0.6], ["cooldown", 1.8], ["recovery", 0.35], ["radius", 80.0], ["length", 170.0], ["width", 50.0], ["lob", null], ["patch", null], ["shot_look", null], ["hit_slow", 1.0], ["hit_slow_time", 0.0]]:
				_keep(t, kv[0])
				t.set(kv[0], kv[1])
		print("[vs-variant] ns nothrow")
		return
	if v == "nojump":  # 대마도 왜구 뛰어내리기 짝 (중간·정예 12-08): 예전 찌르기
		var w := load("res://data/enemies/tsushima_wako.tres") as EnemyData
		var t := w.attack as EnemyAttackData
		for kv in [["leap", false], ["kind", EnemyAttackData.Kind.THRUST], ["trigger_range", 170.0], ["windup", 0.6], ["cooldown", 1.8], ["recovery", 0.35], ["radius", 80.0], ["length", 170.0], ["width", 50.0]]:
			_keep(t, kv[0])
			t.set(kv[0], kv[1])
		print("[vs-variant] ns nojump")
		return
	if v == "spd_old":  # 우두머리 속도 짝 (중간·정예 12-08): 예전 걷기/쫓기 85/170
		if st.boss:
			_keep(st.boss, "move_speed")
			st.boss.move_speed = 85.0
		if feel:
			_keep(feel, "chase_speed")
			feel.chase_speed = 170.0
		print("[vs-variant] ns spd_old")
		return
	if v.begins_with("k_"):
		_knob(feel, fz, v)
		print("[vs-variant] ns %s frenzy %s" % [v, str(fz != null)])
		return
	match v:
		"fz_gap":
			if fz:
				_mul(fz, "cooldown_mult", 0.8)
				if fz.cooldown_mult_normal >= 0.0:
					_mul(fz, "cooldown_mult_normal", 0.8)
		"fz_rec":
			if fz:
				_mul(fz, "recovery_mult", 0.8)
		"fz_long":
			if fz:
				_mul(fz, "hp_frac", 1.6)
		"combo1":
			if fz:
				_mul(fz, "recovery_mult", 0.8)
				_mul(fz, "hp_frac", 1.6)
		"fz_sum":
			if fz:
				_mul(fz, "summon_every", 2.0 / 3.0)
				_mul(fz, "summon_every_hard", 2.0 / 3.0)
		"fz_mid":
			if fz and not fz.mid_by_level.is_empty():
				_keep(fz, "mid_by_level")
				var a := fz.mid_by_level.duplicate()
				for i in a.size():
					a[i] += 1
				fz.mid_by_level = a
		"bs_pre":
			var cut: float = fz.hp_frac if fz else 0.0
			for ph: BossPhaseData in st.boss.phases:
				if ph and ph.hp_frac > cut:
					_mul(ph, "cooldown_mult", 0.85)
	print("[vs-variant] ns %s frenzy %s" % [v, str(fz != null)])


static func _mul(o: Object, prop: String, k: float) -> void:
	_keep(o, prop)
	o.set(prop, float(o.get(prop)) * k)


static func _keep(o: Object, prop: String) -> void:
	for b in _base.keys():
		if b[0] == o and b[1] == prop:
			return
	_base[[o, prop]] = o.get(prop)


static func _restore() -> void:
	for k in _base.keys():
		if is_instance_valid(k[0]):
			k[0].set(k[1], _base[k])
	_base.clear()
	StatBands.table = null


const SB_TIER := {"elite": StatBandRow.Tier.ELITE, "mid": StatBandRow.Tier.MID, "boss": StatBandRow.Tier.BOSS, "frenzy": StatBandRow.Tier.FRENZY}
const SB_STAT := {"hp": "hp", "dmg": "damage", "as": "attack_speed", "mv": "move"}


## sb_<tier>_<stat>_<k>: 능력치 배율 표를 줄 하나짜리로 갈아 끼움 (다음 판 앞 _restore가 null로).
static func _band(v: String) -> void:
	var p := v.split("_")
	assert(p.size() == 4 and SB_TIER.has(p[1]) and SB_STAT.has(p[2]) and p[3].is_valid_float(), "모르는 배율 변형 " + v)
	var r := StatBandRow.new()
	r.tier = SB_TIER[p[1]]
	r.set(SB_STAT[p[2]], float(p[3]))
	var t := EnemyStatBands.new()
	t.rows.append(r)
	StatBands.table = t
	print("[vs-variant] sb %s tier %d %s %.2f" % [v, r.tier, SB_STAT[p[2]], float(p[3])])


## 우두머리 손잡이 A~E (메인 12-08): 그 우두머리 feel에 데이터를 달거나 (A·B·C) 광폭 값을 바꿈 (E). D는 A·C의 부르기 확률.
static func _knob(feel: BossFeelData, fz: BossFrenzyData, v: String) -> void:
	if feel == null:
		return
	match v:
		"k_a", "k_ad":
			_keep(feel, "breakout")
			var a := (load("res://data/combat/boss_breakout.tres") as BossBreakoutData).duplicate() as BossBreakoutData
			if v == "k_a":
				a.call_chance_by_mode = PackedFloat32Array([0.0])
			feel.breakout = a
		"k_b":
			_keep(feel, "spacing")
			feel.spacing = load("res://data/combat/boss_spacing.tres")
		"k_c", "k_cd":
			_keep(feel, "evade")
			var c := (load("res://data/combat/boss_evade.tres") as BossEvadeData).duplicate() as BossEvadeData
			if v == "k_c":
				c.call_chance_by_mode = PackedFloat32Array([0.0])
			feel.evade = c
		"k_e":
			if fz:
				_keep(fz, "mid_next_by_level")
				fz.mid_next_by_level = PackedInt32Array([0, 1, 2])
