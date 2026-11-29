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
