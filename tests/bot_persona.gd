class_name BotPersona
extends RefCounted
## 봇 12 (12-24, docs/research/bot12_design.md 2절·6절 F5): 손 하나가 아니라 '사람들'. HH_BOT=persona<0..23>.
## 축마다 분포에서 한 사람의 값을 뽑는다 — 사용자의 기록에 맞춘 값이 아니다 (그 기록은 '이 집단 안에 그런 사람이 있나'만 보는 한 경우).
## 근거 표시: [연구] 공개 연구 범위, [약함] 근거가 약하거나 없음 (설계 검토 2절 그대로). 27일 astra 비판 뒤 바뀔 수 있다.
## 실력 인자 g (클수록 잘함)와 버릇 인자 s (클수록 욕심·내닫기 먼저) 둘로 묶는다. 0~19 = 고르게 퍼진 스무 명 (Halton 2·3),
## 20 = g 위 끝 (95분위), 21 = g 아래 끝, 22 = s 위 끝, 23 = s 아래 끝 (끝 사람은 고유 잡음 0 = 가운데 값).
## 값은 data/가 아니라 여기 둔다 (봇 세션은 data/를 건드리지 않는다 — 설계 검토의 persona_prior.tres 자리).
## 근사: 정규 분위·누적은 간단한 근사식 (Tukey·로지스틱), Beta는 u^k 꼴 — 평균과 범위만 맞춘다.

const N := 24
## 재는 사람 기준 여덟 (12-25 메인): 내닫아 치기 마구 3 (0·3·22) · 가득 찼을 때 3 (1·20·21) · 안 씀 2 (2·23), 실력 평균 −0.14, 소리 끈 사람 둘 (1·2).
## 손을 골라 쓰지 않는다: 0·7·14는 셋 다 마구라 세종 원정이 46/108로 나왔다 (가득이면 84). 부르기 = HH_BOT_LIST=v16panel.
const PANEL: Array[int] = [0, 1, 2, 3, 20, 21, 22, 23]
## 실력 층 (12-26, 28절): 서툰 = persona21, 보통 = persona24, 능숙 = persona20. 24 = 두 인자 0·고유 잡음 0인 가운데 사람 — 스물넷(N)과 기준 여덟에는 안 든다.
const MID := 24
## 봇 25의 스물넷 (BotPeople.ALL): 0~19에 같은 고른 뽑기로 넷을 더함 (25~28).
const LAST := 28
const TAIL := 1.645
## 축: [낮은 끝, 높은 끝, g 부하, s 부하, 치우침 k (1 = 고름)]. g 부하가 −면 잘할수록 값이 작다.
const AXES := {
	"react_mu": [0.28, 0.65, -0.5, 0.0, 1.6],    # a1 [연구] 화면 선택 반응 + 터치, 평균 0.42쯤
	"tw": [0.06, 0.18, -0.3, 0.0, 1.0],          # a2 [연구·약함] 남은 시간 짐작 Weber 비
	"tjit": [0.03, 0.08, -0.5, 0.0, 1.0],        # a3 [연구·약함] 내닫는 때 흔들림 (초)
	"flick_fail": [0.01, 0.12, -0.5, 0.0, 1.75], # a4 [약함] 튕기기가 안 먹힘, 평균 0.05
	"aim_err": [8.0, 25.0, -0.5, 0.0, 1.0],      # a5 [약함] 방향 오차 (도)
	"miss": [0.01, 0.20, -0.5, 0.0, 2.8],        # a6 [연구·약함] 예고를 놓침, 평균 0.06
	"crowd": [0.04, 0.14, 0.0, 0.0, 1.0],        # a7 [약함] 예고 하나 더 보일 때마다
	"greed": [0.0, 1.0, 0.0, 0.7, 1.0],          # a8 [약함] 욕심 → 내닫아 치기 off / full / spam
	"walk_p": [0.2, 0.9, 0.0, -0.5, 1.0],        # a9 [약함] 걸어서 피하는 몫
	"walk_err": [0.1, 0.35, -0.5, 0.0, 1.0],     # a9 [약함] 걸어서 될지 짐작 오차
	"first": [0.15, 0.55, -0.3, 0.0, 1.0],       # a10 [약함] 처음 보는 수를 잘못 짚음
	"again": [0.3, 0.6, 0.0, 0.0, 1.0],          # a10 두 번째 만남 = 처음 × 이 값
	"read_p": [0.3, 0.95, 0.3, 0.0, 1.0],        # a10 [약함] 안내 글을 읽음
	"ordinary": [0.0, 0.5, -0.3, 0.0, 1.0],      # 대장의 평소 기술도 첫 만남에 잘못 짚는 몫 (human 0 ~ newcomer 0.5)
	"panic": [0.0, 0.2, -0.3, 0.0, 2.0],         # [약함] 안 맞을 예고에 겁먹은 내닫기
	"mood_t": [-2.0, 2.0, 0.0, 0.3, 1.0],        # F4 [약함] 몰리면 서두름(+)/몸 사림(−)
	"potion_low": [0.35, 0.7, 0.0, -0.3, 1.0],   # F4 [약함] 탕약을 찾기 시작하는 체력
	"fatigue": [0.0, 0.03, 0.0, 0.0, 1.0],       # [약함] 1분마다 반응이 이만큼 느려짐
	"tap_gap": [0.18, 0.30, -0.3, 0.0, 1.0],     # [약함] 탭 사이
	"cards_u": [0.0, 1.0, 0.0, 0.0, 1.0],        # [약함] 패: 무작위 / 한 갈래 모으기 / 피해 먼저
}
## 사람 안 흔들림: 반응의 고른 폭 (σ 0.05) · 느린 꼬리 τ · 판마다 컨디션 σ · 놓친 예고를 다시 보는 간격.
const REACT_HALF := 0.087
const REACT_TAIL := 0.08
const DAY_SD := 0.05
const RELOOK := 0.3


static func index_of(hand: String) -> int:
	if not hand.begins_with("persona"):  # persona7 또는 persona:7 (Actions의 환경 변수 검사는 ':'을 거절한다)
		return -1
	var t := hand.trim_prefix("persona").trim_prefix(":")
	return int(t) if t.is_valid_int() and int(t) >= 0 and int(t) <= LAST else -1


## 순수: 정규 분위 (Tukey 근사) · 누적 (로지스틱 근사).
static func probit(u: float) -> float:
	var v := clampf(u, 0.001, 0.999)
	return 4.91 * (pow(v, 0.14) - pow(1.0 - v, 0.14))


static func cdf(z: float) -> float:
	return 1.0 / (1.0 + exp(-1.702 * z))


static func halton(i: int, base: int) -> float:
	var f := 1.0
	var r := 0.0
	var k := i
	while k > 0:
		f /= base
		r += f * (k % base)
		@warning_ignore("integer_division")
		k /= base
	return r


## 순수: i번째 사람의 인자 [g, s].
static func factors(i: int) -> Vector2:
	match i:
		20: return Vector2(TAIL, 0.0)
		21: return Vector2(-TAIL, 0.0)
		22: return Vector2(0.0, TAIL)
		23: return Vector2(0.0, -TAIL)
		MID: return Vector2.ZERO
	if i > MID:
		i -= LAST - 23  # 25~28 = 고른 뽑기의 스물한째~스물넷째
	return Vector2(probit(halton(i + 1, 2)), probit(halton(i + 1, 3)))


## 순수: 고르게 뽑은 사람인가 (끝 사람·가운데 사람은 고유 잡음이 없다).
static func drawn(i: int) -> bool:
	return i >= 0 and (i < 20 or i > MID)


## 순수: i번째 사람의 축 값 (0~1 분위를 주변분포로).
static func axis(i: int, key: String) -> float:
	return axis_of(i, key, AXES[key])


## 같은 뽑기를 다른 표(BotHeal.AXES)에도. i < 0 (이름 붙은 손) = 인자 0·잡음 0 = 가운데 사람.
static func axis_of(i: int, key: String, a: Array) -> float:
	var f := factors(i) if i >= 0 else Vector2.ZERO
	var lg := float(a[2])
	var ls := float(a[3])
	var e := 0.0
	if drawn(i):
		var r := RandomNumberGenerator.new()
		r.seed = hash(["persona", i, key])
		e = probit(r.randf())
	var u := cdf(lg * f.x + ls * f.y + sqrt(maxf(1.0 - lg * lg - ls * ls, 0.0)) * e)
	return lerpf(float(a[0]), float(a[1]), pow(u, float(a[4])))


## i번째 사람의 손 값: BotProfile의 human 칸 + 봇 12 칸. 같은 i는 늘 같은 사람.
static func sample(i: int) -> Dictionary:
	var p := BotProfile.of("human")
	var v := {}
	for k: String in AXES:
		v[k] = axis(i, k)
	var mid: float = float(v["react_mu"]) - REACT_TAIL  # 꼬리를 더한 평균이 react_mu
	p["react"] = [maxf(mid - REACT_HALF, 0.15), mid + REACT_HALF]
	p["react_tail"] = REACT_TAIL
	p["counter_delay"] = [maxf(mid - 0.15, 0.1), mid]
	for k: String in ["tw", "tjit", "flick_fail", "aim_err", "miss", "crowd", "walk_p", "walk_err", "read_p", "panic", "mood_t", "potion_low", "fatigue", "tap_gap"]:
		p[k] = snappedf(float(v[k]), 0.001)
	p["first"] = [snappedf(float(v["first"]), 0.001), snappedf(float(v["first"]) * float(v["again"]), 0.001)]
	p["ordinary"] = snappedf(float(v["ordinary"]), 0.001)
	var g := float(v["greed"])
	p["dash_atk"] = "off" if g < 0.25 else ("full" if g < 0.6 else "spam")
	p["dash_at"] = "notice" if float(v["walk_p"]) < 0.4 else "last"  # 덜 걷는 사람은 알아채자마자 내닫는다 [약함]
	p["wait_out"] = g < 0.75  # 아주 욕심 많은 사람은 피한 뒤 곧장 되돌아간다 [약함]
	p["answer"] = "read"
	var c := float(v["cards_u"])
	p["cards"] = "random" if c < 0.4 else ("branch" if c < 0.7 else "damage")
	p["day_sd"] = DAY_SD
	p["relook"] = RELOOK
	p["g"] = snappedf(factors(i).x, 0.01)
	p["s"] = snappedf(factors(i).y, 0.01)
	return p
