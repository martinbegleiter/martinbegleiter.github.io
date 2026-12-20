#!/usr/bin/env bash
set -euo pipefail

# --- Configuration ---
REMOTE_NAME="publish-repo"          # Name of your already-configured remote for Repo B
TARGET_BRANCH="master"         # Branch to force-push to in Repo B
ORPHAN_BRANCH="publish-clean"
COMMIT_MSG="Release snapshot ($(date '+%Y-%m-%d %H:%M'))"
# ---------------------

# 1. Remember the branch you are currently on in Repo A
ORIGINAL_BRANCH="$(git symbolic-ref --short HEAD)"

# 2. Abort if there are uncommitted changes in Repo A
if ! git diff-index --quiet HEAD --; then
  echo "Error: You have uncommitted changes. Please commit or stash them first."
  exit 1
fi

# 3. Verify that the remote exists
if ! git remote get-url "$REMOTE_NAME" >/dev/null 2>&1; then
  echo "Error: Remote '$REMOTE_NAME' does not exist."
  exit 1
fi

# 4. Always return to the original branch and delete the orphan branch on exit
cleanup() {
  echo "Cleaning up..."
  git checkout -q "$ORIGINAL_BRANCH" 2>/dev/null || true
  git branch -D "$ORPHAN_BRANCH" 2>/dev/null || true
}
trap cleanup EXIT

# 5. Create the orphan branch (with no commit history)
echo "Creating orphan branch '$ORPHAN_BRANCH'..."
git checkout --orphan "$ORPHAN_BRANCH"

# 6. Remove the script file itself from the orphan branch
git rm --cached --ignore-unmatch -- sync-to-publish-repo.sh

# 7. Stage all files and create the single root commit
git add -A
git commit -m "$COMMIT_MSG"

# 8. Force-push to Repo B
echo "Force-pushing to '$REMOTE_NAME/$TARGET_BRANCH'..."
git push "$REMOTE_NAME" "$ORPHAN_BRANCH:$TARGET_BRANCH" --force

echo "Done! Repo B updated with a single clean commit."