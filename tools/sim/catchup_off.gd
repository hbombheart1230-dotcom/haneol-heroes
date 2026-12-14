class_name CatchupOff
extends RefCounted
## 짝 측정 '전' (화면 밖 따라붙기 끔): HH_AP_CATCHUP_OFF=1이면 공유 OffscreenCatchupData.enabled = false (시험 판만, 게임 파일은 그대로).


static func apply_if_asked() -> void:
	OffscreenCatchup.reset()
	if OS.get_environment("HH_AP_CATCHUP_OFF") == "1":
		OffscreenCatchup.get_default().enabled = false
	if OS.get_environment("HH_AP_FORM_WALK_OFF") == "1":  # 대형 걸어 들어오기만 끔 (12-13 A 짝 '전')
		OffscreenCatchup.get_default().formation_walk_in = false
	if OS.get_environment("HH_AP_FORM_LEVERS_OFF") == "1":  # ①② 짝 '전' (A만 켬, 12-13)
		OffscreenCatchup.get_default().walk_in_hero_mult = 0.0
		OffscreenCatchup.get_default().portrait_fit = false
	if OS.get_environment("HH_AP_MEMBERS_IN_OFF") == "1":  # 구성원 밖 걸어 들어오기 짝 '전' (12-13)
		OffscreenCatchup.get_default().members_off_ratio = 0.0
