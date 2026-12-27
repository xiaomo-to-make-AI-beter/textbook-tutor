$ErrorActionPreference = 'Stop'

$Version = 'v1.1.0'
$ProjectRoot = 'C:\Users\Administrator\Doubao\chats\2026-12-19\new-chat\textbook-tutor'
$SkillRoot = Join-Path $ProjectRoot 'skills\textbook-tutor'
$DistRoot = 'C:\Users\Administrator\Doubao\chats\2026-12-19\new-chat\dist'
$PluginStage = Join-Path $DistRoot "staging-plugin-$Version"
$SkillStage = Join-Path $DistRoot "staging-skill-$Version"
$PluginZip = Join-Path $DistRoot "textbook-tutor-plugin-$Version.zip"
$SkillZip = Join-Path $DistRoot "textbook-tutor-skill-$Version.zip"
$ChecksumFile = Join-Path $DistRoot "textbook-tutor-$Version-sha256.txt"

function Assert-True {
    param([bool]$Condition, [string]$Message)
    if (-not $Condition) { throw "打包校验失败：$Message" }
}

Assert-True (Test-Path -LiteralPath $ProjectRoot) "工程目录不存在：$ProjectRoot"
Assert-True (Test-Path -LiteralPath $SkillRoot) "技能目录不存在：$SkillRoot"
New-Item -ItemType Directory -Path $DistRoot -Force | Out-Null

foreach ($dir in @($PluginStage, $SkillStage)) {
    if (Test-Path -LiteralPath $dir) { Remove-Item -LiteralPath $dir -Recurse -Force }
    New-Item -ItemType Directory -Path $dir -Force | Out-Null
}

$pluginFiles = @('plugin.json','project.json','README.md','PRIVACY.md','privacy-policy.html')
foreach ($file in $pluginFiles) {
    $source = Join-Path $ProjectRoot $file
    Assert-True (Test-Path -LiteralPath $source) "插件必需文件缺失：$file"
    Copy-Item -LiteralPath $source -Destination (Join-Path $PluginStage $file) -Force
}
foreach ($dir in @('com.doubao','skills')) {
    $source = Join-Path $ProjectRoot $dir
    Assert-True (Test-Path -LiteralPath $source) "插件必需目录缺失：$dir"
    Copy-Item -LiteralPath $source -Destination (Join-Path $PluginStage $dir) -Recurse -Force
}

$SkillTarget = Join-Path $SkillStage 'textbook-tutor'
Copy-Item -LiteralPath $SkillRoot -Destination $SkillTarget -Recurse -Force
$InstallSource = Join-Path $ProjectRoot '安装说明.md'
Assert-True (Test-Path -LiteralPath $InstallSource) '安装说明.md 不存在'
Copy-Item -LiteralPath $InstallSource -Destination (Join-Path $SkillStage '安装说明.md') -Force

$skillFiles = Get-ChildItem -LiteralPath $SkillTarget -Recurse -File
$referenceFiles = @(Get-ChildItem -LiteralPath (Join-Path $SkillTarget 'references') -Filter '*.md' -File)
$corpusFiles = @(Get-ChildItem -LiteralPath (Join-Path $SkillTarget 'assets\corpus') -Recurse -Filter '*.txt' -File)
$manifestPath = Join-Path $SkillTarget 'assets\textbook-manifest.json'
$pluginJsonPath = Join-Path $PluginStage 'plugin.json'
$skillMdPath = Join-Path $SkillTarget 'SKILL.md'

Assert-True ($referenceFiles.Count -eq 19) "references 应为 19 个 Markdown，实际 $($referenceFiles.Count)"
Assert-True ($corpusFiles.Count -eq 76) "corpus 应为 76 个 TXT，实际 $($corpusFiles.Count)"
Assert-True (Test-Path -LiteralPath $manifestPath) 'textbook-manifest.json 缺失'
Assert-True (Test-Path -LiteralPath $pluginJsonPath) 'plugin.json 缺失'
Assert-True (Test-Path -LiteralPath $skillMdPath) 'SKILL.md 缺失'

$manifest = Get-Content -LiteralPath $manifestPath -Raw -Encoding UTF8 | ConvertFrom-Json
$plugin = Get-Content -LiteralPath $pluginJsonPath -Raw -Encoding UTF8 | ConvertFrom-Json
$skillText = Get-Content -LiteralPath $skillMdPath -Raw -Encoding UTF8
Assert-True ($plugin.name -eq 'textbook-tutor') 'plugin.json 的 name 不正确'
Assert-True ($skillText -match '(?s)^---\s*name:\s*textbook-tutor\s*description:') 'SKILL.md frontmatter 缺少合法 name/description'
Assert-True ($plugin.extensions.'com.doubao'.isMinorIncluded -eq 'true') '未成年人标识未设置为 true'
Assert-True (-not [string]::IsNullOrWhiteSpace($plugin.extensions.'com.doubao'.privacyPolicyUrl)) '隐私政策 URL 缺失'
Assert-True ($null -ne $manifest.books -and $manifest.books.Count -eq 76) "manifest books 应为 76 条，实际 $($manifest.books.Count)"

$forbidden = $skillFiles | Where-Object {
    $_.Extension -in @('.pdf','.zip','.7z','.rar','.pyc') -or
    $_.FullName -match '\\(__pycache__|\.git|node_modules|\.venv|venv)\\' -or
    $_.Name -like '*.tmp'
}
Assert-True ($forbidden.Count -eq 0) ("发现不应打包的文件：" + (($forbidden | Select-Object -First 5 -ExpandProperty FullName) -join '; '))

$missingLinks = New-Object System.Collections.Generic.List[string]
foreach ($md in $referenceFiles + @(Get-Item -LiteralPath $skillMdPath)) {
    $text = Get-Content -LiteralPath $md.FullName -Raw -Encoding UTF8
    $matches = [regex]::Matches($text, '(?i)\]\((?!https?:|mailto:|#)([^)]+)\)|`(references/[^`\s)]+\.md)`')
    foreach ($m in $matches) {
        $relative = if ($m.Groups[1].Success) { $m.Groups[1].Value } else { $m.Groups[2].Value }
        $relative = ($relative -split '[#?]')[0]
        if ([string]::IsNullOrWhiteSpace($relative)) { continue }
        $resolved = [System.IO.Path]::GetFullPath((Join-Path $md.DirectoryName $relative))
        if (-not (Test-Path -LiteralPath $resolved) -and $relative -match '^(references|assets)/') {
            $resolved = [System.IO.Path]::GetFullPath((Join-Path $SkillTarget $relative))
        }
        if (-not (Test-Path -LiteralPath $resolved)) { $missingLinks.Add("$($md.Name) -> $relative") | Out-Null }
    }
}
Assert-True ($missingLinks.Count -eq 0) ("存在悬空 Markdown 路径：" + ($missingLinks -join '; '))

foreach ($zip in @($PluginZip, $SkillZip)) { if (Test-Path -LiteralPath $zip) { Remove-Item -LiteralPath $zip -Force } }
Compress-Archive -Path (Join-Path $PluginStage '*') -DestinationPath $PluginZip -CompressionLevel Optimal
Compress-Archive -Path (Join-Path $SkillStage '*') -DestinationPath $SkillZip -CompressionLevel Optimal

Add-Type -AssemblyName System.IO.Compression.FileSystem
function Get-ZipEntryCount { param([string]$Path); $a=[System.IO.Compression.ZipFile]::OpenRead($Path); try { $a.Entries.Count } finally { $a.Dispose() } }
$pluginEntries = Get-ZipEntryCount $PluginZip
$skillEntries = Get-ZipEntryCount $SkillZip
$pluginHash = (Get-FileHash -LiteralPath $PluginZip -Algorithm SHA256).Hash
$skillHash = (Get-FileHash -LiteralPath $SkillZip -Algorithm SHA256).Hash
$pluginSize = (Get-Item -LiteralPath $PluginZip).Length
$skillSize = (Get-Item -LiteralPath $SkillZip).Length
$checksumLines = @(
 "textbook-tutor $Version package checksums",
 "generatedAt=$((Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ'))",
 "references=$($referenceFiles.Count); corpus=$($corpusFiles.Count); skillFiles=$($skillFiles.Count)",
 "pluginEntries=$pluginEntries; pluginBytes=$pluginSize",
 "$pluginHash  $([System.IO.Path]::GetFileName($PluginZip))",
 "skillEntries=$skillEntries; skillBytes=$skillSize",
 "$skillHash  $([System.IO.Path]::GetFileName($SkillZip))"
)
Set-Content -LiteralPath $ChecksumFile -Value $checksumLines -Encoding UTF8
[pscustomobject]@{ PluginZip=$PluginZip; PluginBytes=$pluginSize; PluginEntries=$pluginEntries; PluginSha256=$pluginHash; SkillZip=$SkillZip; SkillBytes=$skillSize; SkillEntries=$skillEntries; SkillSha256=$skillHash; References=$referenceFiles.Count; Corpus=$corpusFiles.Count; Checksums=$ChecksumFile } | Format-List
