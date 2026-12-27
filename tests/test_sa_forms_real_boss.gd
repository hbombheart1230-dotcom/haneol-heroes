extends "res://tests/test_sa_forms_real.gd"
## test_sa_forms_real의 대장 자리만 (중장과 대장): 앞 묶음과 나란히 돌아 시간을 줄인다. 한계와 재는 법은 앞 묶음 그대로.


func _grounds() -> Array:
	return ["대장"]


func test_forms_in_a_real_fight() -> void:
	await super()
