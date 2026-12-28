# Few for Omarchy

<p align="center">
  <a href="https://few.guide"><img src="docs/few-banner.png" alt="Few: few-for-omarchy, private Bitcoin and local AI pack for Omarchy Linux" width="100%"></a>
</p>

Repository: [https://github.com/FewGuide444/few-for-omarchy](https://github.com/FewGuide444/few-for-omarchy)

A free, open-source setup for Omarchy that installs Sparrow Wallet and a Nostr
reader, turns on encrypted DNS, and puts a fence around your keys so AI agents
cannot read them. It also adds a Fedi launcher and a local AI model that runs
inside the fence. It works on x86_64, with experimental ARM64 (aarch64) support.

Everything runs on your own computer. There is no account, no telemetry and no
server run by Few. Nobody, including Few, sees your setup.

## Download

```sh
git clone https://github.com/FewGuide444/few-for-omarchy.git
cd few-for-omarchy
```

You can also download the ZIP from [the GitHub repository](https://github.com/FewGuide444/few-for-omarchy).

For a walkthrough, read the [Omarchy guide](https://few.guide/omarchy/) or
[Omarchy on a ThinkPad](https://few.guide/guides/omarchy-thinkpad.html).

## Verify before running

Download the signed v1.0.0 release into a new folder, either from
[GitHub Releases](https://github.com/FewGuide444/few-for-omarchy/releases/tag/v1.0.0)
or directly from [few.guide](https://few.guide/downloads/few-for-omarchy/few-for-omarchy-v1.0.0.tar.gz).
Both places have the same files.

From GitHub:

```sh
mkdir few-release && cd few-release
for f in few-for-omarchy-v1.0.0.tar.gz SHA256SUMS SHA256SUMS.sig allowed_signers; do
  curl -fLO "https://github.com/FewGuide444/few-for-omarchy/releases/download/v1.0.0/$f"
done
```

From few.guide:

```sh
mkdir few-release && cd few-release
for f in few-for-omarchy-v1.0.0.tar.gz SHA256SUMS SHA256SUMS.sig allowed_signers; do
  curl -fLO "https://few.guide/downloads/few-for-omarchy/$f"
done
```

Check the fingerprint of the signing key:

```sh
cut -d ' ' -f 2- allowed_signers > few-signing-check.pub
ssh-keygen -lf few-signing-check.pub
rm few-signing-check.pub
```

The fingerprint should be `SHA256:2VkWBTP801xUUFyerjMDNj1uD8iyWInAcdnWYHyyhOg`.
You can also compare `allowed_signers` between GitHub and few.guide.
The public key is in this repository as [SIGNING.pub](SIGNING.pub) and
[allowed_signers](allowed_signers).

Then verify the signature and the download:

```sh
ssh-keygen -Y verify -f allowed_signers -I few@mail.grokbot.com -n file -s SHA256SUMS.sig < SHA256SUMS
sha256sum -c SHA256SUMS
```

The first command should print `Good "file" signature for few@mail.grokbot.com`,
and the second should print `few-for-omarchy-v1.0.0.tar.gz: OK`. If either check
fails, stop and download the files again.

Unpack the release and read the installer before you run it:

```sh
tar -xzf few-for-omarchy-v1.0.0.tar.gz
cd few-for-omarchy-1.0.0
less install.sh
```

Read the files in `modules/` too, since the installer runs them. Don't pipe a
download straight into a shell with `curl | bash`.

`few-sandbox` keeps apps and AI tools that you start with it away from wallet
folders on your desktop. For long-term savings, keep your keys on an offline signer.

## Check it in 5 minutes

1. Read `install.sh`. It is short and only calls the files in `modules/`.
2. Read `bin/few-sandbox`. This is the fence. It is one list of folders and one
   `bwrap` call.
3. Search the repo for network use: `grep -rn "curl\|http" --include=*.sh .`
   You should only find the downloads in `modules/bitcoin.sh`,
   `modules/privacy.sh`, `modules/fedi.sh` and `bin/few-sync-docs`.
4. Run a dry run. It prints every step and changes nothing:

```sh
./install.sh --dry-run --all
```

## Install

`--all` installs three parts: Bitcoin and Nostr (`bitcoin`), encrypted DNS
(`privacy`), and the AI Agent Safety Fence (`fence`).

```sh
./install.sh --all
```

Fedi and local AI are optional. Add them separately, or install everything
in one go:

```sh
# Add Fedi and local AI
./install.sh --module fedi --module local-ai

# Install all five parts
./install.sh --all --module fedi --module local-ai
```

Or one part at a time:

```sh
./install.sh --module bitcoin
./install.sh --module privacy
./install.sh --module fence
./install.sh --module fedi
./install.sh --module local-ai
```

Experimental: for an ARM64 tablet, the pocket preset installs all five parts:

```sh
./install.sh --dry-run --profile pocket
./install.sh --profile pocket
```

See `docs/tb323fu-pocket.md` for the Lenovo Legion Y700 5th Gen (TB323FU).

Options:

| Option | What it does |
| --- | --- |
| `--all` | Install Bitcoin and Nostr, privacy, and the fence. Fedi and local AI are separate |
| `--dry-run` | Print every step without doing it |
| `--dns mullvad` | Use Mullvad DNS instead of Quad9 |
| `--with-mullvad-browser` | Also install Mullvad Browser |
| `--uninstall` | Undo what the installer changed |
| `--profile pocket` | Experimental ARM64 tablet preset: Bitcoin, privacy, fence, Fedi and local AI |
| `--sync-library` | With local-ai, download the 3 core few.guide guides for offline use |
| `FEW_ARCH=aarch64` | Pretend another architecture. Only works with `--dry-run` |

Run it as your normal user. It asks for your password only when a step needs
it, such as installing a package or changing DNS.

## What each part touches

### Bitcoin and Nostr (`modules/bitcoin.sh`)

**Sparrow Wallet 2.5.7** is downloaded from the official GitHub release, together
with its manifest and signature.

- The manifest signature is checked against Craig Raw's key, which is kept in
  `keys/craig-raw.asc`. The fingerprint must be
  `D4D0 D320 2FC0 6849 A257 B38D E946 1833 4C67 4B40`.
- The SHA-256 of the download must match the signed manifest.
- If either check fails, nothing is installed.
- Sparrow goes into `~/.local/opt/sparrow`, with a `sparrow` command in
  `~/.local/bin` and a launcher in `~/.local/share/applications`. No sudo needed.

The key is imported into a temporary keyring, so your own GPG keyring is not
changed. You can also compare the fingerprint with the one on
sparrowwallet.com/download.

**Feather Desktop 0.171.5** is the Nostr reader. It is a keyboard-first reader
built for Omarchy. You sign in with a NIP-46 remote signer such as Amber, so
your Nostr private key stays in the signer. If you let it remember the account,
it keeps the signer connection in the login keyring.

- The package is downloaded from the GitHub release and checked against the
  SHA-256 in the release's `SHA256SUMS` file.
- Feather does not publish a signature, so this check confirms the download is
  intact and matches the release. It does not prove who built it.
- It is installed with `sudo pacman -U`. It is for x86_64.

### Privacy (`modules/privacy.sh`)

**Encrypted DNS.** Omarchy looks up names with systemd-resolved. This part writes
one file, `/etc/systemd/resolved.conf.d/90-few-encrypted-dns.conf`, which turns on
DNS over TLS with Quad9 (or Mullvad with `--dns mullvad`). The file also sets
`Domains=~.`, so lookups go to these servers and not to the DNS server your
network hands out.

Drop-in files are read after `/etc/systemd/resolved.conf`, so encrypted DNS stays
on if you change DNS provider later with `omarchy dns`. If a file with that name
already exists, it is backed up first to
`~/.local/state/few-for-omarchy/backup/`.

After the change, a test lookup runs. If it fails, the installer tells you and
shows how to undo it. Some networks block DNS over TLS.

**Telemetry.** This step only reports. It changes nothing. Omarchy itself has no
telemetry setting that we found. Some AI agents upload feedback from sessions,
and apps have their own settings.

**Mullvad Browser 16.0.4** is optional. It is downloaded from
dist.torproject.org and checked against the Tor Browser Developers signing key in
`keys/tor-browser-developers.asc`
(`EF6E 286D DA85 EA2A 4BA7 DE68 4E2C 6E87 9329 8290`). It goes into
`~/.local/opt/mullvad-browser`.

### Architecture

The installer reads `uname -m`. On ARM64 it downloads
`sparrowwallet-2.5.7-aarch64.tar.gz`, which is listed on
sparrowwallet.com/download and checked the same way as the x86_64 file.
Feather Desktop publishes Linux packages for x86_64 only, so on ARM64 the
installer skips Feather and says so.

### Fedi (`modules/fedi.sh`)

Adds a `few-fedi` launcher and a Fedi entry in the app launcher. It opens
https://app.fedi.xyz as an app window in Chromium, Chrome or Brave, with its
own browser profile in `~/.local/share/few-fedi-pwa` (mode 700). The fence
hides that profile from AI agents.

The desktop web app is for daily wallet and chat use. Creating a Manifold
federation and offline ecash stay in the Fedi mobile app.

The icon is downloaded from app.fedi.xyz. If that fails, the launcher still
works with a generic icon.

### Local AI (`modules/local-ai.sh`)

Installs `few-ai` and `few-sync-docs`, and creates `~/.local/share/few-models`
and `~/.local/share/few-library`. If llama.cpp is missing, it installs the
`llama-cpp` package.

`few-ai` starts `llama-cli`, or `llama-server` with `--server`, through
`few-sandbox`. The model runs inside the fence, so it cannot read your key
and wallet folders. `llama-server` listens on 127.0.0.1 only.

`few-sync-docs` downloads the Markdown versions of the 3 core few.guide guides
(`seedsigner-sparrow`, `fedi-wallet` and `private-ai-at-home`) into
`~/.local/share/few-library`. Inside the fence, that folder is read-only.
`few-sync-docs --from <folder>` copies Markdown files from this computer
instead.

```sh
few-sync-docs
few-ai --check
few-ai
```

Neither tool opens wallet files, seeds, passphrases, xpubs or PSBTs.

### AI Agent Safety Fence (`modules/fence.sh`)

AI coding agents on Omarchy run as you, so they can read every file you can
read, including `~/.sparrow`, `~/.bitcoin`, `~/.ssh` and `~/.gnupg`.

This part installs:

- **bubblewrap**, from the Arch repositories (`omarchy pkg add bubblewrap`).
- **`few-sandbox`** in `~/.local/bin`. Start an agent with it:

```sh
few-sandbox claude
```

  The agent then runs in its own view of the file system. In that view, these
  are replaced with empty, locked folders: `~/.sparrow`, `~/.config/Sparrow`,
  `~/.bitcoin`, `~/.electrum`, `~/.lnd`, `~/.lightning`, `~/.specter`,
  `~/.walletwasabi`, `~/.electrs`, `~/.ssh`, `~/.gnupg`, `~/.password-store`,
  `~/.local/share/keyrings`, Feather's data folders, and the Fedi profile
  `~/.local/share/few-fedi-pwa`. The login keyring, the
  session bus, the GPG agent and the SSH agent are covered too, and `/tmp` and
  `/var/tmp` are emptied for the agent. The rest of your home folder stays
  readable and writable, so the agent can still work on your projects.

- **Folder modes.** Key and wallet folders that exist are set to `700`, and the
  old mode is saved so uninstall can restore it. This stops other user accounts
  on the computer. It does not stop programs running as you.
- **Ignore templates** in `~/.local/share/few-for-omarchy/ignore-templates`.
  See the limits below.

Useful commands:

```sh
few-sandbox --list    # show what is hidden
few-sandbox --check   # test that a file in ~/.sparrow is hidden
```

### What the fence does and does not do

| Layer | Enforced by | What it stops |
| --- | --- | --- |
| `few-sandbox` | The Linux kernel, through bubblewrap | An agent started inside it from reading or changing the hidden folders |
| Folder mode `700` | File permissions | Other user accounts on the same computer |
| Ignore files | The AI tool itself, if it follows them | Nothing on its own. A tool can skip them or read a file through a command |

Limits to know about:

- The fence only covers agents you start with `few-sandbox`. An agent started
  the usual way, for example from the Omarchy agents panel or a hotkey, is not
  inside it.
- Anything running as root, or with sudo, can get past it.
- The agent can still read and change the rest of your home folder.
- Copies of key files kept somewhere else, such as `~/Downloads`, are not
  hidden unless they are in `/tmp`. `few-check` looks for those by name.
- Programs inside the fence cannot use the desktop keyring or the session bus.
  Some desktop features may not work inside it.
- If a hidden folder is a symlink, the folder it points to is hidden instead,
  even when that folder is outside your home folder.

## few-check

`few-check` looks at your setup and prints what it finds. It runs fully on your
computer and makes no network calls.

It checks:

- whether key and wallet folders are set to `700`
- whether `few-sandbox` is installed and passes its test
- whether file names that look like a seed or private key are in `~`,
  `~/Desktop`, `~/Documents`, `~/Downloads`, `~/Projects` or `/tmp`
- whether DNS over TLS is on

For seed and key files, it only looks at names. It never opens a file or prints
what is inside.

## Undo

```sh
./install.sh --uninstall --dry-run   # show what would be undone
./install.sh --uninstall
```

This removes the files the installer added, restores folder modes it changed,
and removes or restores the DNS file. It keeps a record in
`~/.local/state/few-for-omarchy/manifest.tsv`.

Packages it installed are listed but left in place, so you can remove them
yourself with `omarchy pkg drop`. Your Sparrow wallets and other data are never
touched.

## Guides

- [Omarchy guide](https://few.guide/omarchy/)
- [Omarchy on a ThinkPad](https://few.guide/guides/omarchy-thinkpad.html)

## License

MIT. See `LICENSE`.

https://few.guide
