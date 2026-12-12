import hashlib
import os
import secrets
import subprocess
from common import CERTIFICATE, PRIVATE, SOURCE

os.umask(0o077)
PRIVATE.mkdir(mode=0o700, exist_ok=False)
PRIVATE.chmod(0o700)
store = PRIVATE / "ferry-timezones-review.p12"
config = SOURCE / "android/signing.properties"
assert not config.exists(), "Refusing to overwrite signing configuration"
password = secrets.token_urlsafe(32)
environment = dict(os.environ, FERRY_EPHEMERAL_SIGNING_PASSWORD=password)
alias = "ferry-timezones-review"
command = [
    "keytool", "-genkeypair", "-noprompt", "-alias", alias, "-keyalg", "RSA",
    "-keysize", "3072", "-validity", "3650", "-storetype", "PKCS12",
    "-keystore", str(store), "-storepass:env", "FERRY_EPHEMERAL_SIGNING_PASSWORD",
    "-keypass:env", "FERRY_EPHEMERAL_SIGNING_PASSWORD",
    "-dname", "CN=Ferry Timezone Review,O=Ferry Review,C=BR",
]
subprocess.run(command, env=environment, capture_output=True, text=True, check=True)
store.chmod(0o600)
certificate = PRIVATE / "public-certificate.der"
subprocess.run([
    "keytool", "-exportcert", "-alias", alias, "-keystore", str(store),
    "-storepass:env", "FERRY_EPHEMERAL_SIGNING_PASSWORD", "-file", str(certificate),
], env=environment, capture_output=True, text=True, check=True)
CERTIFICATE.write_text(hashlib.sha256(certificate.read_bytes()).hexdigest() + "\n")
config.write_text(
    "storeFile=" + str(store) + "\nstorePassword=" + password +
    "\nkeyAlias=" + alias + "\nkeyPassword=" + password + "\n"
)
config.chmod(0o600)
print("Configured one ephemeral review-only Release identity. No private signing data is exported.")
