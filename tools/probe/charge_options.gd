class_name ChargeOptions
extends RefCounted
## 기 모으기 방안 묶음 (메인 12-08 '3칸 가득이면 화면 잡몹은 거의 다 쓸리고 우두머리에게도 큰 한 방'): 찍기·계산 도구가
## HH_CHARGE_OPT=<이름>으로 그 영웅의 4번 기술 데이터를 판 안에서만 바꾼다 (데이터 파일은 그대로). 사용자가 고른 뒤 데이터로 옮긴다.
## 공통 '피해 계단' = ChargeScaling.fill_damage(칸) × growth_damage(강화 단계): 칸이 찰 때마다·단계가 오를 때마다 한 대가 커진다.

## 강화 단계 0~4 피해 배율 (깎지 않고 오르기만: 0단계는 지금 그대로).
const GROWTH := [1.0, 1.1, 1.2, 1.4, 1.55]


static func apply(def: SkillDef, opt: String) -> void:
	if opt == "" or def == null:
		return
	var cs: ChargeScaling = def.charge_scaling.duplicate() if def.charge_scaling else null
	if cs:
		def.charge_scaling = cs  # 사본에만 (다른 영웅·시험이 같은 자원을 쓰지 않게)
	var dmg := opt.contains("dmg")
	if def is LightningSkill and dmg:  # 광개토: 1칸 40 → 2칸 ×1.6 (가득도 ×1.6)
		_steps(cs, [1.0, 1.0, 1.6, 1.6])
	elif def is ConstellationSkill:
		if opt.contains("hold"):  # 세종: 별자리가 남는 시간 (0.55/0.70/0.90 → 1.0/1.6/2.4초), 남는 동안 0.3초마다 한 타 그대로
			def.set("hold_by_stage", PackedFloat32Array([0.4, 1.0, 1.6, 2.4]))
		if dmg:
			_steps(cs, [1.0, 1.0, 1.2, 1.0])
	elif def is CanvasSkill:
		if dmg:  # 사임당: 35 고정 → 1칸 35·2칸 ×1.6·가득 ×2.6
			_steps(cs, [1.0, 1.0, 1.6, 2.6])
		if opt.contains("ink"):  # 먹 독: 먹 자국(1.5/2.2/3.0초)이 0.25초마다 4
			def.set("mark_damage", 4)
	elif def is HaeilSkill:
		if dmg:  # 순신: 1칸 24 → ×1.8, 2칸 ×1.6, 가득 ×1.3
			_steps(cs, [1.0, 1.8, 1.6, 1.3])
		if opt.contains("back"):
			def.set("full_back", HaeilBack.Mode.BACKWASH)
		elif opt.contains("both"):
			def.set("full_back", HaeilBack.Mode.BOTH)


static func _steps(cs: ChargeScaling, fill: Array) -> void:
	if cs == null:
		return
	cs.fill_damage = PackedFloat32Array(fill)
	cs.growth_damage = PackedFloat32Array(GROWTH)
