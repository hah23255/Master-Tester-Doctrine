# Master-Tester-Doctrine

**English** | [简体中文](translations/README.zh-CN.md) | [Deutsch](translations/README.de.md) | [한국어](translations/README.ko.md) | [日本語](translations/README.ja.md) | [Български](translations/README.bg.md)

Rules for testing and auditing software, packaged as two skills. For engineers who write, review or audit code. Scripts and configs are for TypeScript and JavaScript.

| Skill | Use it for | Language |
|---|---|---|
| [`master-tester-doctrine`](skills/master-tester-doctrine/SKILL.md) | Writing, reviewing and debugging tests; test gates in CI | Rules: any. Scripts and configs: TypeScript and JavaScript |
| [`master-tester-audit`](skills/master-tester-audit/SKILL.md) | Auditing a codebase, a pull request or a third-party report, with severities S0 to S4 | Any |

## History

- **March 2026:** the first rules were written down as field notes from production faults. The earliest dated one is from 5 March: a database connection opened at import kept the test runner from exiting, and it took eight CI runs to trace.
- **May 2026:** the audit rules were used on a production web application from 4 to 9 May, with 60 findings across ten phases, and adopted on 9 May. Version 2.0.0 of the testing rules followed on 18 May, and by 27 May they were also in use on a Python project.
- **July and August 2026:** use on a large test suite added stricter habits, above all breaking a fix on purpose to prove that its test notices.
- **December 2026:** the doctrine's own scripts were put to the test, and several failed. Version 2.0.1 corrects them, and this repository brings both skills together.

## Lessons learnt

Each one comes from a real finding. Names and details are left out.

**Evidence**

1. **A review is a list of hypotheses.** One outside report missed every critical defect and cited the wrong files. Open each cited line before you act on it. (May 2026)
2. **Success with no work done is a failure.** Calls that were being refused still reported "completed successfully", with zero usage. Assert the work, not just the absence of an error. (March 2026)
3. **Widen the sample before you name the cause.** One failure in a sample of five could mean one bad record or many. Checking all 23 showed a single stale one. (May 2026)
4. **Name the machine you measured.** Figures from a development machine were reported as production facts more than once. (Summer 2026)

**Tests**

5. **A test you have never seen fail proves nothing.** Put the defect back and watch the test go red. One test had passed on the very fault it was written to catch. (July 2026)
6. **Assert what must be absent.** When a fix narrows something, "contains X" still passes on the old, wide version. (July 2026)
7. **Mocks hide the layer they replace.** Route tests that mocked the security layer stayed green while real requests were refused. Send at least one test through the real path. (May 2026)
8. **Open connections on first use, not at import.** Otherwise tests that never touch the database can still keep the runner from exiting. (March 2026)

**Gates and checks**

9. **Ask what a check would miss.** A freshness check read a folder's date and stayed green while the folder was being emptied. (Summer 2026)
10. **Count what you skip.** A step that drops records and exits cleanly looks the same as one that processed them all. (Summer 2026)
11. **Exemption lists grow.** A short list of old files excused from a rule reached about 30 and became the reason to add more. Fix the backlog in small batches instead. (Summer 2026)
12. **Test the tools that test the code.** This doctrine's CI gate failed clean projects, its installer copied nothing and its verifier reported success on failure. The scripts passed 3 of 16 checks before the fix and pass all 16 now. (December 2026)

**Changes**

13. **Fix the class, not the instance.** The same fault sat behind four call sites. One change in the shared function fixed all of them. (May 2026)
14. **Code with no callers is not a feature.** A shared function was merged and counted as done, but nothing used it. (May 2026)
15. **Apply a database change before the code that needs it.** The other order takes pages down until the change arrives. (May 2026)

## Install

In one project, from its root, where `<this-repo>` is your copy of this repository:

```bash
mkdir -p .claude/skills
cp -r <this-repo>/skills/master-tester-doctrine .claude/skills/
cp -r <this-repo>/skills/master-tester-audit .claude/skills/
```

For a TypeScript or JavaScript project, set up the tools as well. This installs dev dependencies and never overwrites a file:

```bash
bash .claude/skills/master-tester-doctrine/scripts/install.sh
bash .claude/skills/master-tester-doctrine/scripts/verify.sh
```

In every project at once, as a plugin. Switch off any older copy of `master-tester-doctrine` first, or both will load:

```
/plugin install master-tester --marketplace hah23255/Master-Tester-Doctrine
```

## Check the scripts

```bash
bash tests/check-doctrine-scripts.sh skills/master-tester-doctrine
```

The check uses stand-ins for npm and npx. It installs nothing and does not run dependency-cruiser, knip or TypeScript.

## Author and license

H_A_Hristov. Licensed under the [Apache License 2.0](LICENSE). Changes are listed in the [changelog](skills/master-tester-doctrine/CHANGELOG.md).
