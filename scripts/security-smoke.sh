#!/bin/sh
set -eu

ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
RULES="$ROOT/security/yara/arsiv-canavari-test.yar"
TMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/arsiv-canavari-security.XXXXXX")"
trap 'rm -rf "$TMP_DIR"' EXIT HUP INT TERM

if ! command -v clamscan >/dev/null 2>&1; then
  echo "ClamAV (clamscan) bulunamadı." >&2
  exit 2
fi
if ! command -v yara >/dev/null 2>&1; then
  echo "YARA bulunamadı." >&2
  exit 2
fi

printf '%s' 'X5O!P%@AP[4\PZX54(P^)7CC)7}$EICAR-STANDARD-ANTIVIRUS-TEST-FILE!$H+H*' > "$TMP_DIR/eicar.com"
printf '%s\n' 'Arsiv Canavari benign fixture' > "$TMP_DIR/benign.txt"

echo "ClamAV sürüm/veritabanı:"
clamscan --version
echo "ClamAV EICAR fixture testi:"
if clamscan --no-summary "$TMP_DIR/eicar.com"; then
  echo "ClamAV EICAR test imzasını bulamadı." >&2
  exit 1
else
  CLAM_STATUS=$?
  if [ "$CLAM_STATUS" -ne 1 ]; then
    echo "ClamAV taraması hata kodu verdi: $CLAM_STATUS" >&2
    exit "$CLAM_STATUS"
  fi
fi

echo "YARA kural derlemesi ve EICAR pozitif testi:"
yara "$RULES" "$TMP_DIR/eicar.com"
echo "YARA benign negatif testi:"
YARA_BENIGN_MATCHES="$(yara "$RULES" "$TMP_DIR/benign.txt")"
if [ -n "$YARA_BENIGN_MATCHES" ]; then
  printf '%s\n' "$YARA_BENIGN_MATCHES"
  echo "Beklenmeyen YARA eşleşmesi: benign fixture." >&2
  exit 1
fi

echo "ClamAV ve YARA duman testleri tamamlandı."
