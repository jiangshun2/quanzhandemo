# 上传前打包：只带源码，不带 node_modules / .venv / .next / out，也不带本地的 .env.local
#
# 用法（在本目录）：  pwsh -File make-zip.ps1
# 产物：             ..\7.1-上线版-上传.zip
#
# 为什么专门打这个包：
#   1. node_modules 317MB + .venv 101MB，传上去既慢又没用（服务器要按自己的平台重装）；
#   2. .env.local 一旦被带上服务器，它的优先级高于 .env.production，
#      构建出来的前端会永远指向 localhost —— 这是 7.1 最难查的一个坑。

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$zip  = Join-Path (Split-Path -Parent $root) '7.1-上线版-上传.zip'
$tmp  = Join-Path $env:TEMP ("zt71up-" + [guid]::NewGuid().ToString('N'))

New-Item -ItemType Directory -Path $tmp | Out-Null

$excludeDirs  = @('node_modules', '.venv', '.next', 'out', '__pycache__', '.git', '.github')
$excludeFiles = @('.env.local', '.env', 'history.db', 'backend.log', 'backend.pid')
# 注意：backend/.env 也不带（服务器上按 backend/.env.example 自己建），
# .gitignore 之外再做一层保险。

robocopy $root $tmp /E /XD $excludeDirs /XF $excludeFiles /NFL /NDL /NJH /NJS /NP | Out-Null
if (Test-Path -LiteralPath $zip) { Remove-Item -LiteralPath $zip -Force }
Compress-Archive -Path (Join-Path $tmp '*') -DestinationPath $zip -CompressionLevel Optimal
Remove-Item -LiteralPath $tmp -Recurse -Force

$size = [math]::Round((Get-Item -LiteralPath $zip).Length / 1KB, 1)
Write-Host "已生成：$zip （$size KB）"
Write-Host "上传后，在服务器上照 README 的「上线」四步走：建 .env.production / 建 backend/.env / bash deploy.sh"
