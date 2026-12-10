class_name CatchupOff
extends RefCounted
## 짝 측정 '전' (화면 밖 따라붙기 끔): HH_AP_CATCHUP_OFF=1이면 공유 OffscreenCatchupData.enabled = false (시험 판만, 게임 파일은 그대로).


static func apply_if_asked() -> void:
	OffscreenCatchup.reset()
	if OS.get_environment("HH_AP_CATCHUP_OFF") == "1":
		OffscreenCatchup.get_default().enabled = false
