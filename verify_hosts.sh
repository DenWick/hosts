HOSTS_FILE="$HOME/etc/hosts"
if [ ! -f "$HOSTS_FILE" ]; then
  echo "ERROR: $HOSTS_FILE nu există. Creează-l mai întâi (vezi tema 3)."
  exit 2
fi

resolve_dns_ip() {
  host="$1"
  if command -v dig >/dev/null 2>&1; then
    ip=$(dig +short "$host" | grep -Eo '^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+' | head -n1)
  elif command -v getent >/dev/null 2>&1; then
    ip=$(getent ahosts "$host" | awk '{print $1}' | grep -E '^[0-9]+\.' | head -n1)
  elif command -v nslookup >/dev/null 2>&1; then
    ip=$(nslookup "$host" 2>/dev/null | awk -F': ' '/^Address: /{print $2}' | grep -E '^[0-9]+' | head -n1)
  else
    ip=""
  fi
  printf "%s" "$ip"
}

exit_code=0
line_no=0

while IFS= read -r rawline || [ -n "$rawline" ]; do
  line_no=$((line_no+1))
  line="$(echo "$rawline" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"
  [ -z "$line" ] && continue
  case "$line" in
    \#*) continue ;;
  esac

  ip_in_file=$(echo "$line" | awk '{print $1}')
  if ! echo "$ip_in_file" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$'; then
    echo "WARN (linia $line_no): primul câmp nu este IPv4 valid: '$ip_in_file'  -- linie ignorată"
    continue
  fi

  hostnames=$(echo "$line" | cut -d' ' -f2-)
  if [ -z "$hostnames" ]; then
    echo "WARN (linia $line_no): niciun hostname pe linie pentru IP $ip_in_file -- linie ignorată"
    continue
  fi

  for hn in $hostnames; do
    dns_ip=$(resolve_dns_ip "$hn")
    if [ -z "$dns_ip" ]; then
      echo "ERROR (linia $line_no): nu am putut rezolva '$hn' din DNS"
      exit_code=2
      continue
    fi

    if [ "$dns_ip" != "$ip_in_file" ]; then
      echo "MISMATCH: $hn -> fișier: $ip_in_file  |  DNS: $dns_ip"
      exit_code=1
    else
      echo "OK: $hn -> $ip_in_file"
    fi
  done

done < "$HOSTS_FILE"

exit $exit_code
EOF
