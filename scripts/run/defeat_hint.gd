class_name DefeatHint
extends RefCounted
## 쓰러졌을 때 결과 화면 한 줄 안내 (순수 규칙). 지금은 "같이 싸우기를 한 번도 안 불렀다"만:
## 원정에서 주인 영웅을 부를 수 있었는데 안 부르고 쓰러졌으면 다시 데려오는 두 줄.


## offered: 이 판에 같이 싸우기 단추가 있었나 (원정), used: 한 번이라도 불렀나, home_name: 주인 영웅 이름.
static func summon_lines(offered: bool, used: bool, home_name: String) -> PackedStringArray:
	if not offered or used or home_name == "":
		return PackedStringArray()
	return PackedStringArray(["이번엔 %s를 부르지 못했습니다" % home_name, "충전이 차면 초상을 누르세요"])
