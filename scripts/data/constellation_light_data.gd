class_name ConstellationLightData
extends Resource
## 성좌진 별 사이 빛 선 (12-17 효과 손질 '새로', 세종 효과; 연구: "이름이 성좌진이므로 선이 얼굴"): 별을 이을 때마다
## 그 길에 빛 띠 한 장 (link: SkillVfxData 띠 + StripLightData 흰 심·빛 번짐), 별자리가 다 이어지면 별마다 번쩍 (flash).
## 그림만 — 판정·피해·시간은 ConstellationSkill 그대로. 띠는 VfxDecals 띠 상한(max_strips) 안 (별 7개 = 띠 7장).

@export var link: SkillVfxData
## 띠 폭 (px, 단계 띠 배율은 link.strip_light.band_by_stage).
@export var link_width: float = 46.0
## 패를 고른 성좌진의 띠 (메인 12-26): 흰 붓 번짐이 별 줄 위에만, 넓이 절반. 완성은 영웅에서 finish_clear 안에는 긋지 않는다 (px). 비면 link 그대로.
@export var finish_link: SkillVfxData
@export var finish_clear: float = 95.0
@export var flash: SkillVfxData
## 번쩍 크기 (반경 px, 그림이 판정에 맞추듯).
@export var flash_radius: float = 60.0


## 별 하나를 이었다 (prev → p). thick = 맞는 폭이 굵어진 배, hero = 영웅 자리, done = 완성 (StarForms.finished). 반환: 그었는지 (시험).
func on_link(prev: Vector2, p: Vector2, level: int, thick: float = 1.0, hero := Vector2.INF, done := false) -> bool:
	if link == null or prev.distance_squared_to(p) < 1.0:
		return false
	if done and finish_link:
		var in_body := finish_clear - prev.distance_to(hero)
		if in_body >= prev.distance_to(p):
			return false
		Feedback.vfx_strip_for(finish_link, prev.move_toward(p, maxf(in_body, 0.0)), p, level, link_width * thick)
		return true
	Feedback.vfx_strip_for(finish_link if finish_link and GlyphRows.picked(level) else link, prev, p, level, link_width * thick)
	return true


## 별자리가 다 이어짐: 별마다 번쩍. 반환: 번쩍 수 (시험).
func on_done(origin: Vector2, pts: PackedVector2Array, level: int, done := false) -> int:
	if flash == null:
		return 0
	if not done:  # 완성: 영웅 몸 위에는 번쩍이지 않는다
		Feedback.vfx_burst(flash, origin, Vector2.ZERO, level, flash_radius)
	for p in pts:
		Feedback.vfx_burst(flash, p, Vector2.ZERO, level, flash_radius)
	return pts.size() + (0 if done else 1)
