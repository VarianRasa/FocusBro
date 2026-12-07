# FocusBro Signed Android APK Release Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Automatically build a trusted Android release APK and publish it with a SHA-256 checksum to GitHub Releases whenever a valid version tag is pushed.

**Architecture:** Configure Gradle release signing to require a dedicated, newly provisioned upload key and fail closed when any property is missing. A least-privilege GitHub Actions workflow validates `vMAJOR.MINOR.PATCH`, builds with Flutter `3.44.8`, and creates a release only for the pushed tag with the APK and checksum attached.

**Tech Stack:** Flutter/Dart, Gradle/Groovy, GitHub Actions YAML, GitHub CLI, PowerShell checks.

**Spec:** `docs/superpowers/specs/2026-11-22-oss-mit-github-apk-release-design.md`

## Global Constraints

- Release trigger is a pushed canonical semantic-version tag `vMAJOR.MINOR.PATCH`; each component is `0` or a non-zero digit followed by digits, with no leading zeros (reject `v01.2.3`).
- Use Flutter `3.44.8` and build with `flutter build apk --release --no-tree-shake-icons`.
- A public release must use the newly provisioned dedicated Android upload key via GitHub Actions secrets; no debug-key fallback.
- Build/sign runs with `contents: read` only and checkout `persist-credentials: false`; a separate publish job has `contents: write`, no source checkout or signing secrets, and receives only the APK/checksum artifact. Scope `GH_TOKEN` to the release-create/upload step in that publish job.
- Signing secrets must be stored in a protected GitHub Actions environment named `android-signing`, configured with required maintainer approval and allowed deployments restricted to canonical `v*` tags. Protect this environment's secrets to the workflow only; the build/sign job must reference it. The publish job must not reference this environment or receive signing secrets. The repository must protect the `v*` tag namespace with a ruleset restricting tag creation/updates to trusted maintainers; an unrestricted tag pusher must not be able to invoke the signer.
- Back up the signing key securely in approved encrypted storage and document recovery before first release; preserve it to enable updates for direct APK installs. Losing this key prevents future APK updates.
- Publishing is rerun-safe: create a release only if absent; otherwise replace only the expected APK/checksum assets and preserve release notes/unrelated assets.
- Do not commit keystores, signing properties, service-account credentials, or other secrets.
- Do not publish, push, create a GitHub Release, or commit as part of implementation.
- Before implementation, recheck cwd, branch, git status, linked worktrees, and relevant OMC state. A new worktree starts from a commit and omits uncommitted edits; compare every target file against the current checkout first. If relevant local changes exist, stop and ask whether to use the current checkout or explicitly transfer only reviewed target-file edits into an isolated worktree; never silently use stale base files or overwrite the current checkout. Do not implement on `main`/`master`.
- Preserve the current worktree’s existing user edits and untracked data; only purpose-specific files may be changed.
- No production Firebase changes/cloud integration tests and no application ID/permission/Play policy changes.

## Review Focus

- **Existing release config signs with debug key or permits unsigned fallback.** Test: focused readiness test verifies `release` never selects debug signing; release Gradle configuration without secrets fails before packaging.
- **A malformed tag or repeated version creates an invalid release/build.** Test: only canonical `vMAJOR.MINOR.PATCH` passes; components are `0` or `[1-9][0-9]*`, so `v01.2.3` is rejected; build number is a positive monotonic CI run number.
- **Secrets leak to logs, PR runs, artifacts, or release assets, or untrusted tag writers invoke signing.** Test: build/sign job uses `contents: read`, checkout sets `persist-credentials: false`, and has no write token; publish job has no checkout/signing secrets and does not reference the `android-signing` environment, and consumes only the build artifact. The environment requires maintainer approval and allows only `v*` deployment tags; repository ruleset restricts `v*` tag creation/updates to trusted maintainers; secrets are unavailable to PR workflows; temp keys are cleaned; only APK/checksum assets upload. Owner confirms external environment/ruleset settings.
- **Release can create a release for a nonexistent pushed tag or fail on rerun after partial upload.** Test: create uses `--verify-tag`; rerun updates/replaces only the expected APK/checksum assets in an existing release without overwriting release notes or unrelated assets.
- **Build/upload happens despite failed release validation or signing.** Test: workflow dependencies enforce valid tag and successful signed build before artifact upload; publish job only runs after successful artifact upload.
- **A rerun fails or overwrites unrelated release data.** Test: rerun with an existing release and with a partially missing asset replaces only the expected APK/checksum, preserving notes and unrelated assets.
- **Signing key loss prevents user updates.** Test: release documentation includes encrypted backup location/owner and a recovery procedure; do not place backup material in source control or CI artifacts.

---

### Task 1: Configure release signing to fail closed

**Files:**
- Modify: `android/app/build.gradle`
- Create: `android/key.properties.example`
- Modify: `.gitignore` (only if exact patterns are not already present)
- Test: `test/android_release_readiness_test.dart` (existing test baseline already asserts key.properties-based signing and is expected to fail before this task because source currently uses debug signing)
- Cross-plan dependency: OSS plan adds `tool/check_oss_readiness.ps1`; run it during final verification if that plan has been implemented, otherwise report it as pending and do not claim it passed.

**Interfaces:**
- Consumes: New release upload keystore, to be created by owner outside this change and configured in GitHub Actions.
- Produces: Gradle `signingConfigs.release`, requiring all `storeFile`, `storePassword`, `keyAlias`, and `keyPassword` values and never using debug signing for a release build.

- [ ] **Step 1: Inspect existing Android release tests and local configuration**

Read `test/android_release_readiness_test.dart`, `android/app/build.gradle`, `.gitignore`, and current release-readiness documentation. Do not read or copy secret values. Confirm exact assertions/file state before editing.

- [ ] **Step 2: Record the existing focused-test baseline**

Run `flutter test test/android_release_readiness_test.dart` before changing it. The current test file already asserts key-properties-based signing while the current Gradle release block uses debug signing, so a baseline failure may predate this task. Record the actual result; do not misattribute it to new assertions.

- [ ] **Step 3: Add only missing signing assertions and confirm they fail**

After reviewing existing coverage, extend `test/android_release_readiness_test.dart` only for missing checks: all four required properties (`storeFile`, `storePassword`, `keyAlias`, `keyPassword`), release config assignment, no debug fallback, and `.keystore` ignore coverage. Run the focused test and confirm these expectations are not satisfied before implementation.

- [ ] **Step 4: Implement fail-closed Gradle release signing**

Load `android/key.properties` when present; require all four properties when a release task/configuration is requested; set `signingConfigs.release` only from those properties. If absent/incomplete, stop with a useful error. Remove `signingConfigs.debug` from `buildTypes.release`. Keep debug signing behavior unchanged.

- [ ] **Step 5: Add safe properties example and ignore patterns**

Create `android/key.properties.example` with placeholder values and instructions not to commit the real file or keystore. Add only `/android/key.properties`, `/android/app/*.jks`, `/android/app/*.keystore` to `.gitignore` if absent.

- [ ] **Step 6: Verify signing behavior**

Run `flutter test test/android_release_readiness_test.dart`. Also run an Android release Gradle configuration/build check without the key and confirm it fails with the expected signing message before an APK can be generated. Do not produce a debug-signed release APK.

### Task 2: Implement tag-triggered GitHub Release workflow

**Files:**
- Create: `.github/workflows/android-release.yml`
- Create: `tool/check_android_release_workflow.ps1`
- Modify: `docs/android-release-readiness.md`
- Modify: `README.md`
- Test: `test/android_release_readiness_test.dart` (only where checking source configuration is appropriate)

**Interfaces:**
- Consumes: Task 1 Gradle signing configuration; Actions secrets `ANDROID_KEYSTORE_BASE64`, `ANDROID_STORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`.
- Produces: Release asset `focusbro-<version>-android.apk` and matching `<apk>.sha256` attached to GitHub Release; a rerun updates only these expected assets if that tag’s release already exists.

- [ ] **Step 1: Write failing static workflow checks**

Create `tool/check_android_release_workflow.ps1` that validates tag-only `v*`, canonical semantic-version regex `^v(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$`, build/sign job `contents: read`, checkout `persist-credentials: false`, separate publish job `contents: write` with no checkout or signing secrets, Flutter `3.44.8`, release build flags, protected `environment: android-signing` on the build/sign job only, four environment-secret names, temporary signing-file creation/cleanup, a step-scoped `GH_TOKEN`, checksum generation, and `--verify-tag`. Require explicit rerun-safe handling for existing releases that replaces only expected APK/checksum assets and preserves release notes/unrelated assets. Check presence only; never print secret values. The environment’s required approval, allowed `v*` tags, and repository tag ruleset are owner-side settings that the script cannot inspect; report **public release signing is unverified** unless the owner confirms them. Run it and confirm expected failure because the workflow does not exist.

- [ ] **Step 2: Implement the workflow**

Create `.github/workflows/android-release.yml` with tag push `v*` only. The build/sign job sets `permissions: contents: read`, checks out source with `persist-credentials: false`, configures Java 17 and Flutter `3.44.8`, fetches packages, and validates the canonical tag regex `^v(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$` before touching signing values. Build name is tag without leading `v`; build number is `${{ github.run_number }}` (positive and monotonic per repository). The job references the protected `android-signing` environment and creates `android/key.properties` plus decodes `ANDROID_KEYSTORE_BASE64` into `$RUNNER_TEMP` only after environment approval. The environment’s required maintainer approval and allowed `v*` tags are owner-configured, and the repository tag ruleset must limit `v*` tag creation/updates to trusted maintainers. Before enabling release access, the owner must securely back up the signing key in approved encrypted storage and confirm the recovery procedure. Then run `flutter build apk --release --no-tree-shake-icons`; rename APK to `focusbro-<version>-android.apk`; generate SHA-256; upload only APK and checksum as an Actions artifact. Clean both temporary signing files with an `if: always()` step. A separate publish job sets `permissions: contents: write`, does not reference `android-signing`, does not checkout source, exposes no signing secrets, and downloads only the APK/checksum artifact. It scopes `GH_TOKEN: ${{ github.token }}` to the release-publication command. If a release for the tag does not exist, create it with `gh release create <tag> --verify-tag --generate-notes <apk> <checksum>`; if it exists (for example a partially completed prior run), use `gh release upload <tag> <apk> <checksum> --clobber` to replace only same-named expected assets, leaving release notes and unrelated assets untouched. Add a verification step for both first publish and rerun behavior. Pin every third-party action to a reviewed full commit SHA; do not use movable version tags for release-critical actions.

- [ ] **Step 3: Validate the workflow**

Run `pwsh -NoProfile -File tool/check_android_release_workflow.ps1`; use an installed YAML/actionlint parser if available. Validate tags `v0.0.0`, `v1.2.3` accepted and `v01.2.3`, `1.2.3`, `v1.2`, `v1.2.3-rc.1` rejected before signing. Confirm absent secrets cannot reach a publish step and release command cannot auto-create a missing tag because `--verify-tag` is present. Exercise first publish, rerun after an existing release, and partial asset recovery; ensure only the APK/checksum are replaced and release notes/unrelated assets remain unchanged.

- [ ] **Step 4: Document owner setup and distribution**

Update `docs/android-release-readiness.md` to describe actual Gradle signing behavior and owner actions: generate the new upload key; add the base64 keystore plus store password, key alias, and key password as secrets in the protected `android-signing` environment; require maintainer approval; restrict environment deployments to `v*`; configure a repository ruleset limiting `v*` tag creation/updates to trusted maintainers; store an encrypted backup of the key in approved secure storage and document recovery before first release; preserve the key to support app upgrades; push canonical tags `vX.Y.Z`; download APK/checksum from GitHub Releases; verify checksum. State that public release signing remains unverified until the owner confirms the `android-signing` environment, approval/tag filters, tag ruleset, and secure backup. Document that compile needs the checked-in Firebase client config but no privileged Firebase secret, and release testing must not contact production Firebase unintentionally.

- [ ] **Step 5: Add README APK download instructions**

Add a short Android section that points to GitHub Releases and explains the APK is generated by tag-triggered Actions. Do not commit APK binaries or link to stale `assets/downloads` files.

- [ ] **Step 6: Run focused release validations**

Run the existing focused test and both PowerShell checks. Run format/analyze/root tests if toolchain/resources allow; run the release build only if a test signing key is available, and never use the debug key. Report any unrelated failures with actual output.

### Task 3: Independent review and final verification

**Files:** Review only `android/app/build.gradle`, `android/key.properties.example`, `.gitignore`, `.github/workflows/android-release.yml`, `docs/android-release-readiness.md`, `README.md`, `tool/check_android_release_workflow.ps1`, and focused test changes.

- [ ] **Step 1: Inspect status and scoped diff**

Run `git status --short --branch`; inspect diff only for the listed paths. Verify unrelated local edits remain untouched and no key, real signing properties, or APK was added.

- [ ] **Step 2: Request independent security/code review**

Ask a fresh reviewer to inspect signing correctness, secret exposure, tag validation, action pinning, minimal permissions, and upload ordering. Correct verified defects.

- [ ] **Step 3: Run verification before completion**

Run both PowerShell checks, focused Flutter test, YAML validation, and relevant Flutter analyze/test/format commands. Confirm release build without secrets fails closed if environment supports running Gradle. No commit or external publishing.

- [ ] **Step 4: Report outstanding owner actions**

List required key generation and protected environment/Actions-secret setup, maintainer approval and tag-ruleset confirmation, repository/remote selection, Firebase API/rules review, permission/privacy disclosure review, and build limitation if any. Do not claim the signing boundary is verified, or that any release/download URL exists, unless the owner checks were actually completed and the release was created and verified.
