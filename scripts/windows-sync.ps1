param(
    [string]$Workspace = (Join-Path $env:USERPROFILE "aqts-capture-db"),
    [string]$Fork = "giorgipapashvili-ui/aqts-capture-db",
    [switch]$SkipDocker
)

$ErrorActionPreference = "Stop"
$Parent = "https://github.com/usgs/aqts-capture-db.git"
$ForkUrl = "https://github.com/$Fork.git"

Write-Host "AQTS Windows/Theia synchronization"

foreach ($command in @("git", "curl.exe")) {
    if (-not (Get-Command $command -ErrorAction SilentlyContinue)) {
        throw "Required command not found: $command"
    }
}

if (-not (Test-Path $Workspace)) {
    git clone $ForkUrl $Workspace
} elseif (-not (Test-Path (Join-Path $Workspace ".git"))) {
    throw "Workspace exists but is not a Git checkout: $Workspace"
}

Push-Location $Workspace
try {
    git remote set-url origin $ForkUrl

    $upstream = git remote get-url upstream 2>$null
    if ($LASTEXITCODE -ne 0) {
        git remote add upstream $Parent
    } elseif ($upstream -ne $Parent) {
        git remote set-url upstream $Parent
    }

    git fetch --prune origin
    git fetch --prune upstream
    git checkout master
    git pull --ff-only origin master

    $envFile = Join-Path $Workspace ".env"
    $envExample = Join-Path $Workspace ".env.example"
    if (-not (Test-Path $envFile) -and (Test-Path $envExample)) {
        Copy-Item $envExample $envFile
        Write-Host "Created local .env from .env.example"
    }

    $domain = "https://alprojects.duckdns.org"
    $protected = Invoke-RestMethod -Uri "$domain/.well-known/oauth-protected-resource" -TimeoutSec 20
    $authorization = Invoke-RestMethod -Uri "$domain/.well-known/oauth-authorization-server" -TimeoutSec 20
    if (-not $protected.resource -or -not $authorization.issuer) {
        throw "OAuth discovery metadata is incomplete"
    }
    Write-Host "OAuth discovery: OK"

    $mcp = curl.exe --silent --show-error --max-time 20 -o NUL -w "%{http_code}" -X POST `
        -H "Content-Type: application/json" `
        --data '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-03-26","capabilities":{},"clientInfo":{"name":"aqts-windows-check","version":"1.0"}}}' `
        "$domain/mcp"
    Write-Host "Unauthenticated MCP transport: HTTP $mcp (401 is expected)"

    if (-not $SkipDocker) {
        if (Get-Command docker -ErrorAction SilentlyContinue) {
            docker compose --env-file $envExample -f (Join-Path $Workspace "docker-compose.yml") config --quiet
            if ($LASTEXITCODE -ne 0) { throw "Docker Compose validation failed" }
            Write-Host "Docker Compose: OK"
        } else {
            Write-Warning "Docker is not available; skipped Compose validation"
        }
    }

    Write-Host "Git status:"
    git --no-pager status --short --branch
    Write-Host "Sync preparation complete. Open $Workspace in Theia and start aqts-mediator, then sign in in the browser."
}
finally {
    Pop-Location
}
