import shutil
from common import PRIVATE, SOURCE

config = SOURCE / "android/signing.properties"
config.unlink(missing_ok=True)
if PRIVATE.exists():
    shutil.rmtree(PRIVATE)
assert not config.exists() and not PRIVATE.exists(), "Signing cleanup incomplete"
print("Removed temporary signing configuration and ephemeral private key.")
