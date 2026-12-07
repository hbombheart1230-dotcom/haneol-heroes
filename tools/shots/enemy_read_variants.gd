class_name EnemyReadVariants
extends RefCounted
## 적 흐림 연구 방안 미리보기 (도구 전용, 게임에 안 들어감): 적 자료를 복사해 바꾼 것을 돌려준다. 셰이더는 그대로,
## 이미 있는 자료 칸(sat_override·body_contrast·army_tint·ink_px_override…)만 바꾼다 — 넣을 때도 자료만 바꾸면 된다.
## 빨강은 몸에 안 쓴다 (예고 전용).
##   color  ② 굽기 대비: 채도 1.6배·대비 1.15배·살짝 밝게 (몸 전체)
##   role   ① 역할 색: 칼=쪽빛, 활·총=풀빛, 무거운=황토, 정예·중간=보랏빛, 대장=금빛 — 몸에 옅게 물들임 + 채도 1.3
##   ink    ③④ 실루엣: 졸병도 먹 테두리 1.5px, 정예·중간·대장은 1.12배 크게 + 먹 테두리 2.5px
##   role_ink  role + ink 둘 다

const ROLE_TINT := {
	"blade": Color(0.42, 0.5, 1.0),
	"shot": Color(0.45, 0.95, 0.55),
	"heavy": Color(1.0, 0.78, 0.35),
	"elite": Color(0.78, 0.55, 1.0),
	"captain": Color(1.0, 0.86, 0.4),
}


static func role_of(d: EnemyData) -> String:
	var id := String(d.id)
	if d.is_elite and d.boss_feel == null:
		return "captain"
	if d.is_elite:
		return "elite"
	for k in ["archer", "gunner", "bow", "grasshopper", "shot"]:
		if id.contains(k):
			return "shot"
	for k in ["heavy", "beetle"]:
		if id.contains(k):
			return "heavy"
	return "blade"


static func apply(variant: String, d: EnemyData) -> EnemyData:
	var c := d.duplicate() as EnemyData
	if variant in ["color"]:
		c.sat_override = 1.6
		c.body_contrast = d.body_contrast * 1.15
		c.body_lift = d.body_lift + 0.02
	if variant in ["role", "role_ink"]:
		c.army_tint = ROLE_TINT[role_of(d)]
		c.tint_mix = 0.32
		c.sat_override = maxf(d.sat_override, 1.3)
	# ② 다시 굽기: 왜군 칼잡이 시트만 영웅과 같은 먹 값(씻김 0.25·입자 0·속선 0)으로 구운 시험 시트 (tools/bake/jobs/probe_ws_heroink)
	if variant in ["heroink", "heroink_role"] and d.sprite_sheet and d.sprite_sheet.resource_path.contains("/waegun_soldier/"):
		var ps := "res://assets/sprites/probe_ws_heroink/probe_ws_heroink.tres"
		if ResourceLoader.exists(ps):
			c.sprite_sheet = load(ps)
	# B 시험: 칼잡이 시트를 포인트 색(창끝 쪽빛) + 영웅 먹 값으로 구운 것 (tools/bake/jobs/probe_ws_accent)
	if variant == "accent" and d.sprite_sheet and d.sprite_sheet.resource_path.contains("/waegun_soldier/"):
		var pa := "res://assets/sprites/probe_ws_accent/probe_ws_accent.tres"
		if ResourceLoader.exists(pa):
			c.sprite_sheet = load(pa)
	if variant == "heroink_role":
		c.army_tint = ROLE_TINT[role_of(d)]
		c.tint_mix = 0.32
	if variant in ["ink", "role_ink"]:
		var big := d.is_elite
		c.ink_px_override = 2.5 if big else 1.5
		c.ink_alpha_override = 0.95 if big else 0.8
		if big:
			c.sprite_scale = d.sprite_scale * 1.12
	return c
