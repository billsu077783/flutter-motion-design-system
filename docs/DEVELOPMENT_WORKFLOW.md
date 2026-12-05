# FMDS development workflow (v0.1.4)

## Before every submission

- Work on a feature/fix branch; inspect the diff against main and keep changes scoped.
- Check syntax, imports, unused declarations, SDK/API compatibility, dependency changes, asset paths, shader uniform ABI and lifecycle changes.
- Use Flutter 3.38.5. Where the SDK is available, run from apps/render_lab:
  `flutter pub get`, `dart format lib test`, `flutter analyze`, `flutter test`, and `flutter build web --release`.
- If the SDK is unavailable, explicitly report that local executable checks were not run; rely on PR CI and never claim a local pass.
- Review workflow YAML, shell commands and deployment paths when changing infrastructure.
- Preserve the accepted Glass Engine 1.0 baseline unless explicitly requested.

## Refactoring impact check

- Enumerate all Dart files under lib and test, including nested directories; inspect every reference to moved, renamed or removed symbols, not only changed files.
- Verify direct imports or intentional exports for each consumer; Dart imports are not transitive.
- Inspect interface implementations, constructor calls, tests, asset declarations and shader bindings together.
- Compare frozen shader and parameter defaults against the accepted baseline.
- Record the exact checked revision, findings and checks not executed. Require successful PR analysis, tests and release build before acceptance.

## PR and acceptance

Every change goes through a PR. PR Validation must succeed; Pages Assembly must deploy the corresponding preview for deployment-impacting changes only. For non-runtime changes, retain the previous preview and report its deployed SHA separately. Provide PR, Actions run and preview links, plus the actual head SHA and check results. Preview path: /flutter-motion-design-system/previews/pr-N/. The user must approve the current revision before merging. Recheck the head SHA and CI before merge. After merge verify preview cleanup; production content may be unchanged.

## Deployment

One repository, one Pages site. Assemble main at the root and successful same-repository PR builds under previews/pr-N/. A failed preview is omitted; a failed main build blocks publication. Serialize Pages deployments. Keep main and refs/pull/*/merge environment rules; do not grant unrestricted deployment access. Do not merge untrusted workflow changes.

## Scope and deferred work

The v0.1.4 acceptance scope is normal PR CI, independent preview and user-approved merge. Dedicated multi-PR failure/concurrency tests, strict formatting enforcement, committed dependency lockfile and further infrastructure hardening are deferred to normal development. CI currently formats before analysis and archives the generated lockfile; neither is equivalent to a committed lockfile or a strict formatting gate.

## Pages deployment impact

PR validation remains independent and runs for all PR changes. Pages Assembly checks the actual before/after event diff for synchronize and main push (not the cumulative PR diff). Documentation, test-only files, golden fixtures under test, and explicitly listed validation-only tools do not deploy. Runtime sources, shaders, assets, web files, dependency manifests/locks, Pages workflow and unknown paths deploy conservatively. Mixed changes deploy. Renames count both paths. Missing commit history triggers deployment rather than silently skipping. PR open/reopen/close and manual dispatch always assemble to create or remove previews. Skipped deployment retains the previously published SHA; do not bump gallery version for documentation/test-only changes. Current assembly still rebuilds all open previews when deployment is required.

## Mandatory candidate gate

Before advancing a formal PR branch, create a candidate/<task> branch at its current head, commit the complete task there, and run FMDS Candidate Preflight (push event). No candidate PR is opened; Pages only deploys main and open PRs. Require completed success for the exact candidate SHA and the preflight job, not a previous run. If fixes are needed, consolidate them into a single commit based on the original formal head, then validate that exact new SHA again. Promote only the identical validated SHA using a compare-and-swap ref update; if the formal head changed, rebase/revalidate. PR CI remains a second gate. Never report a local test pass when unavailable. This is an operational gate, not server-enforced branch protection. Bootstrap infrastructure is itself validated on a candidate branch before opening its PR.
