#!/usr/bin/env bash
set -euo pipefail

# This script generates a keystore and key.properties if they do not exist.
# It prefers secrets from environment variables (used by GitHub Actions).

WORKDIR="$(cd "$(dirname "$0")/.." && pwd)/flutter_app"
KEYSTORE="$WORKDIR/key.jks"
PROPERTIES="$WORKDIR/key.properties"

KEY_ALIAS=${KEY_ALIAS:-appkey}
KEYSTORE_PASSWORD=${KEYSTORE_PASSWORD:-$(openssl rand -base64 12)}
KEY_PASSWORD=${KEY_PASSWORD:-$KEYSTORE_PASSWORD}

if [ -f "$KEYSTORE" ]; then
  echo "Keystore already exists at $KEYSTORE"
else
  echo "Generating keystore..."
  keytool -genkeypair -v -keystore "$KEYSTORE" -alias "$KEY_ALIAS" -keyalg RSA -keysize 2048 -validity 10000 \
    -storepass "$KEYSTORE_PASSWORD" -keypass "$KEY_PASSWORD" -dname "CN=App,O=Company,L=City,ST=State,C=US"
  echo "Keystore generated: $KEYSTORE"
fi

cat > "$PROPERTIES" <<EOF
storePassword=$KEYSTORE_PASSWORD
keyPassword=$KEY_PASSWORD
keyAlias=$KEY_ALIAS
storeFile=key.jks
EOF

echo "Created key.properties at $PROPERTIES"
