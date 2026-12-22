extends GdUnitTestSuite
## 객체(Node)를 열쇠로 쓰는 사전은 keys() 목록으로 돈다: 열쇠 객체가 지워져 있으면 사전을 바로 도는 for가 탈이 난다
## (12-23 봇 셈에서 실제로 남, zone_hop·적 그림 줄을 고침). 지금 아는 곳을 이름으로 지킨다.
## 탐침(4.7.2 디버그)에서 형 있는 변수는 오류로 함수가 끊김, 형 없는 변수에서 굳는지는 결론 안 남 (봇에서는 굳음).

const PLACES := [  # [파일, 객체 열쇠 사전 이름]
	["res://scripts/world/zone_hop.gd", "_frozen"],
	["res://scripts/combat/enemy_sprite_frame.gd", "list"],
]


func test_known_object_key_dicts_are_walked_by_keys() -> void:
	for p: Array in PLACES:
		var text := FileAccess.get_file_as_string(p[0])
		var bare := RegEx.create_from_string(r"(?m)^\s*for\s+\w+(?:\s*:\s*\w+)?\s+in\s+%s\s*:" % p[1])
		assert_bool(bare.search(text) == null).override_failure_message("%s: for in %s → %s.keys()" % [p[0], p[1], p[1]]).is_true()
		assert_bool(text.contains("in %s.keys()" % p[1])).override_failure_message("%s: %s.keys() 순회가 없음 (목록이 낡음?)" % p).is_true()
