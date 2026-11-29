class_name InkBleedTex
extends RefCounted
## 화면 가장자리 먹 비네트 그림 (Arena.Vignette): 가운데는 비고 가장자리로 갈수록 먹이 짙어진다.
## bleed > 0이면 경계를 잡음으로 흔들어 한지에 먹이 번져 들어온 듯 얼룩지게 한다 (엔진 FastNoiseLite로 한 번 그림,
## 새 셰이더 없음). reach > 0이면 먹이 더 안쪽까지 넓게 들어오고 경계가 또렷한 먹 얼룩이 된다.
## bleed 0 · reach 0은 예전 둥근 기울기와 같은 모양.

## 비는 가운데 반지름과 가장 짙어지는 반지름 (화면 반 폭 몫). 예전 둥근 기울기(채움 반지름 0.55, 0.55 지점부터 먹)와 같은 자리.
const CLEAR := 0.605
const FULL := 1.1
## reach 1일 때 두 반지름을 안으로 당기는 몫.
const REACH_CLEAR := 0.2
const REACH_FULL := 0.42
## 번짐이 경계를 안팎으로 흔드는 폭 (bleed 1일 때, 반지름 몫).
const WOBBLE := 0.32
## reach가 있을 때 이 반지름 안(화면 가운데)은 늘 빈다 — 적·예고가 있는 곳.
const MIN_CLEAR := 0.5

## 만든 그림 (값·크기·씨앗마다 한 장): 무대를 다시 열어도 다시 그리지 않는다 (폰에서 판 시작이 무거워지지 않게).
static var _cache := {}


## size×size 그림. seed가 같으면 같은 얼룩.
static func make(bleed: float, size: int = 192, seed: int = 7, reach: float = 0.0) -> ImageTexture:
	var key := "%.3f/%.3f/%d/%d" % [bleed, reach, size, seed]
	if _cache.has(key):
		return _cache[key]
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var n := FastNoiseLite.new()
	n.seed = seed
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 6.0 / size
	n.fractal_octaves = 3
	var c := Vector2(size, size) * 0.5
	for y in size:
		for x in size:
			var nz := n.get_noise_2d(x, y) if bleed > 0.0 else 0.0
			img.set_pixel(x, y, Color(Ink.INK, alpha_at(Vector2(x, y), c, size * 0.5, bleed, nz, reach)))
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


## 한 점의 먹 진하기 (0~1): 중심에서의 거리(반 폭 몫)를 잡음(-1~1)으로 흔든 뒤 안쪽~바깥 반지름 사이 기울기.
## reach 0이면 곧은 기울기 (예전 그대로), reach가 크면 경계가 또렷한 얼룩 (smoothstep 쪽으로).
static func alpha_at(p: Vector2, center: Vector2, half: float, bleed: float, noise: float, reach: float = 0.0) -> float:
	var r0 := p.distance_to(center) / maxf(half, 1.0)
	var rc := clampf(reach, 0.0, 1.0)
	if rc > 0.0 and r0 < MIN_CLEAR:
		return 0.0
	var r := r0 + clampf(bleed, 0.0, 1.0) * WOBBLE * noise
	var lo := CLEAR - REACH_CLEAR * rc
	var hi := FULL - REACH_FULL * rc
	var lin := clampf((r - lo) / (hi - lo), 0.0, 1.0)
	return lerpf(lin, smoothstep(0.0, 1.0, lin), rc)
