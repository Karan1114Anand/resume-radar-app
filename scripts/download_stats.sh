#!/usr/bin/env sh
# APK downloads per release, as counted by GitHub. Needs the gh CLI.
# Downloads are not users: updates, repeat downloads and your own all count.
set -eu
repo=Karan1114Anand/resume-radar-app
rows=$(gh api --paginate "repos/$repo/releases" \
  --jq '.[] | .tag_name as $t | .assets[] | "\($t)\t\(.name)\t\(.download_count)"')
printf '%s\n' "$rows"
printf '%s\n' "$rows" | awk -F '\t' '{n += $3} END {print "Total downloads: " n+0}'
