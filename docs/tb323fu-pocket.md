# A Legion Y700 tablet with your keys out of reach

For the Lenovo Legion Y700 5th Gen (Legion Tab Gen 5, model TB323FU), with
Linux on the microSD card, Sparrow, Fedi and a local AI model.

Status: experimental. Tablet and ARM64 support stays experimental until an
external Omarchy ARM boot is verified on this device.

Checked against the tb323fu-linux project on 2026-12-25. Sources are linked
at the bottom.

## What this is

Think of the tablet as a small house with two front doors. Android stays
behind one door, as it is. Linux moves in behind the other, on the microSD
card. You pick which door to open when the tablet starts.

The [tb323fu-linux](https://github.com/joonhoekim/tb323fu-linux) project
brings mainline Linux to this tablet. Here is where it stands:

- The project describes itself as "in daily use, still in development".
  Treat it as beta software.
- 59 of the 69 hardware features it lists work, checked on the device
  (status last updated 2026-12-22).
- Linux has to be installed after rooting Android. The root is done without
  unlocking the bootloader, and Android stays as it is.
- Linux lives on the microSD card. A Linux install on the internal storage is
  possible, but it needs a factory reset of Android.

Before you start, make the full backup the project asks for. The project
warns that a mistake while writing boot partitions can brick the tablet, and
that changing boot partitions is outside what Lenovo supports, so assume the
warranty is affected.

## Where Omarchy fits

Omarchy publishes ARM builds, including a Snapdragon ISO. The tablet project
lists the systems it has booted: Ubuntu, Debian, Arch Linux ARM, Fedora,
NixOS, SteamOS, Armada and postmarketOS. Omarchy is not on that list yet.

Arch Linux ARM is on the list and is marked verified. Omarchy is built on
Arch, so that is the closest starting point. Whether Omarchy itself runs well
on this tablet is still unknown. If you try it, keep Android as the way back.

## Install the pocket preset

Once Linux is running on the tablet, open a terminal in the
`few-for-omarchy` folder.

1. See what would change. This changes nothing:

```sh
FEW_ARCH=aarch64 ./install.sh --dry-run --profile pocket
```

   On the tablet itself you can leave out `FEW_ARCH=aarch64`. The installer
   reads the architecture from the system.

2. Read the lines marked "would:". Each one is a step the installer will take.

3. Install:

```sh
./install.sh --profile pocket
```

The pocket preset installs five parts: Bitcoin (Sparrow), privacy (encrypted
DNS), the AI Agent Safety Fence, the Fedi launcher and local AI.

On ARM64, Sparrow comes from the official ARM64 Linux download,
`sparrowwallet-2.5.7-aarch64.tar.gz`. It is checked with the same signed
manifest and the same Craig Raw key as the x86_64 download.

Feather Desktop, the Nostr reader, has no Linux build for ARM64. The
installer skips it on the tablet and says so. Sparrow is still installed.

To also download the few.guide guides for offline use, add `--sync-library`.

## Fedi on the tablet

The Fedi launcher opens https://app.fedi.xyz in its own app window, with its
own browser profile in `~/.local/share/few-fedi-pwa`. That profile is kept
apart from your normal browser, from Sparrow and from your key folders.

The desktop web app is for daily wallet and chat use. Creating a Manifold
federation and offline ecash stay in the Fedi mobile app.

## Local AI inside the fence

`few-ai` starts llama.cpp inside `few-sandbox`. Inside the fence, the model
cannot read `~/.sparrow`, `~/.ssh`, `~/.gnupg`, other wallet folders or the
Fedi profile. The offline Few library in `~/.local/share/few-library` can be
read there, but not changed.

1. Put one model file (`.gguf`) in `~/.local/share/few-models`.
2. Download the guides: `few-sync-docs`.
3. Check what the model can see: `few-ai --check`.
4. Start chatting: `few-ai`.

`few-ai` does not download models. Pick a model yourself and check where it
comes from.

## Using it as a small desktop

The tablet's USB-C port supports DisplayPort. The project verified a
5120×2160 monitor at 75 Hz, and a TV at 4K 30 Hz through a USB-C to HDMI
adapter. With a keyboard and mouse, the tablet can work as a small desktop.

## Scanning QR codes with the camera

The rear camera is a 50 MP sensor. Under Linux, the driver currently uses it
at up to 12.5 MP, and the 50 MP mode is not in the driver. Autofocus works
only on NixOS with a patched camera library. Manual focus works.

For an air-gapped signer, QR codes are one way to move a transaction between
the signer and Sparrow without a cable or network. Whether the tablet camera
reads those QR codes reliably under Linux has not been tested yet. Try it
with a test transaction that holds no funds before you rely on it.

That is the setup. If one step is unclear, stop there and check the linked
source for that step.

## Undo

```sh
./install.sh --uninstall --dry-run
./install.sh --uninstall
```

Uninstall removes the launchers and helpers this pack added. It leaves your
Sparrow wallets, the Fedi profile and the downloaded library in place.

## Sources

- tb323fu-linux: https://github.com/joonhoekim/tb323fu-linux
- Project website: https://joonhoekim.github.io/tb323fu-linux
- Hardware status: https://github.com/joonhoekim/tb323fu-linux/blob/main/docs/hardware-status.md
- Rooting: https://github.com/joonhoekim/tb323fu-linux/blob/main/docs/rooting.md
- Installing Linux: https://github.com/joonhoekim/tb323fu-linux/blob/main/docs/install.md
- Sparrow downloads: https://sparrowwallet.com/download/

https://few.guide
