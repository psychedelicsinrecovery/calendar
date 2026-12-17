#!/bin/sh
# Make a home's calendar live on GitHub: Christopher runs this, a helper never does.
#
#   sh scripts/create-on-github.sh --look <org>        says what it would do, and does nothing
#   sh scripts/create-on-github.sh <org>               creates <org>/calendar from ~/<org>/calendar and turns Pages on
#   sh scripts/create-on-github.sh --template --look   says how the template repository itself is made
#   sh scripts/create-on-github.sh --template          creates drasticstatic/calendar-template, marked a template
#
# For <org>: creates the public repository <org>/calendar, sets merge commits only (my-template's
# set-merge-methods.sh), pushes main, and turns GitHub Pages on with GitHub Actions as its source, so publish.yml
# deploys it to https://<org>.github.io/calendar/, then runs publish.yml once more (the push's own run starts
# before Pages is on).
set -e
look=0; template=0; org=""
for a in "$@"; do
  case "$a" in
    --look) look=1 ;;
    --template) template=1 ;;
    -*) echo "unknown option $a" >&2; exit 2 ;;
    *) org="$a" ;;
  esac
done
merge="$HOME/code/my-template/scripts/set-merge-methods.sh"
if [ "$template" = 1 ]; then
  repo="drasticstatic/calendar-template"; dir="$HOME/code/calendar-template"; vis="--public"
else
  [ -n "$org" ] || { echo "usage: sh scripts/create-on-github.sh [--look] <org> | [--look] --template" >&2; exit 2; }
  repo="$org/calendar"; dir="$HOME/$org/calendar"; vis="--public"
fi
[ -d "$dir/.git" ] || { echo "no repository at $dir: lay it out first (scripts/new-calendar.sh)" >&2; exit 1; }
run() { if [ "$look" = 1 ]; then echo "  would run: $*"; else echo "+ $*"; "$@"; fi; }
echo "$repo from $dir"
if gh repo view "$repo" >/dev/null 2>&1; then
  echo "  $repo already exists on GitHub: nothing to create."
else
  run gh repo create "$repo" $vis --source "$dir" --remote origin --description "$( [ "$template" = 1 ] && echo 'A calendar any home can host itself: one file per event, feeds for every other site.' || echo 'Our calendar: meetings and events, with feeds for any calendar app or site.' )"
fi
run sh "$merge" --fix "$repo"
run git -C "$dir" push -u origin main
if [ "$template" = 1 ]; then
  run gh api -X PATCH "repos/$repo" -F is_template=true
else
  run gh api -X POST "repos/$repo/pages" -f build_type=workflow
  # The push above started publish.yml before Pages was on; run it once more now that it is.
  run gh workflow run publish.yml -R "$repo" --ref main
  echo "  then: https://$(echo "$org" | tr '[:upper:]' '[:lower:]').github.io/calendar/ once publish.yml has run (a minute or two)"
fi
