# Zohara update pipeline

Zohara users never follow live Arch. They follow a **pinned date**: the official
packages as the Arch Linux Archive had them on `approved_date`. Approving an
update means moving that date forward.

| File | What |
|---|---|
| `manifest.json` | `approved_date`, `held_packages`, `min_updater_version` |
| `manifest.json.minisig` | minisign signature over `manifest.json` |
| `manifest-v2.json` (+ `.minisig`) | the same fields, read only by the newer Zohara Settings (does not exist yet) |
| `tools/approve.sh` | writes and signs the right list (run on your machine) |

Zohara Store fetches both files, checks the signature against the public key in
the OS (`/usr/share/zohara/manifest.pub`), refuses anything unsigned, tampered
with or older than what the computer already has, then points the mirror at the
approved day and runs one full upgrade.

## Two lists

Days without Plasma's X11 session (no `kwin-x11`: Plasma 6.8, from 2026/10/14) go into `manifest-v2.json`. Only the
Zohara Settings that warns about Plasma (X11), and waits while someone is signed in to it, reads that file. Older Settings
keeps reading `manifest.json`, which stays on its last day, so it keeps getting Zohara's own updates and picks up the new
Settings first. Once `manifest-v2.json` exists, every later day goes there. `approve.sh` chooses by itself.

Before the first `manifest-v2.json` is pushed:

1. The new Settings is published in every channel (stable, beta, alpha).
2. Zohara packages keep being built against the day in `manifest.json` until old-day computers are no longer supported,
   or are tested on both days: the channels serve one build to both.
3. A new ISO pinned to the new day must come after `manifest-v2.json` is published.

## Current key

The signing key was replaced on 2026-10-05 (the previous secret key, id `22D47601D3B4779B`, was made on a Windows PC and
was lost). The current key id is `E2D2009325647762`; `manifest.pub` here and `zohara-store-rs/data/manifest.pub` in the
`zohara` repo hold its public half. The secret key is `~/.minisign/zohara.key` on the owner's laptop (no password;
**back it up to a USB stick**). Machines installed from an ISO built before this date hold the old public key and
cannot verify the new manifests; they need one manual `sudo pacman -Syu` (which installs the Store that has the new
key), or a reinstall.

## One-time setup: the signing key

```bash
mkdir -p ~/.minisign
minisign -G -p zohara-manifest.pub -s ~/.minisign/zohara.key
```

Keep `~/.minisign/zohara.key` (and its password) off GitHub and off shared
machines. Give the public half to the OS: copy `zohara-manifest.pub` to
`zohara-store-rs/data/manifest.pub` in the `zohara` repo and push. Until that file
exists, the Store keeps the old behaviour and does not gate system updates.

## Approving a date

```bash
tools/approve.sh 2026/09/27
git add manifest.json manifest.json.minisig && git commit -m "Approve 2026/09/27" && git push
```

The script says which files to add: for a day that goes into the second list they are `manifest-v2.json` and its
`.minisig`.

`tools/approve.sh 2026/09/27 mesa` also holds `mesa` at the installed version.
Prefer moving to a different date over holding single packages: holding one
package while the rest updates is a partial upgrade.

Later phases (risk tiers, VM upgrade tests, monitoring, approval bot) plug into
this: they decide *which* date gets approved.
