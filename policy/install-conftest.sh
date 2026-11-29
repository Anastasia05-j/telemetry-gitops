#!/usr/bin/env bash
# Установка conftest закреплённой версии с проверкой контрольной суммы.
set -euo pipefail
version=0.71.1
archive="conftest_${version}_Linux_x86_64.tar.gz"
base="https://github.com/open-policy-agent/conftest/releases/download/v${version}"
cd "$(mktemp -d)"
curl -fsSLO "${base}/${archive}"
curl -fsSLO "${base}/checksums.txt"
grep " ${archive}\$" checksums.txt | sha256sum -c -
sudo tar -xzf "${archive}" -C /usr/local/bin conftest
conftest --version
