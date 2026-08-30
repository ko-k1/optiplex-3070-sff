param(
    [string]$SamplePath = (Join-Path $PSScriptRoot 'assets\Sample.plist'),
    [string]$OutputPath  = (Join-Path $PSScriptRoot '..\EFI\OC\config.plist')
)

$ErrorActionPreference = 'Stop'

[xml]$doc = Get-Content -LiteralPath $SamplePath -Raw
$root = $doc.DocumentElement.ChildNodes | Where-Object { $_.NodeType -eq 'Element' -and $_.Name -eq 'dict' } | Select-Object -First 1

function Find-Section([string]$name) {
    foreach ($node in $root.ChildNodes) {
        if ($node.NodeType -eq 'Element' -and $node.Name -eq 'key' -and $node.InnerText -eq $name) {
            return $node.NextSibling
        }
    }
    Write-Error "section not found: $name"
    return $null
}

function Find-Key([System.Xml.XmlElement]$parent, [string]$key) {
    foreach ($node in $parent.ChildNodes) {
        if ($node.NodeType -eq 'Element' -and $node.Name -eq 'key' -and $node.InnerText -eq $key) {
            return $node
        }
    }
    return $null
}

function Set-Scalar([System.Xml.XmlElement]$parent, [string]$key, [string]$xml) {
    $k = Find-Key $parent $key
    if ($null -eq $k) { Write-Output "WARN: missing key '$key'"; return }
    $v = $k.NextSibling
    $parent.RemoveChild($v) | Out-Null
    $frag = $doc.CreateDocumentFragment()
    $frag.InnerXml = $xml
    $parent.InsertAfter($frag, $k) | Out-Null
}

function Replace-Container([System.Xml.XmlElement]$container, [string]$xml) {
    $frag = $doc.CreateDocumentFragment()
    $frag.InnerXml = $xml
    $container.ParentNode.ReplaceChild($frag, $container) | Out-Null
}

function Remove-Key([System.Xml.XmlElement]$parent, [string]$key) {
    $k = Find-Key $parent $key
    if ($null -ne $k) {
        $v = $k.NextSibling
        $parent.RemoveChild($k) | Out-Null
        $parent.RemoveChild($v) | Out-Null
    }
}

# --- strip #WARNING placeholders ---
foreach ($node in @($root.ChildNodes)) {
    if ($node.NodeType -eq 'Element' -and $node.Name -eq 'key' -and $node.InnerText -like '#*') {
        $nxt = $node.NextSibling
        $root.RemoveChild($node) | Out-Null
        $root.RemoveChild($nxt) | Out-Null
    }
}

# ===== ACPI =====
$acpi = Find-Section 'ACPI'
Replace-Container (Find-Key $acpi 'Add').NextSibling @'
<array>
<dict><key>Comment</key><string>Dell OptiPlex 3070 SSDT-AWAC</string><key>Enabled</key><true/><key>Path</key><string>SSDT-AWAC.aml</string></dict>
<dict><key>Comment</key><string>Dell OptiPlex 3070 SSDT-EC</string><key>Enabled</key><true/><key>Path</key><string>SSDT-EC.aml</string></dict>
<dict><key>Comment</key><string>Dell OptiPlex 3070 SSDT-HPET</string><key>Enabled</key><true/><key>Path</key><string>SSDT-HPET.aml</string></dict>
<dict><key>Comment</key><string>Dell OptiPlex 3070 SSDT-PLUG</string><key>Enabled</key><true/><key>Path</key><string>SSDT-PLUG.aml</string></dict>
<dict><key>Comment</key><string>Dell OptiPlex 3070 SSDT-PMC</string><key>Enabled</key><true/><key>Path</key><string>SSDT-PMC.aml</string></dict>
</array>
'@
Replace-Container (Find-Key $acpi 'Delete').NextSibling '<array/>'
Replace-Container (Find-Key $acpi 'Patch').NextSibling '<array/>'
Set-Scalar (Find-Key $acpi 'Quirks').NextSibling 'ResetLogoStatus' '<true/>'

# ===== Booter =====
$booter = Find-Section 'Booter'
Replace-Container (Find-Key $booter 'MmioWhitelist').NextSibling '<array/>'
Replace-Container (Find-Key $booter 'Patch').NextSibling '<array/>'
$bq = (Find-Key $booter 'Quirks').NextSibling
Set-Scalar $bq 'AvoidRuntimeDefrag' '<true/>'
Set-Scalar $bq 'DevirtualiseMmio' '<true/>'
Set-Scalar $bq 'EnableSafeModeSlide' '<true/>'
Set-Scalar $bq 'EnableWriteUnprotector' '<true/>'
Set-Scalar $bq 'ProtectSecureBoot' '<false/>'
Set-Scalar $bq 'ProtectUefiServices' '<true/>'
Set-Scalar $bq 'ProvideCustomSlide' '<true/>'
Set-Scalar $bq 'RebuildAppleMemoryMap' '<true/>'
Set-Scalar $bq 'ResizeAppleGpuBars' '<integer>-1</integer>'
Set-Scalar $bq 'SetupVirtualMap' '<true/>'
Set-Scalar $bq 'SyncRuntimePermissions' '<true/>'

# ===== DeviceProperties =====
$dp = Find-Section 'DeviceProperties'
Replace-Container (Find-Key $dp 'Add').NextSibling @'
<dict>
<key>PciRoot(0x0)/Pci(0x1F,0x3)</key>
<dict>
<key>AAPL,slot-name</key><string>Internal@0,31,3</string>
<key>device_type</key><string>Audio device</string>
<key>hda-gfx</key><string>onboard-1</string>
<key>layout-id</key><data>CwAAAA==</data>
<key>model</key><string>Cannon Lake PCH cAVS</string>
</dict>
<key>PciRoot(0x0)/Pci(0x2,0x0)</key>
<dict>
<key>AAPL,ig-platform-id</key><data>BwCbPg==</data>
<key>AAPL,slot-name</key><string>Internal@0,2,0</string>
<key>device-id</key><data>mz4AAA==</data>
<key>device_type</key><string>VGA compatible controller</string>
<key>disable-external-gpu</key><data>AQAAAA==</data>
<key>framebuffer-con0-busid</key><data>AQAAAA==</data>
<key>framebuffer-con0-enable</key><data>AQAAAA==</data>
<key>framebuffer-con0-pipe</key><data>EgAAAA==</data>
<key>framebuffer-con0-type</key><data>AAgAAA==</data>
<key>framebuffer-con1-busid</key><data>AgAAAA==</data>
<key>framebuffer-con1-enable</key><data>AQAAAA==</data>
<key>framebuffer-con1-pipe</key><data>EgAAAA==</data>
<key>framebuffer-con1-type</key><data>AAgAAA==</data>
<key>framebuffer-con2-busid</key><data>AAAAAA==</data>
<key>framebuffer-con2-enable</key><data>AQAAAA==</data>
<key>framebuffer-con2-index</key><data>/////w==</data>
<key>framebuffer-con2-pipe</key><data>EgAAAA==</data>
<key>framebuffer-con2-type</key><data>AQAAAA==</data>
<key>framebuffer-fbmem</key><data>AACQAA==</data>
<key>framebuffer-patch-enable</key><data>AQAAAA==</data>
<key>framebuffer-stolenmem</key><data>AAAwAQ==</data>
<key>hda-gfx</key><string>onboard-1</string>
<key>model</key><string>Intel UHD Graphics 630</string>
</dict>
</dict>
'@
Replace-Container (Find-Key $dp 'Delete').NextSibling '<dict/>'

# ===== Kernel =====
$kernel = Find-Section 'Kernel'
$kexts = @'
<array>
<dict><key>Arch</key><string>Any</string><key>BundlePath</key><string>Lilu.kext</string><key>Comment</key><string>Patch engine</string><key>Enabled</key><true/><key>ExecutablePath</key><string>Contents/MacOS/Lilu</string><key>MaxKernel</key><string></string><key>MinKernel</key><string></string><key>PlistPath</key><string>Contents/Info.plist</string></dict>
<dict><key>Arch</key><string>Any</string><key>BundlePath</key><string>VirtualSMC.kext</string><key>Comment</key><string>SMC emulation</string><key>Enabled</key><true/><key>ExecutablePath</key><string>Contents/MacOS/VirtualSMC</string><key>MaxKernel</key><string></string><key>MinKernel</key><string></string><key>PlistPath</key><string>Contents/Info.plist</string></dict>
<dict><key>Arch</key><string>Any</string><key>BundlePath</key><string>SMCProcessor.kext</string><key>Comment</key><string>CPU sensors</string><key>Enabled</key><true/><key>ExecutablePath</key><string>Contents/MacOS/SMCProcessor</string><key>MaxKernel</key><string></string><key>MinKernel</key><string></string><key>PlistPath</key><string>Contents/Info.plist</string></dict>
<dict><key>Arch</key><string>Any</string><key>BundlePath</key><string>SMCSuperIO.kext</string><key>Comment</key><string>Fan/LPC sensors</string><key>Enabled</key><true/><key>ExecutablePath</key><string>Contents/MacOS/SMCSuperIO</string><key>MaxKernel</key><string></string><key>MinKernel</key><string></string><key>PlistPath</key><string>Contents/Info.plist</string></dict>
<dict><key>Arch</key><string>Any</string><key>BundlePath</key><string>WhateverGreen.kext</string><key>Comment</key><string>Intel graphics fixes</string><key>Enabled</key><true/><key>ExecutablePath</key><string>Contents/MacOS/WhateverGreen</string><key>MaxKernel</key><string></string><key>MinKernel</key><string></string><key>PlistPath</key><string>Contents/Info.plist</string></dict>
<dict><key>Arch</key><string>Any</string><key>BundlePath</key><string>AppleALC.kext</string><key>Comment</key><string>Audio layout-id 11</string><key>Enabled</key><true/><key>ExecutablePath</key><string>Contents/MacOS/AppleALC</string><key>MaxKernel</key><string></string><key>MinKernel</key><string></string><key>PlistPath</key><string>Contents/Info.plist</string></dict>
<dict><key>Arch</key><string>Any</string><key>BundlePath</key><string>RestrictEvents.kext</string><key>Comment</key><string>SMBIOS/spoof tweaks</string><key>Enabled</key><true/><key>ExecutablePath</key><string>Contents/MacOS/RestrictEvents</string><key>MaxKernel</key><string></string><key>MinKernel</key><string></string><key>PlistPath</key><string>Contents/Info.plist</string></dict>
<dict><key>Arch</key><string>Any</string><key>BundlePath</key><string>NVMeFix.kext</string><key>Comment</key><string>NVMe power/APST</string><key>Enabled</key><true/><key>ExecutablePath</key><string>Contents/MacOS/NVMeFix</string><key>MaxKernel</key><string></string><key>MinKernel</key><string></string><key>PlistPath</key><string>Contents/Info.plist</string></dict>
<dict><key>Arch</key><string>Any</string><key>BundlePath</key><string>RealtekRTL8111.kext</string><key>Comment</key><string>Ethernet</string><key>Enabled</key><true/><key>ExecutablePath</key><string>Contents/MacOS/RealtekRTL8111</string><key>MaxKernel</key><string></string><key>MinKernel</key><string></string><key>PlistPath</key><string>Contents/Info.plist</string></dict>
<dict><key>Arch</key><string>x86_64</string><key>BundlePath</key><string>AirportItlwm.kext</string><key>Comment</key><string>Intel Wi-Fi (native AirPort, Monterey build)</string><key>Enabled</key><true/><key>ExecutablePath</key><string>Contents/MacOS/AirportItlwm</string><key>MaxKernel</key><string></string><key>MinKernel</key><string></string><key>PlistPath</key><string>Contents/Info.plist</string></dict>
<dict><key>Arch</key><string>Any</string><key>BundlePath</key><string>IntelBluetoothFirmware.kext</string><key>Comment</key><string>Intel Bluetooth firmware upload</string><key>Enabled</key><true/><key>ExecutablePath</key><string>Contents/MacOS/IntelBluetoothFirmware</string><key>MaxKernel</key><string></string><key>MinKernel</key><string></string><key>PlistPath</key><string>Contents/Info.plist</string></dict>
<dict><key>Arch</key><string>Any</string><key>BundlePath</key><string>BlueToolFixup.kext</string><key>Comment</key><string>BT firmware loader</string><key>Enabled</key><true/><key>ExecutablePath</key><string>Contents/MacOS/BlueToolFixup</string><key>MaxKernel</key><string></string><key>MinKernel</key><string></string><key>PlistPath</key><string>Contents/Info.plist</string></dict>
<dict><key>Arch</key><string>Any</string><key>BundlePath</key><string>USBToolBox.kext</string><key>Comment</key><string>USB injector (toolbox personality)</string><key>Enabled</key><true/><key>ExecutablePath</key><string>Contents/MacOS/USBToolBox</string><key>MaxKernel</key><string></string><key>MinKernel</key><string></string><key>PlistPath</key><string>Contents/Info.plist</string></dict>
<dict><key>Arch</key><string>Any</string><key>BundlePath</key><string>UTBDefault.kext</string><key>Comment</key><string>USB default personality</string><key>Enabled</key><true/><key>ExecutablePath</key><string></string><key>MaxKernel</key><string></string><key>MinKernel</key><string></string><key>PlistPath</key><string>Contents/Info.plist</string></dict>
</array>
'@
Replace-Container (Find-Key $kernel 'Add').NextSibling $kexts
Replace-Container (Find-Key $kernel 'Block').NextSibling '<array/>'
Replace-Container (Find-Key $kernel 'Force').NextSibling '<array/>'
Replace-Container (Find-Key $kernel 'Patch').NextSibling '<array/>'
$kq = (Find-Key $kernel 'Quirks').NextSibling
Set-Scalar $kq 'AppleCpuPmCfgLock' '<false/>'
Set-Scalar $kq 'AppleXcpmCfgLock' '<true/>'
Set-Scalar $kq 'CustomSMBIOSGuid' '<true/>'
Set-Scalar $kq 'DisableIoMapper' '<false/>'
Set-Scalar $kq 'DisableLinkeditJettison' '<true/>'
Set-Scalar $kq 'PanicNoKextDump' '<true/>'
Set-Scalar $kq 'PowerTimeoutKernelPanic' '<true/>'
Set-Scalar $kq 'ProvideCurrentCpuInfo' '<false/>'
Set-Scalar $kq 'SetApfsTrimTimeout' '<integer>-1</integer>'
Set-Scalar $kq 'XhciPortLimit' '<false/>'

# ===== Misc =====
$misc = Find-Section 'Misc'
Replace-Container (Find-Key $misc 'BlessOverride').NextSibling '<array/>'
$mBoot = (Find-Key $misc 'Boot').NextSibling
Set-Scalar $mBoot 'HideAuxiliary' '<false/>'
Set-Scalar $mBoot 'PickerAttributes' '<integer>17</integer>'
Set-Scalar $mBoot 'PickerMode' '<string>External</string>'
Set-Scalar $mBoot 'PickerVariant' '<string>Auto</string>'
Set-Scalar $mBoot 'ShowPicker' '<true/>'
Set-Scalar $mBoot 'Timeout' '<integer>5</integer>'
$mDebug = (Find-Key $misc 'Debug').NextSibling
Set-Scalar $mDebug 'DisableWatchDog' '<true/>'
Set-Scalar $mDebug 'DisplayLevel' '<integer>2147483650</integer>'
Set-Scalar $mDebug 'Target' '<integer>67</integer>'
Replace-Container (Find-Key $misc 'Entries').NextSibling '<array/>'
$mSec = (Find-Key $misc 'Security').NextSibling
Set-Scalar $mSec 'AllowSetDefault' '<false/>'
Set-Scalar $mSec 'ApECID' '<integer>0</integer>'
Set-Scalar $mSec 'BlacklistAppleUpdate' '<true/>'
Set-Scalar $mSec 'DmgLoading' '<string>Signed</string>'
Set-Scalar $mSec 'ExposeSensitiveData' '<integer>6</integer>'
Set-Scalar $mSec 'ScanPolicy' '<integer>2179331</integer>'
Set-Scalar $mSec 'SecureBootModel' '<string>Default</string>'
Set-Scalar $mSec 'Vault' '<string>Optional</string>'
Replace-Container (Find-Key $misc 'Tools').NextSibling '<array/>'

# ===== NVRAM =====
$nvram = Find-Section 'NVRAM'
$oc = (Find-Key (Find-Key $nvram 'Add').NextSibling '7C436110-AB2A-4BBB-A880-FE41995C9F82').NextSibling
Remove-Key $oc '#INFO (prev-lang:kbd)'
Set-Scalar $oc 'boot-args' '<string>-v keepsyms=1 -ibtcompatbeta igfxonln=1</string>'
Set-Scalar $oc 'csr-active-config' '<data>AAAAAA==</data>'
Set-Scalar $oc 'prev-lang:kbd' '<data>ZW46MjUy</data>'
Set-Scalar $oc 'ForceDisplayRotationInEFI' '<integer>0</integer>'
Set-Scalar $oc 'run-efi-updater' '<string>No</string>'
Set-Scalar $oc 'SystemAudioVolume' '<data>Rg==</data>'
Set-Scalar $nvram 'LegacyOverwrite' '<false/>'
Set-Scalar $nvram 'WriteFlash' '<true/>'

# ===== PlatformInfo =====
$pi = Find-Section 'PlatformInfo'
Set-Scalar $pi 'Automatic' '<true/>'
Set-Scalar $pi 'UpdateSMBIOSMode' '<string>Custom</string>'
$generic = (Find-Key $pi 'Generic').NextSibling
Set-Scalar $generic 'AdviseFeatures' '<false/>'
Set-Scalar $generic 'MLB' '<string>C02029270CDLNV9CB</string>'
Set-Scalar $generic 'MaxBIOSVersion' '<false/>'
Set-Scalar $generic 'ProcessorType' '<integer>0</integer>'
Set-Scalar $generic 'ROM' '<data>xIo7UlYd</data>'
Set-Scalar $generic 'SpoofVendor' '<true/>'
Set-Scalar $generic 'SystemMemoryStatus' '<string>Auto</string>'
Set-Scalar $generic 'SystemProductName' '<string>iMac19,1</string>'
Set-Scalar $generic 'SystemSerialNumber' '<string>C02D30EVJV3Q</string>'
Set-Scalar $generic 'SystemUUID' '<string>c67aaba0-e90c-4e8f-90a0-93b79c3b6670</string>'

# ===== UEFI =====
$uefi = Find-Section 'UEFI'
Replace-Container (Find-Key $uefi 'Drivers').NextSibling @'
<array>
<dict><key>Arguments</key><string></string><key>Comment</key><string></string><key>Enabled</key><true/><key>LoadEarly</key><false/><key>Path</key><string>OpenRuntime.efi</string></dict>
<dict><key>Arguments</key><string></string><key>Comment</key><string></string><key>Enabled</key><true/><key>LoadEarly</key><false/><key>Path</key><string>OpenCanopy.efi</string></dict>
<dict><key>Arguments</key><string></string><key>Comment</key><string></string><key>Enabled</key><true/><key>LoadEarly</key><false/><key>Path</key><string>OpenHfsPlus.efi</string></dict>
</array>
'@
$uOut = (Find-Key $uefi 'Output').NextSibling
Set-Scalar $uOut 'ConsoleMode' '<string>Max</string>'
Set-Scalar $uOut 'Resolution' '<string>Max</string>'
Set-Scalar $uOut 'TextRenderer' '<string>BuiltinGraphics</string>'
Set-Scalar $uOut 'UIScale' '<integer>0</integer>'
$uq = (Find-Key $uefi 'Quirks').NextSibling
Set-Scalar $uq 'ReleaseUsbOwnership' '<true/>'
Set-Scalar $uq 'RequestBootVarRouting' '<true/>'
Set-Scalar $uq 'ResizeGpuBars' '<integer>-1</integer>'
Replace-Container (Find-Key $uefi 'ReservedMemory').NextSibling '<array/>'
Replace-Container (Find-Key $uefi 'Unload').NextSibling '<array/>'

# --- save ---
$settings = New-Object System.Xml.XmlWriterSettings
$settings.Indent = $true
$settings.IndentChars = "`t"
$settings.NewLineChars = "`n"
$settings.NewLineHandling = 'Replace'
$settings.Encoding = New-Object System.Text.UTF8Encoding($false)
$writer = [System.Xml.XmlWriter]::Create($OutputPath, $settings)
$doc.Save($writer)
$writer.Close()

Write-Output "config.plist written: $OutputPath"