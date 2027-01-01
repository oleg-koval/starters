#!/usr/bin/env bash
# Lists repositories created after the starter-first rule without a *-starter template.
set -euo pipefail

GH_USER="${GH_USER:-oleg-koval}"
SINCE="${SINCE:-2027-01-02T00:00:00Z}"

repos=$(gh api graphql --paginate --slurp -f login="$GH_USER" -f query='
query($login: String!, $endCursor: String) {
  user(login: $login) {
    repositories(first: 100, after: $endCursor, ownerAffiliations: OWNER, isFork: false) {
      pageInfo { hasNextPage endCursor }
      nodes { nameWithOwner createdAt templateRepository { nameWithOwner } }
    }
  }
}')

missing=$(jq -r --arg since "$SINCE" --arg prefix "$GH_USER/" '
  .[].data.user.repositories.nodes[]
  | select(.createdAt >= $since)
  | (.templateRepository.nameWithOwner // "none") as $template
  | select(($template | startswith($prefix) and endswith("-starter")) | not)
  | "\(.nameWithOwner) created \(.createdAt) from \($template)"' <<<"$repos")

if [[ -n "$missing" ]]; then
  echo "error: created without an $GH_USER/*-starter template (RULES.md section 7):" >&2
  echo "$missing" >&2
  exit 1
fi
echo "every repository created since $SINCE started from a starter"
