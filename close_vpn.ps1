    # Check if running as admin
if (-not ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole] "Administrator")) {
    Write-Host "Please run this script as Administrator!" -ForegroundColor Red
    exit
}

Write-Host "Closing all OpenVPN connections..." -ForegroundColor Yellow

# Stop all OpenVPN processes
$openvpnProcesses = Get-Process -Name "openvpn" -ErrorAction SilentlyContinue
if ($openvpnProcesses) {
    $openvpnProcesses | Stop-Process -Force
    Write-Host "OpenVPN processes stopped." -ForegroundColor Green
    Start-Sleep -Seconds 2
} else {
    Write-Host "No OpenVPN processes found." -ForegroundColor Cyan
}

# Remove OpenVPN Block_DNS firewall rules
Write-Host "Removing OpenVPN firewall rules..." -ForegroundColor Yellow
try {
    $wmiFilters = Get-WmiObject -Namespace "root\cimv2" -Class "HNetCfg.FWFilter" -ErrorAction SilentlyContinue
    if ($wmiFilters) {
        foreach ($filter in $wmiFilters) {
            if ($filter.Name -match "Block_DNS|OpenVPN") {
                $filter.Delete()
                Write-Host "Removed firewall rule: $($filter.Name)" -ForegroundColor Green
            }
        }
    }
} catch {
    Write-Host "Could not remove firewall rules (may require additional permissions)" -ForegroundColor Yellow
}

# Flush DNS cache
ipconfig /flushdns | Out-Null
Write-Host "DNS cache flushed." -ForegroundColor Green

# Reset DNS to DHCP for all active non-VPN adapters
$networkAdapters = Get-NetAdapter | Where-Object { $_.Status -eq "Up" -and $_.InterfaceDescription -notmatch "OpenVPN" }
foreach ($adapter in $networkAdapters) {
    try {
        netsh interface ipv4 set dns name="$($adapter.Name)" dhcp | Out-Null
        Write-Host "Reset DNS for $($adapter.Name) to DHCP." -ForegroundColor Green
    } catch {
        # Silent
    }
}

Write-Host "All OpenVPN connections have been closed and cleaned up!" -ForegroundColor Yellow