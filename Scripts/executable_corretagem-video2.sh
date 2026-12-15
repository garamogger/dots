#!/usr/bin/env bash

set -euo pipefail

# ------------------------------------------------------------
# Uso:
#
# ./corretagem-video.sh video1.mp4 [video2.mp4 ...] logo.png musica.mp3 output.mp4
#
# Exemplo:
#
# ./corretagem-video.sh \
#     video1.mp4 \
#     video2.mp4 \
#     video3.mp4 \
#     logo.png \
#     musica.mp3 \
#     output.mp4
#
# Os vídeos são:
#   1. Redimensionados proporcionalmente
#   2. Expandidos para preencher o maior canvas
#   3. Cortados centralmente para não deixar bordas pretas
#   4. Concatenados na ordem dos argumentos
#
# ------------------------------------------------------------

FADE=2
LOGO_AREA=0.30

# ------------------------------------------------------------
# Validação dos argumentos
# ------------------------------------------------------------

if [ "$#" -lt 5 ]; then
    echo
    echo "Uso:"
    echo "$0 video1.mp4 [video2.mp4 ...] logo.png musica.mp3 output.mp4"
    echo
    exit 1
fi

# Os 3 últimos argumentos são:
#
#   logo
#   música
#   output
#
# Tudo antes disso são vídeos.

OUTPUT="${@: -1}"
MUSIC="${@: -2:1}"
LOGO="${@: -3:1}"

VIDEO_COUNT=$(($# - 3))

VIDEOS=("${@:1:$VIDEO_COUNT}")

# ------------------------------------------------------------
# Função ffprobe
# ------------------------------------------------------------

probe() {
    ffprobe -v error "$@"
}

# ------------------------------------------------------------
# Validação dos arquivos
# ------------------------------------------------------------

for VIDEO in "${VIDEOS[@]}"; do
    if [ ! -f "$VIDEO" ]; then
        echo "Erro: vídeo não encontrado:"
        echo "  $VIDEO"
        exit 1
    fi
done

if [ ! -f "$LOGO" ]; then
    echo "Erro: logo não encontrada:"
    echo "  $LOGO"
    exit 1
fi

if [ ! -f "$MUSIC" ]; then
    echo "Erro: música não encontrada:"
    echo "  $MUSIC"
    exit 1
fi

# ------------------------------------------------------------
# Detecta a maior resolução
# ------------------------------------------------------------

MAX_WIDTH=0
MAX_HEIGHT=0

echo
echo "Vídeos:"
echo

VIDEO_DURATIONS=()

for VIDEO in "${VIDEOS[@]}"; do

    WIDTH=$(probe \
        -select_streams v:0 \
        -show_entries stream=width \
        -of csv=p=0 \
        "$VIDEO")

    HEIGHT=$(probe \
        -select_streams v:0 \
        -show_entries stream=height \
        -of csv=p=0 \
        "$VIDEO")

    DURATION=$(probe \
        -show_entries format=duration \
        -of default=noprint_wrappers=1:nokey=1 \
        "$VIDEO")

    VIDEO_DURATIONS+=("$DURATION")

    echo "  $VIDEO"
    echo "    resolução: ${WIDTH}x${HEIGHT}"
    echo "    duração:   ${DURATION}s"
    echo

    if (( WIDTH > MAX_WIDTH )); then
        MAX_WIDTH=$WIDTH
    fi

    if (( HEIGHT > MAX_HEIGHT )); then
        MAX_HEIGHT=$HEIGHT
    fi

done

echo "Canvas final:"
echo "  ${MAX_WIDTH}x${MAX_HEIGHT}"
echo

# ------------------------------------------------------------
# Duração total dos vídeos
# ------------------------------------------------------------

VIDEO_DURATION=$(python3 - "${VIDEO_DURATIONS[@]}" <<'EOF'
import sys

durations = [float(x) for x in sys.argv[1:]]

print(sum(durations))
EOF
)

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

echo "Duração total dos vídeos: ${VIDEO_DURATION}s"
echo "Logo: ${LOGO_WIDTH}x${LOGO_HEIGHT}"
echo "Música: ${MUSIC_DURATION}s"
echo

# ------------------------------------------------------------
# Quantas repetições da música
# ------------------------------------------------------------

LOOPS=$(python3 <<EOF
import math

video_duration = float("$VIDEO_DURATION")
music_duration = float("$MUSIC_DURATION")

print(max(1, math.ceil(video_duration / music_duration)))
EOF
)

echo "Repetições da música: $LOOPS"

# ------------------------------------------------------------
# Calcula largura da logo
#
# Mantém a proporção original da logo.
# A área final aproximada será LOGO_AREA da área do vídeo.
# ------------------------------------------------------------

LOGO_TARGET_WIDTH=$(python3 <<EOF
import math

vw = $MAX_WIDTH
vh = $MAX_HEIGHT

lw = $LOGO_WIDTH
lh = $LOGO_HEIGHT

target_area = vw * vh * $LOGO_AREA
logo_area = lw * lh

scale = math.sqrt(target_area / logo_area)

print(max(1, int(lw * scale)))
EOF
)

echo "Largura da logo: $LOGO_TARGET_WIDTH"
echo

# ------------------------------------------------------------
# Fade da música
# ------------------------------------------------------------

MUSIC_FADE_OUT=$(python3 <<EOF
print(max(0, float("$MUSIC_DURATION") - $FADE))
EOF
)

VIDEO_FADE_OUT=$(python3 <<EOF
print(max(0, float("$VIDEO_DURATION") - $FADE))
EOF
)

# ------------------------------------------------------------
# Inputs
# ------------------------------------------------------------

INPUTS=()

# Vídeos
for VIDEO in "${VIDEOS[@]}"; do
    INPUTS+=(-i "$VIDEO")
done

# Logo
INPUTS+=(-i "$LOGO")

# Música
for ((i=0; i<LOOPS; i++)); do
    INPUTS+=(-i "$MUSIC")
done

# ------------------------------------------------------------
# Filter Graph
# ------------------------------------------------------------

FILTER=""

# ------------------------------------------------------------
# Normalização dos vídeos
#
# force_original_aspect_ratio=increase
#
# Faz o vídeo crescer até cobrir completamente o canvas.
#
# Exemplo:
#
# Canvas: 1920x1080
# Vídeo:  1080x1920
#
# O vídeo será aumentado até ultrapassar 1920x1080.
# Depois o crop central remove o excesso.
#
# Isso garante:
#
#   - nenhum vídeo deformado
#   - nenhuma borda preta
#   - canvas sempre completamente preenchido
#
# ------------------------------------------------------------

for ((i=0; i<VIDEO_COUNT; i++)); do

    FILTER+="[$i:v]"

    FILTER+="scale=${MAX_WIDTH}:${MAX_HEIGHT}:"
    FILTER+="force_original_aspect_ratio=increase:"

    # Evita que o scale gere dimensões ímpares
    FILTER+="force_divisible_by=2,"

    # Corta o excesso centralmente
    FILTER+="crop=${MAX_WIDTH}:${MAX_HEIGHT},"

    # Garante SAR consistente
    FILTER+="setsar=1,"

    # Reseta timestamps
    FILTER+="setpts=PTS-STARTPTS"

    FILTER+="[v$i];"

done

# ------------------------------------------------------------
# Concatenação dos vídeos
# ------------------------------------------------------------

for ((i=0; i<VIDEO_COUNT; i++)); do
    FILTER+="[v$i]"
done

FILTER+="concat=n=${VIDEO_COUNT}:v=1:a=0,"
FILTER+="format=yuv420p"
FILTER+="[concatvideo];"

# ------------------------------------------------------------
# Música
# ------------------------------------------------------------

MUSIC_START_INDEX=$((VIDEO_COUNT + 1))

for ((i=0; i<LOOPS; i++)); do

    INPUT_INDEX=$((MUSIC_START_INDEX + i))

    FILTER+="[$INPUT_INDEX:a]"
    FILTER+="afade=t=in:st=0:d=${FADE},"
    FILTER+="afade=t=out:st=${MUSIC_FADE_OUT}:d=${FADE}"

    FILTER+="[a$i];"

done

# Junta todas as músicas
for ((i=0; i<LOOPS; i++)); do
    FILTER+="[a$i]"
done

FILTER+="concat=n=${LOOPS}:v=0:a=1[audio];"

# ------------------------------------------------------------
# Logo
# ------------------------------------------------------------

LOGO_INPUT_INDEX=$VIDEO_COUNT

FILTER+="[$LOGO_INPUT_INDEX:v]"
FILTER+="scale=${LOGO_TARGET_WIDTH}:-1"
FILTER+="[wm];"

# ------------------------------------------------------------
# Overlay da logo
#
# Centralizada horizontal e verticalmente.
# ------------------------------------------------------------

FILTER+="[concatvideo][wm]"
FILTER+="overlay="
FILTER+="(main_w-overlay_w)/2:"
FILTER+="(main_h-overlay_h)/2"
FILTER+="[vout];"

# ------------------------------------------------------------
# Áudio final
# ------------------------------------------------------------

FILTER+="[audio]"
FILTER+="atrim=duration=${VIDEO_DURATION},"
FILTER+="asetpts=N/SR/TB,"
FILTER+="afade=t=in:st=0:d=${FADE},"
FILTER+="afade=t=out:st=${VIDEO_FADE_OUT}:d=${FADE}"
FILTER+="[finalaudio]"

# ------------------------------------------------------------
# Executa
# ------------------------------------------------------------

echo
echo "Processando..."
echo "Vídeos: $VIDEO_COUNT"
echo "Canvas: ${MAX_WIDTH}x${MAX_HEIGHT}"
echo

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
echo "=========================================="
echo "Arquivo criado:"
echo "$OUTPUT"
echo "=========================================="
