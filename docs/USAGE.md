# Usage and troubleshooting

## First run

Keep `GitHub-Project-Uploader.command` in the root of the project folder you want to upload. Double-click it and follow the prompts:

1. GitHub username.
2. Repository name (without `owner/`).
3. Personal access token, if no valid token is already stored for that username.
4. Whether a newly created repository should be private or public.
5. Git commit email, if Git has not already been configured.
6. Commit message.

The username and repository are stored in `.github-uploader-config` in that project folder. The token is stored in macOS Keychain, not in the project folder.

## Multiple projects and accounts

Each project folder has its own `.github-uploader-config`. You can therefore keep a separate copy of the uploader in several project folders, each linked to a different GitHub repository.

The Keychain service name is derived from the GitHub username. For example, accounts `alice` and `bob` get different Keychain entries. Reusing the same account across several projects reuses that account's token, which is intentional.

To switch the saved username or repository for a folder, run the script and type a different value when it offers the saved value. To reset that folder's saved settings, delete `.github-uploader-config`; the next run will ask again.

To replace a saved token, open **Keychain Access**, search for `github-project-uploader-<username>`, and delete that item's entry. The next run will prompt for a new token.

## `.gitignore` behavior

The script automatically adds its own filename and `.github-uploader-config` to the project's `.gitignore`. If either was previously tracked, it runs `git rm --cached` so Git stops tracking it while leaving the local file intact.

If you rename the uploader, its current filename is added the next time it runs. Old filenames already listed in `.gitignore` are harmless.

## Artifacts

The uploader checks the latest successful Actions workflow run and downloads non-expired artifacts into:

`artifacts/<artifact-name>/`

It does not trigger a new build. It downloads only artifacts attached to the latest successful run.

If you do not want build artifacts committed, add this line to your project's `.gitignore`:

```gitignore
artifacts/
```

## Troubleshooting

### Token validation fails

- Confirm the username is spelled correctly.
- Confirm the token belongs to that GitHub account and has not expired or been revoked.
- For a fine-grained token, confirm the repository is selected and the permissions include `Contents: Read and write` and `Actions: Read-only`.
- For a classic token accessing private repositories, select `repo`.

### Repository creation fails

Create the repository manually on GitHub, then rerun the uploader. A fine-grained token needs **Repository creation: Read and write** to create a new repository through the API. If that permission is unavailable under your account or organization policy, create the repository manually. A classic token with `repo` can also create repositories, subject to account or organization policies.

### Push is rejected

If the remote repository already contains commits that are not in your local folder (for example, you initialized it with a README on GitHub), Git may reject the first push. The script deliberately does not force-push. Resolve this by cloning the repository and copying your project files into it, or by pulling and merging the remote history before running the uploader.

### Actions artifacts are not downloaded

- Confirm a successful workflow run exists.
- Confirm the workflow uploaded artifacts using an upload-artifact action.
- Confirm the token has Actions read access (fine-grained) or repository access (classic).
- Artifacts expire according to the repository's Actions retention settings.

### macOS says the script cannot be opened

In Terminal, run:

```bash
chmod +x "/full/path/to/GitHub-Project-Uploader.command"
```

Then double-click it again, or right-click and choose Open if macOS displays a security warning.
