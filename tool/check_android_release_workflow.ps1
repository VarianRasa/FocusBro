$ErrorActionPreference = 'Stop'
$repoRoot = Resolve-Path (Join-Path $PSScriptRoot '..')
$workflowPath = Join-Path $repoRoot '.github/workflows/android-release.yml'
$issues = New-Object 'System.Collections.Generic.List[string]'

if (-not (Test-Path -LiteralPath $workflowPath -PathType Leaf)) {
    [Console]::Error.WriteLine('FAIL: .github/workflows/android-release.yml is missing.')
    exit 1
}

$workflow = [System.IO.File]::ReadAllText($workflowPath)
$requiredPatterns = @(
    @{ Name = 'tag-only v* push trigger'; Pattern = '(?s)push:\s*\r?\n\s+tags:\s*\r?\n\s+-\s*["'']?v\*["'']?' },
        @{ Name = 'canonical semantic version validation'; Pattern = '\^v\(0\|\[1-9\]\[0-9\]\*\)\\\.\(0\|\[1-9\]\[0-9\]\*\)\\\.\(0\|\[1-9\]\[0-9\]\*\)\$' },
    @{ Name = 'read-only tag validation permissions'; Pattern = '(?s)validate-tag:.*?permissions:\s*\r?\n\s+contents:\s*read' },
    @{ Name = 'read-only build/sign permissions'; Pattern = '(?s)build-sign:.*?permissions:\s*\r?\n\s+contents:\s*read' },
    @{ Name = 'read-only tag validation checkout'; Pattern = '(?s)validate-tag:.*?actions/checkout@[0-9a-f]{40}.*?persist-credentials:\s*false' },
    @{ Name = 'signing job requires tag validation'; Pattern = '(?s)build-sign:.*?needs:\s*validate-tag' },
    @{ Name = 'checkout without persisted credentials'; Pattern = '(?s)actions/checkout@[0-9a-f]{40}.*?persist-credentials:\s*false' },
    @{ Name = 'Java action pinned to full SHA'; Pattern = 'actions/setup-java@[0-9a-f]{40}' },
    @{ Name = 'Flutter action pinned to full SHA'; Pattern = 'subosito/flutter-action@[0-9a-f]{40}' },
    @{ Name = 'artifact upload action pinned to full SHA'; Pattern = 'actions/upload-artifact@[0-9a-f]{40}' },
    @{ Name = 'separate write-enabled publish job'; Pattern = '(?s)publish:.*?permissions:\s*\r?\n\s+contents:\s*write' },
    @{ Name = 'publish job waits for both verified tag and signed build'; Pattern = '(?s)publish:.*?needs:\s*\[validate-tag,\s*build-sign\]' },
    @{ Name = 'protected android-signing environment on build job'; Pattern = '(?s)build-sign:.*?environment:\s*\r?\n\s+name:\s*android-signing' },
    @{ Name = 'Flutter 3.44.8'; Pattern = 'flutter-version:\s*["'']?3\.44\.8["'']?' },
    @{ Name = 'release APK build command'; Pattern = 'flutter build apk --release --no-tree-shake-icons' },
    @{ Name = 'build name derived from validated tag version'; Pattern = '(?s)--build-name=\$\{\{\s*needs\.validate-tag\.outputs\.version\s*\}\}' },
    @{ Name = 'positive build number derived from workflow run'; Pattern = '(?s)--build-number=\$\{\{\s*github\.run_number\s*\}\}' },
    @{ Name = 'base64 keystore secret'; Pattern = 'ANDROID_KEYSTORE_BASE64' },
    @{ Name = 'store password secret'; Pattern = 'ANDROID_STORE_PASSWORD' },
    @{ Name = 'key alias secret'; Pattern = 'ANDROID_KEY_ALIAS' },
    @{ Name = 'key password secret'; Pattern = 'ANDROID_KEY_PASSWORD' },
    @{ Name = 'key cleanup'; Pattern = '(?s)if:\s*always\(\).*?(android/key\.properties|RUNNER_TEMP).*?(remove-item|rm\s+-f)' },
    @{ Name = 'APK checksum generation'; Pattern = 'sha256(sum|sum\.exe|deep)' },
    @{ Name = 'checksum generated from APK basename'; Pattern = '\(cd release-assets && sha256sum "\$apk_name" > "\$\{apk_name\}\.sha256"\)' },
    @{ Name = 'matching APK/checksum release assets'; Pattern = '(?s)apk_path=.*?checksum_path=.*?\$apk_path.*?\$checksum_path' },
    @{ Name = 'verify existing pushed tag'; Pattern = '--verify-tag' },
    @{ Name = 'rerun-safe upload'; Pattern = 'gh release upload .*--clobber' },
    @{ Name = 'rerun branch checks release existence'; Pattern = '(?s)if gh release view.*gh release upload.*else' },
    @{ Name = 'GH_TOKEN scoped to publish command'; Pattern = '(?s)GH_TOKEN:\s*\$\{\{\s*github\.token\s*\}\}.*?gh release (view|upload|create)' },
    @{ Name = 'read-only publish input artifact'; Pattern = '(?s)publish:.*?(actions/download-artifact@[0-9a-f]{40})' }
)
foreach ($check in $requiredPatterns) {
    if ($workflow -notmatch $check.Pattern) {
        $issues.Add("Workflow is missing required behavior: $($check.Name).")
    }
}

$buildSignJob = [regex]::Match($workflow, '(?s)build-sign:(.*?)(?=\r?\n  publish:)')
$publishJob = [regex]::Match($workflow, '(?s)\r?\n  publish:(.*)$')
if (-not $buildSignJob.Success -or $buildSignJob.Groups[1].Value -notmatch 'environment:\s*\r?\n\s+name:\s*android-signing') {
    $issues.Add('The build-sign job must reference the protected android-signing environment.')
}
if (-not $publishJob.Success) {
    $issues.Add('The separate publish job could not be found.')
}
else {
    $publishBody = $publishJob.Groups[1].Value
    if ($publishBody -match 'environment:\s*\r?\n\s+name:\s*android-signing|actions/checkout@|secrets\.(ANDROID_KEYSTORE_BASE64|ANDROID_STORE_PASSWORD|ANDROID_KEY_ALIAS|ANDROID_KEY_PASSWORD)') {
        $issues.Add('Publish job must not check out source or receive the android-signing environment/secrets.')
    }
    if ($publishBody -notmatch 'actions/download-artifact@[0-9a-f]{40}') {
        $issues.Add('Publish job must consume only the uploaded APK/checksum artifact.')
    }
    if ($publishBody -notmatch 'GH_TOKEN:\s*\$\{\{\s*github\.token\s*\}\}') {
        $issues.Add('Publish job must scope GH_TOKEN to the release publication command.')
    }
}

foreach ($secretName in @('ANDROID_KEYSTORE_BASE64', 'ANDROID_STORE_PASSWORD', 'ANDROID_KEY_ALIAS', 'ANDROID_KEY_PASSWORD')) {
    if ($workflow -notmatch "secrets\.$secretName") {
        $issues.Add("Workflow is missing reference to signing secret '$secretName'.")
    }
}

$readinessPath = Join-Path $repoRoot 'docs/android-release-readiness.md'
$readiness = [System.IO.File]::ReadAllText($readinessPath)
foreach ($docCheck in @('android-signing', 'ANDROID_KEYSTORE_BASE64', 'ANDROID_STORE_PASSWORD', 'ANDROID_KEY_ALIAS', 'ANDROID_KEY_PASSWORD', 'backup terenkripsi', 'pemulihan', 'vX.Y.Z', 'GitHub Releases', 'SHA-256')) {
    if ($readiness -notmatch [regex]::Escape($docCheck)) {
        $issues.Add("Release-readiness documentation is missing '$docCheck'.")
    }
}

$readmePath = Join-Path $repoRoot 'README.md'
$readme = [System.IO.File]::ReadAllText($readmePath)
if ($readme -notmatch '\[GitHub Releases\]\(https://github\.com/[^/]+/[^/]+/releases/latest\)' -or $readme -match 'assets/downloads/focusbro-.*\.apk') {
    $issues.Add('README.md must link Android APK downloads directly to GitHub Releases and must not describe checked-in APK binaries.')
}

if ($issues.Count -gt 0) {
    foreach ($issue in $issues) {
        [Console]::Error.WriteLine("FAIL: $issue")
    }
    [Console]::Error.WriteLine('Public release signing is unverified until the owner confirms environment approval, v* tag restrictions, tag ruleset, and encrypted key backup.')
    exit 1
}

Write-Output 'Static Android release workflow checks passed.'
Write-Output 'Public release signing remains unverified until the owner confirms environment approval, v* tag restrictions, tag ruleset, and encrypted key backup.'
