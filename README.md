# secrets-check-action

Drop-in secret scanning for any repo: a GitHub Actions workflow, a pre-commit hook and a [gitleaks](https://github.com/gitleaks/gitleaks) config with an explicit rule for **Telegram bot tokens**.

```
examples/secrets-scan.yml (copy to .github/workflows/)   CI scan of full git history (push, PR, manual, reusable)
.gitleaks.toml                        default gitleaks rules + Telegram bot token rule
.pre-commit-config.yaml               block secrets before they are committed
samples/                              FAKE token + script proving the rule works
```

## Use it

**Copy into your repo** — copy the three files above and commit. Every push and PR is scanned.

**Or call it as a reusable workflow:**

```yaml
# .github/workflows/secrets.yml in your repo
on: [push, pull_request]
jobs:
  secrets:
    uses: Dantiks/secrets-check-action/examples/secrets-scan.yml (copy to .github/workflows/)@main
    with:
      config-path: .gitleaks.toml   # optional; built-in rules are used if the file is missing
```

**Locally, before commits:**

```bash
pip install pre-commit
pre-commit install          # gitleaks now runs on every `git commit`
gitleaks git --config .gitleaks.toml .   # one-off scan of full history
```

The workflow downloads a pinned gitleaks binary (`GITLEAKS_VERSION`), so no license key is needed. Bump the version in both the workflow and `.pre-commit-config.yaml` together.

## The Telegram rule

```toml
regex = '''\b([0-9]{8,10}:[A-Za-z0-9_-]{35})(?:[^A-Za-z0-9_-]|$)'''
```

A bot token is `<bot id>:<secret>` — 8–10 digits, a colon, and 35 URL-safe characters. Recent gitleaks versions ship a Telegram rule too; this one is explicit and context-free, so it also catches tokens hard-coded without a `telegram`/`bot` keyword nearby.

### Testing the rule

`samples/fake-telegram-token.txt` contains an obviously fake token (`123456789:` followed by 35 `A`s). It is allowlisted by path in `.gitleaks.toml`, so the repo's own scan passes. To prove the rule still fires:

```bash
./samples/test-rule.sh      # pipes the sample through `gitleaks stdin` → expects exit 1
```

CI runs the same self-test. Never put a real token in `samples/` — the allowlist would hide it.

## How I found a leaked Telegram bot token in a public repo — and what to do if it happens to you

During a security audit of a Telegram bot project, I scanned its public repository and found a bot token committed in the git history. A token in a public repo is a full takeover of the bot: whoever has it can read updates, send messages as the bot and change its webhook. Removing the line in a new commit is not enough — every old commit stays readable to anyone who clones the repo, and automated scrapers look for exactly this pattern. The fix landed in 8 small commits: revoke and rotate, move config to environment variables, clean up, and add scanning so it can't recur.

If you find a leaked bot token, in this order:

1. **Revoke it now.** In Telegram, open [@BotFather](https://t.me/BotFather) → `/mybots` → your bot → *API Token* → *Revoke current token*. The old token stops working immediately. Do this first — before cleaning git; the token is already public.
2. **Rotate everywhere.** Put the new token only in a secret store: server `.env` (in `.gitignore`), GitHub Actions secrets, your host's env settings. Restart the bot. Check whether the bot had admin rights in groups or channels, and review what an attacker could have done with it (messages sent, webhook changed — call `getWebhookInfo` to check).
3. **Purge it from history.** With [git filter-repo](https://github.com/newren/git-filter-repo):
   ```bash
   # fresh mirror clone
   git clone --mirror https://github.com/OWNER/REPO.git && cd REPO.git
   # replacements.txt contains one line:  <old-token>==>REDACTED
   git filter-repo --replace-text ../replacements.txt
   git push --force --mirror
   ```
   Tell collaborators to re-clone. Forks and existing clones keep the old history — which is why step 1 comes first. Contact GitHub Support if cached views still show it.
4. **Add scanning so it doesn't happen again.** Add this repo's workflow and pre-commit hook. Enable GitHub's built-in *Secret scanning* and *Push protection* in repository settings as a second layer.

## License

MIT © Daniel Amanov
