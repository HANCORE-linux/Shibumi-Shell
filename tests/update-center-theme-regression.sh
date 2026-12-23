#!/usr/bin/env bash

set -euo pipefail

repo_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
status_script="$repo_root/hancore.shibumi.update-center/scripts/theme-status"
apply_script="$repo_root/hancore.shibumi.update-center/scripts/theme-apply"
review_script="$repo_root/hancore.shibumi.update-center/scripts/theme-review"

fail() {
  printf 'update center theme regression failed: %s\n' "$*" >&2
  exit 1
}

pass() {
  printf 'ok: %s\n' "$*"
}

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
helper_bin="$work/bin"
mkdir -p "$helper_bin"
cat >"$helper_bin/omarchy-cmd-present" <<'SH'
#!/usr/bin/env bash
command -v "$1" >/dev/null 2>&1
SH
chmod +x "$helper_bin/omarchy-cmd-present"

git_quiet() {
  git "$@" >/dev/null 2>&1
}

create_theme() {
  local fixture=$1
  local name=${2:-demo}
  local remote="$fixture/remote.git"
  local seed="$fixture/seed"
  local themes="$fixture/home/.config/omarchy/themes"

  mkdir -p "$themes" "$fixture/home/.local/state/omarchy/current" "$fixture/home/.cache/omarchy"
  git_quiet init --bare "$remote"
  git --git-dir="$remote" symbolic-ref HEAD refs/heads/main
  git_quiet init -b main "$seed"
  git -C "$seed" config user.email test@example.com
  git -C "$seed" config user.name Test
  printf 'initial\n' >"$seed/colors.toml"
  git_quiet -C "$seed" add colors.toml
  git_quiet -C "$seed" commit -m initial
  git_quiet -C "$seed" remote add origin "$remote"
  git_quiet -C "$seed" push -u origin main
  git_quiet clone "$remote" "$themes/$name"
  git -C "$themes/$name" config user.email test@example.com
  git -C "$themes/$name" config user.name Test
  printf '%s\n' "$name" >"$fixture/home/.local/state/omarchy/current/theme.name"
}

commit_remote() {
  local fixture=$1
  local path=$2
  local content=$3

  mkdir -p "$(dirname "$fixture/seed/$path")"
  printf '%s\n' "$content" >"$fixture/seed/$path"
  git_quiet -C "$fixture/seed" add -A
  git_quiet -C "$fixture/seed" commit -m "$content"
  git_quiet -C "$fixture/seed" push origin main
  git -C "$fixture/seed" rev-parse HEAD
}

run_check() {
  local fixture=$1

  HOME="$fixture/home" \
    PATH="$helper_bin:$PATH" \
    OMARCHY_THEME_UPDATE_DIR="$fixture/home/.config/omarchy/themes" \
    OMARCHY_THEME_UPDATE_STATE="$fixture/state.json" \
    OMARCHY_THEME_UPDATE_LOCK="$fixture/update.lock" \
    OMARCHY_THEME_CURRENT_FILE="$fixture/home/.local/state/omarchy/current/theme.name" \
    OMARCHY_THEME_NETWORK_TIMEOUT=3 \
    OMARCHY_THEME_FETCH_TIMEOUT=5 \
    OMARCHY_THEME_CHECK_BUDGET=20 \
    "$status_script"
}

run_apply() {
  local fixture=$1
  shift

  HOME="$fixture/home" \
    PATH="$helper_bin:$PATH" \
    OMARCHY_THEME_UPDATE_DIR="$fixture/home/.config/omarchy/themes" \
    OMARCHY_THEME_UPDATE_STATE="$fixture/state.json" \
    OMARCHY_THEME_UPDATE_LOCK="$fixture/update.lock" \
    OMARCHY_THEME_CURRENT_FILE="$fixture/home/.local/state/omarchy/current/theme.name" \
    OMARCHY_THEME_NETWORK_TIMEOUT=3 \
    OMARCHY_THEME_FETCH_TIMEOUT=5 \
    OMARCHY_THEME_CHECK_BUDGET=20 \
    "$apply_script" "$@"
}

run_review() {
  local fixture=$1
  shift

  HOME="$fixture/home" \
    PATH="$helper_bin:$PATH" \
    OMARCHY_THEME_UPDATE_DIR="$fixture/home/.config/omarchy/themes" \
    OMARCHY_THEME_UPDATE_STATE="$fixture/state.json" \
    "$review_script" "$@"
}

fixture="$work/linked"
create_theme "$fixture"
themes="$fixture/home/.config/omarchy/themes"
linked="$fixture/home/custom theme"
mv "$themes/demo" "$linked"
ln -s "$linked" "$themes/demo"
ln -s "$fixture/missing" "$themes/broken"
ln -s "$fixture/home/.cache" "$themes/plain"
for change in one two three; do
  target=$(commit_remote "$fixture" colors.toml "$change")
done
snapshot() {
  find "$linked" -printf '%p %s %T@ %m\n' | sort
  find "$linked" -type f -exec sha256sum {} + | sort
}
snapshot >"$fixture/before"
run_check "$fixture" >"$fixture/check.json"
jq -e --arg path "$linked" '
  .schemaVersion == 1 and .themes == [] and .total == 0 and .actionable == 0 and
  .outdated == 0 and .blocked == 0 and .review == 0 and (.degraded | not) and
  (.linkedThemes | length) == 1 and (.linkedThemes[0] |
    .linked and .current and .path == $path and .name == "demo" and .behind == 3)
' "$fixture/check.json" >/dev/null
if run_review "$fixture" demo "$target" >/dev/null 2>&1 ||
    run_apply "$fixture" demo "$target" >/dev/null 2>&1; then
  fail "linked theme accepted for review or update"
fi
snapshot >"$fixture/after"
cmp "$fixture/before" "$fixture/after" || fail "linked checkout changed"
pass "linked Git theme reports exact distance without writes or actions"
mv "$linked" "$fixture/full"
git_quiet clone --depth=1 "file://$fixture/remote.git" "$linked"
commit_remote "$fixture" colors.toml fourth >/dev/null
snapshot >"$fixture/before"
run_check "$fixture" | jq -e '.linkedThemes[0] | .state == "update" and .behind == 1' >/dev/null || fail "shallow linked distance"
cmp "$fixture/before" <(snapshot) || fail "shallow linked checkout changed"
pass "linked shallow clone reports one commit behind without writes"

fixture="$work/review"
create_theme "$fixture"
target=$(commit_remote "$fixture" colors.toml reviewed-theme-change)
run_check "$fixture" >/dev/null
run_review "$fixture" demo "$target" >"$fixture/review.out"
grep -Fq 'Theme changes: demo' "$fixture/review.out" \
  || fail "theme review does not identify the selected theme"
grep -Fq 'reviewed-theme-change' "$fixture/review.out" \
  || fail "theme review does not show the pinned commit"
grep -Fq 'colors.toml' "$fixture/review.out" \
  || fail "theme review does not show the pinned file summary"
pass "theme review shows only the checked target"

replacement=0
[[ ${target: -1} == 0 ]] && replacement=1
manipulated_target="${target%?}${replacement}"
if run_review "$fixture" demo "$manipulated_target" \
    >"$fixture/review-mismatch.out" 2>"$fixture/review-mismatch.err"; then
  fail "theme review accepts a target that differs from the checked state"
fi
grep -Fq 'Reviewed target changed' "$fixture/review-mismatch.err" \
  || fail "theme review does not explain target drift"
if run_review "$fixture" '../demo' "$target" \
    >"$fixture/review-name.out" 2>"$fixture/review-name.err"; then
  fail "theme review accepts an unsafe theme name"
fi
if run_review "$fixture" demo invalid \
    >"$fixture/review-commit.out" 2>"$fixture/review-commit.err"; then
  fail "theme review accepts an invalid commit"
fi
pass "theme review fails closed for drift and malformed arguments"

fixture="$work/pinned"
create_theme "$fixture"
target_a=$(commit_remote "$fixture" colors.toml target-a)
run_check "$fixture" >"$fixture/check.json"
jq -e --arg target "$target_a" '
  .outdated == 1 and .actionable == 1 and .blocked == 0 and .review == 0 and
  .themes[0].state == "update" and .themes[0].current == true and
  .themes[0].targetCommit == $target
' "$fixture/check.json" >/dev/null
target_b=$(commit_remote "$fixture" colors.toml target-b)
run_apply "$fixture" demo "$target_a" >"$fixture/apply.out"
[[ $(git -C "$fixture/home/.config/omarchy/themes/demo" rev-parse HEAD) == "$target_a" ]] || fail "theme apply installs the reviewed commit"
[[ $(git -C "$fixture/home/.config/omarchy/themes/demo" rev-parse HEAD) != "$target_b" ]] || fail "theme apply ignores a newer moving remote target"
pass "theme apply remains pinned when the remote advances"

fixture="$work/remote-rewrite"
create_theme "$fixture"
target=$(commit_remote "$fixture" colors.toml reviewed)
run_check "$fixture" >/dev/null
base=$(git -C "$fixture/home/.config/omarchy/themes/demo" rev-parse HEAD)
git_quiet -C "$fixture/seed" checkout --orphan rewritten
git_quiet -C "$fixture/seed" rm -rf .
printf 'rewritten\n' >"$fixture/seed/colors.toml"
git_quiet -C "$fixture/seed" add colors.toml
git_quiet -C "$fixture/seed" commit -m rewritten
git_quiet -C "$fixture/seed" push --force origin HEAD:main
if run_apply "$fixture" demo "$target" >"$fixture/apply.out" 2>"$fixture/apply.err"; then
  fail "theme apply accepts a reviewed target after the upstream branch was rewritten"
fi
[[ $(git -C "$fixture/home/.config/omarchy/themes/demo" rev-parse HEAD) == "$base" ]] || fail "remote rewrite leaves the theme unchanged"
pass "theme apply rejects a reviewed target removed from its upstream"

fixture="$work/target-mismatch"
create_theme "$fixture"
target=$(commit_remote "$fixture" colors.toml reviewed)
run_check "$fixture" >/dev/null
base=$(git -C "$fixture/home/.config/omarchy/themes/demo" rev-parse HEAD)
replacement=0
[[ ${target: -1} == 0 ]] && replacement=1
manipulated_target="${target%?}${replacement}"
if run_apply "$fixture" demo "$manipulated_target" >"$fixture/apply.out" 2>"$fixture/apply.err"; then
  fail "theme apply rejects a target that differs from the review"
fi
[[ $(git -C "$fixture/home/.config/omarchy/themes/demo" rev-parse HEAD) == "$base" ]] || fail "target mismatch leaves the theme unchanged"
pass "theme apply rejects manipulated target commits before mutation"

fixture="$work/tracked-edits"
create_theme "$fixture"
commit_remote "$fixture" colors.toml remote >/dev/null
printf 'local\n' >"$fixture/home/.config/omarchy/themes/demo/colors.toml"
run_check "$fixture" >"$fixture/check.json"
jq -e '.themes[0].state == "local-edits" and .themes[0].reason == "tracked-edits" and .blocked == 1 and .review == 1' "$fixture/check.json" >/dev/null
pass "theme check blocks tracked local edits"

fixture="$work/prefix-collision"
create_theme "$fixture"
printf 'local file\n' >"$fixture/home/.config/omarchy/themes/demo/assets"
commit_remote "$fixture" assets/icon.svg remote-icon >/dev/null
run_check "$fixture" >"$fixture/check.json"
jq -e '.themes[0].state == "local-edits" and .themes[0].reason == "untracked-conflict"' "$fixture/check.json" >/dev/null
pass "theme check catches untracked file-to-directory prefix collisions"

fixture="$work/reverse-prefix-collision"
create_theme "$fixture"
mkdir -p "$fixture/home/.config/omarchy/themes/demo/assets"
printf 'local file\n' >"$fixture/home/.config/omarchy/themes/demo/assets/icon.svg"
commit_remote "$fixture" assets remote-file >/dev/null
run_check "$fixture" >"$fixture/check.json"
jq -e '.themes[0].state == "local-edits" and .themes[0].reason == "untracked-conflict"' "$fixture/check.json" >/dev/null
pass "theme check catches untracked directory-to-file prefix collisions"

fixture="$work/collision-after-check"
create_theme "$fixture"
target=$(commit_remote "$fixture" assets/icon.svg remote-icon)
run_check "$fixture" >/dev/null
base=$(git -C "$fixture/home/.config/omarchy/themes/demo" rev-parse HEAD)
printf 'local file\n' >"$fixture/home/.config/omarchy/themes/demo/assets"
if run_apply "$fixture" demo "$target" >"$fixture/apply.out" 2>"$fixture/apply.err"; then
  fail "theme apply accepts an untracked collision introduced after the check"
fi
[[ $(git -C "$fixture/home/.config/omarchy/themes/demo" rev-parse HEAD) == "$base" ]] || fail "late untracked collision leaves the theme unchanged"
[[ $(<"$fixture/home/.config/omarchy/themes/demo/assets") == "local file" ]] || fail "late untracked collision preserves local content"
pass "theme apply rechecks untracked collisions immediately before mutation"

fixture="$work/tracked-edit-after-check"
create_theme "$fixture"
target=$(commit_remote "$fixture" colors.toml remote)
run_check "$fixture" >/dev/null
base=$(git -C "$fixture/home/.config/omarchy/themes/demo" rev-parse HEAD)
printf 'late local edit\n' >"$fixture/home/.config/omarchy/themes/demo/colors.toml"
if run_apply "$fixture" demo "$target" >"$fixture/apply.out" 2>"$fixture/apply.err"; then
  fail "theme apply accepts tracked edits introduced after the check"
fi
[[ $(git -C "$fixture/home/.config/omarchy/themes/demo" rev-parse HEAD) == "$base" ]] || fail "late tracked edit leaves the theme unchanged"
[[ $(<"$fixture/home/.config/omarchy/themes/demo/colors.toml") == "late local edit" ]] || fail "late tracked edit preserves local content"
pass "theme apply rechecks tracked edits immediately before mutation"

fixture="$work/unreachable"
create_theme "$fixture"
git -C "$fixture/home/.config/omarchy/themes/demo" remote set-url origin "$fixture/missing.git"
run_check "$fixture" >"$fixture/check.json"
jq -e '.themes[0].state == "unreachable" and .themes[0].reason == "remote-unreachable" and .actionable == 0' "$fixture/check.json" >/dev/null
pass "theme check reports an unreachable remote without actionable state"
printf '%s\n' '#!/bin/sh' 'echo $$ >"$HOME/ssh.pid"' 'exec sleep 30' >"$helper_bin/ssh"
chmod +x "$helper_bin/ssh"
git -C "$fixture/home/.config/omarchy/themes/demo" remote set-url origin ssh://example.invalid/theme
run_check "$fixture" >/dev/null
read -r pid <"$fixture/home/ssh.pid"
if kill "$pid" 2>/dev/null; then fail "ssh survived the theme check timeout"; fi
pass "theme check timeout leaves no ssh process"

fixture="$work/provenance"
create_theme "$fixture"
target=$(commit_remote "$fixture" colors.toml remote >/dev/null && git -C "$fixture/seed" rev-parse HEAD)
run_check "$fixture" >/dev/null
other_remote="$fixture/other.git"
git_quiet init --bare "$other_remote"
git -C "$fixture/home/.config/omarchy/themes/demo" remote set-url origin "$other_remote"
if run_apply "$fixture" demo "$target" >"$fixture/apply.out" 2>"$fixture/apply.err"; then
  fail "theme apply rejects changed remote provenance"
fi
grep -q 'remote URL changed' "$fixture/apply.err" || fail "theme apply explains changed remote provenance"
pass "theme apply rejects changed remote provenance before fetch"

fixture="$work/executable-config"
create_theme "$fixture"
target=$(commit_remote "$fixture" colors.toml remote)
run_check "$fixture" >/dev/null
marker="$fixture/filter-ran"
git -C "$fixture/home/.config/omarchy/themes/demo" config filter.evil.clean "touch $marker"
if run_apply "$fixture" demo "$target" >"$fixture/apply.out" 2>"$fixture/apply.err"; then
  fail "theme apply rejects executable repository Git filters"
fi
[[ ! -e $marker ]] || fail "theme apply executed repository Git filter configuration"
run_check "$fixture" >"$fixture/check.json"
jq -e '.themes[0].state == "invalid" and .themes[0].reason == "executable-git-filter"' "$fixture/check.json" >/dev/null
[[ ! -e $marker ]] || fail "theme check executed repository Git filter configuration"
pass "theme check and apply reject executable repository Git filters"

fixture="$work/cli-compat"
create_theme "$fixture"
target=$(commit_remote "$fixture" colors.toml current)
run_apply "$fixture" >/dev/null
[[ $(git -C "$fixture/home/.config/omarchy/themes/demo" rev-parse HEAD) == "$target" ]] || fail "no-argument theme update applies a freshly reviewed target"
pass "no-argument theme update preserves the existing update-all command flow"

permissions=$(stat -c '%a' "$fixture/state.json")
(( 10#$permissions <= 600 )) || fail "theme update state permissions are private"
pass "theme update state is written atomically with private permissions"

state_hash=$(sha256sum "$fixture/state.json" | awk '{print $1}')
exec 8>"$fixture/update.lock"
flock -n 8 || fail "test acquires the shared theme update lock"
if run_check "$fixture" >"$fixture/locked-check.out" 2>"$fixture/locked-check.err"; then
  fail "theme check runs while the shared update lock is held"
fi
if run_apply "$fixture" demo "$target" >"$fixture/locked-apply.out" 2>"$fixture/locked-apply.err"; then
  fail "theme apply runs while the shared update lock is held"
fi
[[ $(sha256sum "$fixture/state.json" | awk '{print $1}') == "$state_hash" ]] || fail "locked theme check leaves state unchanged"
[[ $(git -C "$fixture/home/.config/omarchy/themes/demo" rev-parse HEAD) == "$target" ]] || fail "locked theme apply leaves the repository unchanged"
flock -u 8
exec 8>&-
pass "theme check and apply share a non-overlapping state lock"
