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
##   dash_first  게임 그대로, 사람 봇만 빠지고 치기형 (SimDashFirst, 사용자 12-08)
## 이어치기(chain_once)는 보통에 쓰지 않음 (사용자 12-04) — 어려움 이상은 이미 켜져 있어 손잡이에서 뺌.

const ALL := ["base", "fz_gap", "fz_rec", "fz_sum", "fz_mid", "bs_pre", "fz_long", "combo1", "dash_first", "beat_off", "giant_old", "boss_prev", "raid_off"]

static var _base := {}


static func list() -> PackedStringArray:
	var v := str(OS.get_environment("HH_AP_VARIANTS")).split("-", false)
	return v if not v.is_empty() else PackedStringArray([""])


static func apply(_hero_path: String, st: StageTheme, v: String) -> void:
	if v != "":
		SimDashFirst.ON = v == "dash_first"  # 사람 봇 빠지고 치기형 (메인 12-08) — 게임 값은 그대로
	if v == "" or st == null or v == "dash_first":
		_restore()
		return
	_restore()
	if v.begins_with("gk_"):  # 고정 거대형 손잡이 (12-08): gk_<체력>_<닫힘 피해 %> — 구루시마 체력·뱃전 높을 때 받는 피해
		var p := v.split("_")
		_keep(st.boss, "max_hp")
		st.boss.max_hp = int(p[1])
		var g: FixedGiantData = st.boss.boss_feel.fixed_giant
		_keep(g, "closed_mult")
		g.closed_mult = float(p[2]) / 100.0
		print("[vs-variant] ns %s" % v)
		return
	if v.begins_with("ac_"):  # 무력화 체크 손잡이 (C안 12-09): ac_<평소 갑옷 %>_<체크 갑옷 %>_<체크 ×10초>_<체크 깎기 배>_<무력화 피해 %>_<무력화 ×10초>_<상한 %>
		var c := v.split("_")
		for pair in [["armor_mult", float(c[1]) / 100.0], ["check_armor", float(c[2]) / 100.0], ["check_time", float(c[3]) / 10.0],
				["check_chip_k", float(c[4])], ["break_damage_mult", float(c[5]) / 100.0], ["break_time", float(c[6]) / 10.0],
				["break_hp_cap", float(c[7]) / 100.0], ["growth", 1.15], ["lock_after", 2.0]]:
			_keep(BossBreak.DATA, pair[0])
			BossBreak.DATA.set(pair[0], pair[1])
		print("[vs-variant] ns %s" % v)
		return
	if v.begins_with("ag_"):  # 갑옷 손잡이 (12-09): ag_<갑옷 %>_<무력화 피해 %>_<무력화 ×10초>_<게이지 깎기 ×10배>_<커짐 %>_<잠금 초>[_<무력화 한 번 체력 상한 %>]
		var g := v.split("_")
		var k := float(g[4]) / 10.0
		for pair in [["armor_mult", float(g[1]) / 100.0], ["break_damage_mult", float(g[2]) / 100.0], ["break_time", float(g[3]) / 10.0],
				["damage_k", BossBreak.DATA.damage_k * k], ["stun_per_sec", BossBreak.DATA.stun_per_sec * k], ["slow_per_sec", BossBreak.DATA.slow_per_sec * k],
				["shake_chip", BossBreak.DATA.shake_chip * k], ["growth", float(g[5]) / 100.0], ["lock_after", float(g[6])],
				["break_hp_cap", float(g[7]) / 100.0 if g.size() > 7 else 0.0]]:
			_keep(BossBreak.DATA, pair[0])
			BossBreak.DATA.set(pair[0], pair[1])
		print("[vs-variant] ns %s" % v)
		return
	assert(v in ALL or v.begins_with("rk_") or v.begins_with("gm_"), "모르는 변형 " + v)
	if v == "boss_prev":  # 중복 돌진 짝 (12-08): 우두머리를 빼기 전 자료(큰 박자 가지 4bc200b6)로
		_keep(st, "boss")
		st.boss = load("res://tools/sim/probe_data/%s_prev.tres" % st.boss.id)
		print("[vs-variant] ns boss_prev")
		return
	if v.begins_with("gm_"):  # 우두머리별 무력화 게이지 크기 (12-08): gm_<배율 ×100>
		var feel_g: BossFeelData = st.boss.boss_feel if st.boss else null
		if feel_g:
			_keep(feel_g, "break_gauge_mult")
			feel_g.break_gauge_mult = float(v.split("_")[1]) / 100.0
		print("[vs-variant] ns %s" % v)
		return
	if v.begins_with("rk_"):  # 레이드 손잡이 (12-08): rk_<카운터 깎기 %>_<기술 배율 ×10>_<다시 차기 ‰/초>_<무력화 피해 %>_<무력화 뒤 잠금 초>[_<피해 몫 %>]
		var q := v.split("_")
		for pair in [[BossCounter.DATA, "chip_frac", float(q[1]) / 100.0], [BossBreak.DATA, "heavy_mult", float(q[2]) / 10.0],
				[BossBreak.DATA, "regen_per_sec", float(q[3]) / 1000.0], [BossBreak.DATA, "break_damage_mult", float(q[4]) / 100.0],
				[BossBreak.DATA, "lock_after", float(q[5])]] + ([[BossBreak.DATA, "damage_k", float(q[6]) / 100.0]] if q.size() > 6 else []) 				+ ([[BossBreak.DATA, "stun_per_sec", float(q[7]) / 1000.0], [BossBreak.DATA, "slow_per_sec", 0.08 * float(q[7]) / 140.0]] if q.size() > 7 else []) 				+ ([[BossBreak.DATA, "shake_chip", float(q[8]) / 1000.0]] if q.size() > 8 else []):  # _<묶임 ‰/초 (느려짐은 같은 비율)>_<떨쳐냄 ‰>
			_keep(pair[0], pair[1])
			(pair[0] as Resource).set(pair[1], pair[2])
		print("[vs-variant] ns %s" % v)
		return
	if v == "raid_off":  # 레이드 짝 (12-08): 무력화 게이지·카운터 신호 끔 (옛 짧은 기절 규칙)
		_keep(BossBreak.DATA, "enabled")
		BossBreak.DATA.set("enabled", false)
		_keep(BossCounter.DATA, "window")
		BossCounter.DATA.set("window", 0.0)
		print("[vs-variant] ns raid_off")
		return
	if v == "giant_old":  # 큰 박자 짝 (12-08): 명량 구루시마를 18.6 자료로 (고정 거대형 전)
		_keep(st, "boss")
		st.boss = load("res://tools/sim/probe_data/kurushima_18_6.tres")
		print("[vs-variant] ns giant_old")
		return
	var feel: BossFeelData = st.boss.boss_feel if st.boss else null
	var fz: BossFrenzyData = feel.frenzy if feel else null
	match v:
		"beat_off":  # 큰 박자 짝 (12-08): 큰 박자만 끔
			if feel:
				_keep(feel, "big_beat")
				feel.big_beat = null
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
