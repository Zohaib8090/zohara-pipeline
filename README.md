# Zohara update pipeline

Zohara users never follow live Arch. They follow a **pinned date**: the official
packages as the Arch Linux Archive had them on `approved_date`. Approving an
update means moving that date forward.

| File | What |
|---|---|
| `manifest.json` | `approved_date`, `held_packages`, `min_updater_version` |
| `manifest.json.minisig` | minisign signature over `manifest.json` |
| `tools/approve.sh` | writes and signs a new manifest (run on your machine) |

Zohara Store fetches both files, checks the signature against the public key in
the OS (`/usr/share/zohara/manifest.pub`), refuses anything unsigned, tampered
with or older than what the computer already has, then points the mirror at the
approved day and runs one full upgrade.

## Current key

The signing key was replaced on 2026-10-05. The current key id is `E2D2009325647762`; `manifest.pub` here and
`zohara-store-rs/data/manifest.pub` in the `zohara` repo hold its public half. The secret key is kept by the
maintainer and is never committed. Machines installed from an ISO built before that date hold the old public key and
cannot verify the new manifests; they need one manual `sudo pacman -Syu` (which installs the Store that has the new
key), or a reinstall.

## One-time setup: the signing key

Create a password-protected key pair with `minisign -G`. Keep the secret key and its password off GitHub and off
shared machines, with a backup. Give the public half to the OS: copy `zohara-manifest.pub` to
`zohara-store-rs/data/manifest.pub` in the `zohara` repo and push. Until that file
exists, the Store keeps the old behaviour and does not gate system updates.

## Approving a date

```bash
tools/approve.sh 2026/09/27
git add manifest.json manifest.json.minisig && git commit -m "Approve 2026/09/27" && git push
```

`tools/approve.sh 2026/09/27 mesa` also holds `mesa` at the installed version.
Prefer moving to a different date over holding single packages: holding one
package while the rest updates is a partial upgrade.

Later phases (risk tiers, VM upgrade tests, monitoring, approval bot) plug into
this: they decide *which* date gets approved.

## License

Copyright (c) 2026 Zohaib Baig. Released under the [MIT No-AI License](LICENSE): the MIT terms plus one restriction.
You may use, copy, change and share this project, but you may not train AI models on it or feed its code to AI tools.
Because of that restriction it is not the standard MIT License and not open source by the usual definition.
