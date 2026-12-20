#!/usr/bin/env python3
r"""Turn off the RGB LEDs on the Gigabyte B450 AORUS PRO.

The board's lighting is driven by an IT8295 RGB controller on the FCH
SMBus (I2C address 0x68).  The kernel's i2c_piix4 driver cannot bind on
this board because the ACPI firmware claims the SMBus I/O region
(\GSA1.SMBI), so this script talks to the SMBus host controller through
/dev/port, mirroring the kernel driver's piix4_access() and
piix4_transaction() routines.

Every LED slot gets mode "static", brightness 0 and colour black; a
brightness of 0 is what actually switches the LEDs off.  Finally the
apply command is sent.  Must run as root.
"""

import os
import sys
import time

SMBUS_BASE = 0x0B00     # FCH SMBus port 0 I/O base
DEVICE = 0x68          # IT8295 RGB controller

# SMBus host controller registers (offsets from SMBUS_BASE)
HSTSTS, _, HSTCNT, HSTCMD, HSTADD, DAT0, DAT1, BLKDAT, SLVCNT = range(9)

# FCH PM DecodeEn: SMBus0Sel is bits 4:3 (0 = SMBus port 0)
FCH_PM_DECODEEN = 0xFED80302
SMBUS0SEL_MASK = 0x18

# I2C/SMBus protocol values used by the host controller
SMBUS_BLOCK_DATA = 0x14
SMBUS_WORD_DATA = 0x0C

# IT8295 registers
LED_START_ADDR = 0x20   # 5 blocks of 32 bytes = 10 slots of 16 bytes
APPLY_ADDR = 0x17
APPLY_VALUE = 0x01FF


class Smbus:
    def __init__(self):
        self.fd = os.open("/dev/port", os.O_RDWR)

    def close(self):
        os.close(self.fd)

    def inb(self, port):
        return os.pread(self.fd, 1, port)[0]

    def outb(self, port, value):
        os.pwrite(self.fd, bytes([value & 0xFF]), port)

    def ready(self):
        status = self.inb(SMBUS_BASE + HSTSTS)
        if status:
            self.outb(SMBUS_BASE + HSTSTS, status)
            if self.inb(SMBUS_BASE + HSTSTS):
                raise RuntimeError("SMBus host controller is stuck")

    def transaction(self):
        self.outb(SMBUS_BASE + HSTCNT, self.inb(SMBUS_BASE + HSTCNT) | 0x40)
        time.sleep(0.0003)
        for _ in range(500):
            status = self.inb(SMBUS_BASE + HSTSTS)
            if not status & 0x01:
                break
            time.sleep(0.0003)
        else:
            raise RuntimeError("SMBus timeout")
        error = status & 0x1C
        leftover = self.inb(SMBUS_BASE + HSTSTS)
        if leftover:
            self.outb(SMBUS_BASE + HSTSTS, leftover)
        if error & 0x10:
            raise RuntimeError("SMBus transaction failed")
        if error & 0x08:
            raise RuntimeError("SMBus bus collision")
        if error & 0x04:
            raise RuntimeError("no response from RGB controller")

    def acquire(self):
        value = self.inb(SMBUS_BASE + SLVCNT)
        for _ in range(500):
            self.outb(SMBUS_BASE + SLVCNT, value | 0x10)
            value = self.inb(SMBUS_BASE + SLVCNT)
            if value & 0x10:
                return value
            time.sleep(0.001)
        raise RuntimeError("could not acquire the SMBus semaphore")

    def release(self, value):
        self.outb(SMBUS_BASE + SLVCNT, value | 0x20)

    def block_write(self, addr, command, data):
        self.ready()
        self.outb(SMBUS_BASE + HSTADD, addr << 1)
        self.outb(SMBUS_BASE + HSTCMD, command)
        self.outb(SMBUS_BASE + DAT0, len(data))
        self.inb(SMBUS_BASE + HSTCNT)  # reset SMBBLKDAT
        for byte in data:
            self.outb(SMBUS_BASE + BLKDAT, byte)
        self.outb(SMBUS_BASE + HSTCNT, SMBUS_BLOCK_DATA)
        self.transaction()

    def word_write(self, addr, command, word):
        self.ready()
        self.outb(SMBUS_BASE + HSTADD, addr << 1)
        self.outb(SMBUS_BASE + HSTCMD, command)
        self.outb(SMBUS_BASE + DAT0, word & 0xFF)
        self.outb(SMBUS_BASE + DAT1, word >> 8)
        self.outb(SMBUS_BASE + HSTCNT, SMBUS_WORD_DATA)
        self.transaction()


class PortSelect:
    """Select SMBus port 0 for the duration, like piix4_sb800_port_sel()."""

    def __init__(self):
        self.value = None
        self.fd = None

    def __enter__(self):
        try:
            self.fd = os.open("/dev/mem", os.O_RDWR | os.O_SYNC)
            self.value = os.pread(self.fd, 1, FCH_PM_DECODEEN)[0]
            if self.value & SMBUS0SEL_MASK:
                os.pwrite(self.fd, bytes([self.value & ~SMBUS0SEL_MASK]),
                          FCH_PM_DECODEEN)
        except OSError as error:
            print(f"warning: cannot adjust SMBus port selection: {error}",
                  file=sys.stderr)
        return self

    def __exit__(self, *exc):
        if self.fd is not None:
            if self.value is not None and self.value & SMBUS0SEL_MASK:
                os.pwrite(self.fd, bytes([self.value]), FCH_PM_DECODEEN)
            os.close(self.fd)


def kernel_driver_bound():
    path = "/sys/bus/pci/drivers/piix4_smbus"
    try:
        return any(name.startswith("0000:") for name in os.listdir(path))
    except OSError:
        return False


def main():
    if os.geteuid() != 0:
        sys.exit("must run as root")
    if kernel_driver_bound():
        sys.exit("i2c_piix4 is bound to the SMBus; refusing to drive it "
                 "from userspace")

    slot = bytearray(16)
    slot[1] = 0x04  # mode: static
    slot[2] = 0x00  # brightness: 0 turns the LEDs off
    # RGB (blue/green/red at indexes 4/5/6) stays 0 => black
    pair = bytes(slot) * 2

    smbus = Smbus()
    try:
        with PortSelect():
            semaphore = smbus.acquire()
            try:
                for index in range(5):
                    smbus.block_write(DEVICE, LED_START_ADDR + 2 * index, pair)
                smbus.word_write(DEVICE, APPLY_ADDR, APPLY_VALUE)
            finally:
                smbus.release(semaphore)
    finally:
        smbus.close()

    print("motherboard RGB LEDs turned off")


if __name__ == "__main__":
    main()
