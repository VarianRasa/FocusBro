# FocusBro OSS and Android APK Release Design

## Intent

Prepare FocusBro for a public GitHub repository under the MIT License and establish a repeatable way to publish installable Android APKs on GitHub Releases. The user confirmed the copyright holder is **FocusBro contributors**, authority to license the project under MIT, and that redistribution permissions for third-party assets have been reviewed.

## Goals

- Add the MIT license notice and reconcile repository/site statements that currently say “All rights reserved.”
- Add a GitHub Actions release workflow that builds a release APK when a `vX.Y.Z` tag is pushed and attaches it to a GitHub Release.
- Ensure release APKs use a stable Android upload key from GitHub Actions secrets; never fall back to the debug key for a public release.
- Document tag/version convention, required secrets, and how to download the APK.
- Audit the intended public file set for accidental credentials and local operational/build files before any actual public upload.

## Non-goals and anti-goals

- Do not create or publish a GitHub repository, push commits/tags, create a Release, or upload an APK in this task without a confirmed target repository and explicit final go-ahead.
- Do not change Firebase production configuration, rules, data, or deploy services.
- Do not change the Android application ID, remove permissions, or claim Play Store readiness; existing release-readiness notes identify decisions that require separate product/privacy review.
- Do not publish a release signed with a debug key or commit a keystore, signing properties, or service-account credential.
- Do not stage or publish the large existing worktree changes as part of this task.

## Current state and constraints

- The website currently displays `© 2024 FocusBro`; preserve that origin year and use the line `Copyright (c) 2024-2026 FocusBro contributors` in the MIT license. Do not reduce the attribution to 2026 only.

- There is no `LICENSE` file. README and the website footer include “All rights reserved.” statements.
- The current `android/app/build.gradle` assigns the debug signing configuration to the release build. Existing release-readiness documentation describes a different signing setup, so the actual configuration must be made safe and documentation aligned.
- Existing `.github/workflows/flutter-quality.yml` does not build or publish an APK. It pins Flutter 3.44.8.
- `pubspec.yaml` declares version `1.0.0+1`; tag-driven version name and a monotonically increasing Android build number must be supplied in CI.
- Firebase client configuration is checked in and may remain public-client configuration; no Firebase production secrets are needed for compilation. Do not run cloud integration tests against production.
- The worktree contains many unrelated modified/untracked files, including local operational files. The configured `origin` remote is `https://github.com/VarianRasa/FocusBro.git`; before any push or public release, verify the target owner/repository and obtain explicit publication approval. Preserve all existing edits. Limit implementation to purpose-specific files and inspect the exact final file set before any external publication.
- GitHub Actions tag filters and `contents: write` are documented as the required trigger/permission to create a release. Release workflow should use least privilege and must not expose signing secrets to pull-request workflows.

## Approaches

1. **Push a version tag (`vX.Y.Z`) — chosen.** A tag push builds the release APK and creates a GitHub Release with APK and SHA-256 checksum. This is straightforward for repeatable releases and matches the existing `pubspec.yaml` semantic version. Requires a stable upload keystore and password/alias values in Actions secrets.
2. **Publish a GitHub Release manually, then build.** Adds a human approval step before compilation/publication but introduces a more cumbersome event hand-off and is not the user's selected approach.
3. **Build APKs on every branch/PR and upload only as workflow artifacts.** Useful for testing, but does not create downloadable versioned GitHub Releases; not sufficient for the requested distribution path.

## Chosen behavior

- Workflow trigger: push tags matching `v*`; validate canonical semantic version `vMAJOR.MINOR.PATCH` before publishing. Each numeric component is `0` or a non-zero digit followed by digits; reject leading zeros (for example `v01.2.3`).
- Use Flutter 3.44.8, run dependency resolution and relevant quality checks, and build `flutter build apk --release --no-tree-shake-icons` with build name derived from the tag and a monotonically increasing CI build number.
- Use a newly provisioned Android upload key (the owner confirmed no earlier release key must be preserved). Require upload signing material from a protected GitHub Actions environment named `android-signing`, not general repository secrets. Configure that environment with required maintainer approval and allowed deployments limited to `v*` tags; protect the `v*` tag namespace with a repository ruleset restricting tag creation/updates to trusted maintainers. Build/sign runs in a job with `contents: read` only, `persist-credentials: false`, and the `android-signing` environment; publish runs separately in a `contents: write` job with no source checkout, no signing environment/secrets, and consumes only the APK/checksum build artifact. Keep the write token confined to this publish job. Generate temporary signing configuration on the runner, keep secrets out of logs/artifacts, and fail closed if signing configuration is missing. Back up the new signing key in approved encrypted storage and document an authorized recovery process before first release; preserve it for all future updates. No debug-signed APK fallback. GitHub environment/ruleset setup is an owner action and cannot be applied or verified from the local checkout alone.
- Create the release with least privilege; attach a versioned `.apk` and its checksum. Make publishing rerun-safe: update/replace only the expected APK/checksum assets when the release exists, without overwriting release notes or unrelated assets. Pull request workflows retain read-only permissions and cannot publish.
- Add MIT licensing language in README and website footer while preserving unrelated content. Add Android signing-file ignore patterns without suppressing public Firebase client config required for builds.
- Explain tag creation, required repository secrets, release download, and known pre-release checks in documentation.

## Remaining release caveats

A local implementation can prepare the repo but cannot produce a trusted, updateable APK until the owner configures and protects the Android upload keystore secrets in the actual GitHub repository. The configured remote points to `https://github.com/VarianRasa/FocusBro.git`; verify repository ownership/target and obtain explicit approval before any public push or release. Firebase API key restrictions/rules and high-scrutiny Android permissions are not cleared by this workflow and remain pre-publication review items.
