$ErrorActionPreference = 'Stop'
$repoRoot = Resolve-Path (Join-Path $PSScriptRoot '..')
$issues = New-Object 'System.Collections.Generic.List[string]'

$licensePath = Join-Path $repoRoot 'LICENSE'
$expectedLicense = @'
MIT License

Copyright (c) 2024-2026 FocusBro contributors

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
'@

if (-not (Test-Path -LiteralPath $licensePath -PathType Leaf)) {
    $issues.Add('LICENSE is missing.')
}
else {
    $actualLicense = [System.IO.File]::ReadAllText($licensePath)
    $normalize = { param([string] $Text) $Text.Replace("`r`n", "`n").Replace("`r", "`n").TrimEnd("`n") }
    if ((& $normalize $actualLicense) -cne (& $normalize $expectedLicense)) {
        $issues.Add('LICENSE does not match the complete MIT template and required copyright line.')
    }
}

$readmePath = Join-Path $repoRoot 'README.md'
$readme = [System.IO.File]::ReadAllText($readmePath)
if ($readme -notmatch '\[MIT License\]\(LICENSE\)') {
    $issues.Add('README.md must link to the root license with [MIT License](LICENSE).')
}
if ($readme -match '(?i)All rights reserved') {
    $issues.Add('README.md still claims all rights are reserved.')
}

$publicHtmlFiles = @('index.html', 'docs/faq.html', 'docs/features.html', 'docs/getting-started.html')
foreach ($relativePath in $publicHtmlFiles) {
    $htmlPath = Join-Path $repoRoot $relativePath
    $html = [System.IO.File]::ReadAllText($htmlPath)
    $footerMatch = [regex]::Match($html, '<div\s+class="footer-bottom">([\s\S]*?)</div>', [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)
    if (-not $footerMatch.Success) {
        $issues.Add("$relativePath footer-bottom section could not be found.")
    }
    elseif ($footerMatch.Groups[1].Value -match '(?i)All rights reserved') {
        $issues.Add("$relativePath footer still claims all rights are reserved.")
    }
    if ($html -match 'assets/downloads/focusbro-v[0-9][^"'']*\.apk') {
        $issues.Add("$relativePath links directly to a checked-in versioned APK instead of GitHub Releases.")
    }
}

$gitignorePath = Join-Path $repoRoot '.gitignore'
$gitignore = [System.IO.File]::ReadAllText($gitignorePath)
foreach ($pattern in @('/android/key.properties', '/android/app/*.jks', '/android/app/*.keystore')) {
    if (-not ($gitignore -split "`r?`n" | Where-Object { $_.Trim() -ceq $pattern })) {
        $issues.Add(".gitignore is missing the signing-file ignore pattern '$pattern'.")
    }
}
foreach ($clientConfig in @('android/app/google-services.json', 'lib/firebase_options.dart')) {
    if (($gitignore -split "`r?`n" | Where-Object { $_.Trim() -ceq $clientConfig })) {
        $issues.Add(".gitignore must not exclude required Firebase client configuration '$clientConfig'.")
    }
}

if ($issues.Count -gt 0) {
    foreach ($issue in $issues) {
        [Console]::Error.WriteLine("FAIL: $issue")
    }
    exit 1
}

Write-Output 'OSS readiness checks passed.'
