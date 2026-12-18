extends SceneTree
## 단계로 켜지는 그림 목록 (12-18 메인 '패 효과 정리'): 영웅 넷의 네 칸 기술마다 *_from_stage·*_by_stage 값, 단계 강조(accents),
## 박자(fx_beats)의 from_stage·count_by_stage, 그 안 그림(vfx·flip) 이름을 STG 줄로. godot --headless -s res://tools/probe/stage_adds.gd

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]


func _initialize() -> void:
	for h in HEROES:
		var hero := load("res://data/heroes/%s.tres" % h) as HeroData
		for slot in ["tap", "dash", "charge", "counter"]:
			var d: Object = hero.kit.get(slot)
			if d == null:
				continue
			_dump(h, slot, d, "")
	quit()


func _dump(h: String, slot: String, d: Object, pre: String) -> void:
	var name: String = (d.get_script() as Script).get_global_name() if d.get_script() else d.get_class()
	for p in d.get_property_list():
		var n: String = p["name"]
		var v: Variant = d.get(n)
		if v == null:
			continue
		if n.ends_with("_from_stage") or n.ends_with("_by_stage"):
			print("STG %s %s %s%s %s = %s" % [h, slot, pre, name, n, str(v)])
		elif n == "accents":
			for a in v:
				print("STG %s %s %s%s accent from %d to %d %s size %.2f pts %d" % [h, slot, pre, name, a.from_stage, a.to_stage,
					_nm(a.vfx), a.size_k, (a.points as PackedVector2Array).size()])
		elif v is FxBeatSeq:
			for b: FxBeat in (v as FxBeatSeq).beats:
				print("STG %s %s %s%s beat from %d to %d count %s at %.2f %s size %.2f" % [h, slot, pre, name, b.from_stage, b.to_stage,
					str(b.count_by_stage), b.at, _nm(b.vfx) if b.vfx else ("flip:" + _nm(b.flip)), b.size_k])
		elif v is Resource and n in ["dragon", "fan", "look", "cut", "back"]:
			_dump(h, slot, v, pre + name + ".")


func _nm(r: Resource) -> String:
	return r.resource_path.get_file().get_basename() if r and r.resource_path != "" else ("-" if r == null else r.resource_name)
