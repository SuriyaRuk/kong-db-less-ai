#!/usr/bin/env bash
# ติดตั้ง python3 + pyyaml (ใช้โดย update-kong.sh สำหรับแก้ไข/validate kong.yml)
set -euo pipefail

SUDO=""
if [ "$(id -u)" -ne 0 ]; then
  SUDO="sudo"
fi

echo "== ติดตั้ง python3 =="
if command -v python3 >/dev/null 2>&1; then
  echo "python3 มีอยู่แล้ว: $(python3 --version)"
elif command -v apt-get >/dev/null 2>&1; then
  $SUDO apt-get update -y
  $SUDO apt-get install -y python3 python3-pip
elif command -v dnf >/dev/null 2>&1; then
  $SUDO dnf install -y python3 python3-pip
elif command -v yum >/dev/null 2>&1; then
  $SUDO yum install -y python3 python3-pip
elif command -v apk >/dev/null 2>&1; then
  $SUDO apk add --no-cache python3 py3-pip
elif command -v brew >/dev/null 2>&1; then
  brew install python3
else
  echo "ไม่รู้จัก package manager กรุณาติดตั้ง python3 เอง"
  exit 1
fi

echo ""
echo "== ติดตั้ง pyyaml =="
if python3 -c "import yaml" >/dev/null 2>&1; then
  echo "pyyaml มีอยู่แล้ว"
else
  python3 -m pip install --upgrade pip --break-system-packages >/dev/null 2>&1 || true
  if ! python3 -m pip install pyyaml --break-system-packages 2>/dev/null; then
    python3 -m pip install pyyaml
  fi
fi

python3 -c "import yaml; print('pyyaml OK:', yaml.__version__)"
