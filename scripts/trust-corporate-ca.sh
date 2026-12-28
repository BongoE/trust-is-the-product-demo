#!/usr/bin/env bash
# Make the kind node trust a corporate TLS-interception root (Cloudflare WARP/Gateway, Zscaler, ...),
# so containerd inside the node can pull images. macOS only (reads the System keychain).
# Usage: scripts/trust-corporate-ca.sh ["substring of the CA's common name"]
set -euo pipefail
CLUSTER=trust-demo
NODE="${CLUSTER}-control-plane"
MATCH="${1:-Gateway CA - Cloudflare}"

TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT
security find-certificate -a -c "$MATCH" -p /Library/Keychains/System.keychain > "$TMP/corp-ca.pem"
COUNT=$(grep -c "BEGIN CERTIFICATE" "$TMP/corp-ca.pem" || true)
if [ "$COUNT" -eq 0 ]; then
  echo "No certificate matching '$MATCH' in the System keychain. Find the name with:"
  echo "  echo | openssl s_client -connect ghcr.io:443 2>/dev/null | grep ' i:'"
  exit 1
fi
echo "Exporting $COUNT certificate(s) matching '$MATCH' into node $NODE"
docker cp "$TMP/corp-ca.pem" "$NODE:/usr/local/share/ca-certificates/corp-ca.crt"
docker exec "$NODE" update-ca-certificates >/dev/null
docker exec "$NODE" systemctl restart containerd
sleep 3
echo "Test pull inside the node:"
docker exec "$NODE" crictl pull ghcr.io/stefanprodan/podinfo:6.7.1 >/dev/null && echo "  ok: node can pull from ghcr.io"
