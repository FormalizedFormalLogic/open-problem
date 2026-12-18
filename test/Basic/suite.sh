#!/usr/bin/env bash
# The executable runs against a fixture library, and its list matches expected.json.
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
source ../lib.sh

unset GITHUB_SHA
lake build --wfail || exit 1
lake exe open_problems --version >/dev/null || exit 1   # build it outside a checked run

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
head=$(git rev-parse HEAD)

# normalize <list>: the list without what depends on the commit.
normalize() {
  jq --arg head "$head" \
    'del(.revision, .updated) | .problems[].url |= sub($head; "REVISION")' "$1"
}

echo "# the list holds the open problems of the root, not those of its imports"
run 0 TestLib --repository me/my-lib --output "$tmp/new/list.json"
has "wrote 2 open problem(s) to $tmp/new/list.json"
normalize "$tmp/new/list.json" > "$tmp/list.json"
jsonEq expected.json "$tmp/list.json"
if [ "$(jq -r .revision "$tmp/new/list.json")" = "$head" ]; then
  note ok "the revision is the commit checked out"
else
  note no "the revision is not the commit checked out"
fi

echo "# several roots"
run 0 TestLib TestDep --repository me/my-lib --output "$tmp/both.json"
has "wrote 3 open problem(s)"

echo "# no open problem"
run 1 TestEmpty --repository me/my-lib --output "$tmp/empty.json"
has "no open problem found"
run 0 TestEmpty --repository me/my-lib --output "$tmp/empty.json" --allow-empty
has "wrote 0 open problem(s)"

echo "# the docstring is mandatory"
if out=$(lake env lean NoDocString.lean 2>&1); then
  note no "an open problem without a docstring is accepted"
else
  note ok "an open problem without a docstring is rejected"
fi
has "an open problem needs a docstring"

echo "# usage"
run 2 --repository me/my-lib          # no root module
run 2 TestLib                         # no repository
run 2 TestLib --nope                  # unknown flag
run 1 TestLib --repository me/my-lib --revision nope --output "$tmp/nope.json"
run 0 --help
has "USAGE" "--repository"

summary
