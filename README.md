# Hackintosh – Dell OptiPlex 3070 SFF (macOS Monterey 12.7.6)

OpenCore EFI for a **Dell OptiPlex 3070 SFF** (Coffee Lake, i5-9500 / UHD 630, no dGPU)
targeting **macOS Monterey 12.7.6**. Modeled on the proven `mcezzare/hackintosh-optiplex-3070`
configuration, modernized for OpenCore **1.0.7** and updated drivers/kexts.

> **README first.** This is a fully validated EFI (see [Validation](#validation)), but it is
> meant to be understood, not blindly trusted. In particular you **MUST regenerate the
> SMBIOS values** (`PlatformInfo/Generic`) before use — the ones in `config.plist` are
> generated placeholders. The `PlatformInfo` section of the mcezzare reference makes the
> same warning.

---

## Hardware

| Component | Model | Status |
|---|---|---|
| CPU | Intel Core i5-9500 (6C/6T, Coffee Lake) | ✅ |
| iGPU | Intel UHD Graphics 630 (0x3E9B) | ✅ patched 3-port framebuffer |
| Chipset | Intel B360 (Cannon Lake PCH) | ✅ |
| RAM | DDR4-2666 (SODIMM on SFF) | ✅ |
| Storage | NVMe / SATA | ✅ (NVMeFix for APST/power) |
| Ethernet | Realtek RTL8111/RTL8168 | ✅ (RealtekRTL8111) |
| Wi-Fi | Intel Wireless-AC 9560 | ✅ via AirportItlwm (native AirPort) |
| Bluetooth | Intel Bluetooth 5.0 | ✅ firmware load via BlueToolFixup |
| Audio | Realtek ALC3234 (ALC255) | ✅ layout-id 11 |
| Display output | DP / HDMI | ✅ |
| Sleep / wake | — | ⚠️ see BIOS `Block Sleep` toggle |

The 3070 SFF ships with an Intel Wi-Fi/BT card that **cannot** be replaced with a
common BCM94360 m.2 (proprietary Dell 2230 connector on some boards). This EFI therefore
uses the Intel-native path (`AirportItlwm` Monterey build + `IntelBluetoothFirmware` +
`BlueToolFixup`).

---

## EFI layout

```
EFI/
├─ BOOT/
│  └─ BOOTx64.efi
└─ OC/
   ├─ OpenCore.efi
   ├─ config.plist            # OC 1.0.7, validated clean
   ├─ ACPI/                   # 5 SSDTs (from mcezzare reference)
   │  ├─ SSDT-AWAC.aml
   │  ├─ SSDT-EC.aml
   │  ├─ SSDT-HPET.aml
   │  ├─ SSDT-PLUG.aml
   │  └─ SSDT-PMC.aml
   ├─ Drivers/
   │  ├─ OpenRuntime.efi
   │  ├─ OpenHfsPlus.efi
   │  └─ OpenCanopy.efi
   ├─ Kexts/                  # 14 kexts (load order below)
   │  ├─ Lilu.kext … UTBDefault.kext
   └─ Resources/              # GoldenGate theme + fonts (OcBinaryData)
      ├─ Font/  Image/  Label/
```

**Kernel load order** (`Kernel → Add`, as injected):

```
Lilu > VirtualSMC > SMCProcessor > SMCSuperIO > WhateverGreen > AppleALC >
RestrictEvents > NVMeFix > RealtekRTL8111 > AirportItlwm >
IntelBluetoothFirmware > BlueToolFixup > USBToolBox > UTBDefault
```

---

## Getting started

### 1. BIOS settings

| Setting | Value |
|---|---|
| General → Advanced Boot Options | **unchecked** |
| System Configuration → SATA Operation | **AHCI** |
| Secure Boot → Secure Boot Enable | **Disabled** |
| Intel Software Guard Extensions (SGX) | **Disabled** |
| Virtualization Support → VT for Direct I/O (VT-d) | **unchecked** |
| Power Management → Block Sleep | unchecked (desktop; see note) |

`DisableIoMapper` is set to `false` (matching the reference) assuming VT-d is off.
If you prefer VT-d **on**, set `Kernel → Quirks → DisableIoMapper` to `true`.

**Two BIOS-to-EFI values not exposed in the Dell Setup GUI** — set them with a
GRUB/Clover shell using `setup_var` (source: `pdff/Hackintosh-Dell-Optiplex3070SFF`):

```
setup_var 0x8DC 0x02      # Pre-Allocated DVMT size = 64 MB
setup_var 0x5BE 0x00      # CFG Lock = disabled
```

`CFG Lock` is matched by `Kernel → Quirks → AppleXcpmCfgLock = true`, so the machine
will boot even before you run the `setup_var` commands, but do both for a clean config.

### 2. Build the installer USB

1. Create a **macOS Monterey 12.7.6** installer stick from a Mac:
   `sudo /Applications/Install\ macOS\ Monterey.app/Contents/Resources/createinstallmedia --volume /Volumes/MyUSB`
2. Mount the USB's ESP and replace its `EFI` folder with this repo's `EFI/`.
3. **Regenerate SMBIOS** (step 3) before first boot.

### 3. Regenerate SMBIOS (REQUIRED)

Do **not** use the placeholder `SystemSerialNumber` / `MLB` / `SystemUUID` /
`ROM` in this config. Generate fresh values for `iMac19,1`:

```
extras/macserial.exe -m iMac19,1
```

(or use [GenSMBIOS](https://github.com/corpnewt/GenSMBIOS)) and update
`PlatformInfo → Generic` → `SystemSerialNumber`, `MLB`, `SystemUUID`, `ROM` in
`config.plist`. Keep `SpoofVendor = true` (never spoof a real Mac's values).

`iMac19,1` is a Monterey-era model: Apple supports macOS 12 on it natively, so
`Misc → Security → SecureBootModel = Default` gives a properly sealed system volume
and full OTA updates for the lifetime of Monterey. After boot, sign into
iMessage/FaceTime via the standard
[iservices](https://dortania.github.io/OpenCore-Post-Install/universal/iservices.html)
procedure.

### 4. USB mapping (recommended after install)

Out of the box this EFI works with **`USBToolBox.kext` + `UTBDefault.kext`**
(no explicit port map, `XhciPortLimit = false`). To build a real port map for your
specific machine and avoid untested ports:

1. Boot Windows and run `extras/USBToolBoxTool/Windows.exe`
   (from [USBToolBox/tool](https://github.com/USBToolBox/tool)).
2. Plug a device into every USB port, set the correct connector types, save →
   the tool writes `UTBMap.kext`.
3. Add `UTBMap.kext` to `EFI/OC/Kexts` and to `Kernel → Add` (after `UTBDefault`
   in load order).

### 5. Wi-Fi

`AirportItlwm` (Monterey build) provides **native** Wi-Fi through the standard
AirPort menu — no third-party helper app is required. It is bundled in `EFI/OC/Kexts`
and matched specifically to macOS 12; if you later move to a different macOS major
version, re-fetch the matching build via `scripts/download-assets.ps1`.

---

## Key config decisions & deviations from the reference

| Area | This EFI | Reference (`mcezzare`, OC 1.0.0) | Why |
|---|---|---|---|
| OpenCore | 1.0.7 (validated) | 1.0.0 | modern security/bug fixes |
| Target macOS | Monterey 12.7.6 | (generally applicable) | explicit Monterey integration |
| SMBIOS | `iMac19,1` | `iMac19,1` | native macOS 12 support (UHD 630 / 9th gen) |
| `Misc→Security→SecureBootModel` | `Default` | `Default` | sealed system volume + OTA on native model |
| `Kernel→Quirks→XhciPortLimit` | `false` | `true` | handled by USBToolBox map |
| `Kernel→Quirks→DisableIoMapper` | `false` | `false` | assumes VT-d off in BIOS |
| `Misc→Security→ScanPolicy` | `0xF0103` | `0x10F0003` | standard Dortania value (incl. NVMe) |
| `Misc→Boot→PickerMode` | `External` (OpenCanopy) | disabled GUI | ships GoldenGate theme |
| `Misc→Boot→HideAuxiliary` | `false` | — | Recovery/tools visible by default |
| Wi-Fi | `AirportItlwm` (Monterey) | `AirportItlwm` | native AirPort, no companion app |
| USB | USBToolBox + UTBDefault | Chromium/`UTBMap`-style | works out-of-box; map later |
| Audio | layout-id `11` (ALC255) | layout-id `11` | same |
| `boot-args` | `-v keepsyms=1 -ibtcompatbeta igfxonln=1` | subset | verbose boot + Intel BT + online outputs |

`-v` keeps the boot verbose (useful for first boots/debugging). Remove `-v` for a
clean boot once everything is stable. `igfxonln=1` forces all display outputs online;
drop it if you use a single monitor and want a cleaner power state.

### NVRAM / boot-args

- `boot-args: -v keepsyms=1 -ibtcompatbeta igfxonln=1`
- `csr-active-config: 00000000` (SIP enabled)
- `prev-lang:kbd: en:252`, `run-efi-updater: No`

### Framebuffer (DeviceProperties → `PciRoot(0x0)/Pci(0x2,0x0)`)

`AAPL,ig-platform-id 07009B3E` + `device-id 0x3E9B` with a 3-port patch
(DP / DP / HDMI):

| Property | Value |
|---|---|
| `device-id` | `0x3E9B` (`mz4AAA==`) |
| `AAPL,ig-platform-id` | `07009B3E` (`BwCbPg==`) |
| `framebuffer-patch-enable` | `01000000` |
| `framebuffer-con0-busid/pipe/type` | `01` / `0x12` / `00080000` (DP) |
| `framebuffer-con1-busid/pipe/type` | `02` / `0x12` / `00080000` (DP) |
| `framebuffer-con2-busid/index/pipe/type` | `00` / `0xFFFFFFFF` / `0x12` / `01000000` (HDMI) |
| `framebuffer-fbmem` / `framebuffer-stolenmem` | `00090000` / `01300000` |
| `framebuffer-patch-enable` | `01000000` |

> All three connectors also carry `enable`/`index`/`busid`/`pipe`/`type` pairs; con1 and
> con2 use the second pipe (`index = 0xFFFFFFFF`) to keep FB0/FB1 free.

### Audio (DeviceProperties → `PciRoot(0x0)/Pci(0x1F,0x3)`)

`layout-id 0B000000`, `hda-gfx onboard-1`, `model "Cannon Lake PCH cAVS"`.

---

## Validation

`config.plist` is produced from the OpenCore 1.0.7 `Sample.plist` by
`scripts/build-config.ps1` and passes:

```
ocvalidate.exe EFI/OC/config.plist
NOTE: This version of ocvalidate is only compatible with OpenCore version 1.0.7!
Completed validating EFI/OC/config.plist in 0 ms. No issues found.
```

---

## Repository layout & rebuild

```
scripts/
├─ download-assets.ps1     # fetches + unpacks pinned release assets (gh-friendly)
├─ build-config.ps1        # Sample.plist -> EFI/OC/config.plist (deterministic)
├─ build-ssdt/             # SSDT sources (.dsl) + recompiled .aml for review
└─ assets/                 # downloaded artifacts (see download-assets.ps1)
extras/
├─ macserial.exe           # use to regenerate SMBIOS values
├─ USBToolBoxTool/         # Windows USB-mapping tool (run Windows.exe)
└─ iasl.exe                # ACPI compiler for editing SSDTs
```

Rebuild flow (requires network, optionally `$env:GH_TOKEN` for the GitHub API):

```powershell
pwsh -File scripts/download-assets.ps1
pwsh -File scripts/build-config.ps1
scripts\assets\opencore-1.0.7\Utilities\ocvalidate\ocvalidate.exe EFI\OC\config.plist
```

---

## Notes

- **SSDTs** are the proven binaries from the mcezzare reference
  (`SSDT-PLUG` targets `\_PR.CPU0`; `SSDT-EC/-HPET/-PMC` live under `\_SB.PCI0.LPCB`).
  Decompiled `.dsl` sources with the same logic are kept in `scripts/build-ssdt`. To
  recompile with the current `iasl` run:
  `iasl.exe -oa <file>.dsl` and keep the new `.aml` in `EFI/OC/ACPI`.
- **OpenCanopy theme**: Resources are the official `GoldenGate` assets from
  `acidanthera/OcBinaryData`. `PickerVariant = Auto` selects them when
  `PickerMode = External`.
- **Wi-Fi kext is OS-specific**: `AirportItlwm` is version-pinned per macOS major.
  This repo ships the **Monterey** build (v2.3.0). Upgrading macOS to a newer major
  version requires re-downloading the matching `AirportItlwm` build from
  [OpenIntelWireless/itlwm](https://github.com/OpenIntelWireless/itlwm/releases) —
  `scripts/download-assets.ps1` will fetch the Monterey build by default.
- **Audio device via HDMI/DP**: layout-id 11 drives the ALC255 codec; the UHD 630
  HDMI audio is handled by AppleALC/WhateverGreen via `hda-gfx` properties.

## Credits

- [mcezzare/hackintosh-optiplex-3070](https://github.com/mcezzare/hackintosh-optiplex-3070)
  — base config, SSDTs, BIOS settings, iMac19,1 determination
- [pdff/Hackintosh-Dell-Optiplex3070SFF](https://github.com/pdff/Hackintosh-Dell-Optiplex3070SFF)
  — `setup_var` offsets (`0x8DC` DVMT, `0x5BE` CFG Lock)
- [acidanthera/OpenCorePkg](https://github.com/acidanthera/OpenCorePkg)
  + [corpnewt/GenSMBIOS](https://github.com/corpnewt/GenSMBIOS)
- [OpenIntelWireless/itlwm](https://github.com/OpenIntelWireless/itlwm)
  (AirportItlwm Monterey build)
- [USBToolBox/kext](https://github.com/USBToolBox/kext) + [tool](https://github.com/USBToolBox/tool)