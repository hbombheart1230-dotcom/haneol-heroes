extends FormGroundRig
## 세종 성좌진·해시계 변형 (32): 새 크기 위에서 변형을 안 고른 완성과 견준다 (메인 12-26). [form-ground] 줄에 수를 남긴다.

const SJ := preload("res://data/heroes/sejong.tres")


func before_test() -> void:
	super()
	hero = SJ
	frames = 480  # 해시계 다섯 바퀴와 끝마무리까지


@warning_ignore("unused_parameter")
func test_star_forms_win_their_own_ground(timeout := 900000) -> void:
	await _compare(&"charge", &"star_pop", &"star_gather")


@warning_ignore("unused_parameter")
func test_sundial_forms_win_their_own_ground(timeout := 900000) -> void:
	await _compare(&"counter", &"sundial_turn", &"sundial_stab", true)
