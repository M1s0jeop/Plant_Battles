#!/bin/zsh
# g.sh name t0 t1 count cols : newest recording -> tr2/raw/name.mp4+wav, contact sheet g_name.jpg
S=/private/tmp/claude-501/s/714789228172/scratchpad
v=$(ls -t ~/Library/Roblox/tmp-capture-storage/mcp/*/*.mp4 | head -1)
mv "$v" $S/tr2/raw/$1.mp4
afconvert -f WAVE -d LEI16@48000 -c 2 $S/tr2/raw/$1.mp4 $S/tr2/raw/$1.wav
$S/framesc $S/tr2/raw/$1.mp4 $S/g_$1.jpg $2 $3 $4 $5
