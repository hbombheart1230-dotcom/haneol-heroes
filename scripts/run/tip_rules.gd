class_name TipRules
extends RefCounted
## 처음 안내 규칙 (순수 로직): 어떤 일이 일어났을 때 무엇을 띄울지, 이미 안 것으로 칠지.


## event에 맞는 아직 안 본 안내 하나 (없으면 null). enabled가 꺼져 있으면 없음.
static func pick(list: TipList, event: StringName, seen: PackedStringArray, enabled: bool) -> TipData:
	if list == null or not enabled:
		return null
	for t in list.tips:
		if t and t.event == event and not seen.has(String(t.id)):
			return t
	return null


## event가 일어나서 이미 안 것으로 칠 안내 id들 (cancel_event가 맞고 아직 안 본 것).
static func cancelled_by(list: TipList, event: StringName, seen: PackedStringArray) -> PackedStringArray:
	var out := PackedStringArray()
	if list == null:
		return out
	for t in list.tips:
		if t and t.cancel_event != &"" and t.cancel_event == event and not seen.has(String(t.id)):
			out.append(String(t.id))
	return out
