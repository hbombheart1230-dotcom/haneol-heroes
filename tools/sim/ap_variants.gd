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
##   v4_off  적 다양화 4묶음 끔 (probe/v4-myeong, 18.6 위 — k_* 손잡이는 이 가지에 feat/boss-smarts가 없어 뺌)
##   dash_first  게임 그대로, 사람 봇만 빠지고 치기형 (SimDashFirst, 사용자 12-08)
## 이어치기(chain_once)는 보통에 쓰지 않음 (사용자 12-04) — 어려움 이상은 이미 켜져 있어 손잡이에서 뺌.

const ALL := ["base", "fz_gap", "fz_rec", "fz_sum", "fz_mid", "bs_pre", "fz_long", "combo1", "dash_first", "k_a", "k_ad", "k_b", "k_c", "k_cd", "k_e", "v4_off", "v4_nomirror"]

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
	if v == "v4_nomirror":  # 4묶음 중 그림자 사본만 끔 (닌자·대형은 켬)
		var sh := load("res://data/enemies/myeong_shadow.tres") as EnemyData
		_keep(sh, "mirror_copy")
		sh.mirror_copy = null
		print("[vs-variant] ns v4_nomirror")
		return
	if v == "v4_off":  # 적 다양화 4묶음 짝 (명량·한산 12-08): 예전 닌자 찌르기·대형 한꺼번에·그림자 사본 없음
		_v4_off()
		print("[vs-variant] ns v4_off")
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


## 4묶음 끔: 해골·검은 자객 공격을 졸병 찌르기로, 명량 십자·한산 세 줄을 한 줄 한꺼번에(한산 본), 그림자 사본 없음.
static func _v4_off() -> void:
	var soldier := (load("res://data/enemies/waegun_soldier.tres") as EnemyData).attack
	for id in ["myeong_skull_ninja", "myeong_dark_ninja"]:
		var e := load("res://data/enemies/%s.tres" % id) as EnemyData
		_keep(e, "attack")
		_keep(e, "preferred_range")
		e.attack = soldier
		e.preferred_range = 0.0
	var sh := load("res://data/enemies/myeong_shadow.tres") as EnemyData
	_keep(sh, "mirror_copy")
	sh.mirror_copy = null
	for f in ["myeong_gunner_cross", "myeong_gunner_cross_w1", "hansan_gunner_line", "hansan_gunner_line_w1"]:
		var d := load("res://data/formations/%s.tres" % f) as FormationData
		for kv in [["shape", FormationData.Shape.LINE], ["spacing", 64.0], ["rows", 1], ["fire_groups", 1], ["group_sfx", &""]]:
			_keep(d, kv[0])
			d.set(kv[0], kv[1])
