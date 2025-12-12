<#
PowerShell publish helper script for Earth+

Usage:
  - Set the `PYPI_API_TOKEN` environment variable to your new PyPI token
    $env:PYPI_API_TOKEN = 'pypi-....'

  - Run to build and publish to PyPI:
    ./publish.ps1

  - Run to build and publish to TestPyPI (for testing uploads):
    ./publish.ps1 -Test

This script assumes python and pip are in PATH and that you have twine installed.
#>

param (
    [switch]$Test
)

function Fail([string]$msg) {
    Write-Host "ERROR: $msg" -ForegroundColor Red
    exit 1
}

if (-not (Get-Command python -ErrorAction SilentlyContinue)) {
    Fail "Python is not in PATH. Install or fix PATH."
}

if (-not (Test-Path -Path "dist")) {
    Write-Host "Clearing old distribution files..."
    Remove-Item -Force -Recurse -ErrorAction SilentlyContinue dist\* -ea SilentlyContinue
}

Write-Host "Installing build and twine if necessary..."
python -m pip install --upgrade pip build twine 2>&1 | Out-Null

Write-Host "Running tests (pytest if available, fallback to unittest)..."
try {
    python -m pytest -q
} catch {
    Write-Host "pytest not available or tests failed. Running unittest discover..."
    python -m unittest discover -v
}

Write-Host "Building the package..."
python -m build || Fail "Build failed"

if (-not $env:PYPI_API_TOKEN) {
    Fail "PYPI_API_TOKEN environment variable is not set. Set it before publishing. Example: `$env:PYPI_API_TOKEN = 'pypi-...'`
}

if ($Test) {
    Write-Host "Publishing to TestPyPI..."
    twine upload --repository testpypi -u __token__ -p $env:PYPI_API_TOKEN dist/* || Fail "Twine upload to TestPyPI failed"
} else {
    Write-Host "Publishing to PyPI..."
    twine upload -u __token__ -p $env:PYPI_API_TOKEN dist/* || Fail "Twine upload failed"
}

Write-Host "Done." -ForegroundColor Green
