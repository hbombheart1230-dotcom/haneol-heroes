class_name SwingStripData
extends Resource
## 칼질 그림 띠를 사임당 방식으로 그리는 값 (12-18 메인 '근본부터'): 사임당 그림이 0.24~0.6초에 걸쳐 칠해지며 자라듯,
## 띠가 draw초 동안 칠함 곡선(StrokeReveal.progress)으로 그어지고, 판정 순간(draw × peak_at)에 가장 굵고 진하며,
## 지나면 끝(칼이 빠진 쪽)이 가늘어지고 꼬리부터 마른다. VfxDecals.swing이 쓴다 (그림만, 판정 없음).

## 그어지는 시간(초)·판정 순간의 몫 (0.5 = 획 가운데에서 판정).
@export var draw: float = 0.16
@export_range(0.0, 1.0) var peak_at: float = 0.5
## 다 그은 뒤 진한 채 머묾·마름(초).
@export var hold: float = 0.1
@export var dry: float = 0.35
## 굵기 배율: x = 붓이 닿을 때 → 판정 순간 1 → y = 다 마를 때.
@export var swell: Vector2 = Vector2(0.55, 0.6)
## 길이 따라 굵기: 붓 닿는 머리 몫(taper_in)·칼이 빠지는 끝 몫(taper_out)과 끝 굵기(tail_min).
@export var taper_in: float = 0.12
@export var taper_out: float = 0.4
@export var tail_min: float = 0.2
## 길이 따라 굵기 직선: x = 꼬리(붓 닿은 곳) → y = 머리 (사임당 띠: 꼬리 0.75, 머리 부풂 1.3).
@export var along: Vector2 = Vector2(1, 1)
## 판정 순간 밝기(먹) 더함, 마를 때 꼬리가 앞서 마르는 정도.
@export var ink_peak: float = 0.35
@export var tail_lead: float = 0.6
## 띠 굵기·밝기 배율 (기술 그림 값 위에).
@export var width_k: float = 1.0
@export var bright_k: float = 1.0
## 맞은 뒤 갉아지며 마름 (12-18 메인 나눔 규칙: 칠해짐은 맞기 직전까지, 맞은 뒤엔 옅어지지 않고 갉아짐):
## 띠를 slices 조각으로 나눠 꼬리 쪽부터, chew만큼 고르지 않게 조각마다 짧게(chew_edge 몫) 끊겨 사라진다.
@export var slices: int = 14
@export var chew: float = 0.45
@export var chew_edge: float = 0.12
## 그어지는 머리 끝 둥글게 (12-18 메인 '정리판 머리가 곧게 잘림'): 보인 길이의 머리 쪽 head_round 몫이 반원처럼 head_min까지 가늘어짐 (0 = 끔).
@export var head_round: float = 0.0
@export var head_min: float = 0.2

## 토막 사이를 이어 그린다 (12-26, BossBrush.ribbon): 네모 토막은 하나씩 빠질 때 가운데가 곧게 비고 끝이 자로 자른 듯했다. false = 예전 토막.
@export var joined: bool = false
## 토막 하나를 이만큼 잘게 나누고 굵기와 진하기를 이웃 토막까지 이어 바꾼다 (38, StripFine): 토막마다 네모로 뚝 잘려 보이지 않게. 그리기 수는 그대로. 0 = 예전 토막.
@export var fine: int = 0


## 머리 끝 굵기 배율 (u = 보인 길이 중 자리, 1 = 머리 끝).
func head_cap(u: float) -> float:
	if head_round <= 0.0:
		return 1.0
	var x := clampf((1.0 - u) / head_round, 0.0, 1.0)
	return lerpf(head_min, 1.0, sqrt(1.0 - (1.0 - x) * (1.0 - x)))


func life() -> float:
	return draw + hold + dry


## 판정 순간(초, 그어지기 시작부터).
func peak_t() -> float:
	return draw * peak_at


## 보인 길이 몫 (0~1): 사임당 칠함 곡선.
func shown(t: float) -> float:
	return StrokeReveal.progress(t, draw)


## 시간 굵기: 닿을 때 swell.x → 판정 순간 1 → 마를 때 swell.y.
func volume(t: float) -> float:
	var pk := peak_t()
	if t <= pk:
		return lerpf(swell.x, 1.0, smoothstep(0.0, maxf(pk, 0.001), t))
	return lerpf(1.0, swell.y, clampf((t - pk) / maxf(life() - pk, 0.001), 0.0, 1.0))


## 길이 굵기 (q 0 = 붓 닿은 머리 → 1 = 칼이 빠진 끝).
func profile(q: float) -> float:
	var a := smoothstep(0.0, taper_in, q) if taper_in > 0.0 else 1.0
	var b := lerpf(tail_min, 1.0, smoothstep(0.0, taper_out, 1.0 - q)) if taper_out > 0.0 else 1.0
	return maxf(a * b * lerpf(along.x, along.y, q), 0.05)


## 밝기 배율: 판정 순간 가장 진함.
func ink(t: float) -> float:
	return 1.0 + ink_peak * (1.0 - clampf(absf(t - peak_t()) / maxf(draw, 0.001), 0.0, 1.0))


## 남은 정도 (1 = 진함): 다 그은 뒤 hold 동안 1, dry 동안 0으로.
func alive(t: float) -> float:
	return 1.0 - clampf((t - draw - hold) / maxf(dry, 0.001), 0.0, 1.0)


## 조각 하나의 남음 (head 0 = 꼬리 → 1 = 머리, seed = 조각 번호): 마르는 동안 꼬리부터 고르지 않게 끊겨 사라진다.
func slice_alpha(t: float, head: float, seed: int) -> float:
	var dry_k := clampf((t - draw - hold) / maxf(dry, 0.001), 0.0, 1.0)
	if dry_k <= 0.0:
		return 1.0
	var noise := fposmod(sin(float(seed) * 12.9898) * 43758.5453, 1.0)
	var thr := 0.08 + 0.92 * (head * tail_lead + noise * chew) / maxf(tail_lead + chew, 0.001)
	if joined:  # 넓은 chew_edge만큼 일찍 옅어지지 않게 (남은 넓이를 예전 토막과 비슷하게)
		thr += chew_edge * 0.5 * (1.0 - dry_k)
	return clampf((thr - dry_k) / maxf(chew_edge, 0.001), 0.0, 1.0)
