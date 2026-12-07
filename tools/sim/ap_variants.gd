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
## 메인 12-07 북극성 "잡몹은 쓸어버리고 우두머리는 빡세게" — 졸병에서 우두머리로 어려움 옮기기:
##   fz_cc    광폭 새 기술: 뽑기 묶음의 제어 기술(control 꼴) 하나를 광폭 목록에 (BossFrenzyData.add_tag)
##   fz_wind  광폭 예고 ×0.8 (windup_mult, 바닥 windup_min 0.8→0.7)
##   w12      1·2물결 졸병 수 ×3/4 (넷째마다 하나 뺌, first_count도 넘지 않게)
##   sh3·sh5  광폭 밀고 당기기 (사용자 12-08): shove_every 3초·5초, 붙으면 밀기·멀면 당기기 (BossFrenzyShove)
##   sh3_w12·sh5_w12  위 + w12
##   k_a·k_ad  빠져나오기 A (부르기 D 없이·있이), k_b 거리 맞추기 B, k_c·k_cd 회피 C (D 없이·있이), k_e 광폭 중간 우두머리 E (mid_next_by_level 0·1·2)
##   (메인 12-08 사용자 승인, feat/boss-smarts — 데이터는 data/combat/boss_*.tres, 이 짝에서만 우두머리에 단다)
##   dash_first  게임 그대로, 사람 봇만 빠지고 치기형 (SimDashFirst, 사용자 12-08)
##   en·sh3_en·sh5_en·sh3_en_w12  광폭 시작 크게 밀기·당기기 ×1.8 (shove_enter_mult, 사용자 12-08) 더함
##   cc_w12   fz_cc + w12 / wind_w12 fz_wind + w12 (판 전체를 띠에 두고 옮긴 꼴)
## 이어치기(chain_once)는 보통에 쓰지 않음 (사용자 12-04) — 어려움 이상은 이미 켜져 있어 손잡이에서 뺌.

const ALL := ["base", "fz_gap", "fz_rec", "fz_sum", "fz_mid", "bs_pre", "fz_long", "combo1", "fz_cc", "fz_wind", "w12", "cc_w12", "wind_w12", "sh3", "sh5", "sh3_w12", "sh5_w12", "en", "sh3_en", "sh5_en", "sh3_en_w12", "dash_first", "k_a", "k_ad", "k_b", "k_c", "k_cd", "k_e"]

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
	assert(v in ALL, "모르는 변형 " + v)
	var feel: BossFeelData = st.boss.boss_feel if st.boss else null
	var fz: BossFrenzyData = feel.frenzy if feel else null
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
		"fz_cc", "fz_wind", "w12", "cc_w12", "wind_w12", "sh3", "sh5", "sh3_w12", "sh5_w12", "en", "sh3_en", "sh5_en", "sh3_en_w12":
			if fz and "en" in v.split("_"):
				_keep(fz, "shove_enter_mult")
				fz.shove_enter_mult = 1.8
			if fz and v.begins_with("sh"):
				_keep(fz, "shove_every")
				fz.shove_every = 3.0 if v.begins_with("sh3") else 5.0
			if fz and v in ["fz_cc", "cc_w12"]:
				_keep(fz, "add_tag")
				fz.add_tag = "control"
			if fz and v in ["fz_wind", "wind_w12"]:
				_mul(fz, "windup_mult", 0.8)
				_keep(fz, "windup_min")
				fz.windup_min = 0.7
			if v.ends_with("w12") and st.waves:
				for i in mini(2, st.waves.waves.size()):
					var w: WaveData = st.waves.waves[i]
					_keep(w, "enemies")
					_keep(w, "first_count")
					var keep: Array[EnemyData] = []
					for k in w.enemies.size():
						if k % 4 != 3:
							keep.append(w.enemies[k])
					w.enemies = keep
					w.first_count = mini(w.first_count, keep.size())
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
