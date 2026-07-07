#!/usr/bin/env bash
# แก้ไข kong.yml (เพิ่ม/ลบ service) แล้ว push เข้า Kong ที่รันอยู่ผ่าน Admin API
# (ไม่ต้อง restart container - ใช้ hot-reload ของ Kong DB-less)
set -euo pipefail
cd "$(dirname "$0")"

KONG_YML="./kong.yml"
ADMIN_URL="http://127.0.0.1:8001"

if [ ! -f "$KONG_YML" ]; then
  echo "ไม่พบ $KONG_YML — รัน deploy-kong.sh ก่อน"
  exit 1
fi

echo "เลือกการทำงาน:"
echo "  1) เพิ่ม service/route ใหม่"
echo "  2) ลบ service (ตามชื่อ)"
echo "  3) Reload kong.yml ปัจจุบันเข้า Kong เฉยๆ (ไม่แก้ไขอะไร)"
read -rp "เลือก [1-3]: " ACTION

case "$ACTION" in
  1)
    read -rp "จำนวน service ที่ต้องการเพิ่ม: " ADD_COUNT
    if ! [[ "$ADD_COUNT" =~ ^[0-9]+$ ]] || [ "$ADD_COUNT" -lt 1 ]; then
      echo "กรุณาใส่ตัวเลขจำนวนเต็มมากกว่า 0"
      exit 1
    fi

    for ((i = 1; i <= ADD_COUNT; i++)); do
      echo ""
      echo "----- Service ใหม่ $i/$ADD_COUNT -----"
      read -rp "  ชื่อ service: " SVC_NAME
      while [ -z "$SVC_NAME" ]; do
        read -rp "  ชื่อ service ห้ามว่าง: " SVC_NAME
      done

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
    ;;

  2)
    read -rp "ชื่อ service ที่ต้องการลบ: " DEL_NAME
    python3 - "$KONG_YML" "$DEL_NAME" <<'PYEOF'
import sys, yaml
path, name = sys.argv[1], sys.argv[2]
data = yaml.safe_load(open(path)) or {}
services = data.get("services") or []
before = len(services)
data["services"] = [s for s in services if s.get("name") != name]
if len(data["services"]) == before:
    print(f"ไม่พบ service ชื่อ '{name}'")
    sys.exit(1)
with open(path, "w") as f:
    yaml.safe_dump(data, f, sort_keys=False)
print(f"ลบ service '{name}' แล้ว")
PYEOF
    ;;

  3)
    echo "ใช้ kong.yml ปัจจุบัน"
    ;;

  *)
    echo "ตัวเลือกไม่ถูกต้อง"
    exit 1
    ;;
esac

python3 -c "import yaml; yaml.safe_load(open('$KONG_YML'))" || { echo "kong.yml ไม่ถูกต้อง (invalid yaml)"; exit 1; }

echo ""
echo "กำลังส่ง config ไปที่ Kong Admin API ($ADMIN_URL/config)..."
HTTP_CODE=$(curl -sS -o /tmp/kong_config_resp.json -w "%{http_code}" -X POST "$ADMIN_URL/config" -F "config=@$KONG_YML")

if [ "$HTTP_CODE" -ge 200 ] && [ "$HTTP_CODE" -lt 300 ]; then
  echo "อัปเดตสำเร็จ (HTTP $HTTP_CODE) — ไม่ต้อง restart container"
else
  echo "อัปเดตล้มเหลว (HTTP $HTTP_CODE):"
  cat /tmp/kong_config_resp.json
  exit 1
fi
