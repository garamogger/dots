#!/usr/bin/env bash

set -euo pipefail

# ------------------------------------------------------------
# Uso:
# ./corretagem-video.sh input.mp4 logo.png musica.mp3 output.mp4
# ------------------------------------------------------------

INPUT="$1"
LOGO="$2"
MUSIC="$3"
OUTPUT="$4"

FADE=2
LOGO_AREA=0.30      # ocupa 40% da área do vídeo

# ------------------------------------------------------------
# Função ffprobe
# ------------------------------------------------------------

probe() {
    ffprobe -v error "$@"
}

# ------------------------------------------------------------
# Vídeo
# ------------------------------------------------------------

VIDEO_DURATION=$(probe \
    -show_entries format=duration \
    -of default=noprint_wrappers=1:nokey=1 \
    "$INPUT")

VIDEO_WIDTH=$(probe \
    -select_streams v:0 \
    -show_entries stream=width \
    -of csv=p=0 \
    "$INPUT")

VIDEO_HEIGHT=$(probe \
    -select_streams v:0 \
    -show_entries stream=height \
    -of csv=p=0 \
    "$INPUT")

# ------------------------------------------------------------
# Logo
# ------------------------------------------------------------

LOGO_WIDTH=$(probe \
    -select_streams v:0 \
    -show_entries stream=width \
    -of csv=p=0 \
    "$LOGO")

LOGO_HEIGHT=$(probe \
    -select_streams v:0 \
    -show_entries stream=height \
    -of csv=p=0 \
    "$LOGO")

# ------------------------------------------------------------
# Música
# ------------------------------------------------------------

MUSIC_DURATION=$(probe \
    -show_entries format=duration \
    -of default=noprint_wrappers=1:nokey=1 \
    "$MUSIC")

echo
echo "Video : ${VIDEO_WIDTH}x${VIDEO_HEIGHT}"
echo "Logo  : ${LOGO_WIDTH}x${LOGO_HEIGHT}"
echo "Video duration : ${VIDEO_DURATION}s"
echo "Music duration : ${MUSIC_DURATION}s"

# ------------------------------------------------------------
# Quantas repetições da música
# ------------------------------------------------------------

LOOPS=$(python3 <<EOF
import math
print(max(1, math.ceil(float("$VIDEO_DURATION")/float("$MUSIC_DURATION"))))
EOF
)

echo "Music repetitions: $LOOPS"

# ------------------------------------------------------------
# Calcula largura da logo
# mantendo proporção e ocupando LOGO_AREA da área do vídeo
# ------------------------------------------------------------

LOGO_TARGET_WIDTH=$(python3 <<EOF
import math

vw=$VIDEO_WIDTH
vh=$VIDEO_HEIGHT

lw=$LOGO_WIDTH
lh=$LOGO_HEIGHT

target_area=vw*vh*$LOGO_AREA
logo_area=lw*lh

scale=math.sqrt(target_area/logo_area)

print(max(1,int(lw*scale)))
EOF
)

echo "Logo width: $LOGO_TARGET_WIDTH"

# ------------------------------------------------------------
# Fade da música
# ------------------------------------------------------------

MUSIC_FADE_OUT=$(python3 <<EOF
print(max(0,float("$MUSIC_DURATION")-$FADE))
EOF
)

VIDEO_FADE_OUT=$(python3 <<EOF
print(max(0,float("$VIDEO_DURATION")-$FADE))
EOF
)

# ------------------------------------------------------------
# Inputs
# ------------------------------------------------------------

INPUTS=(-i "$INPUT" -i "$LOGO")

for ((i=0;i<LOOPS;i++)); do
    INPUTS+=(-i "$MUSIC")
done

# ------------------------------------------------------------
# Filter Graph
# ------------------------------------------------------------

FILTER=""

# Música
for ((i=0;i<LOOPS;i++)); do
    FILTER+="[$((i+2)):a]"
    FILTER+="afade=t=in:st=0:d=${FADE},"
    FILTER+="afade=t=out:st=${MUSIC_FADE_OUT}:d=${FADE}"
    FILTER+="[a$i];"
done

for ((i=0;i<LOOPS;i++)); do
    FILTER+="[a$i]"
done

FILTER+="concat=n=${LOOPS}:v=0:a=1[audio];"

# Logo
FILTER+="[1:v]"
FILTER+="scale=${LOGO_TARGET_WIDTH}:-1"
FILTER+="[wm];"

# Overlay
FILTER+="[0:v][wm]"
FILTER+="overlay=(main_w-overlay_w)/2:(main_h-overlay_h)/2"
FILTER+="[vout];"

# Áudio final
FILTER+="[audio]"
FILTER+="atrim=duration=${VIDEO_DURATION},"
FILTER+="asetpts=N/SR/TB,"
FILTER+="afade=t=in:st=0:d=${FADE},"
FILTER+="afade=t=out:st=${VIDEO_FADE_OUT}:d=${FADE}"
FILTER+="[finalaudio]"

# ------------------------------------------------------------
# Executa
# ------------------------------------------------------------

ffmpeg \
    -y \
    "${INPUTS[@]}" \
    -filter_complex "$FILTER" \
    -map "[vout]" \
    -map "[finalaudio]" \
    -c:v libx264 \
    -preset medium \
    -crf 18 \
    -pix_fmt yuv420p \
    -c:a aac \
    -b:a 192k \
    -movflags +faststart \
    -shortest \
    "$OUTPUT"

echo
echo "Arquivo criado:"
echo "$OUTPUT"
