# GitHub Project Uploader

A small, double-clickable macOS `.command` script for uploading a project folder to GitHub. It is designed for multiple users and multiple project folders.

## Features

- Prompts for a GitHub username and repository name on first run.
- Saves the username and repository name in `.github-uploader-config` inside the project folder.
- Stores each account's token in a separate macOS Keychain item, keyed by GitHub username.
- Can create a repository (classic personal access token recommended for this) or use an existing repository.
- Downloads ZIP artifacts from the latest successful GitHub Actions run into `artifacts/<artifact-name>/`.
- Automatically adds the uploader script and local config file to `.gitignore`, and untracks them if they were previously committed.
- Uses a temporary Git askpass helper; it does not put the token in the Git remote URL or commit it to the repository.

## Requirements

- macOS with Git, `curl`, Ruby, `unzip`, and the `security` command available.
- A GitHub account and a personal access token.
- An existing GitHub repository, or a token that can create one.

## Quick start

1. Download `GitHub-Project-Uploader.command` into the project folder you want to upload.
2. If macOS blocks it, open Terminal and run `chmod +x "/path/to/GitHub-Project-Uploader.command"`.
3. Double-click the `.command` file.
4. Enter your GitHub username and repository name when prompted.
5. Follow the token prompt and paste a token. The input is hidden and the token is saved in macOS Keychain.
6. Enter a commit message and let the script push the project.

See [Token setup](docs/TOKEN-SETUP.md) for the required GitHub token permissions and [Usage](docs/USAGE.md) for details.

## Per-folder and per-account behavior

Each project folder has its own `.github-uploader-config`, so different folders can point to different repositories and usernames. The token is not stored in that file. Instead, Keychain items are named `github-project-uploader-<username>` and use the username as the account field. Different GitHub usernames therefore use separate Keychain entries.

## Important notes

- The script uploads the contents of the folder where the script is located. Keep it in the project root.
- The script downloads artifacts from the latest successful workflow run only. It does not start a workflow.
- Downloaded artifacts are placed in `artifacts/`. Add that directory to `.gitignore` if you do not want to commit build outputs.
- GitHub Actions artifact access for private repositories requires appropriate token access.
- A fine-grained token may not be able to create a repository through the user-repository creation API. If creation fails, create the repository on GitHub first, then run the script again.
- This project is provided as-is. Review scripts before running them, especially when using them with important repositories.

## Public repository contents

- `GitHub-Project-Uploader.command` — the executable uploader.
- `docs/TOKEN-SETUP.md` — GitHub token creation instructions.
- `docs/USAGE.md` — usage, configuration, and troubleshooting.
- `LICENSE` — MIT license.
