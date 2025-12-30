    # Admin check
$CurrentUser = [Security.Principal.WindowsIdentity]::GetCurrent()
$Principal = New-Object Security.Principal.WindowsPrincipal($CurrentUser)
$IsAdmin = $Principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $IsAdmin) {
    Write-Host "Restarting script as Admin..."
    Start-Process powershell -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`"" -Verb RunAs
    exit
}

# Check if OpenVPN is already running
$existingVPN = Get-Process -Name "openvpn" -ErrorAction SilentlyContinue
if ($existingVPN) {
    Write-Host "ERROR: OpenVPN is already running! Use stop_vpn.bat first." -ForegroundColor Red
    Pause
    exit
}

# Working Directory bestimmen
$script:workingDir = Split-Path -Parent $MyInvocation.MyCommand.Path

# Fehler-Logging (muss vor Validierung definiert werden)
$script:logFile = "$script:workingDir\vpn_log.txt"

# Load environment variables from load_env.ps1 if it exists
$vpnEnvFile = "$script:workingDir\load_env.ps1"
if (Test-Path $vpnEnvFile) {
    . $vpnEnvFile
}

# vars
$script:pathToConfigFile = "$script:workingDir\HTWG-MFA-WS2526-STUD.ovpn"
$script:authFile = $script:authFile = [System.IO.Path]::GetTempFileName()
$script:pathToPythonScript = "$script:workingDir\getotp.py"

#Env
$script:userName = $Env:VPN_USER
$script:password = $Env:VPN_PASS
$script:totpSecret = $Env:HTWG_TOTP_SECRET

# Validate environment variables
if (-not $script:userName) {
    "[ERROR] VPN_USER environment variable is not set" | Out-File -Append -FilePath $script:logFile
    Write-Host "ERROR: VPN_USER environment variable is not set"
    Pause
    exit
}
if (-not $script:password) {
    "[ERROR] VPN_PASS environment variable is not set" | Out-File -Append -FilePath $script:logFile
    Write-Host "ERROR: VPN_PASS environment variable is not set"
    Pause
    exit
}
if (-not $script:totpSecret) {
    "[ERROR] HTWG_TOTP_SECRET environment variable is not set" | Out-File -Append -FilePath $script:logFile
    Write-Host "ERROR: HTWG_TOTP_SECRET environment variable is not set"
    Pause
    exit
}

$script:pathToPython = "python.exe"
$script:pathToOpenvpnExe = "C:\Program Files\OpenVPN\bin\openvpn.exe"

# Remove any existing auth file first
if (Test-Path $script:authFile) {
    Remove-Item $script:authFile -Force
}

# Register cleanup for when PowerShell exits
Register-EngineEvent PowerShell.Exiting -Action {
    if (Test-Path $using:script.authFile) {
        Remove-Item $using:script.authFile -Force
    }
}

# OTP generieren
try {
    $script:passwordExtension = & $script:pathToPython $script:pathToPythonScript 2>> $script:logFile
    $script:passwordExtension = $script:passwordExtension.Trim()
    "[INFO] Generated OTP: $script:passwordExtension" | Out-File -Append -FilePath $script:logFile
} catch {
    "[ERROR] OTP generation failed: $_" | Out-File -Append -FilePath $script:logFile
    Pause
    exit
}

# Auth-Datei schreiben
try {
    $script:authContent = "$script:userName`n$script:password$script:passwordExtension"
    "[INFO] Auth content format: username=[$script:userName], password+otp=[$script:password$script:passwordExtension]" | Out-File -Append -FilePath $script:logFile
    $script:authContent | Set-Content -Path $script:authFile -NoNewline
} catch {
    "[ERROR] Writing auth file failed: $_" | Out-File -Append -FilePath $script:logFile
    Pause
    exit
}

# OpenVPN Verbindung starten
try {
    & $script:pathToOpenvpnExe --config "$script:pathToConfigFile" --auth-user-pass "$script:authFile"
} catch {
    "[ERROR] OpenVPN connection failed: $_" | Out-File -Append -FilePath $script:logFile
    Pause
    exit
}

Write-Host "Script execution finished. Press any key to exit."
Pause

# End of script