#!/usr/bin/env bash
# The last night run of each job in this repo, for SKILL.md step 3's
# (Recommended) marks. One line per job of references/jobs.md, tab-separated:
#   id  last_pr  merged_on  days_since  commits_since
# "-" when the job never ran, "?" when a count can't be made.
# A job's run is its last merged PR labelled night:<id>. Older runs, from
# before the labels, are the last merged PR with no night: label whose title
# starts with "night:" and matches the job's keywords.
# Needs gh (signed in), jq and git. Run it from inside the repo; its GitHub
# remote must be named origin.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
jobs="$here/../references/jobs.md"

default="$(gh repo view --json defaultBranchRef -q .defaultBranchRef.name)"
git fetch --quiet origin "$default"

# Unlabelled night PRs, once, for the keyword fallback.
older="$(gh pr list --state merged --limit 300 --search 'night: in:title' \
  --json number,title,mergedAt,labels,mergeCommit)"

# "## <id>", then its "- keywords: `<regex>`" line.
awk '/^## /{id=$2} /^- keywords: `/{match($0, /`[^`]*`/); print id "\t" substr($0, RSTART+1, RLENGTH-2)}' "$jobs" |
while IFS=$'\t' read -r id keywords; do
  # gh lists by creation date, not merge date: sort by mergedAt below.
  labelled="$(gh pr list --state merged --limit 100 --label "night:$id" \
    --json number,mergedAt,mergeCommit)"
  hit="$(jq -r --argjson labelled "$labelled" --arg kw "$keywords" '
    ($labelled | sort_by(.mergedAt) | last)
    // (map(select(
          ([.labels[]?.name | select(startswith("night:"))] | length) == 0
          and (.title | test("^night:"; "i"))
          and (.title | test($kw; "i"))))
        | sort_by(.mergedAt) | last)
    // empty
    | [.number, (.mergedAt | sub("T.*"; "")),
       ((now - (.mergedAt | fromdateiso8601)) / 86400 | floor),
       (.mergeCommit.oid // "")]
    | @tsv' <<<"$older")"
  if [[ -z "$hit" ]]; then
    printf '%s\t-\t-\t-\t-\n' "$id"
    continue
  fi
  IFS=$'\t' read -r number merged days commit <<<"$hit"
  since='?'
  if [[ -n "$commit" ]]; then
    since="$(git rev-list --count "$commit..origin/$default" 2>/dev/null || echo '?')"
  fi
  printf '%s\t#%s\t%s\t%s\t%s\n' "$id" "$number" "$merged" "$days" "$since"
done
