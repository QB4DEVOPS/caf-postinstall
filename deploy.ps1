# Deploy caf-postinstall to the CAF VM and run install.sh
param(
    [string]$VmIp = "192.168.1.54",
    [int]$VmPort = 2022,
    [string]$SshKey = "$env:USERPROFILE\.ssh\caf_key",
    [string]$VmUser = "ubuntu"
)

$ErrorActionPreference = "Stop"
$Here = Split-Path -Parent $MyInvocation.MyCommand.Path

if (-not (Test-Path "$Here\caf.env")) {
    Write-Host "Copy caf.env.example to caf.env and set CAF_HOSTNAME / CAF_IP first." -ForegroundColor Yellow
    exit 1
}

$scp = "C:\Windows\System32\OpenSSH\scp.exe"
$ssh = "C:\Windows\System32\OpenSSH\ssh.exe"
$remote = "/tmp/caf-postinstall"

Write-Host "Copying caf-postinstall to ${VmUser}@${VmIp}..." -ForegroundColor Cyan
& $scp -P $VmPort -i $SshKey -o StrictHostKeyChecking=no -r `
    "$Here" "${VmUser}@${VmIp}:${remote}"

Write-Host "Running install.sh (sudo)..." -ForegroundColor Cyan
& $ssh -p $VmPort -i $SshKey -o StrictHostKeyChecking=no "${VmUser}@${VmIp}" `
    "sudo bash ${remote}/install.sh"

Write-Host "Done. Check output above for service URLs and next manual steps." -ForegroundColor Green
