class_name SynergyMark
extends SynergyEffect
## 표식 짝: mark_skill에 맞은 적에게 mark_time초 표식, 표식 있는 적은 bonus_skill 피해가 bonus_mult배.
## 예: 순신 파도격(젖음) → 해일검기. 다른 영웅도 같은 틀 (광개토 벽력돌파 감전 → 낙뢰 등).

@export var mark_skill: StringName = &""
@export var mark_tag: StringName = &"mark"
@export var mark_time: float = 4.0
@export var mark_label: String = ""
@export var bonus_skill: StringName = &""
@export var bonus_mult: float = 1.5
## 표식 있는 적에게 처음 더 세게 들어갈 때 적 위에 띄울 글 (표식마다 한 번).
@export var bonus_label: String = ""
@export var color: Color = Color(0.55, 0.85, 1.0)
@export var ring_radius: float = 46.0

@export_group("보이기 (기본 꺼짐, 2026-12-02 시안 — 아침에 사용자가 고름)")
## (가) 표식이 남은 동안 적 몸에서 방울·발밑 웅덩이 (SynergyMarkLayer). 색은 표식마다 (젖음은 흰 거품 — 한산 청록 갑판에서 물빛은 묻힌다).
@export var show_drips: bool = false
@export var drip_color: Color = Color(0.95, 0.97, 1.0, 0.9)
@export var drip_count: int = 3
@export var drip_size: float = 3.5
@export var drip_speed: float = 1.6
## (나) 센 타마다 (첫 번만이 아니라) 튀는 방울 + 고리.
@export var show_splash: bool = false
@export var splash_color: Color = Color(0.95, 0.97, 1.0, 1.0)
@export var splash_count: int = 8
## (다의 셋째) 표식 있는 적이 있는 동안 bonus_skill 단추 둘레가 빛난다 (SkillButtonDrawer) — '지금 그 기술'.
@export var glow_button: bool = false
@export var glow_color: Color = Color(0.95, 0.97, 1.0, 0.85)


## 짝패 시계: 적 공격과 같은 시계 (게임은 실제 시각 그대로, 시뮬·자동 조작은 판 시각). 예전엔 늘 실제 벽시계라
## 시뮬에선 표식이 판 내내, ×4 자동 조작에선 4배 길게 남았다 (sim_parity_12-03 2절 #1).
static func now() -> float:
	return EnemyAttack.now_sec()


func _key() -> StringName:
	return StringName("syn_" + String(mark_tag))


## 배율을 곱하고 남은 소수 (적마다 다음 타로 넘김): 대장을 무는 풀벌레 한 입은 1이라 ×1.4가 늘 1로 반올림돼 짝이 하나도 안 먹었다 (30 패 검토).
func _carry_key() -> StringName:
	return StringName(String(_key()) + "_carry")


func marked(en: Enemy) -> bool:
	return is_instance_valid(en) and float(en.get_meta(_key(), -1.0)) > now()


func mark(ctx: SkillContext, en: Enemy) -> void:
	var fresh := not marked(en)
	en.set_meta(_key(), now() + mark_time)
	if (show_drips or glow_button) and ctx.fx:
		var layer := SynergyMarkLayer.ensure(ctx.fx)
		if layer:
			layer.track(en, self)
	if fresh:
		en.set_meta(StringName(String(_key()) + "_told"), false)
		if ctx.fx:
			ctx.fx.add_ring(en.global_position, ring_radius, 0.35, color)
			if mark_label != "":
				ctx.fx.add_label(en.global_position - Vector2(0, 70), mark_label, color)


func adjust(ctx: SkillContext, en: Enemy, dmg: int) -> int:
	var id := ctx.skill.id if ctx.skill else &""
	if id == mark_skill:
		mark(ctx, en)
	elif id == bonus_skill and marked(en):
		_tell(ctx, en)
		_splash(ctx, en)
		var exact := dmg * bonus_mult + float(en.get_meta(_carry_key(), 0.5))  # 0.5부터: 첫 타는 반올림 그대로
		en.set_meta(_carry_key(), exact - floorf(exact))
		return floori(exact)
	return dmg


## 탄이 직접 넣은 첫 타에도 배율을 맞춘다 (나머지 긁기 타는 SkillContext.hit을 지나며 adjust로 커진다).
func on_projectile_hit(ctx: SkillContext, p: Projectile, en: Enemy) -> void:
	if ctx.skill == null or ctx.skill.id != bonus_skill or not marked(en) or en.health == null:
		return
	var extra := roundi(p.damage * (bonus_mult - 1.0))
	if extra > 0 and en.health.is_alive():
		en.health.damage(extra)
		_tell(ctx, en)
		_splash(ctx, en)


func _tell(ctx: SkillContext, en: Enemy) -> void:
	var k := StringName(String(_key()) + "_told")
	if bool(en.get_meta(k, false)):
		return
	en.set_meta(k, true)
	if ctx.fx:
		ctx.fx.add_ring(en.global_position, ring_radius * 1.6, 0.4, color)
		if bonus_label != "":
			ctx.fx.add_label(en.global_position - Vector2(0, 100), bonus_label, color)


## (나) 센 타마다 튀는 방울 + 고리 (show_splash, 기본 꺼짐).
func _splash(ctx: SkillContext, en: Enemy) -> void:
	if not show_splash or ctx.fx == null or not is_instance_valid(en):
		return
	ctx.fx.add_ring(en.global_position, ring_radius * 0.9, 0.3, splash_color)
	for i in splash_count:
		ctx.fx.add_spark(en.global_position + Vector2.from_angle(-PI * 0.5 + (i - splash_count * 0.5) * 0.35) * 24.0, splash_color)
