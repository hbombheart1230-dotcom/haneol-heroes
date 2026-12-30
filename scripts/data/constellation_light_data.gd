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
@export_group("별 사이 붓 줄 (36)")
## 0보다 크면 별 사이를 흰 빛 띠·옅은 맞는 띠·별마다의 작은 흰 고리 대신 붓 한 획으로 잇는다 (StarLineFx): 이만큼 산다 (초).
@export var stroke_life: float = 0.0
@export var stroke_px: Vector2 = Vector2(11.0, 16.0)  ## 획의 반 굵기: 0장 → 완성 (고른 패 수만큼 그 사이)
@export var stroke_draw: float = 0.09  ## 별에서 별까지 긋는 시간
@export var stroke_dry: float = 0.26  ## 끝에 가는 쪽부터 성기게 마르는 시간
@export var stroke_bow: float = 0.06  ## 휘는 정도 (길이의 몫)
@export var stroke_rim: float = 0.22  ## 한쪽 먹 가장자리 (반폭의 몫)
@export var stroke_press: float = 0.45  ## 별에 닿는 순간 붓이 한 번 눌려 굵어지는 몫 (0 = 없음)
@export var stroke_again: float = 1.6  ## 거듭 반짝임이 칠 때 눌림의 배
@export var stroke_again_heat: float = 0.5  ## 거듭 칠 때 밝아지는 몫: 굵기와 별이 맡고, 줄은 가장 밝은 틀에도 금빛 (흰 줄로 보였다)
@export var stroke_press_time: float = 0.14
@export var stroke_rest: float = 0.28  ## 패를 고른 성좌진: 그은 뒤 stroke_rest_time에 이 몫으로 가늘어져 실선으로 남는다 (거듭 반짝이는 동안 큰 잎처럼 서 있지 않게, 38)
@export var stroke_rest_time: float = 0.25
@export var stroke_core: Color = Color(1.0, 0.96, 0.72)  ## 가운데 (순백 아님)
@export var stroke_gold: Color = Color(0.995, 0.889, 0.496)  ## 몸 = 떨어지는 별 색 (star_shower_new.color)
@export var stroke_deep: Color = Color(1.0, 0.74, 0.24)  ## 바깥 금빛
@export_group("")
@export var flash: SkillVfxData
## 번쩍 크기 (반경 px, 그림이 판정에 맞추듯). 작은 별 조각뿐이면 쓰지 않는다.
@export var flash_radius: float = 60.0


## 별 하나를 이었다 (prev → p). thick = StarForms.link_k (붓 줄이면 반 굵기 px, 아니면 배율), hero = 영웅 자리, done = 완성 (StarForms.finished). 반환: 그었는지 (시험).
func on_link(prev: Vector2, p: Vector2, level: int, thick: float = 1.0, hero := Vector2.INF, done := false) -> bool:
	if prev.distance_squared_to(p) < 1.0 or (link == null and stroke_life <= 0.0):
		return false
	if stroke_life > 0.0:
		var clear := maxf(finish_clear * (1.0 if done else 0.45) - prev.distance_to(hero), 0.0)  # 영웅 몸 위에는 긋지 않는다
		if clear >= prev.distance_to(p) - 20.0:
			return false
		var line := StarLineFx.spawn(self, prev.move_toward(p, clear), p, thick, GlyphRows.picked(level))
		if line and line.again and flash:  # 거듭 반짝임: 그 별도 작게 다시 반짝 (37)
			Feedback.vfx_burst(flash, p, Vector2.ZERO, level)
		return true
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
