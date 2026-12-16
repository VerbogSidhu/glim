#!/bin/zsh
# Publishes the version in VERSION as a GitHub release, with Glim.zip attached for the built-in updater.
# Usage: ./release.sh [notes.md]   (without a notes file, GitHub writes notes from the commits)
set -e
cd "${0:A:h}"
V=$(cat VERSION); TAG="v$V"
[[ -z "$(git status --porcelain)" ]] || { echo "Commit your changes first."; exit 1; }
git rev-parse "$TAG" >/dev/null 2>&1 && { echo "$TAG already exists. Bump VERSION first."; exit 1; }
./build.sh
mkdir -p build/release && rm -f build/release/Glim.zip
ditto -c -k --keepParent Glim.app build/release/Glim.zip
git tag -a "$TAG" -m "Glim $V" && git push origin HEAD "$TAG"
if [[ -n "$1" ]]; then gh release create "$TAG" build/release/Glim.zip --title "Glim $V" --notes-file "$1"
else gh release create "$TAG" build/release/Glim.zip --title "Glim $V" --generate-notes; fi
echo "Released Glim $V"
