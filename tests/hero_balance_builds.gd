extends RefCounted
## 영웅 균형 재기 (12-23, 보고용)의 패 짜임 데이터. 패 수가 같은 짜임: 0장 (경지 1) · 6장 (경지 7, 중반) · 12장 (경지 13, 우두머리 앞).
## 짜임마다 두 갈래 길 + 한 기술 몰아주기. 값은 {패 id: 장수}. 경지는 패 수 + 1 (대장 바로 표도 패 수가 경지보다 조금 많다).
## 범위 패 = 판정 크기를 키우는 패 (닿는 끝 재기용, 장수는 최대).

const LEVELS := {0: 1, 6: 7, 12: 13}

const BUILDS := {
	"yi_sun_sin": {
		"blade": {12: {"haeryong_wide": 3, "haeryong_deep": 3, "counter_power": 2, "blade": 2, "sign_storm": 1, "major_whirl": 1},
			6: {"haeryong_wide": 2, "haeryong_deep": 2, "counter_power": 1, "blade": 1}},
		"wave": {12: {"pado_more": 3, "pado_long": 2, "haeil_more": 2, "haeil_fast": 2, "reward_path": 1, "major_burst": 1, "haeil_big": 1},
			6: {"pado_more": 2, "pado_long": 1, "haeil_more": 1, "haeil_fast": 1, "haeil_big": 1}},
		"allin_tap": {12: {"haeryong_wide": 3, "haeryong_deep": 3, "blade": 3, "sign_storm": 1, "major_whirl": 1, "major_follow": 1},
			6: {"haeryong_wide": 2, "haeryong_deep": 2, "blade": 2}},
	},
	"gwanggaeto": {
		"earth": {12: {"quake_wide": 2, "quake_heavy": 3, "quake_daze": 1, "quake_finish": 1, "conq_power": 3, "major_aftershock": 1, "major_reign": 1},
			6: {"quake_wide": 1, "quake_heavy": 2, "conq_power": 2, "quake_finish": 1}},
		"thunder": {12: {"trail_power": 3, "trail_wide": 1, "bolt_more": 3, "bolt_power": 2, "bolt_fast": 1, "major_chain": 1, "major_field": 1},
			6: {"trail_power": 2, "bolt_more": 2, "bolt_power": 1, "bolt_fast": 1}},
		"allin_charge": {12: {"bolt_more": 3, "bolt_power": 3, "bolt_fast": 3, "major_chain": 1, "path_bolts": 1, "major_field": 1},
			6: {"bolt_more": 2, "bolt_power": 2, "bolt_fast": 2}},
	},
	"sejong": {
		"letter": {12: {"jeong_dmg": 3, "jeong_wide": 2, "jeong_long": 1, "jeong_quick": 2, "sundial_long": 1, "sundial_dmg": 1, "major_double": 1, "glyph_burst": 1},
			6: {"jeong_dmg": 2, "jeong_wide": 1, "jeong_quick": 2, "sundial_dmg": 1}},
		"star": {12: {"meteor_dmg": 3, "meteor_wide": 2, "star_more": 2, "star_dmg": 2, "star_fast": 2, "major_big_dipper": 1},
			6: {"meteor_dmg": 2, "meteor_wide": 1, "star_more": 1, "star_fast": 2}},
		"allin_ring": {12: {"jeong_dmg": 3, "jeong_quick": 3, "jeong_wide": 2, "jeong_long": 2, "major_double": 1, "glyph_burst": 1},
			6: {"jeong_dmg": 2, "jeong_quick": 2, "jeong_wide": 1, "jeong_long": 1}},
	},
	"shin_saimdang": {
		"critter": {12: {"critter_more": 2, "critter_long": 2, "critter_quick": 2, "plum_dmg": 3, "flower_bees": 1, "major_butterflies": 1, "plum_heal": 1},
			6: {"critter_more": 1, "critter_long": 1, "critter_quick": 2, "plum_dmg": 2}},
		"ink": {12: {"ink_long": 2, "ink_heavy": 1, "ink_dmg": 3, "canvas_wide": 2, "canvas_dmg": 2, "major_cloud": 1, "ink_splash": 1},
			6: {"ink_long": 1, "ink_dmg": 2, "canvas_wide": 1, "canvas_dmg": 2}},
		"allin_ink": {12: {"ink_dmg": 3, "ink_long": 2, "ink_heavy": 2, "canvas_dmg": 3, "major_cloud": 1, "major_screen": 1},
			6: {"ink_dmg": 2, "ink_long": 1, "ink_heavy": 1, "canvas_dmg": 2}},
	},
}

## 닿는 끝 재기에서 입히는 범위 패 (최대 장수).
const RANGE_CARDS := {
	"yi_sun_sin": {"haeryong_wide": 3, "haeil_big": 3, "pado_long": 2, "counter_power": 3, "major_lance": 1},
	"gwanggaeto": {"quake_wide": 3, "quake_finish": 3, "trail_wide": 2, "conq_power": 3, "earth_split": 1},
	"sejong": {"jeong_wide": 2, "meteor_wide": 2, "star_dmg": 3, "letters_splash": 3},
	"shin_saimdang": {"ink_dmg": 3, "canvas_wide": 2, "ink_splash": 1, "canvas_hold": 2},
}

## 우두머리와 서는 거리 (tests/hero_boss_ttk.gd WANT와 같은 값): 군기 재기에서 영웅이 멈추는 거리.
const STAND := {"yi_sun_sin": 90.0, "gwanggaeto": 110.0, "sejong": 280.0, "shin_saimdang": 150.0}


static func row(hero_id: String, name: String, n: int) -> Dictionary:
	if n == 0:
		return {"level": 1, "stacks": {}}
	var stacks: Dictionary = BUILDS[hero_id][name][n]
	return {"level": int(LEVELS[n]), "stacks": stacks.duplicate()}
