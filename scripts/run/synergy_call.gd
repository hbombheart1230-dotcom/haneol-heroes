class_name SynergyCall
extends SynergyEffect
## 짝패의 효과 (32, 메인 12-25): 앞 기술이 뒷 기술을 부른다. trigger_slot의 기술이 나가면 delay초 뒤 영웅 자리에서
## call_slot의 기술이 0장 크기 그대로 한 번 더 나간다 (피해 × call_mult). 새 그림은 없고 있는 두 기술의 그림이 이어진다.
## 한 번 부르면 lock초는 다시 안 부른다. 쉬는 시간은 뒷 기술과 따로 (캐스터를 거치지 않고 진행을 바로 낸다).
## 순신 물결 탄 칼바람 = 파도격(dash) 뒤 칼바람(charge), 울돌목의 용 = 울돌목(counter) 뒤 해룡참(tap).

@export var trigger_slot: StringName = &"dash"
@export var call_slot: StringName = &"charge"
@export var delay: float = 0.4
@export var call_mult: float = 0.5
@export var lock: float = 3.0
## 부를 때 영웅 위에 띄울 글 (비면 없음).
@export var label: String = ""
@export var color: Color = Color(0.55, 0.85, 1.0)
## 부르는 기술을 채운 힘으로 (칼바람은 모은 만큼 나가는 기술).
@export var call_charge: float = 1.0


func _key() -> StringName:
	return StringName("syn_call_" + String(trigger_slot) + "_" + String(call_slot))


func on_cast(ctx: SkillContext, _charge: float) -> SkillRun:
	var d := call_def(ctx)
	if d == null:
		return null
	var now := SynergyMark.now()
	if float(ctx.player.get_meta(_key(), -INF)) > now:
		return null
	ctx.player.set_meta(_key(), now + lock)
	if ctx.fx and label != "":
		ctx.fx.add_label(ctx.player.global_position - Vector2(0, 120), label, color)
	return SynergyEcho.EchoRun.new(ctx, zero_card(ctx, d), call_charge, delay)


## 부를 기술 = 카드가 하나도 안 얹힌 0장 기술 (크기표·충전 몫·성장은 정상 시전과 같게) × call_mult, 한 번만 (아스트라 12-27 7번).
## 강화된 기술을 베끼면 크기가 어긋나고 변형 속성이 섞인다.
func zero_card(ctx: SkillContext, now: SkillDef) -> SkillDef:
	var base := ctx.player.get_meta(RunBuild.META_BASE_HERO, null) as HeroData
	var z := (base.kit.get(call_slot) as SkillDef) if base != null and base.kit != null else null
	z = (z if z != null else now).duplicate() as SkillDef  # 원본을 건드리지 않는다
	var scale := call_mult
	if call_slot == &"charge" and z.charge_scaling:
		scale *= z.charge_scaling.damage_mult(call_charge, z.vfx_level)
	return SkillGrowthData.get_default().scaled_def(TapCombo.scaled_def(z, scale))


## 지금 나가는 기술이 부르는 기술이면 부를 기술 (아니면 null).
func call_def(ctx: SkillContext) -> SkillDef:
	if ctx == null or ctx.skill == null or ctx.player == null or ctx.player.hero == null or ctx.player.hero.kit == null:
		return null
	var kit := ctx.player.hero.kit
	var trig := kit.get(trigger_slot) as SkillDef
	var called := kit.get(call_slot) as SkillDef
	if trig == null or called == null or ctx.skill.id != trig.id or ctx.skill.id == called.id:
		return null
	return called
