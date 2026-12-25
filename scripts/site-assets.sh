#!/usr/bin/env bash
# Rebuild the generated files in site/: screenshots as WebP, fonts as WOFF2.
# Needs ImageMagick, uv (runs fonttools) and the Geist fonts installed.
#   ./scripts/site-assets.sh
set -euo pipefail
cd "$(dirname "$0")/.."
src=mockups/png/live
mkdir -p site/img site/fonts

for mode in light dark; do
  for n in desktop windows overview; do
    magick "$src/$n-$mode.png" -quality 86 "site/img/$n-$mode.webp"
    magick "$src/$n-$mode.png" -resize 960x -quality 84 "site/img/$n-$mode-960.webp"
  done
  for n in launcher-search session settings-appearance panel-calendar panel-audio panel-battery; do
    magick "$src/$n-$mode.png" -define webp:lossless=true "site/img/$n-$mode.webp"
  done
done
magick "$src/desktop-dark.png" -resize 1200x -gravity north -crop 1200x630+0+0 +repage site/img/og.png

for f in Geist-Regular Geist-Medium GeistMono-Medium; do
  uvx --from 'fonttools[woff]' pyftsubset "/usr/share/fonts/OTF/$f.otf" --unicodes=U+0020-007E,U+00A0,U+00B7,U+2026,U+2190-2193,U+2197 \
    --layout-features='kern,liga,tnum' --flavor=woff2 --output-file="site/fonts/$f.woff2"
done
cp /usr/share/licenses/otf-geist/OFL.txt site/fonts/OFL-Geist.txt
du -sh site
