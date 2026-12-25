#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT="${1:-$ROOT/.local/web_build/site}"
WORK="$ROOT/.local/web_build/project"
GODOT="${GODOT_BIN:-$(ls "$ROOT"/.local/godot/Godot_v*_win64_console.exe 2>/dev/null | head -n1)}"
[ -x "$GODOT" ] || { echo "Godot binary not found (set GODOT_BIN)"; exit 1; }

echo "== copying project -> $WORK"
rm -rf "$WORK" && mkdir -p "$WORK" "$OUT"
cd "$ROOT"
tar -c \
	--exclude='ui/art/galaxyspiral*' --exclude='ui/Stars' --exclude='sound/GCMusic.mp3*' \
	--exclude='ui/art/Kashyyyk' --exclude='ui/art/Terran+09+(4k)' --exclude='ui/art/galaxy/dont_use' \
	--exclude='ui/art/*_full' --exclude='ui/art/planetreference.webp*' --exclude='ui/art/galaxy/reference.webp*' \
	--exclude='ui/art/Naboo/Exotic 01 (Diffuse)*' --exclude='ui/art/Naboo/Exotic 01 (Clouds)*' \
	--exclude='ui/art/Naboo/Exotic 01 (Lights*' --exclude='ui/art/Naboo/Exotic 01 (Elevation)*' \
	--exclude='ui/art/Naboo/Exotic 01 (Land Mask)*' --exclude='ui/art/Naboo/Exotic 01 (Water Mask)*' \
	--exclude='ui/art/SBS_-_Planet_Texture_Pack*' --exclude='ui/art/Ajan Kloss' --exclude='ui/art/Crait' \
	--exclude='ui/art/Jakku' --exclude='ui/art/Kessel' --exclude='ui/art/Scarif' --exclude='ui/art/Takodana' \
	--exclude='ui/art/Tatooine' --exclude='ui/art/Felucia.fbx*' \
	--exclude='*.psd' --exclude='3D/_old' --exclude='images/GC_Map_Screenshot*' \
	--exclude='images/Tatooine_Battle_Screenshot*' --exclude='images/icon.png*' --exclude='images/icon.psd' \
	core bridge scripts ui data 3D images sound main.tscn project.godot .godot \
	tools/grpcurl.exe 2>/dev/null | tar -x -C "$WORK" || true

echo "== dropping assets nothing loads (copy only)"
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
"$GODOT" --headless --path . --script "$ROOT/tools/web_prune.gd" 2>&1 | grep -E "web_prune" || true

echo "== shrinking textures/audio in the copy only"
cd "$WORK"
shrink_texture() {
	local f="$1" lower cap model=0 normal=0
	lower="$(echo "$f" | tr '[:upper:]' '[:lower:]')"
	grep -q '^importer="texture"' "$f" || return 0
	case "$f" in ./3D/*|./ui/art/DeathStarII/*|./ui/art/Starkiller*) model=1 ;; esac
	case "$lower" in *normal*|*_n.png|*_n.jpg|*bump*) normal=1 ;; esac
	if [ $model = 1 ]; then
		cap=1024
		case "$lower" in *metal*|*rough*|*_ao*|*occlusion*|*emi*|*orm*) cap=512 ;; esac
		[ $normal = 1 ] && cap=512
	else
		cap=2048
		[ $normal = 1 ] && cap=1024
	fi
	sed -i "s/^process\/size_limit=.*/process\/size_limit=$cap/" "$f"
	grep -q '^process/size_limit=' "$f" || sed -i "/^\[params\]/a process\/size_limit=$cap" "$f"
	[ $normal = 1 ] && return 0
	sed -i 's/^compress\/mode=[0-9]*/compress\/mode=1/; s/^compress\/lossy_quality=.*/compress\/lossy_quality=0.8/; s/^detect_3d\/compress_to=.*/detect_3d\/compress_to=0/' "$f"
}
export -f shrink_texture
find . -name '*.import' -not -path './.godot/*' -print0 | while IFS= read -r -d '' f; do shrink_texture "$f"; done
find . \( -name '*.gltf.import' -o -name '*.glb.import' -o -name '*.fbx.import' -o -name '*.obj.import' \) -not -path './.godot/*' -print0 | while IFS= read -r -d '' f; do
	sed -i 's/^meshes\/generate_lods=true/meshes\/generate_lods=false/; s/^meshes\/create_shadow_meshes=true/meshes\/create_shadow_meshes=false/' "$f"
done
find . -name '*.wav.import' -not -path './.godot/*' -print0 | while IFS= read -r -d '' f; do
	sed -i 's/^compress\/mode=0/compress\/mode=2/' "$f"
done

echo "== writing the web export preset"
cat > export_presets.cfg <<'EOF'
[preset.0]

name="Web"
platform="Web"
runnable=true
dedicated_server=false
custom_features="offline_only"
export_filter="all_resources"
include_filter=""
exclude_filter="tests/*, tools/*, docs/*, bridge/kyber_plugin/*, bridge/kyber_grpc/*, bridge/tools/*, bridge/kyber_mod/*, *.fbmod"
export_path=""
patches=PackedStringArray()
encryption_include_filters=""
encryption_exclude_filters=""
seed=0
encrypt_pck=false
encrypt_directory=false
script_export_mode=2

[preset.0.options]

custom_template/debug=""
custom_template/release=""
variant/extensions_support=false
variant/thread_support=false
vram_texture_compression/for_desktop=true
vram_texture_compression/for_mobile=false
html/export_icon=true
html/custom_html_shell=""
html/head_include=""
html/canvas_resize_policy=2
html/focus_canvas_on_start=true
html/experimental_virtual_keyboard=false
progressive_web_app/enabled=false
EOF

echo "== importing + exporting (this takes a few minutes)"
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
"$GODOT" --headless --path . --export-release "Web" "$OUT/index.html" 2>&1 | grep -E "ERROR|error|DONE|savepack" | tail -5 || true

echo "== result"
ls -la "$OUT" | awk 'NR>1{printf "%8.1f MB  %s\n",$5/1048576,$9}'
