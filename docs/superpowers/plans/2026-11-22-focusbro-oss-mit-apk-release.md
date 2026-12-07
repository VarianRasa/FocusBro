# FocusBro OSS License and Public-File Readiness Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Prepare the reviewed FocusBro source and project descriptions for public GitHub hosting under MIT without exposing local operational files or Android signing material.

**Architecture:** Add the standard MIT notice with the confirmed copyright holder, align public README/site copy with that license, and add narrow ignore rules plus a scoped pre-publication readiness check. Do not stage or publish the repository as part of implementation.

**Tech Stack:** Markdown, HTML, PowerShell, Git ignore rules.

**Spec:** `docs/superpowers/specs/2026-11-22-oss-mit-github-apk-release-design.md`

## Global Constraints

- Copyright holder is `FocusBro contributors`; the user confirmed authority to license under MIT and that bundled third-party asset redistribution permissions were reviewed.
- Before implementation, recheck cwd, branch, git status, linked worktrees, and relevant OMC state. Because a new worktree starts from a commit and omits uncommitted edits, compare every target file in the worktree base against the current checkout before editing. If relevant local changes exist, stop and ask whether to use the current checkout or explicitly transfer only the reviewed target-file edits into an isolated worktree; never silently use stale base files or overwrite the current checkout. Do not implement on `main`/`master`.
- Preserve the current worktree’s existing user edits and untracked data; only purpose-specific files may be changed.
- Do not publish, push, create a GitHub Release, or commit.
- Do not remove or broadly rewrite operational files; document public-file review requirements instead.
- Keep Firebase client config required to build; do not commit Firebase service-account credentials or other privileged secrets.

## Review Focus

- **MIT notice does not align with current public claims.** Test: scoped check verifies the root license text, README pointer, and absence of “All rights reserved” in the README and site footer.
- **Signing material could be committed by contributors.** Test: scoped check confirms exact Android signing ignore rules while Firebase client config remains allowed.
- **Local operational state might be included in a future public push.** Test: inspect changed/public file list and document exclusions; do not stage or delete unreviewed data.

---

### Task 1: Add MIT license and reconcile public project copy

**Files:**
- Create: `LICENSE`
- Modify: `README.md`
- Modify: `index.html`
- Create: `tool/check_oss_readiness.ps1`

**Interfaces:**
- Consumes: confirmed copyright holder and redistribution authority above.
- Produces: standard MIT license, accurate public project overview, license pointer, and narrow consistency check.

- [ ] **Step 1: Write the failing OSS readiness check**

Create `tool/check_oss_readiness.ps1`. It must compare `LICENSE` against the complete standard MIT template and require the exact line `Copyright (c) 2024-2026 FocusBro contributors`; fail with a useful message if the file is missing or differs. Require a README Markdown link targeting `LICENSE` (not a generic mention). Fail if README contains “All rights reserved” or if the website footer does. Scope checks to `README.md` and `index.html`; do not scan unrelated historical/internal files.

- [ ] **Step 2: Run the check and confirm the expected failure**

Run: `pwsh -NoProfile -File tool/check_oss_readiness.ps1`
Expected: non-zero because `LICENSE` is absent and conflicting public copy exists.

- [ ] **Step 3: Add the root MIT license**

Create `LICENSE` using the standard MIT text and exact copyright line `Copyright (c) 2024-2026 FocusBro contributors`.

- [ ] **Step 4: Correct README scope and license/contribution copy**

Replace website-only project framing with concise descriptions for the root Flutter app, website, and standalone `web_app/` package. Preserve accurate existing development commands. Add the exact relative link `[MIT License](LICENSE)`. State that bundled third-party components/assets retain their own licenses and attribution.

- [ ] **Step 5: Correct the website footer**

Replace only the `index.html` footer’s “All rights reserved” claim with copyright/license language consistent with the root MIT license; preserve the Indonesian/English presentation.

- [ ] **Step 6: Run the OSS readiness check**

Run: `pwsh -NoProfile -File tool/check_oss_readiness.ps1`
Expected: PASS with no conflicting public claim found.

### Task 2: Protect Android signing files and document public-file review

**Files:**
- Modify: `.gitignore`
- Modify: `tool/check_oss_readiness.ps1`
- Modify: `docs/superpowers/specs/2026-11-22-oss-mit-github-apk-release-design.md`

**Interfaces:**
- Consumes: Task 1 script `tool/check_oss_readiness.ps1`.
- Produces: narrow signing-file ignores and explicit owner review requirements for any public upload.

- [ ] **Step 1: Add failing ignore-rule assertions**

Extend `tool/check_oss_readiness.ps1` to require `/android/key.properties`, `/android/app/*.jks`, and `/android/app/*.keystore` in `.gitignore`. Verify the ignore file does not broadly exclude `android/app/google-services.json` or `lib/firebase_options.dart`.

- [ ] **Step 2: Run the check and confirm the expected failure**

Run: `pwsh -NoProfile -File tool/check_oss_readiness.ps1`
Expected: non-zero until all exact signing patterns are present.

- [ ] **Step 3: Add only Android signing ignore rules**

Add the three exact patterns above; do not change unrelated ignore behavior.

- [ ] **Step 4: Document pre-publication review**

In the design document, record that before any push, inspect the exact staged file list; exclude local `.omc/`, `.claude/`, `.serena/`, `.playwright-mcp/`, `.spec-workflow/`, build outputs, and credentials unless individually reviewed and approved. Review internal audit/planning documents for private data. Verify Firebase API-key restrictions and Firebase security rules; preserve only public client config required to build. The local change does not certify these external/owner checks; report public-readiness as **pending** until the owner performs them and confirms the results.

- [ ] **Step 5: Run the complete scoped check**

Run: `pwsh -NoProfile -File tool/check_oss_readiness.ps1`
Expected: PASS for license consistency and exact signing ignores.

### Task 3: Review the OSS changes without publishing

**Files:** Review only `LICENSE`, `README.md`, `index.html`, `.gitignore`, `tool/check_oss_readiness.ps1`, and the scoped design-document edit.

- [ ] **Step 1: Inspect checkout and scoped diff**

Run `git status --short --branch`; inspect only the listed paths. Confirm no unrelated user file was changed, staged, or removed.

- [ ] **Step 2: Run an independent review**

Ask a fresh reviewer to check the MIT text/copyright consistency, accuracy of README claims, scoped test behavior, ignore specificity, and absence of credential exposure. Fix verified issues.

- [ ] **Step 3: Verify**

Run `pwsh -NoProfile -File tool/check_oss_readiness.ps1` and inspect the final scoped diff. No push, release, staging, or commit.

- [ ] **Step 4: Report remaining owner actions**

List the target GitHub repository/remote confirmation, exact public file-set review, and Firebase API/rules validation. Do not claim the repository has been published or is fully public-ready until these owner checks are completed and confirmed.
