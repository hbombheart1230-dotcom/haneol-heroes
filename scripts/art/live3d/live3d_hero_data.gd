class_name Live3DHeroData
extends Resource
## 실시간 3D 영웅 그림 설정 (시험, docs/research/live3d_spike.md). 굽지 않고 게임 안에서 3D 모델을 그린다.
## 굽기 작업(tools/bake/jobs/<이름>.json)에서 만든다: tools/live3d/make_live3d_data.gd.
## 동작 길이는 영웅의 구운 시트(sprite_sheet)와 같게 맞춰 피해 시점이 그대로다.

## 모델 장면 (Meshy .glb, gitignore — PC에만 있음).
@export var model_path: String = ""
## 동작 목록: {key, file ("" = 모델), src, start, end, loop, times(칸마다 원본 시각, 있으면)}. 구간이 없으면 전체.
## beats = [[결과 초, 원본 초], …]: 구간·times 대신 쓰는 박자표 (ClipSlicer.beat_source), blend = 이 동작으로 섞어 드는 초 (없으면 blend_time).
## again = true: 같은 동작이 바로 이어질 때도 섞는다 (Live3DTree가 쌍둥이 입력을 하나 더 만든다).
## yaw = 도: 몸 전체를 그만큼 돌려 튼다 (+ = 왼쪽). 옆으로 겨누는 활 동작에서 활이 과녁을 보게, 얼굴은 되돌아본다 (ClipSlicer.turn·face).
## face = 0~1: 되돌아보는 몫 (없으면 Live3DLibrary.HEAD_KEEP). 0 = 얼굴도 몸과 함께 돈다 (원본이 뒤로 겨누는 총병 yaw 180).
## lift_by = [[원본 초, m], …]: 다른 뼈대에서 빌린 동작이 땅에서 뜬 만큼 몸을 내린다 (빼기 = 아래로, 점 사이는 곧게. 39 말 탄 북잡이).
## hop = [[결과 초, px], …]: 그림만 위로 솟는 높이, 마지막 점 = 땅에 닿음 (서서 칠 때, PlayerView3D._hop).
@export var clips: Array[Dictionary] = []
## 카메라 (굽기와 같은 각도): 직교 크기(m), 위치, 바라보는 점. 화면 크기(px)는 구운 칸과 같다.
@export var ortho_size: float = 2.0
@export var frame: int = 256
## 3D 화면을 frame × 이 배율 해상도로 그린다 (화면에 보이는 크기는 그대로: 스프라이트 배율 ÷, 셰이더 texel_scale ×).
## 크게 그려지는 우두머리가 흐리지 않게 (시험판 4). 1 = 예전 그대로.
@export var render_scale: float = 1.0
## 칸을 벗어나는 자세(쓰러져 누운 몸)에서 화면 칸·카메라를 함께 넓히는 배율 (Live3DRig.widen, 크기·가운데는 그대로).
@export var wide_view: float = 1.6
## 늘 이만큼 넓은 칸 (12-29 명량 쌍칼 검객: 치켜든 칼이 칸 위에서 잘림). 크기·가운데는 그대로, 그리는 픽셀만 제곱으로 는다. 1 = 예전 그대로.
@export var room: float = 1.0
## 적: 날아가는 동작(fly) 동안 카메라를 위로 옮기는 몫 (FlyCell, 원래 칸 높이의 절반 = 1). 0 = 안 옮김, 빼기 = 아래로 (무릎이 꺾여 칸 아래로 나가는 몸).
@export var fly_raise: float = 0.0
## 영웅: 굽히거나 누운 몸이 펴진 뒤 이만큼(초) 넓은 채로 둔다 (잇달아 맞을 때 화면 크기를 바꾸는 횟수를 줄임, PlayerView3D).
## 화면 크기를 바꿀 때마다 그래픽 메모리를 지우고 새로 잡는다 (폴드 홀로 선 멈칫의 후보, 끊김 기록 view_ago_ms로 확인). 크게(3600) 두면 판 내내 한 번만 바꾸는 대신
## 그리는 픽셀이 2.56배, 붓결 무늬 자리가 조금 달라진다 → 폰에서 견준 뒤에 정한다 (40).
@export var wide_hold: float = 2.0
@export var cam_pos: Vector3 = Vector3(0, 6.0, 7.0)
@export var cam_target: Vector3 = Vector3(0, 0.9, 0)
## 조명 (굽기 작업의 "light"와 같은 키).
@export var light: Dictionary = {}
## 수묵 후처리 값 (굽기 작업의 "ink").
@export var ink: Dictionary = {}
## 무기 손뼈 고정 (굽기 작업의 "rigid", 없으면 빈 사전).
@export var rigid: Dictionary = {}
## 동작 섞기(초): 몸 전체 / 윗몸 겹치기.
@export var blend_time: float = 0.1
@export var upper_blend_time: float = 0.08
## 바라보는 방향으로 도는 빠르기 (rad/s). 8방향 칸 없이 부드럽게.
@export var turn_speed: float = 20.0
## 걷기 동작이 1배속일 때 몸이 가는 빠르기 (화면 px/초). 0이 아니면 걷기 재생을 실제 이동에 맞춘다 (발 미끄럼 없게).
@export var run_px_per_sec: float = 0.0
## 따로 있는 "walk" 동작이 1배속일 때 빠르기 (px/초). 달리기가 질주뿐인 모델(사마귀): 느리게 갈 때는 걷기를 (12-14, 0 = 없음).
@export var walk_px_per_sec: float = 0.0
## 영웅: 옆으로 달릴 때 걸음 재생 배율 (PlayerView3D.stride_fit, 디딘 발이 땅에 붙게. 1 = 예전 그대로).
@export var run_side_mult: float = 1.0
## 걸으며 기술: 시전 동작 중 걷기 시작하면 다리는 달리기, 윗몸만 시전 동작을 잇는다 (세종이 마무리 뒤 앉은 자세로 미끄러지던 것).
@export var walk_casts: bool = false
## 머리 잡기 (Live3DHeadSteady, 12-25): 머리의 돌아감·숙임·기움을 이 배로 줄이고 (1 = 끔, 동작 그대로) head_smooth초로 거른다.
@export var head_keep: float = 1.0
@export var head_smooth: float = 0.08
## 머리를 잡을 동작 이름의 앞부분 (몸이 크게 도는 칼질·구르기·맞음은 빼야 머리가 몸을 거슬러 돌지 않는다).
@export var head_on: PackedStringArray = PackedStringArray(["idle", "run"])
## 달리며 공격: 이 뼈들만 공격 동작을 따르고 다리는 달리기 그대로 (빈 배열이면 끔).
@export var upper_bones: PackedStringArray = PackedStringArray()
## 2D 예비 시트를 얼림 (12-16 사용자): 3D로 그리는 영웅은 3D 동작이 바뀌어도 시트를 다시 굽지 않는다.
## 켜면 3D 동작 구간이 굽기 작업과 달라도 된다 (시험은 맞닿는 칸·피해 시각만 본다). 출시 전 3D를 끄면 한 번에 다시 굽기.
@export var sheets_frozen: bool = false
## 뿌리 뼈 (수평 위치를 쉬는 자세로 고정: 굽기의 lock_root).
@export var root_bone: String = "Hips"
## 뼈대 노드 경로 (동작 트랙 앞부분).
@export var skeleton_path: String = "Armature/Skeleton3D"
## 뼈에 붙이는 그림 판 (12-20 소다 등 배 조각, Live3DAttach). 비면 없음.
@export var attachments: Array[Live3DAttachData] = []
## 뼈를 따라가는 잉걸 금 (12-20 소다, EmberCracks — 2D 붓, 3D 화면 위에). 비면 없음.
@export var ember_cracks: EmberCrackData
## 거인 기운 (12-20 사용자 승인: 소다 불붙은 배·모용희 눈보라, GiantAura — 2D 붓, B 늘 → A 광폭 → C 마지막). 비면 없음.
@export var aura: GiantAuraData


func clip(key: String) -> Dictionary:
	for c in clips:
		if String(c.get("key", "")) == key:
			return c
	return {}


## 굽기 작업 사전 → 설정 (영웅 고유 값은 그대로 옮긴다).
static func from_job(job: Dictionary) -> Live3DHeroData:
	var d := Live3DHeroData.new()
	d.model_path = String(job.get("model", ""))
	d.ortho_size = float(job.get("ortho_size", 2.0))
	d.frame = int(job.get("frame", 256))
	d.render_scale = float(job.get("live3d_render_scale", 1.0))  # 우두머리는 2 (한산 대장과 같게, 시험판 4 화질)
	d.room = float(job.get("live3d_room", 1.0))
	d.fly_raise = float(job.get("live3d_fly_raise", 0.0))
	d.light = job.get("light", {})
	d.ink = job.get("ink", {}) if job.get("style", "") == "ink" else {}
	var rig: Variant = job.get("rigid", {})
	d.rigid = rig if rig is Dictionary else {}  # 두 손 무기 목록은 pack_model이 묶어 저장 (12-13 묵포도 산적 다람쥐)
	d.turn_speed = float(job.get("live3d_turn", d.turn_speed))
	d.run_px_per_sec = float(job.get("live3d_run_px", 0.0))
	d.walk_px_per_sec = float(job.get("live3d_walk_px", 0.0))
	# live_clips: 3D에만 있는 동작 (공격마다 고른 동작, EnemyAttackData.live_anim). 굽기는 anims만 굽는다.
	for a in job.get("anims", []) + job.get("live_clips", []):
		var c := {"key": String(a["key"]), "src": String(a.get("src", "")), "file": String(a.get("from", "")),
			"loop": bool(a.get("loop", false))}
		if a.has("strike_i"):  # 3D만의 동작: 맞닿는 칸 (times의 번호) — 시트에 없으니 여기서
			c["strike_i"] = int(a["strike_i"])
		if a.has("swing_sec"):  # 내려치는 초 (LiveAttackMotion, 36)
			c["swing_sec"] = float(a["swing_sec"])
		if a.has("wind_even"):  # 예고를 버팀 없이 끝까지 잇는 동작 (LiveAttackMotion, 와키 부채 12-22)
			c["wind_even"] = bool(a["wind_even"])
		if a.has("live_yaw"):  # 몸 돌려 틀기 (ClipSlicer.turn). 작업의 "yaw"는 굽기 전용이라 따로
			c["yaw"] = float(a["live_yaw"])
		if a.has("live_face"):
			c["face"] = float(a["live_face"])
		if a.has("lift_by"):
			c["lift_by"] = a["lift_by"]
		if a.has("start"):
			c["start"] = float(a["start"])
		if a.has("end"):
			c["end"] = float(a["end"])
		if a.has("times"):  # 칸마다 원본 시각 (준비에 칸을 많이)
			c["times"] = (a["times"] as Array).map(func(t: Variant) -> float: return float(t))
			if not c.has("start"):  # 구간이 없으면 칸 시각표의 처음·끝 (적 공격: 원본 시각 그대로 놓는다)
				c["start"] = float(c["times"][0])
			if not c.has("end"):
				c["end"] = float(c["times"][-1])
		d.clips.append(c)
	return d
## 상태별 몸 재질 (12-20: 모용희 얼음 거인·소다 불타는 배, Live3DStateLook). 비면 원래 재질.
@export var state_look: Live3DStateLookData


## 구운 칸을 3D 판 크기로 늘릴 때의 기준 너비 (px): 몸을 굽히거나 누워 화면을 넓힌 동안(rig.widen)에도 몸 크기는 그대로이니 넓히기 전 너비로 잰다.
static func still_px(view: Node, live_tex: Texture2D) -> float:
	var d := view.get(&"live") as Live3DHeroData if view else null
	return float(roundi(d.frame * d.render_scale)) if d else live_tex.get_size().x
