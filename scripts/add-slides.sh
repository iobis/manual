#!/usr/bin/env bash
# Builds the OBIS training slides (iobis/obis_edna_slides) and copies them into
# the rendered manual at docs/slides/, so they are served at manual.obis.org/slides/.
#
# Run AFTER `quarto render` (a render can clear docs/). Used by
# .github/workflows/deploy.yml, and locally to test:
#   quarto render
#   bash scripts/add-slides.sh
#   python -m http.server 8000 -d docs     # then open http://localhost:8000/slides/
#
# By default this clones a fresh copy of the slides repo into _slides_src/.
# To build from another checkout instead (e.g. to test unpushed slide changes):
#   SLIDES_SRC=../obis_edna_slides bash scripts/add-slides.sh
set -euo pipefail

SLIDES_REPO="${SLIDES_REPO:-https://github.com/iobis/obis_edna_slides.git}"
SLIDES_BRANCH="${SLIDES_BRANCH:-main}"

cd "$(git rev-parse --show-toplevel)"
manual_root="$(pwd)"

if [ ! -d docs ]; then
  echo "docs/ not found: run 'quarto render' first." >&2
  exit 1
fi

if [ -n "${SLIDES_SRC:-}" ]; then
  src="$(cd "$SLIDES_SRC" && pwd)"
  echo "--- Using slides checkout at $src"
else
  src="$manual_root/_slides_src"
  if [ -d "$src/.git" ]; then
    echo "--- Updating $src"
    git -C "$src" fetch --quiet origin
    git -C "$src" checkout --quiet --force "origin/$SLIDES_BRANCH"
  else
    echo "--- Cloning $SLIDES_REPO into $src"
    rm -rf "$src"
    git clone --quiet --branch "$SLIDES_BRANCH" "$SLIDES_REPO" "$src"
  fi
fi

# The slides repo's own build script renders main plus each workshop branch into
# subfolders. Fall back to a plain render if that script isn't there yet.
if [ -f "$src/scripts/build-site.sh" ]; then
  (cd "$src" && bash scripts/build-site.sh)
else
  echo "--- No scripts/build-site.sh in slides repo; rendering $SLIDES_BRANCH only"
  (cd "$src" && quarto render)
fi

rm -rf docs/slides
cp -r "$src/_site" docs/slides
echo "--- Slides copied to docs/slides/"
