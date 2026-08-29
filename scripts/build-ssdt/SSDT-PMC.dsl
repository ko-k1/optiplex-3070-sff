/*
 * Intel ACPI Component Architecture
 * AML/ASL+ Disassembler version 20260408 (32-bit version)
 * Copyright (c) 2000 - 2026 Intel Corporation
 * 
 * Disassembling to symbolic ASL+ operators
 *
 * Disassembly of C:/repo/hackintosh/scripts/build-ssdt/SSDT-PMC.aml
 *
 * Original Table Header:
 *     Signature        "SSDT"
 *     Length           0x0000019E (414)
 *     Revision         0x02
 *     Checksum         0x24
 *     OEM ID           "DRTNIA"
 *     OEM Table ID     "PMCR"
 *     OEM Revision     0x00001000 (4096)
 *     Compiler ID      "INTL"
 *     Compiler Version 0x20190509 (538510601)
 */
DefinitionBlock ("", "SSDT", 2, "DRTNIA", "PMCR", 0x00001000)
{
    External (_SB_.PCI0.LPC0, DeviceObj)
    External (_SB_.PCI0.LPC_, DeviceObj)
    External (_SB_.PCI0.LPCB, DeviceObj)

    If (CondRefOf (\_SB.PCI0.LPCB))
    {
        Scope (_SB.PCI0.LPCB)
        {
            Device (PMCR)
            {
                Name (_HID, EisaId ("APP9876"))  // _HID: Hardware ID
                Method (_STA, 0, NotSerialized)  // _STA: Status
                {
                    If (_OSI ("Darwin"))
                    {
                        Return (0x0B)
                    }
                    Else
                    {
                        Return (Zero)
                    }
                }

                Name (_CRS, Buffer (0x0E)  // _CRS: Current Resource Settings
                {
                    /* 0000 */  0x86, 0x09, 0x00, 0x01, 0x00, 0x00, 0x00, 0xFE,  // ........
                    /* 0008 */  0x00, 0x00, 0x01, 0x00, 0x79, 0x00               // ....y.
                })
            }
        }
    }

    If (CondRefOf (\_SB.PCI0.LPC0))
    {
        Scope (_SB.PCI0.LPC0)
        {
            Device (PMCR)
            {
                Name (_HID, EisaId ("APP9876"))  // _HID: Hardware ID
                Method (_STA, 0, NotSerialized)  // _STA: Status
                {
                    If (_OSI ("Darwin"))
                    {
                        Return (0x0B)
                    }
                    Else
                    {
                        Return (Zero)
                    }
                }

                Name (_CRS, Buffer (0x0E)  // _CRS: Current Resource Settings
                {
                    /* 0000 */  0x86, 0x09, 0x00, 0x01, 0x00, 0x00, 0x00, 0xFE,  // ........
                    /* 0008 */  0x00, 0x00, 0x01, 0x00, 0x79, 0x00               // ....y.
                })
            }
        }
    }

    If (CondRefOf (\_SB.PCI0.LPC))
    {
        Scope (_SB.PCI0.LPC)
        {
            Device (PMCR)
            {
                Name (_HID, EisaId ("APP9876"))  // _HID: Hardware ID
                Method (_STA, 0, NotSerialized)  // _STA: Status
                {
                    If (_OSI ("Darwin"))
                    {
                        Return (0x0B)
                    }
                    Else
                    {
                        Return (Zero)
                    }
                }

                Name (_CRS, Buffer (0x0E)  // _CRS: Current Resource Settings
                {
                    /* 0000 */  0x86, 0x09, 0x00, 0x01, 0x00, 0x00, 0x00, 0xFE,  // ........
                    /* 0008 */  0x00, 0x00, 0x01, 0x00, 0x79, 0x00               // ....y.
                })
            }
        }
    }
}

