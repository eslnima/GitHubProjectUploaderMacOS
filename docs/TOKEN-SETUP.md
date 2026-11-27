# Creating a GitHub personal access token

The uploader never asks for your GitHub password. It uses a personal access token (PAT), validates that the token belongs to the username you entered, and saves it in macOS Keychain.

## Option A — Fine-grained token (recommended for an existing repository)

1. Sign in to GitHub.
2. Open **Settings** → **Developer settings** → **Personal access tokens** → **Fine-grained tokens**.
3. Choose **Generate new token**.
4. Give it a descriptive name, such as `Project Uploader on Mac`.
5. Set an expiration date. Prefer a limited lifetime and rotate the token when it expires.
6. Under **Resource owner**, select the account that owns the repository.
7. Under **Repository access**, select **Only select repositories** and choose the target repository.
8. Under **Repository permissions**, set:
   - **Contents: Read and write** — required to push project files.
   - **Actions: Read-only** — required to list and download Actions artifacts.
   - **Metadata: Read-only** — normally granted automatically as a required permission.
9. Generate the token and copy it immediately. GitHub will not show the full token again.
10. Run the uploader and paste the token when prompted.

A fine-grained token is scoped to selected repositories. To let the uploader create a repository through the API, also grant the **Repository creation: Read and write** permission when available for your token. If your account or organization policy does not offer or allow that permission, create the repository on GitHub first, then run the uploader.

## Option B — Classic token (useful when the script must create a repository)

1. Sign in to GitHub.
2. Open **Settings** → **Developer settings** → **Personal access tokens** → **Tokens (classic)**.
3. Choose **Generate new token (classic)**.
4. Add a note, such as `Project Uploader on Mac`, and choose an expiration.
5. Select **`repo`**. This grants access to repositories, including pushing to private repositories and using repository Actions APIs where permitted.
6. Select **`workflow`** only if you also want the token to create or update workflow files under `.github/workflows`. The uploader itself does not need `workflow` merely to download artifacts.
7. Generate the token and copy it immediately.
8. Run the uploader and paste the token when prompted.

GitHub does not provide a separate classic PAT scope named `actions`. For fine-grained tokens, the relevant permission is **Actions: Read-only**. The repository-creation API requires the fine-grained **Repository creation: Read and write** permission (or an accepted alternative listed by GitHub). For classic tokens, private repository access is generally covered by `repo`; organization policies may impose additional restrictions.

## Token safety

- Never paste a token into a source file, README, issue, or chat.
- Do not commit `.github-uploader-config`; it contains only your username and repository name, but is local configuration.
- The token is saved in macOS Keychain under a service name unique to the GitHub username.
- If a token is exposed, revoke it in GitHub settings and create a replacement.
- Use an expiration date and the least permissions that meet your needs.

Official GitHub documentation:
- [Managing your personal access tokens](https://docs.github.com/authentication/keeping-your-account-and-data-secure/managing-your-personal-access-tokens)
- [Fine-grained personal access token permissions](https://docs.github.com/rest/overview/permissions-required-for-fine-grained-personal-access-tokens)
- [GitHub Actions artifacts REST API](https://docs.github.com/rest/actions/artifacts)
