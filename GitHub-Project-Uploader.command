#!/bin/bash
# GitHub Project Uploader for macOS
# Public, account-independent uploader. Compatible with macOS Bash 3.2.

set -u

SCRIPT_NAME="$(basename "$0")"
PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$PROJECT_DIR" || exit 1

CONFIG_FILE="$PROJECT_DIR/.github-uploader-config"
API="https://api.github.com"
TOKEN=""
GITHUB_USER=""
REPO=""
KEYCHAIN_SERVICE=""

say() { printf "\n%s\n" "$*"; }
die() { say "ERROR: $*"; exit 1; }
trim() { printf '%s' "$1" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//'; }

for cmd in git curl ruby unzip security; do
  command -v "$cmd" >/dev/null 2>&1 || die "Required command '$cmd' was not found. Install or enable it, then try again."
done

# Keep the uploader and its per-folder settings local, even if already tracked.
ensure_gitignore() {
  touch "$PROJECT_DIR/.gitignore"
  for pattern in "$SCRIPT_NAME" ".github-uploader-config"; do
    if ! grep -Fqx "$pattern" "$PROJECT_DIR/.gitignore"; then
      printf '\n# Local GitHub uploader files\n%s\n' "$pattern" >> "$PROJECT_DIR/.gitignore"
    fi
    git rm --cached --ignore-unmatch -- "$pattern" >/dev/null 2>&1 || true
  done
}

load_config() {
  if [ -f "$CONFIG_FILE" ]; then
    GITHUB_USER="$(sed -n 's/^username=//p' "$CONFIG_FILE" | head -n 1)"
    REPO="$(sed -n 's/^repository=//p' "$CONFIG_FILE" | head -n 1)"
  fi
}

save_config() {
  umask 077
  {
    printf 'username=%s\n' "$GITHUB_USER"
    printf 'repository=%s\n' "$REPO"
  } > "$CONFIG_FILE"
  chmod 600 "$CONFIG_FILE"
}

valid_username() {
  printf '%s' "$1" | grep -Eq '^[A-Za-z0-9-]{1,39}$'
}

valid_repo() {
  printf '%s' "$1" | grep -Eq '^[A-Za-z0-9._-]{1,100}$'
}

load_config

if [ -n "$GITHUB_USER" ]; then
  say "Using saved GitHub username: $GITHUB_USER"
  printf "Press Enter to keep it, or type a different username: "
  read -r answer
  if [ -n "$answer" ]; then GITHUB_USER="$(trim "$answer")"; fi
fi

while ! valid_username "$GITHUB_USER"; do
  printf "GitHub username: "
  read -r GITHUB_USER
  GITHUB_USER="$(trim "$GITHUB_USER")"
  valid_username "$GITHUB_USER" || say "That username format doesn't look valid. Try again."
done

# Separate Keychain item for each account (case-insensitive username key).
USER_KEY="$(printf '%s' "$GITHUB_USER" | tr '[:upper:]' '[:lower:]' | tr -c 'a-z0-9-' '-')"
KEYCHAIN_SERVICE="github-project-uploader-$USER_KEY"

if [ -n "$REPO" ]; then
  say "Saved repository for this folder: $GITHUB_USER/$REPO"
  printf "Press Enter to keep it, or type another repository name: "
  read -r answer
  if [ -n "$answer" ]; then REPO="$(trim "$answer")"; fi
fi

while ! valid_repo "$REPO"; do
  printf "Repository name (without owner/): "
  read -r REPO
  REPO="$(trim "$REPO")"
  valid_repo "$REPO" || say "That repository name is not valid. Try again."
done

# Save account and repository settings in this project folder.
save_config

TOKEN="$(security find-generic-password -a "$GITHUB_USER" -s "$KEYCHAIN_SERVICE" -w 2>/dev/null || true)"

api_call() {
  method="$1"
  endpoint="$2"
  data="${3:-}"
  if [ -n "$data" ]; then
    curl -sS -X "$method" \
      -H "Authorization: Bearer $TOKEN" \
      -H "Accept: application/vnd.github+json" \
      -H "X-GitHub-Api-Version: 2022-11-28" \
      -H "Content-Type: application/json" \
      --data "$data" "$API$endpoint"
  else
    curl -sS -X "$method" \
      -H "Authorization: Bearer $TOKEN" \
      -H "Accept: application/vnd.github+json" \
      -H "X-GitHub-Api-Version: 2022-11-28" "$API$endpoint"
  fi
}

check_token() {
  response="$(api_call GET "/user")"
  returned_user="$(printf '%s' "$response" | ruby -rjson -e 'begin; puts JSON.parse(STDIN.read)["login"]; rescue; puts ""; end' 2>/dev/null)"
  [ "$(printf '%s' "$returned_user" | tr '[:upper:]' '[:lower:]')" = "$(printf '%s' "$GITHUB_USER" | tr '[:upper:]' '[:lower:]')" ]
}

if [ -z "$TOKEN" ] || ! check_token; then
  say "A valid token for '$GITHUB_USER' was not found in your Mac Keychain."
  say "Create a token using the instructions in docs/TOKEN-SETUP.md."
  printf "Paste your GitHub token (input hidden): "
  stty -echo
  read -r TOKEN
  stty echo
  printf "\n"
  [ -n "$TOKEN" ] || die "No token entered."
  check_token || die "Token validation failed, or the token belongs to a different GitHub username."
  security add-generic-password -U -a "$GITHUB_USER" -s "$KEYCHAIN_SERVICE" -w "$TOKEN" || die "Could not save token in Keychain."
  say "Token validated and saved in macOS Keychain for $GITHUB_USER."
fi

# Check repository; create it if missing. Fine-grained tokens may need manual repo creation.
repo_response="$(api_call GET "/repos/$GITHUB_USER/$REPO")"
repo_status="$(printf '%s' "$repo_response" | ruby -rjson -e 'begin; obj=JSON.parse(STDIN.read); puts obj["full_name"] ? "200" : (obj["message"] == "Not Found" ? "404" : "other"); rescue; puts "other"; end' 2>/dev/null)"
if [ "$repo_status" = "404" ]; then
  say "Repository $GITHUB_USER/$REPO was not found. Let's create it."
  printf "Make it private? [Y/n]: "
  read -r private_answer
  private="true"
  case "$private_answer" in n|N|no|NO) private="false" ;; esac
  create_body="$(ruby -rjson -e 'puts JSON.generate({name: ARGV[0], private: ARGV[1] == "true", auto_init: true})' "$REPO" "$private")"
  create_response="$(api_call POST "/user/repos" "$create_body")"
  created="$(printf '%s' "$create_response" | ruby -rjson -e 'begin; puts JSON.parse(STDIN.read)["full_name"] || ""; rescue; puts ""; end' 2>/dev/null)"
  [ "$created" = "$GITHUB_USER/$REPO" ] || die "Could not create the repository. Check token permissions, or create the repository on GitHub first and run again."
elif [ "$repo_status" != "200" ]; then
  die "Could not verify repository. Check your username, repository name, network, and token permissions."
fi
save_config

ensure_gitignore

# Download artifacts from the latest successful Actions run, when available.
say "Checking for artifacts from the latest successful GitHub Actions run..."
runs="$(api_call GET "/repos/$GITHUB_USER/$REPO/actions/runs?status=success&per_page=1")"
run_id="$(printf '%s' "$runs" | ruby -rjson -e 'begin; puts JSON.parse(STDIN.read).fetch("workflow_runs", []).first.to_h["id"] || ""; rescue; puts ""; end' 2>/dev/null)"
if [ -n "$run_id" ]; then
  artifacts="$(api_call GET "/repos/$GITHUB_USER/$REPO/actions/runs/$run_id/artifacts?per_page=100")"
  artifact_lines="$(printf '%s' "$artifacts" | ruby -rjson -e 'begin; JSON.parse(STDIN.read).fetch("artifacts", []).each { |a| puts [a["id"], a["name"], a["expired"]].join("\t") }; rescue; end' 2>/dev/null)"
  if [ -n "$artifact_lines" ]; then
    mkdir -p "$PROJECT_DIR/artifacts"
    printf '%s\n' "$artifact_lines" | while IFS="$(printf '\t')" read -r artifact_id artifact_name expired; do
      [ "$expired" = "true" ] && continue
      safe_name="$(printf '%s' "$artifact_name" | tr '/:' '__')"
      mkdir -p "$PROJECT_DIR/artifacts/$safe_name"
      zip_path="$PROJECT_DIR/artifacts/$safe_name/artifact.zip"
      curl -fLsS -L -H "Authorization: Bearer $TOKEN" \
        -H "Accept: application/vnd.github+json" \
        "$API/repos/$GITHUB_USER/$REPO/actions/artifacts/$artifact_id/zip" -o "$zip_path" || continue
      unzip -oq "$zip_path" -d "$PROJECT_DIR/artifacts/$safe_name" || true
      rm -f "$zip_path"
      say "Downloaded artifact: $artifact_name"
    done
  else
    say "No artifacts were attached to the latest successful run."
  fi
else
  say "No successful workflow run was found (or Actions access is unavailable). Continuing with upload."
fi

# Git setup and upload.
if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  git init || die "Could not initialize Git."
fi

git config user.name >/dev/null 2>&1 || git config user.name "$GITHUB_USER"
if ! git config user.email >/dev/null 2>&1; then
  printf "Git commit email (used in commit history): "
  read -r git_email
  [ -n "$git_email" ] || die "A Git email is required for commits."
  git config user.email "$git_email"
fi

remote_url="https://github.com/$GITHUB_USER/$REPO.git"
if git remote get-url origin >/dev/null 2>&1; then
  git remote set-url origin "$remote_url"
else
  git remote add origin "$remote_url"
fi

git add -A
if ! git diff --cached --quiet; then
  printf "Commit message [Update project]: "
  read -r commit_message
  [ -n "$commit_message" ] || commit_message="Update project"
  git commit -m "$commit_message" || die "Commit failed."
else
  say "No file changes to commit."
fi

git branch -M main
# Use a temporary askpass helper; token is never written to the remote URL or repository.
askpass="$(mktemp "${TMPDIR:-/tmp}/gh-uploader-askpass.XXXXXX")" || die "Could not create temporary credential helper."
cat > "$askpass" <<'ASKPASS'
#!/bin/sh
case "$1" in
  *Username*) echo "x-access-token" ;;
  *Password*) printf '%s' "$GITHUB_UPLOAD_TOKEN" ;;
  *) echo "" ;;
esac
ASKPASS
chmod 700 "$askpass"
export GITHUB_UPLOAD_TOKEN="$TOKEN"
export GIT_ASKPASS="$askpass"
export GIT_TERMINAL_PROMPT=0

git push -u origin main
push_status=$?
if [ "$push_status" -ne 0 ]; then
  say "Push failed. If the remote repository already has unrelated commits, you may need to pull/merge them first."
  rm -f "$askpass"
  unset GITHUB_UPLOAD_TOKEN GIT_ASKPASS GIT_TERMINAL_PROMPT
  exit 1
fi

rm -f "$askpass"
unset GITHUB_UPLOAD_TOKEN GIT_ASKPASS GIT_TERMINAL_PROMPT
say "Upload complete: https://github.com/$GITHUB_USER/$REPO"
say "Local account/repository settings: $CONFIG_FILE (excluded from Git)"
say "Token stored in macOS Keychain service: $KEYCHAIN_SERVICE"
