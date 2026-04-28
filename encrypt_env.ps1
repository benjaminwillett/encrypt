param(
    [string]$EnvPath = ".env",
    [string]$EncPath = ".env.enc",
    [switch]$SkipSetEnv,
    [switch]$AutoDeletePlain
)

# Helper: fail fast
function Fail($msg) { Write-Error $msg; exit 1 }

# 1) Ensure Python is available
$python = Get-Command python -ErrorAction SilentlyContinue
if (-not $python) { Fail "Python not found on PATH. Install Python 3 and rerun." }

# 2) Ensure plaintext .env exists
if (-not (Test-Path -Path $EnvPath)) { Fail "Plaintext env file not found: $EnvPath" }

# 3) Install required packages (idempotent)
Write-Host "Installing required Python packages (cryptography, python-dotenv) if missing..." -ForegroundColor Cyan
& $python.Source -m pip install --disable-pip-version-check -q cryptography python-dotenv
if ($LASTEXITCODE -ne 0) { Fail "pip install failed" }

# 4) Run encryption using env_crypto helper
$encCmd = @"
from env_crypto import encrypt_env_file
key = encrypt_env_file(r"""${EnvPath}""", r"""${EncPath}""")
print(key)
"@
Write-Host "Encrypting $EnvPath -> $EncPath ..." -ForegroundColor Cyan
$key = & $python.Source -c $encCmd
if ($LASTEXITCODE -ne 0 -or -not $key) { Fail "Encryption failed" }
$key = $key.Trim()
Write-Host "Encryption complete." -ForegroundColor Green
Write-Host "ENVCRYPT_KEY (copy and store securely): $key" -ForegroundColor Yellow

# 5) Optionally set user-level ENVCRYPT_KEY
if (-not $SkipSetEnv) {
    Write-Host "Setting user environment variable ENVCRYPT_KEY..." -ForegroundColor Cyan
    setx ENVCRYPT_KEY "$key" | Out-Null
    if ($LASTEXITCODE -ne 0) { Fail "Failed to set ENVCRYPT_KEY" }
    Write-Host "ENVCRYPT_KEY set for your user profile." -ForegroundColor Green
    # Also set it for the current session so it works immediately
    $env:ENVCRYPT_KEY = $key
} else {
    Write-Host "SkipSetEnv specified; remember to export ENVCRYPT_KEY before running scripts." -ForegroundColor Yellow
}

# 6) Optionally delete plaintext .env
if ($AutoDeletePlain) {
    Remove-Item -Path $EnvPath -Force
    Write-Host "Deleted plaintext $EnvPath" -ForegroundColor Yellow
} else {
    Write-Host "Plaintext $EnvPath left in place. Delete or secure it manually." -ForegroundColor Yellow
}

Write-Host "Done. Run your scripts normally; they will decrypt $EncPath at startup." -ForegroundColor Green
