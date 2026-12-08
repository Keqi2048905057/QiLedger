| # | Group | Item | Result | Detail |
| --- | --- | --- | --- | --- |
| 1 | 1.files | AGENTS.md | PASS | size=14756 |
| 2 | 1.files | README.md | PASS | size=6633 |
| 3 | 1.files | .gitignore | PASS | size=1698 |
| 4 | 1.files | docs/PROJECT_PLAN.md | PASS | size=32291 |
| 5 | 1.files | docs/PRD.md | PASS | size=23661 |
| 6 | 1.files | docs/ARCHITECTURE.md | PASS | size=15640 |
| 7 | 1.files | docs/DATABASE.md | PASS | size=40245 |
| 8 | 1.files | docs/ACCOUNTING_RULES.md | PASS | size=22838 |
| 9 | 1.files | docs/API_SPEC.md | PASS | size=19417 |
| 10 | 1.files | docs/SYNC_PROTOCOL.md | PASS | size=42812 |
| 11 | 1.files | docs/UI_UX_SPEC.md | PASS | size=12095 |
| 12 | 1.files | docs/UI_COMPONENTS.md | PASS | size=8013 |
| 13 | 1.files | docs/SECURITY.md | PASS | size=9657 |
| 14 | 1.files | docs/TEST_PLAN.md | PASS | size=11360 |
| 15 | 1.files | docs/ER_DIAGRAM.md | PASS | size=12330 |
| 16 | 1.files | docs/OPEN_QUESTIONS.md | PASS | size=11187 |
| 17 | 1.files | docs/GLOSSARY.md | PASS | size=5728 |
| 18 | 1.files | docs/decisions/ADR-001-TECH-STACK.md | PASS | size=8046 |
| 19 | 1.files | management/PHASE_STATUS.md | PASS | size=10605 |
| 20 | 1.files | management/PHASE_DEPENDENCIES.md | PASS | size=4144 |
| 21 | 1.files | management/CHANGELOG.md | PASS | size=10236 |
| 22 | 1.files | management/HANDOFF_TEMPLATE.md | PASS | size=3265 |
| 23 | 1.files | management/DECISION_LOG.md | PASS | size=12929 |
| 24 | 1.files | management/INITIALIZATION_CHECK.md | PASS | size=7531 |
| 25 | 1.files | management/PHASE00_REMEDIATION.md | PASS | size=21090 |
| 26 | 1.files | management/INITIALIZATION_REPORT_R1.md | PASS | size=14438 |
| 27 | 1.files | prompts/*.md count == 19 | PASS | count=19 |
| 28 | 1.files | docs/*.md count == 14 | PASS | count=14 |
| 29 | 1.files | docs/decisions/*.md count == 1 | PASS | count=1 |
| 30 | 1.files | design docs total == 15 | PASS | count=15 |
| 31 | 1.files | phase numbers 00..18 complete | PASS | missing= |
| 32 | 2.integrity | no U+FFFD replacement chars | PASS | hits= |
| 33 | 2.integrity | code fences balanced | PASS | hits= |
| 34 | 3.phases | PROJECT_PLAN has 19 phase rows | PASS | count=19 |
| 35 | 3.phases | PHASE_DEPENDENCIES has 19 phase rows | PASS | count=19 |
| 36 | 3.phases | PHASE_STATUS has 19 phase rows | PASS | count=19 |
| 37 | 3.phases | phase names PLAN == DEPENDENCIES | PASS |  |
| 38 | 3.phases | prompt prerequisites == dependency matrix | PASS |  |
| 39 | 4.prompts | all 19 prompts have 14 required sections | PASS |  |
| 40 | 4.prompts | every prompt requires AGENTS.md | PASS |  |
| 41 | 4.prompts | every prompt requires HANDOFF_TEMPLATE.md | PASS |  |
| 42 | 4.prompts | every prompt requires status + dependency docs | PASS |  |
| 43 | 4.prompts | every prompt has test command + handoff requirement | PASS |  |
| 44 | 5.refs | all referenced paths exist (whitelist excluded) | PASS | dangling= |
| 45 | 6.fields | DATABASE & ER contain occurred_local_date | PASS | db=True er=True |
| 46 | 6.fields | DATABASE & ER contain occurred_tz | PASS | db=True er=True |
| 47 | 6.fields | DATABASE & ER contain occurred_offset_minutes | PASS | db=True er=True |
| 48 | 6.fields | DATABASE & ER contain server_updated_at | PASS | db=True er=True |
| 49 | 6.fields | DATABASE & ER contain local_revision | PASS | db=True er=True |
| 50 | 6.fields | DATABASE & ER contain sync_base_version | PASS | db=True er=True |
| 51 | 6.fields | DATABASE & ER contain fee_minor | PASS | db=True er=True |
| 52 | 6.fields | DATABASE & ER contain currency_scale | PASS | db=True er=True |
| 53 | 6.fields | DATABASE & ER contain base_payload | PASS | db=True er=True |
| 54 | 6.fields | DATABASE & ER contain restore_epoch | PASS | db=True er=True |
| 55 | 6.fields | API & SYNC contain occurred_local_date | PASS | api=True sync=True |
| 56 | 6.fields | API & SYNC contain server_updated_at | PASS | api=True sync=True |
| 57 | 6.fields | API & SYNC contain fee_minor | PASS | api=True sync=True |
| 58 | 6.fields | API & SYNC contain currency_scale | PASS | api=True sync=True |
| 59 | 6.fields | API & SYNC contain restore_epoch | PASS | api=True sync=True |
| 60 | 6.fields | API & SYNC contain batch_id | PASS | api=True sync=True |
| 61 | 6.fields | API & SYNC contain next_cursor | PASS | api=True sync=True |
| 62 | 6.fields | API & SYNC contain has_more | PASS | api=True sync=True |
| 63 | 6.fields | API error codes >= 30 | PASS | count=37 |
| 64 | 7.acct | INV-01..INV-11 all defined | PASS | missing= |
| 65 | 7.acct | INV-08 correction documented | PASS | signed-sum + inclusion flag |
| 66 | 7.acct | conflict state machine: 6 states | PASS | missing= |
| 67 | 7.acct | sync runner: 6 states | PASS | missing= |
| 68 | 7.acct | SY-T1..SY-T22 all defined | PASS | missing= |
| 69 | 7.acct | 10 high-risk sync scenarios all covered | PASS | missing= |
| 70 | 8.legacy | no active client_seq / next_push_hint | PASS |  |
| 71 | 8.legacy | backend/migrations absent | PASS | only backend/alembic allowed |
| 72 | 9.tests | TEST_PLAN uses per-package dart test | PASS | no repo-root dart test |
| 73 | 9.tests | TEST_PLAN avoids 'dart test packages/ledger_domain' | PASS | v1.0 bad command |
| 74 | 9.tests | TEST_PLAN has pytest command | PASS | - |
| 75 | 10.counts | PROJECT_PLAN declares 19 phases | PASS | - |
| 76 | 10.counts | PROJECT_PLAN declares 19 prompts | PASS | - |
| 77 | 10.counts | PHASE_STATUS has a valid status token | PASS | - |
| 78 | 10.counts | UI_UX_SPEC page rows == 21 | PASS | count=21 |
| 79 | 10.counts | UI_COMPONENTS nav rows == 21 | PASS | count=21 |
| 80 | 10.counts | page count identical in both docs | PASS | spec=21 comp=21 |
| 81 | 6.fields | every API body field is a DATABASE column or documented DTO field | PASS | orphans= |
| 82 | 6.fields | DTO-only fields are documented in API_SPEC | PASS | - |
| 83 | 10b.state | every conflict state appears in transition table | PASS | missing= |
| 84 | 10b.state | terminal states are declared non-reversible | PASS | - |
| 85 | 10b.state | CONFLICT_STALE defined in SYNC and API | PASS | - |
| 86 | 10b.state | sync runner states all mapped | PASS | missing= |
| 87 | 10c.coverage | B-01..B-31 each have a remediation row | PASS | missing= |
| 88 | 10c.coverage | E-01..E-07 each have a remediation row | PASS | missing= |
| 89 | 10c.coverage | no B/E item left BLOCKED | PASS | blocked=0 |
| 90 | 10c.coverage | D-01..D-11 all registered | PASS | missing= |
| 91 | 10c.coverage | D-01..D-11 present in DECISION_LOG | PASS | missing= |
| 92 | 10c.coverage | decided questions are not left OPEN | PASS | still-open= |
| 93 | 10d.er | all 16 tables present in DATABASE | PASS | missing= |
| 94 | 10d.er | all 16 tables present in ER_DIAGRAM | PASS | missing= |
| 95 | 10d.er | fee field uniformly named fee_minor | PASS |  |
| 96 | 11.git | no git remote configured | PASS | remote=[] |
| 97 | 11.git | no sensitive file tracked | PASS |  |

**Total: 97 / 97 passed, 0 failed**

