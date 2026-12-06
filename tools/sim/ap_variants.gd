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
##   nostat   지옥 한 안에서 2차 수치(DifficultyData.stats) 끔 = 영리함만
##   smartonly 수치 끔 + e1·e2를 이 우두머리에 (지옥 단계 쉬는 틈 ×0.8, 단계 넘김 중간 우두머리 지옥 칸 2) — 명량·요동용
##   nosmart  지옥 한 안에서 e1·e2 끔 (지옥 단계 쉬는 틈 ÷0.8, 단계 넘김 중간 우두머리 지옥 칸 −1) = 수치만
## 이어치기(chain_once)는 보통에 쓰지 않음 (사용자 12-04) — 어려움 이상은 이미 켜져 있어 손잡이에서 뺌.

const ALL := ["base", "fz_gap", "fz_rec", "fz_sum", "fz_mid", "bs_pre", "fz_long", "combo1", "nostat", "nosmart", "smartonly"]

static var _base := {}


static func list() -> PackedStringArray:
	var v := str(OS.get_environment("HH_AP_VARIANTS")).split("-", false)
	return v if not v.is_empty() else PackedStringArray([""])


static func apply(_hero_path: String, st: StageTheme, v: String) -> void:
	if v == "" or st == null:
		return
	_restore()
	assert(v in ALL, "모르는 변형 " + v)
	var feel: BossFeelData = st.boss.boss_feel if st.boss else null
	var fz: BossFrenzyData = feel.frenzy if feel else null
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
		"nostat", "smartonly":
			for d in DifficultyList.get_default().entries:
				if d and d.level == 2:
					_keep(d, "stats")
					var none: Array[DifficultyStatsData] = []
					d.stats = none
			if v == "smartonly" and feel and feel.extra_phase:
				_mul(feel.extra_phase, "cooldown_mult", 0.8)
				_keep(feel, "phase_mids_by_mode")
				feel.phase_mids_by_mode = PackedInt32Array([0, 0, 2])
		"nosmart":
			if feel and feel.extra_phase:
				_mul(feel.extra_phase, "cooldown_mult", 1.25)
			if feel and feel.phase_mids_by_mode.size() > 2:
				_keep(feel, "phase_mids_by_mode")
				var pm := feel.phase_mids_by_mode.duplicate()
				pm[2] = maxi(pm[2] - 1, 0)
				feel.phase_mids_by_mode = pm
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
