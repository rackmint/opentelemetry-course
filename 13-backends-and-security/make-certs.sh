#!/usr/bin/env bash
# Generate a private CA, a server certificate (localhost, 127.0.0.1, collector), and a client certificate. DEMO ONLY. Needs openssl.
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p certs && cd certs
[[ -f ca.crt ]] && { echo "certs already exist (delete certs/ to regenerate)"; exit 0; }

openssl req -x509 -newkey rsa:2048 -nodes -days 30 -keyout ca.key -out ca.crt -subj "/CN=otel-course-ca" 2>/dev/null

openssl req -newkey rsa:2048 -nodes -keyout server.key -out server.csr -subj "/CN=collector" 2>/dev/null
printf 'subjectAltName=DNS:localhost,DNS:collector,IP:127.0.0.1\n' > san.ext
openssl x509 -req -in server.csr -CA ca.crt -CAkey ca.key -CAcreateserial -out server.crt -days 30 -extfile san.ext 2>/dev/null

openssl req -newkey rsa:2048 -nodes -keyout client.key -out client.csr -subj "/CN=otel-client" 2>/dev/null
openssl x509 -req -in client.csr -CA ca.crt -CAkey ca.key -CAcreateserial -out client.crt -days 30 2>/dev/null

chmod 644 *.crt *.key     # the lab Collector runs as root; real deployments mount these from a Secret
rm -f *.csr san.ext
echo "Generated in 13-backends-and-security/certs: ca.crt server.crt/.key client.crt/.key (git-ignored)"
