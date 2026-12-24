class_name IntroSlide
extends Resource
## 이야기 인트로의 한 장면: 그림 한 장 + 위쪽 연도 글 + 아래에서 하나씩 떠오르는 줄들.

## 그림 파일 경로: 이야기 화면에서 처음 쓸 때 읽는다 (영웅 자료를 읽어도 네 영웅 이야기 그림 ~120MB가 GPU에 오르지 않게, 끊김 12-04).
@export var image_path: String = ""
## 그림. 비어 있으면 image_path를 처음 읽을 때 읽는다 (옛 자료처럼 그림을 바로 물어도 된다).
@export var image: Texture2D:
	get:
		if image == null and image_path != "":
			image = load(image_path) as Texture2D
		return image


## 경로로 두는 그림은 저장하는 칸이 아니라고 알린다 (12-24): 예열(FxWarmup·SheetPreload·TextWarm)이 영웅 자료의 저장 칸을
## 따라가며 읽는 바람에, 이야기를 안 봐도 판마다 그 영웅 이야기 그림 다섯 장(22MB)이 올라와 남았다.
func _validate_property(property: Dictionary) -> void:
	if property["name"] == "image" and image_path != "":
		property["usage"] = int(property["usage"]) & ~PROPERTY_USAGE_STORAGE


## 이야기 화면을 닫으면 그림을 놓는다 (다시 열면 다시 읽는다). 그림을 바로 문 옛 자료는 그대로.
func drop() -> void:
	if image_path != "":
		image = null


## 그림에 덧칠할 색 (망령 장면을 어둡게·푸르게 등). 흰색이면 그대로.
@export var tint: Color = Color.WHITE
## 위쪽 붓글씨 (예: "서기 395년"). 비우면 없음.
@export var caption: String = ""
@export var lines: PackedStringArray = PackedStringArray()
## 이 장면 길이(초). 줄은 이 안에서 고르게 나온다.
@export var duration: float = 7.0
## 천천히 다가가기: 시작·끝 배율과 끝에서 화면 비율만큼 옮겨 가는 거리.
@export var zoom_from: float = 1.0
@export var zoom_to: float = 1.08
@export var pan: Vector2 = Vector2(0.0, -0.03)
## 켜면 그림 가로가 화면 가로에 꼭 맞고 위쪽에 붙는다 (좌우 영웅이 잘리지 않게). 남는 아래는 어두운 색으로 이어 글·단추 자리로 쓴다. 끄면 화면을 가득 채우고 넘치는 부분을 자른다.
@export var fit_width: bool = false
