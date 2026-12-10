class_name HeroPairLines
extends Resource
## 같이 싸우기 영웅 짝 말 모음 (사용자 확정 2026-11-30, docs/research/story_link_draft.md ②). 영웅이 늘면 칸(데이터)만 더한다.
## 없는 짝이면 빈 줄 — 기존 한 줄 대사(HeroLines.Case.SUMMON)만 나온다.

const PATH := "res://data/heroes/lines/pairs.tres"

@export var entries: Array[HeroPairEntry] = []


static func get_default() -> HeroPairLines:
	return load(PATH) as HeroPairLines if ResourceLoader.exists(PATH) else null


## 손님 id · 주인 id 짝의 줄들 (없으면 빈 배열).
func lines_for(guest_id: StringName, owner_id: StringName) -> PackedStringArray:
	for e in entries:
		if e and e.guest_id == guest_id and e.owner_id == owner_id:
			return e.lines
	return PackedStringArray()
