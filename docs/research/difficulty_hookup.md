# 난이도 틀(B1) 연결 지점

가지 `feat/difficulty` (기준 `int/next-n-main`). 이 가지는 `feat/boss-draw`와 직접 합치지 않았고, 이름만 맞췄다.

## 이 가지가 하는 것
- `DifficultyData` (id·이름·단계 번호 `level`·풀이 한 줄) + `data/difficulty/{normal,hard,hell}.tres`, 목록 `data/difficulty/list.tres` (`DifficultyList`, `all_open = true`라 시험 동안 모두 열림, 나중에 잠그려면 이 값을 끄고 풀리는 조건을 더함).
- 수치를 올리는 칸은 없다 (난이도 원칙: 어려움은 적이 영리해지는 것). 단계 번호만 다른 데이터가 읽는다.
- 고른 난이도는 `GameSettings.difficulty_id` (저장 `game/difficulty_id`, 기본 `normal`).
- 판 시작 때 `main.gd`가 `run_config.difficulty_level`을 채운다: 값이 음수(기본 -1)일 때만 고른 난이도의 `level`로. 시험이 직접 정한 값은 그대로.
- 전장 고르기 아래 줄 오른쪽 끝(엄지 자리)에 난이도 단추 (`DifficultyPick`): 누를 때마다 보통 → 어려움 → 지옥 → 보통. 원정 단추는 좁아졌고 잠긴 까닭 글은 두 줄까지 줄바꿈.

## `feat/boss-draw`와 만나는 곳 (코드 수정 없이 맞음)
- `BossDraw.level_of(m)`가 `m.run_config.difficulty_level`을 읽는다 → 이 가지가 그 이름 그대로 `RunConfig.difficulty_level`(int)을 둠.
- `BossDrawPool.draws_by_level = [0, 1, 2]` 배열의 순번 = `DifficultyData.level`.
- `StageApply.stage(m, …)`는 `main._ready`에서 `run_config.difficulty_level`을 채운 **뒤에** 불리므로 첫 판부터 맞는 단계를 읽는다 (순서를 바꾸지 말 것).
- 두 가지 합칠 때 겹칠 파일: `scripts/run/run_config.gd`(이 가지가 한 줄 더함), `main.gd`(두 줄 더함). boss-draw 쪽은 `difficulty_level`을 읽기만 하고 정의하지 않는다.

## 뒤에 오는 일(B2~D1)이 읽을 자리
- 중간 우두머리 특성 수, 적 대형 등은 `DifficultyData`에 칸을 더하기보다 각자 데이터에 `…_by_level` 배열을 두고 `run_config.difficulty_level`로 읽는 방식이 이 틀과 맞다 (draws_by_level과 같은 모양).
- 풀이 글(`summary`)은 어려움이 실제로 하는 일에 맞춰 나중에 고친다 (지금은 boss-draw가 합쳐진 뒤를 가정한 문구).

# 연결 (feat/difficulty-hookup) — 고른 난이도가 실제로 하는 일

## 합치는 순서와 겹침 (연습 가지 practice/0.4.4 = origin/int/next-n-main 위, push 안 함)
순서: `feat/boss-draw` → `feat/enemy-traits` → `feat/mid-boss-traits` → `feat/frog-draw` → `feat/difficulty` → `feat/difficulty-hookup`.
- `feat/enemy-traits`: **충돌** `scripts/data/enemy_data.gd` — 한쪽이 `lifetime`, 다른 쪽이 `traits` 칸을 더함. 둘 다 둠.
- `feat/mid-boss-traits`: **충돌** `scripts/data/enemy_attack_data.gd` — 한쪽이 root_time/marks/spawn_count/draw_* 칸, 다른 쪽이 `hit_slow`/`hit_slow_time` 칸. 둘 다 둠.
- 나머지는 자동으로 합쳐짐. `feat/difficulty`는 처음에 안 합쳐졌는데, 다른 가지가 남긴 untracked `.uid` 파일 때문이었다 (합치기 전에 그 파일들을 지우면 됨).
- 합친 뒤 `godot --import`를 한 번 돌려야 클래스 목록이 맞는다 (안 하면 "Identifier … not declared").
- 합치고 나면 `tests/test_enemy_traits.gd`의 "성질이 비어 있다" 시험은 연결 뒤 뜻이 바뀐다 (아래). 같은 폴더(`data/enemies/traits/`)에 중간 우두머리 묶음 `mid_boss_traits.tres`도 있어 "한국어 이름" 시험은 다른 종류를 건너뛴다.

## 난이도 → 네 군데
| 난이도 | 뽑기 수 (`BossDraw`) | 졸병 성질 (`EnemyData.active_traits`) | 중간 우두머리 성질 수 | 지옥 단계 |
|---|---|---|---|---|
| 보통(0) | 전과 같음 | 꺼짐 | 0 (`mid_traits` 없음) | 없음 |
| 어려움(1) | 풀 `draws_by_level[1]` | 켜짐 | 1 | 없음 |
| 지옥(2) | `draws_by_level[2]` | 켜짐 | 2 | 있음 (`extra_phase_from`) |

- `EnemyTraitData.min_level` (1~2, 기본 1): 이 단계부터 켜짐. 보통(0)에는 어떤 성질도 안 켜진다.
- `EnemyData.active_traits(level)`: `min_level <= level`인 성질만. 기본 인자 0 → 비어 있음.
- `Enemy.difficulty_level` / `EnemySpawner.difficulty_level`: 스폰할 때 적에게 단계를 넘긴다. `EnemyTraits.adjust`는 `e.data.active_traits(e.difficulty_level)`를 쓴다.
- `MidBossTraitPool.count_by_level = [0, 1, 2]`, `count_for(level)`, `get_default()`. `StageApply._difficulty_level(m)`이 우두머리 데이터를 정한 뒤 `BossDraw.level_of(m)`로 `spawner.difficulty_level`을 채우고, 개수가 0보다 크면 `spawner.mid_traits = MidBossTraits.new(풀, 개수, BossDraw.seed_of(m))`, 아니면 null.
- 적 데이터 8종에 성질 하나씩 연결 (한산 흩어짐→왜군 졸병, 한산 방패막이→왜군 중갑, 만주 초승달 수비→중갑, 만주 몰이→추격병, 경복궁 문지기→여진 중갑, 경복궁 바깥 고리→여진 졸병, 초충도 구르는 껍질→풍뎅이, 초충도 굴→쥐).
- `cc_frog.tres`에 `draw_pool`(초충도 뽑기 풀)을 연결. 개구리는 뽑기 풀이 있어야 어려움 이상에서 뽑는다.
- `.tres` 안의 주석은 `;` — `##`는 줄 전체를 무시해 `traits`가 조용히 안 읽힌다 (이번에 겪음).

## 보통이 전과 같다는 증거
`tests/test_difficulty_hookup.gd`: 보통 판은 `difficulty_level` 0 · `mid_traits` null · 우두머리 단계 수 같음, 모든 적 데이터에서 `active_traits(0)`이 비어 있음. 어려움은 중간 성질 1·지옥 단계 없음, 지옥은 중간 성질 2·단계 +1·스폰된 적에 단계 2와 성질 하나.
