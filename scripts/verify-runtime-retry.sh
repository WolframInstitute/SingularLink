#!/usr/bin/env bash
# Only reuse artifacts from this branch when their build inputs still match.
set -euo pipefail
unix_run=$1
windows_run=$2
[[ $GITHUB_REF == refs/heads/* && $GITHUB_REF != refs/heads/main ]]

failed_revision() {
    [[ $1 =~ ^[0-9]+$ ]] || return 1
    gh api "repos/$GITHUB_REPOSITORY/actions/runs/$1" |
        jq -er --arg repo "$GITHUB_REPOSITORY" --arg branch "$GITHUB_REF_NAME" '
            select(.head_repository.full_name == $repo and .head_branch == $branch and
                .path == ".github/workflows/ci.yml" and .conclusion == "failure") | .head_sha'
}

verify_fetch_recipe() {
    git merge-base --is-ancestor "$1" HEAD
    # Staging maps the raw archive into the installed paclet. The source
    # compiler uses the fetch command, whose inputs must still be identical.
    local omit_staging='/^def member(/,/^if __name__ == /d'
    diff <(git show "$1:scripts/runtime.py" | sed "$omit_staging") <(sed "$omit_staging" scripts/runtime.py)
}

unix_revision=$(failed_revision "$unix_run")
verify_fetch_recipe "$unix_revision"
git diff --exit-code "$unix_revision" HEAD -- scripts/runtime-sources.txt scripts/singular-data-path.patch \
  scripts/COPYING.RUNTIME scripts/test-native.py SingularLink/Resources/bridge.sing
# Compare the exact recipe outside the Windows compiler and DLL packaging blocks.
unix_recipe() {
  awk '/^    Windows-\*\)/ { arm = 1 }
       /^if \[\[ \$system == Windows-\* \]\]; then$/ { dlls = 1 }
       !arm && !dlls { print }
       /;;$/ { arm = 0 }
       /^fi$/ { dlls = 0 }'
}
diff <(git show "$unix_revision:scripts/build-runtime.sh" | unix_recipe) <(unix_recipe < scripts/build-runtime.sh)
expected=$(python3 scripts/runtime.py systems | tr ' ' '\n' | grep -v '^Windows-' | sort)
passed=$(gh api --paginate "repos/$GITHUB_REPOSITORY/actions/runs/$unix_run/jobs" \
  --jq '.jobs[] | select(.conclusion == "success") | .name | select(startswith("runtimes / Linux-") or startswith("runtimes / MacOSX-")) | ltrimstr("runtimes / ")' | sort)
[[ $passed == "$expected" ]]

if [[ -n $windows_run ]]; then
    windows_revision=$(failed_revision "$windows_run")
    verify_fetch_recipe "$windows_revision"
    git diff --exit-code "$windows_revision" HEAD -- scripts/build-runtime.sh \
        scripts/runtime-sources.txt scripts/cygwin-runtime.txt scripts/COPYING.RUNTIME 'scripts/*.patch'
fi
