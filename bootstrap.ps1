# bootstrap.ps1 - Windows setup script for recover_orin
# Ensures Python 3.8+, creates a virtualenv, installs dependencies,
# fetches recover_orin.py to Desktop if missing, and runs it.

$VenvDir    = "$HOME\.recover_orin_venv"
$ScriptName = "recover_orin.py"
$ScriptUrl  = "https://raw.githubusercontent.com/stephenmartinez777/recover_orin/main/recover_orin.py"
$Desktop    = [Environment]::GetFolderPath("Desktop")

if (-not (Get-Command python -ErrorAction SilentlyContinue)) {
    Write-Host "ERROR: Python not found. Please install Python 3.8+ from https://www.python.org/downloads/windows/"
    exit 1
}

$versionOK = python -c "import sys; print(sys.version_info >= (3,8))"
if ($versionOK -ne "True") {
    Write-Host "ERROR: Python version too old. Please install Python 3.8+."
    exit 1
}

if (-not (Test-Path $VenvDir)) {
    Write-Host "Creating virtual environment at $VenvDir"
    python -m venv $VenvDir
}

$PythonBin = Join-Path $VenvDir "Scripts\python.exe"

& $PythonBin -m pip install --upgrade pip setuptools wheel
& $PythonBin -m pip install -r requirements.txt

$ScriptPath = Join-Path $Desktop $ScriptName
if (-not (Test-Path $ScriptPath)) {
    Write-Host "$ScriptName not found on Desktop. Downloading..."
    Invoke-WebRequest -Uri $ScriptUrl -OutFile $ScriptPath
}

Write-Host "Running $ScriptName ..."
& $PythonBin $ScriptPath
