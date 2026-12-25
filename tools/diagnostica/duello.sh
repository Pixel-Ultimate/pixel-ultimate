#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")/../.."
export XDG_DATA_HOME="$(mktemp -d)"
dir="$XDG_DATA_HOME"
trap 'rm -rf "$dir"' EXIT
avvia() {
  godot --headless --max-fps 120 -s tools/diagnostica/duello.gd -- "$@"
}
avvia > "$dir/host" &
pid=$!
for i in {1..450}; do
  grep -q '^INVITO ' "$dir/host" && break
  sleep 0.1
done
read -r _ porta codice < <(grep '^INVITO ' "$dir/host")
avvia "$porta" ERRATO rifiuta
avvia "$porta" "$codice" > "$dir/ospite"
wait "$pid"
grep '^ESITO ' "$dir/host" > "$dir/a"
grep '^ESITO ' "$dir/ospite" > "$dir/b"
diff "$dir/a" "$dir/b"
cat "$dir/a"
