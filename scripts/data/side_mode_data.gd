class_name SideModeData
extends Resource
## 곁 모드 하나 (끝없는 싸움·적장 사냥, 12-23): 들어가는 화면의 패 하나 = 이 자료 하나 (data/modes/<id>.tres).
## 화면·기록·결과·잠금은 두 모드가 같이 쓰고(SideMode·SideRecords), 판 안 흐름만 모드마다 따로 만든다.

@export var id: StringName
## 패 이름 · 그 아래 짧은 설명 한 줄. 화면 글, 외래어 없이.
@export var title: String = ""
@export var blurb: String = ""
## 준비되지 않았으면 false: 들어가는 화면에 단추가 안 보이고 시작도 안 된다.
@export var ready: bool = true
## 무한 갈래의 큰 패에 까는 그림 (이미 있는 게임 그림). 경로로 두고 그 갈래를 볼 때만 읽는다 — 이 자료는 판 안에서도 들고 있어서.
@export_file("*.png") var art_path: String = ""
## 그림을 잘라 쓸 때 가운데로 둘 곳 (0~1).
@export var art_focus: Vector2 = Vector2(0.5, 0.5)
@export_group("판")
## 여는 전장. 영웅마다 다르면 stage_by_hero (영웅 id → 전장 id)에 적는다 (없는 영웅은 stage_id).
@export var stage_id: StringName
@export var stage_by_hero: Dictionary = {}
## 제 흐름이 있는 모드 (적장 사냥): 그 스크립트 경로. static start(main, hero) — 들어가는 화면이 부르고 StartFlow.next()로 잇는다 (전장·난이도는 흐름이 정함),
## static result(main) -> Dictionary — 판 끝에 SideMode가 불러 기록·결과에 쓴다. 비면 stage_id 전장을 그냥 연다.
@export var flow_script: String = ""
@export_group("잠금")
## 전체판 없이도 다 열리나. 아니면 앞 free_steps칸까지만 맛보기 (0 = 맛보기 없음).
@export var free: bool = true
@export var free_steps: int = 0
@export_group("기록")
## 기록을 견주는 차례: 값 이름과 방향 (1 = 큰 것이 앞, -1 = 작은 것이 앞). 앞의 것이 같을 때만 다음 것을 본다.
@export var order_keys: PackedStringArray = PackedStringArray()
@export var order_sign: PackedInt32Array = PackedInt32Array()
## 견주지는 않지만 같이 남기는 값 (예: 끝난 바퀴).
@export var keep_keys: PackedStringArray = PackedStringArray()
## 기록을 난이도마다 따로 두나 (values의 "difficulty" 0~2). 아니면 영웅마다 하나.
@export var by_difficulty: bool = false
## 결과 화면·기록 줄 글: {값 이름} 자리에 값이 들어간다. 초인 값은 clock_keys에 적으면 "3:52" 꼴.
@export var line: String = ""
## 패의 으뜸 기록 한 줄에 쓰는 짧은 기록 글 (같은 {값 이름}).
@export var best: String = ""
@export var clock_keys: PackedStringArray = PackedStringArray()
## 결과 화면 제목.
@export var end_title: String = ""


func stage_for(hero_id: StringName) -> StringName:
	return StringName(stage_by_hero.get(String(hero_id), stage_id))


## 순수: a가 b보다 나은 기록인가 (b가 비면 참).
func better(a: Dictionary, b: Dictionary) -> bool:
	if b.is_empty():
		return not a.is_empty()
	for i in order_keys.size():
		var x := float(a.get(order_keys[i], 0.0))
		var y := float(b.get(order_keys[i], 0.0))
		if not is_equal_approx(x, y):
			return (x - y) * (order_sign[i] if i < order_sign.size() else 1) > 0.0
	return false


## 순수: 남길 값만 추린다.
func kept(values: Dictionary) -> Dictionary:
	var out := {}
	for k in order_keys + keep_keys:
		if values.has(k):
			out[k] = values[k]
	return out


## 순수: 기록 한 줄 (빈 기록이면 "").
func line_for(rec: Dictionary, form: String = "") -> String:
	if rec.is_empty():
		return ""
	var out := Loc.t(line if form == "" else form)
	for k in order_keys + keep_keys:
		var v: Variant = rec.get(k, 0)
		out = out.replace("{%s}" % k, RunRecords.clock(float(v)) if clock_keys.has(k) else str(int(v)))
	return out
