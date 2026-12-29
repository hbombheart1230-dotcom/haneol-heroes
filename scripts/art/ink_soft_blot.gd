class_name InkSoftBlot
extends RefCounted
## 테 없는 먹 번짐 한 장 (37): ink_wash 그림은 둘레가 또렷해, 겹쳐 놓으면 둥근 테가 줄줄이 보였다 (노량 재 얼룩). 이건 가운데서 밖으로 얼룩지며 사라져
## 몇 장을 겹쳐도 테가 없다. 엔진 FastNoiseLite로 한 번 만들어 둔다 (MapFringe·InkBleedTex와 같은 길: 새 파일 그림·새 셰이더 없음).

const PX := 96
const WOBBLE := 0.42  ## 잡음이 끝을 안팎으로 흔드는 몫

static var _tex: ImageTexture


## 흰 그림 (알파만): 색은 그리는 쪽에서.
static func tex() -> ImageTexture:
	if _tex == null:
		var img := Image.create(PX, PX, false, Image.FORMAT_RGBA8)
		var n := FastNoiseLite.new()
		n.seed = 37
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.frequency = 3.4 / PX
		n.fractal_octaves = 3
		for y in PX:
			for x in PX:
				img.set_pixel(x, y, Color(1, 1, 1, alpha_at(Vector2(x + 0.5, y + 0.5) * 2.0 / PX - Vector2.ONE, n.get_noise_2d(x, y))))
		_tex = ImageTexture.create_from_image(img)
	return _tex


## 한 점의 진하기 (순수, 시험용): at = 가운데에서 -1~1, noise = -1~1. 그림 끝에서는 늘 0.
static func alpha_at(at: Vector2, noise: float) -> float:
	var r := at.length()
	var a := 1.0 - smoothstep(0.1, 1.0, r + WOBBLE * noise)
	return a * (1.0 - smoothstep(0.8, 1.0, r)) * (0.86 + 0.14 * noise)
