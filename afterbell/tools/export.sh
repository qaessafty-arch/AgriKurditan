#!/usr/bin/env bash
# Exports a package with its shaders ready made (B19, D: F36).
#   tools/export.sh "Android" OUT.apk     (signing: Godot's own GODOT_ANDROID_KEYSTORE_* variables)
#   tools/export.sh "Windows Desktop" OUT.exe
# Three things a plain `godot --headless --export-release` gets wrong:
#   - baking shaders needs a graphics driver, so it runs in xvfb;
#   - with few cores the exporter's worker threads wait for each other for
#     good (B17; the pool setting is ignored there), so it is told of 16;
#   - the export cache is shared between platforms: the second one would
#     leave its material shaders out, so the cache is cleared first.
# It checks the result has them, and puts project.godot back as it was.
set -euo pipefail
PRESET="$1"; OUT="$(realpath -m "$2")"
GAME="$(cd "$(dirname "$0")/../game" && pwd)"
TMP="$(mktemp -d)"
cp "$GAME/project.godot" "$TMP/project.godot"
trap 'cp "$TMP/project.godot" "$GAME/project.godot"; rm -rf "${TMP:?}"' EXIT
rm -rf "${GAME:?}/.godot/exported"
PRE=""
if [ "$(nproc)" -lt 16 ]; then
	cat > "$TMP/n.c" <<'C'
#define _GNU_SOURCE
#include <dlfcn.h>
#include <unistd.h>
int get_nprocs(void) { return 16; }
long sysconf(int n) {
	static long (*r)(int);
	if (n == _SC_NPROCESSORS_ONLN || n == _SC_NPROCESSORS_CONF) return 16;
	if (!r) r = (long (*)(int))dlsym(RTLD_NEXT, "sysconf");
	return r(n);
}
C
	gcc -shared -fPIC -o "$TMP/n.so" "$TMP/n.c" -ldl
	PRE="LD_PRELOAD=$TMP/n.so"
fi
mkdir -p "$(dirname "$OUT")"
# shaders are baked for the renderer the exporter runs on: Windows starts in
# the advanced mode (F37), phones in the standard one
METHOD=mobile
case "$PRESET" in Windows*) METHOD=forward_plus ;; esac
timeout "${EXPORT_TIMEOUT:-540}" xvfb-run -a -s "-screen 0 640x360x24" env $PRE \
	godot --rendering-method "$METHOD" --rendering-driver vulkan --path "$GAME" \
	--export-release "$PRESET" "$OUT" > "$OUT.log" 2>&1
N=$(find "$GAME/.godot/exported" -path '*shader_baker*' -path '*SceneForward*' -type f | wc -l)
echo "exported $OUT, $N material shaders ready made"
[ "$N" -ge 20 ] || { echo "too few: the materials were not baked" >&2; exit 1; }
# a way back for a PC on which the advanced mode does not start at all
case "$PRESET" in Windows*)
	printf '@echo off\r\nstart "" "%%~dp0%s" --rendering-method mobile\r\n' "$(basename "$OUT")" \
		> "$(dirname "$OUT")/Start with standard graphics.bat" ;;
esac
