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
git diff --exit-code "$unix_revision" HEAD -- scripts/runtime-sources.txt scripts/singular-data-path.patch scripts/singular-library-modules.patch \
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
    status=$(gh api --paginate "repos/$GITHUB_REPOSITORY/actions/runs/$windows_run/jobs" \
        --jq '.jobs[] | select(.name == "runtimes / Windows-x86-64") | .conclusion')
    case "$status" in
        failure) echo 'windows_archive=windows-build-diagnostics' >> "$GITHUB_OUTPUT" ;;
        success)
            echo 'windows_archive=runtime-Windows-x86-64' >> "$GITHUB_OUTPUT"
            # Reuse the passing job only when the staged files and the test match.
            smoke='/^      - name: Run a calculation with the relocated interpreter/,/^      - /p'
            if git diff --quiet "$windows_revision" HEAD -- scripts/runtime.py scripts/test-native.py SingularLink/Resources/bridge.sing &&
                diff -q <(git show "$windows_revision:.github/workflows/runtime.yml" | sed -n "$smoke") \
                    <(sed -n "$smoke" .github/workflows/runtime.yml) > /dev/null; then
                echo "verified_windows_run=$windows_run" >> "$GITHUB_OUTPUT"
            fi ;;
        *) echo "Run $windows_run has no completed Windows build to restore." >&2; exit 1 ;;
    esac
fi
