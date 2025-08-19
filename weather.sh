set -euo pipefail

# --- Config & defaults ---
MOTD_FILE="/etc/motd"
LOG_FILE="/var/log/weather.log"
# Citește /etc/default/weather dacă există (ca să meargă și manual, nu doar prin systemd)
if [ -r /etc/default/weather ]; then
  # shellcheck disable=SC1091
  . /etc/default/weather
fi
CITY="${CITY:-Timisoara}"
BONUS="${BONUS:-0}"

# --- Helper: require root ---
if [ "${EUID:-$(id -u)}" -ne 0 ]; then
  echo "This script must run as root." >&2
  exit 1
fi

# --- Helper: install packages if missing ---
need_install=()
command -v curl >/dev/null 2>&1 || need_install+=("curl")
command -v jq   >/dev/null 2>&1 || need_install+=("jq")

if [ "${#need_install[@]}" -gt 0 ]; then
  echo "[weather] Installing packages: ${need_install[*]}"

  if command -v apt-get >/dev/null 2>&1; then
    DEBIAN_FRONTEND=noninteractive apt-get -qq update
    DEBIAN_FRONTEND=noninteractive apt-get -y install --no-install-recommends "${need_install[@]}"
  elif command -v dnf >/dev/null 2>&1; then
    dnf -y install "${need_install[@]}"
  elif command -v yum >/dev/null 2>&1; then
    yum -y install "${need_install[@]}"
  elif command -v zypper >/dev/null 2>&1; then
    zypper --non-interactive in "${need_install[@]}"
  elif command -v apk >/dev/null 2>&1; then
    apk add --no-cache "${need_install[@]}"
  else
    echo "[weather] WARN: No supported package manager found. Please install: ${need_install[*]}" >&2
  fi
fi

# --- Build content ---
# Normalize city (taie spații de la capete)
CITY="$(printf '%s' "$CITY" | sed -E 's/^[[:space:]]+|[[:space:]]+$//g')"
HOSTNAME_FQDN="$(hostname -f 2>/dev/null || hostname)"
TIMESTAMP="$(date '+%Y-%m-%d %H:%M:%S %Z')"

# Încearcă fetch vreme (timeout 10s). Format: "Condiție + Temperatură + Vânt"
WEATHER="$(curl -sS --max-time 10 "https://wttr.in/${CITY}?format=%C+%t+%w" || true)"
if [ -z "${WEATHER}" ]; then
  WEATHER="Unavailable"
fi

# Bonus info (opțional)
UPTIME_LINE=""
DISK_LINE=""
if [ "$BONUS" = "1" ]; then
  UPTIME_LINE="Uptime: $(uptime -p || true)"
  # Exemplu: "x% used of y"
  DISK_LINE="Disk (/): $(df -h / | awk 'NR==2{print $5 " used of " $2" ("$3" used)"}')"
fi

# --- Write clean MOTD atomically (idempotent) ---
tmp="$(mktemp)"
{
  echo "==== Welcome to your Dev VM ===="
  echo "City: ${CITY}"
  echo "Weather today: ${WEATHER}"
  if [ -n "$UPTIME_LINE" ]; then echo "$UPTIME_LINE"; fi
  if [ -n "$DISK_LINE" ]; then echo "$DISK_LINE"; fi
  echo "Hostname: ${HOSTNAME_FQDN}"
  echo "Time: ${TIMESTAMP}"
  echo "==============================="
} > "$tmp"
install -m 0644 "$tmp" "$MOTD_FILE"
rm -f "$tmp"

# --- Log ---
touch "$LOG_FILE"
chmod 0644 "$LOG_FILE"
printf '[%s] city="%s" weather="%s"\n' "$(date -Iseconds)" "$CITY" "$WEATHER" >> "$LOG_FILE"

echo "[weather] MOTD updated for ${CITY} at ${TIMESTAMP}"
