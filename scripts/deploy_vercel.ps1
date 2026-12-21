$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$vercelCommand = Get-Command vercel.cmd -ErrorAction SilentlyContinue

if ($null -eq $vercelCommand) {
    throw 'Install and log in to the Vercel CLI before deploying.'
}

Push-Location $root
try {
    flutter build web --release
    if ($LASTEXITCODE -ne 0) {
        throw 'Flutter web build failed.'
    }

    $staticOutput = Join-Path $root '.vercel\output\static'
    $outputDirectory = Split-Path $staticOutput -Parent
    if (Test-Path $staticOutput) {
        Remove-Item -LiteralPath $staticOutput -Recurse -Force
    }
    New-Item -ItemType Directory -Path $staticOutput -Force | Out-Null
    Copy-Item -Path (Join-Path $root 'build\web\*') `
        -Destination $staticOutput -Recurse -Force

    New-Item -ItemType Directory -Path $outputDirectory -Force | Out-Null
    $config = @'
{
  "version": 3,
  "routes": [
    { "handle": "filesystem" },
    { "src": "/(.*)", "dest": "/index.html" }
  ]
}
'@
    $configPath = Join-Path $outputDirectory 'config.json'
    [System.IO.File]::WriteAllText(
        $configPath,
        $config,
        [System.Text.UTF8Encoding]::new($false)
    )

    if (!(Test-Path (Join-Path $root '.vercel\project.json'))) {
        & $vercelCommand.Source link --yes --project 'medicare-hms'
        if ($LASTEXITCODE -ne 0) {
            & $vercelCommand.Source project create 'medicare-hms' --yes
            if ($LASTEXITCODE -ne 0) {
                throw 'Could not create the Vercel project.'
            }
            & $vercelCommand.Source link --yes --project 'medicare-hms'
            if ($LASTEXITCODE -ne 0) {
                throw 'Could not link the local project to Vercel.'
            }
        }
    }

    & $vercelCommand.Source deploy --prebuilt --prod --yes
    if ($LASTEXITCODE -ne 0) {
        throw 'Vercel production deployment failed.'
    }
} finally {
    Pop-Location
}
