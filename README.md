# Callback 8020 Sailfish OS RPM Repository (`aarch64`)

Native Sailfish OS 5.x (`aarch64`) RPM repository for the **Commodore Callback 8020** software suite, published via GitHub Pages using `createrepo_c`.

## 1. Install on Sailfish OS (`ssu` + `pkcon` / `zypper`)

Add the repository once:

```sh
devel-su sh -c 'ssu ar callback https://lanceofwhichwedream.github.io/callback-repo/aarch64 && ssu ur && pkcon refresh'
```

Install any package:

```sh
devel-su sh -c 'pkcon install harbour-callbacksms harbour-callbackimmich harbour-dailydeck callback-vowifid'
```

Update later:

```sh
devel-su sh -c 'pkcon refresh && pkcon update'
```

Remove the repository if needed:

```sh
devel-su sh -c 'ssu rr callback && ssu ur'
```

## 2. Enable GitHub Pages (one-time)

In this repository's GitHub settings: **Settings → Pages → Build and deployment → Source: GitHub Actions**.
Every push to `main` (or manual **Actions → Build and Publish Sailfish RPM Repo → Run workflow**, plus daily at 06:00 UTC) regenerates `repodata/` from both `rpms/aarch64/` and the latest `*.aarch64.rpm` assets attached to GitHub Releases in [`sources.txt`](sources.txt).

### Optional GPG signing

To sign `repodata/repomd.xml`, add an armored private key as repository secret `GPG_PRIVATE_KEY`. The workflow will automatically sign `repomd.xml.asc` and publish `RPM-GPG-KEY-callback`.

## 3. Publishing the same RPMs to OpenRepos (Storeman GUI)

To also give Sailfish users 1-click GUI install & update notifications in **Storeman**:

1. Create/sign in to an account at [openrepos.net](https://openrepos.net).
2. Click **My Applications → Add Application** for each app below and upload the matching `.aarch64.rpm` from `rpms/aarch64/` (or from the GitHub Pages index):

| Package | OpenRepos Name | Category | Notes |
|---|---|---|---|
| `harbour-callbacksms` | Callback SMS | Messaging | Keypad-first SMS/MMS + VoWiFi SMS/MMS |
| `harbour-callbackimmich` | Callback Immich | Utilities / Backup | Low-RAM Go Immich v2/v3 background backup |
| `harbour-dailydeck` | Daily Deck | News | Keypad-first Kagi News Reader |
| `callback-vowifid` | Callback VoWiFi | System / Network | Include E911 / experimental disclaimer |

3. On the Callback 8020, install **Storeman** from OpenRepos, search for your username, and subscribe — Storeman will notify you whenever you upload a new `.aarch64.rpm`.

## License

MIT
