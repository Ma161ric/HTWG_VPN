# HTWG VPN Connect Script

This PowerShell automation script simplifies connecting to the **HTWG Konstanz VPN** using OpenVPN with **MFA (OTP)**.
It uses Python to generate your one-time password (OTP), combines it with your credentials, and launches the VPN connection, all in a single step.

## Shoutout

s/o to [Tanguy Le Moan](https://github.com/TanguyLeMo) for the initial idea!
- pls check out the original script: [https://github.com/TanguyLeMo/HTWG_VPN
](https://github.com/TanguyLeMo/HTWG_VPN)

---

## Disclaimer

The current version stores the password and user as env variable on the system. This is considered not safe. Use this script on one's own responsibility. Feel free to implement an own version with a secured password-manager.

## Folder Structure

```
htwg_vpn
├── .env.example                 # Example environment variable file
├── .gitignore                   # Git ignore file
├── close_vpn.ps1                # PowerShell script to close all OpenVPN connections
├── connect_vpn.ps1              # PowerShell script to connect to HTWG VPN with MFA
├── getotp.py                    # Python script that generates OTP using pyotp
├── HTWG-MFA-WS2526-STUD.ovpn    # Your OpenVPN config file
├── load_env.ps1                 # PowerShell script to load environment variables
├── README.md                    # This readme file
├── start_vpn.bat                # Batch script to start the VPN connection via double-click
├── stop_vpn.bat                 # Batch script to stop the VPN connection via double-click
└── vpn_log.txt                  # Log file for VPN connection output
```

---

## Requirements

- **Python 3.x** (added to PATH)

  - Install dependency: `pip install pyotp`

- **OpenVPN Community Edition (open-source)**
  _Do not use the “OpenVPN Connect” GUI app, it doesn’t support CLI usage. Instead use the [CommunityEdition](https://openvpn.net/community/)_
- **PowerShell 5.1+** (PowerShell 7.x recommended)
- **Administrator privileges** (required for OpenVPN)
- Working `.ovpn` file (downloadable from the [HTWG VPN Setup Page](https://www.htwg-konstanz.de/hochschule/einrichtungen/rechenzentrum/dienste/vpn-verbindung))
- The QR code from HTWG IT support or the authenticator app (to obtain the TOTP secret)

---

### OTP Generation (Python helper)

The `getotp.py` script generates the **One-Time Password (OTP)** used for HTWG’s MFA-protected VPN login.
It reads the TOTP secret from the environment variable `HTWG_TOTP_SECRET`.

```python
import pyotp
import os

secret = os.getenv("HTWG_TOTP_SECRET")
totp = pyotp.TOTP(secret)
otp = totp.now()
print(otp)
```

The script prints the current 6-digit code to stdout, the PowerShell script then appends that code to your VPN password automatically.

If you don’t yet have your TOTP secret (the base32 key usually embedded in the QR code), you can extract it using this open-source tool:
[https://github.com/scito/extract_otp_secrets](https://github.com/scito/extract_otp_secrets)

Once extracted, store your secret securely as an environment variable (example below).

---

## Setting Up Credentials

You can provide credentials via environment variables (recommended) or via a local file.

### Environment variables (recommended)

Set them in PowerShell before running the script:

```powershell
$env:VPN_USER = "your_username"
$env:VPN_PASS = "your_password"
$env:HTWG_TOTP_SECRET = "your_totp_secret"

# Run the script
.\load_env.ps1
```

To make them persistent (not secure for secrets, use with caution):

```powershell
[Environment]::SetEnvironmentVariable("VPN_USER", "your_username", "User")
[Environment]::SetEnvironmentVariable("VPN_PASS", "your_password", "User")
[Environment]::SetEnvironmentVariable("HTWG_TOTP_SECRET", "YOUR_SECRET_KEY", "User")

# Restart PowerShell after setting permanently
```

---

## Script configuration

Adjust paths at the top of `connect_vpn.ps1` as needed:

```powershell
$script:pathToOpenvpnExe = "C:\Program Files\OpenVPN\bin\openvpn.exe"
$script:pathToPython = "python.exe"
$script:pathToConfigFile = "$script:workingDir\HTWG-MFA-WS2526-STUD.ovpn"
```

---

### Run via double-click (Windows shortcut)

If you prefer to start the VPN with a double-click, use the start_vpn.bat and stop_vpn.bat scripts.

---

## Debugging tips

- **Missing OTP?** Check that `HTWG_TOTP_SECRET` is set and correct. Run `getotp.py` manually to verify it prints a 6-digit code.
- **Empty credentials when elevated?** When PowerShell elevates to admin, user environment variables may not be inherited. Either set the variables as persistent for the **User** scope (see above) or place them in a local `credentials.ps1` that the script imports after elevation.
- **Check logs:** Review `vpn_log.txt` in the working directory for detailed error messages.

---

## License

This project is licensed under the **MIT License**. See the `LICENSE` file for details.

---
