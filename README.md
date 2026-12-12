# lean-prd 스타터 킷

과제 5 "BML 기반 Lean PRD Skill 구축"의 시작점입니다. 이 폴더의 내용을 자신의 저장소 루트에 그대로 복사하세요.

## 들어 있는 것

| 경로 | 상태 | 할 일 |
|---|---|---|
| `.claude/skills/lean-prd/SKILL.md` | **스켈레톤 (TODO)** | 완성 — Part A-1 |
| `.claude/skills/lean-prd/references/*.md` | 완성 | 읽고, 최소 1개를 자신의 도메인에 맞게 보강 — Part A-2 |
| `.claude/skills/lean-prd/assets/prd-templates/*.md` | 완성 | 필요 시 열 추가 가능 (필수 헤딩은 유지) |
| `.claude/skills/lean-prd/scripts/validate_prd.py` | 완성 | `CUSTOM_RULES`에 규칙 2개 이상 추가 — Part A-3 |
| `.github/ISSUE_TEMPLATE/experiment.md` | 완성 | 강의 Section 08 템플릿. Part C 실험을 Issue로 등록 |
| `.github/workflows/validate-prd.yml` | 완성 | (가점) 그대로 두면 PR마다 검증 실행 |
| `docs/prd/` | 비어 있음 | Skill이 생성 — Part B |

## 권장 순서

1. `references/bml-cycle.md`를 먼저 읽는다. SKILL.md의 "왜 이 순서인가"는 여기서 나온다.
2. `references/prd-section-guide.md`로 12개 파일의 규격을 파악한다.
3. `SKILL.md`의 TODO를 위에서부터 채운다. 각 TODO에는 "무엇을"과 "왜"가 모두 필요하다.
4. Claude Code를 열고 아이디어를 한 줄 입력해 본다. Skill이 트리거되지 않으면 `description`을 고친다.
5. `python3 .claude/skills/lean-prd/scripts/validate_prd.py docs/prd`가 통과할 때까지 Skill 지시문을 고친다 — PRD 파일을 직접 고치는 것이 아니라 **Skill을 고쳐서 다시 생성**하는 것이 이 과제의 핵심이다.

## Skill 인식 확인

```bash
claude
> /lean-prd
```

슬래시 명령이 뜨지 않으면 `.claude/skills/lean-prd/SKILL.md`의 frontmatter(`name`, `description`)가 올바른 YAML인지 확인하세요.
