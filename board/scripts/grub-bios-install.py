#!/usr/bin/env python3
"""
Install GRUB2 BIOS boot code into a GPT disk image.

Equivalent to grub-bios-setup but works on raw image files without
needing a loop device or root access.

grub-mkimage -O i386-pc produces core.img (= diskboot.img + compressed core).
boot.img is the separate 512-byte MBR bootstrap from the GRUB build.

This script:
1. Writes core.img to the BIOS boot partition
2. Patches the block list in diskboot.img (first sector of core.img)
3. Writes boot.img to the MBR (first 440 bytes, preserving GPT)
4. Patches boot.img with the LBA of core.img
"""

import struct
import sys

KERNEL_SECTOR_OFFSET = 0x5C  # boot.img: LBA of core.img's first sector
SECTOR_SIZE = 512
GPT_HEADER_LBA = 1
BLOCKLIST_OFFSET = SECTOR_SIZE - 12  # 0x1F4: block list in diskboot.img

# GPT partition type UUID for BIOS boot partition
BIOS_BOOT_TYPE_UUID = bytes([
    0x48, 0x61, 0x68, 0x21, 0x49, 0x64, 0x6F, 0x6E,
    0x74, 0x4E, 0x65, 0x65, 0x64, 0x45, 0x46, 0x49
])


def find_bios_boot_partition(disk):
    """Find the BIOS boot partition in the GPT and return its start LBA."""
    disk.seek(GPT_HEADER_LBA * SECTOR_SIZE)
    gpt_header = disk.read(SECTOR_SIZE)

    if gpt_header[:8] != b'EFI PART':
        raise RuntimeError("Not a GPT disk (no EFI PART signature)")

    partition_entry_lba = struct.unpack_from('<Q', gpt_header, 72)[0]
    num_partition_entries = struct.unpack_from('<I', gpt_header, 80)[0]
    partition_entry_size = struct.unpack_from('<I', gpt_header, 84)[0]

    disk.seek(partition_entry_lba * SECTOR_SIZE)
    for i in range(num_partition_entries):
        entry = disk.read(partition_entry_size)
        if entry[:16] == BIOS_BOOT_TYPE_UUID:
            start_lba = struct.unpack_from('<Q', entry, 32)[0]
            end_lba = struct.unpack_from('<Q', entry, 40)[0]
            return start_lba, end_lba

    raise RuntimeError("No BIOS boot partition found")


def main():
    if len(sys.argv) != 4:
        print(f"Usage: {sys.argv[0]} <boot.img> <core.img> <disk.img>", file=sys.stderr)
        print("  boot.img:  GRUB MBR bootstrap (512 bytes, from grub-core/boot.img)", file=sys.stderr)
        print("  core.img:  grub-mkimage output (= grub.img from buildroot)", file=sys.stderr)
        print("  disk.img:  GPT disk image with a BIOS boot partition", file=sys.stderr)
        sys.exit(1)

    boot_img_path = sys.argv[1]
    core_img_path = sys.argv[2]
    disk_img_path = sys.argv[3]

    with open(boot_img_path, 'rb') as f:
        boot_img = bytearray(f.read())
    with open(core_img_path, 'rb') as f:
        core_img = bytearray(f.read())

    if len(boot_img) != SECTOR_SIZE:
        raise RuntimeError(f"boot.img must be {SECTOR_SIZE} bytes (got {len(boot_img)})")

    core_img_sectors = (len(core_img) + SECTOR_SIZE - 1) // SECTOR_SIZE

    with open(disk_img_path, 'r+b') as disk:
        bios_start_lba, bios_end_lba = find_bios_boot_partition(disk)
        bios_size_sectors = bios_end_lba - bios_start_lba + 1

        print(f"BIOS boot partition: LBA {bios_start_lba}-{bios_end_lba} "
              f"({bios_size_sectors} sectors)", file=sys.stderr)
        print(f"core.img: {len(core_img)} bytes ({core_img_sectors} sectors)", file=sys.stderr)

        if core_img_sectors > bios_size_sectors:
            raise RuntimeError(
                f"core.img ({core_img_sectors} sectors) doesn't fit in "
                f"BIOS boot partition ({bios_size_sectors} sectors)")

        # Patch diskboot.img block list (first sector of core.img)
        # Tells diskboot.img where to load the remaining sectors
        remaining_sectors = core_img_sectors - 1
        existing_segment = struct.unpack_from('<H', core_img, BLOCKLIST_OFFSET + 10)[0]
        struct.pack_into('<Q', core_img, BLOCKLIST_OFFSET, bios_start_lba + 1)
        struct.pack_into('<H', core_img, BLOCKLIST_OFFSET + 8, remaining_sectors)
        struct.pack_into('<H', core_img, BLOCKLIST_OFFSET + 10, existing_segment)

        # Write patched core.img to BIOS boot partition
        disk.seek(bios_start_lba * SECTOR_SIZE)
        disk.write(core_img)

        # Patch boot.img: set LBA of diskboot.img (first sector of core.img)
        struct.pack_into('<Q', boot_img, KERNEL_SECTOR_OFFSET, bios_start_lba)

        # Write boot.img to MBR (first 440 bytes, preserve partition table)
        disk.seek(0)
        disk.write(boot_img[:440])

        print(f"Installed GRUB BIOS boot code (core at LBA {bios_start_lba}, "
              f"{remaining_sectors} remaining sectors, segment=0x{existing_segment:04x})",
              file=sys.stderr)


if __name__ == '__main__':
    main()
