import pyotp
import os
import sys

secret = os.getenv("HTWG_TOTP_SECRET")
if not secret:
    print("ERROR: HTWG_TOTP_SECRET environment variable is not set", file=sys.stderr)
    sys.exit(1)

totp = pyotp.TOTP(secret)
otp = totp.now()
print(otp)