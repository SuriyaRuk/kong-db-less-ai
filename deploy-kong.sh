#!/usr/bin/env bash
# Interactive generator สำหรับ kong.yml (DB-less) แล้ว deploy ด้วย docker compose
set -euo pipefail

cd "$(dirname "$0")"
KONG_YML="./kong.yml"

read -rp "จำนวน service ที่ต้องการสร้าง: " SVC_COUNT
if ! [[ "$SVC_COUNT" =~ ^[0-9]+$ ]] || [ "$SVC_COUNT" -lt 1 ]; then
  echo "กรุณาใส่ตัวเลขจำนวนเต็มมากกว่า 0"
  exit 1
fi

{
  echo '_format_version: "3.0"'
  echo '_transform: true'
  echo ""
  echo "services:"
} > "$KONG_YML"

for ((i = 1; i <= SVC_COUNT; i++)); do
  echo ""
  echo "----- Service $i/$SVC_COUNT -----"

  read -rp "  ชื่อ service [svc-$i]: " SVC_NAME
  SVC_NAME=${SVC_NAME:-svc-$i}

  SVC_HOST=""
  while [ -z "$SVC_HOST" ]; do
    read -rp "  Host ปลายทาง (เช่น 10.0.0.5 หรือ myapp.internal): " SVC_HOST
  done

  read -rp "  Port ปลายทาง [80]: " SVC_PORT
  SVC_PORT=${SVC_PORT:-80}

  read -rp "  Protocol (http/https) [http]: " SVC_PROTO
  SVC_PROTO=${SVC_PROTO:-http}

  read -rp "  Route path [/$SVC_NAME]: " ROUTE_PATH
  ROUTE_PATH=${ROUTE_PATH:-/$SVC_NAME}

  read -rp "  Route host (Host header สำหรับ matching, เว้นว่าง = ทุก host) []: " ROUTE_HOST

  ROUTE_HOSTS_BLOCK=""
  if [ -n "$ROUTE_HOST" ]; then
    ROUTE_HOSTS_BLOCK="        hosts:
          - $ROUTE_HOST
"
  fi

  cat >> "$KONG_YML" <<EOF
  - name: $SVC_NAME
    url: $SVC_PROTO://$SVC_HOST:$SVC_PORT
    routes:
      - name: ${SVC_NAME}-route
        paths:
          - $ROUTE_PATH
${ROUTE_HOSTS_BLOCK}        strip_path: true
        preserve_host: true
EOF
done

echo ""
echo "สร้าง $KONG_YML เรียบร้อย:"
echo "-------------------------------"
cat "$KONG_YML"
echo "-------------------------------"

read -rp "Deploy ด้วย docker compose ตอนนี้เลยไหม? (y/N): " DO_DEPLOY
if [[ "$DO_DEPLOY" =~ ^[Yy]$ ]]; then
  docker compose up -d
  echo "รอ Kong เริ่มทำงาน..."
  sleep 3
  docker compose ps
  echo "Proxy:  http://<host>"
  echo "Admin:  http://127.0.0.1:8001 (bind localhost เท่านั้น)"
fi
