---
name: fleet-doctor
description: Check that this machine is set up as the fleet means it to be (identity, SSH keys and who can log in,
  ~/Vault's sync, pushing to GitHub), and explain what is not. Use when Alex asks whether everything is configured
  properly, after installing a machine, or after a change to keys, the vault or GitHub.
---
# Check the machine's setup

Run both, and read all of their output before you say anything:

```sh
fleet-doctor     # the setup: identity, SSH keys, logins, GitHub, vault. A few network tests; --offline skips them
fleet-status     # the state: services, disk, errors, updates, uncommitted work, drift from the repo
```

`fleet-doctor` changes nothing. Each line is `ok`, `warn` (works, but not as designed), `FAIL` (broken or unsafe) or
`--` (not checked, and why). It exits 1 when something fails. On the laptop, `sudo` wants Alex's password, so the checks
that need it are skipped: ask Alex to run `sudo -v` first if they matter.

## What "as designed" means

| Machine | Keys in `~/.ssh` | What they open |
|---|---|---|
| laptop, droid | `id_ed25519` | logging in to the server, and pushing to GitHub (a key of Alex's account) |
| | `vault` | only fetch and push of the server's `Vault.git` and the report for `fleet-hosts`, no passphrase (a timer uses it) |
| server | `github-debian-fleet`, `github-barec` | pushing to that one repository (a deploy key), nothing else |

- Only the server takes SSH logins, with keys only, never root. Its `authorized_keys` has each machine's
  `id_ed25519` as a login and each `vault` key behind `restrict,command="/usr/local/bin/vault-git-shell"`.
- Every checkout fetches over HTTPS and pushes over SSH: `git@github.com:...` from laptop and droid, `github-fleet:...`
  or `github-barec:...` from the server. No `gh`, no credential helper, no token.
- The server's `~/Vault` syncs with `~/Vault.git` without SSH; the others through their `vault` key.

The README explains each part: Pushing to GitHub, Vault, Safety.

## Then

Tell Alex in plain words what is wrong and why it matters, worst first, then what is merely untidy. Don't repeat the
`ok` lines; one sentence that the rest is fine is enough. Alex is learning Linux: say what each piece is for.

Then propose the fixes. Two kinds:

- **What the repo decides** (packages, services, files such as `~/.ssh/config`): change it in the repo (`fleet-change`),
  never by hand on the machine.
- **What is the machine's own** (keys, `authorized_keys`, a checkout's remotes, the vault clone): the README's command
  for it, shown to Alex. Ask before you delete a key or touch `authorized_keys`: a wrong line there can lock Alex out.
  On the server, keep a working login for Alex at every step.
  A machine's missing or replaced keys: `fleet-enrol`, which Alex runs there and then on the server (README: A new or
  reinstalled machine).

Never show a private key, or copy one anywhere. Add a key to `authorized_keys` only when Alex gave it in their own words,
and say its fingerprint (`ssh-keygen -lf`) so that Alex can compare it on the machine it came from.

Run `fleet-doctor` again after the fixes and show that the lines turned `ok`.
