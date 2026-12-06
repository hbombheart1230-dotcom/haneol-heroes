class_name ApVariants
extends RefCounted
## 자동 조작 같은 러너 짝 비교 (측정 전용): 캐시된 전장·적 자원을 판마다 고쳐 같은 씨앗을 번갈아 돈다 (다음 판 앞에 원래대로).
## HH_AP_VARIANTS = a-b-c (빈 칸 = 하나도 안 바꿈). 게임 값 파일은 안 바꾼다.
## 북극성 '잡몹은 쓸고 우두머리는 빡세게' (메인·사용자 12-07): 3물결 중간 셋 압박 ↓ · 우두머리 광폭 전 압박 ↑, 짝 하나에 변수 하나.
##   ns_base   그대로
##   ns_tcap1  3물결 중간 셋이 한 번에 하나만 예고 (elite_group 모두 boss_feel.group_windup_cap 0 → 1) — 박자 손잡이, 수치 그대로
##   ns_bcd85  우두머리 광폭 전 단계(hp_frac > 광폭 문턱)의 공격 틈 cooldown_mult ×0.85 — 박자 손잡이, 수치 그대로
##   ns_both   둘 다

static var _base := {}


static func list() -> PackedStringArray:
	var v := str(OS.get_environment("HH_AP_VARIANTS")).split("-", false)
	return v if not v.is_empty() else PackedStringArray([""])


static func apply(_hero_path: String, st: StageTheme, v: String) -> void:
	if v == "" or st == null:
		return
	_restore()
	var trio := v in ["ns_tcap1", "ns_both"]
	var boss := v in ["ns_bcd85", "ns_both"]
	var w3: WaveData = st.waves.waves[2] if st.waves and st.waves.waves.size() > 2 else null
	if trio and w3:
		for e: EnemyData in w3.elite_group:
			if e and e.boss_feel and e.boss_feel.group_windup_cap == 0:
				_keep(e.boss_feel, "group_windup_cap")
				e.boss_feel.group_windup_cap = 1
	if boss and st.boss:
		var fz: float = st.boss.boss_feel.frenzy.hp_frac if st.boss.boss_feel and st.boss.boss_feel.frenzy else 0.0
		for ph: BossPhaseData in st.boss.phases:
			if ph and ph.hp_frac > fz:
				_keep(ph, "cooldown_mult")
				ph.cooldown_mult *= 0.85
	print("[vs-variant] ns %s trio_cap %s boss_cd %s" % [v, str(trio), str(boss)])


static func _keep(o: Object, prop: String) -> void:
	var k := [o, prop]
	for b in _base.keys():
		if b[0] == o and b[1] == prop:
			return
	_base[k] = o.get(prop)


static func _restore() -> void:
	for k in _base.keys():
		if is_instance_valid(k[0]):
			k[0].set(k[1], _base[k])
	_base.clear()
