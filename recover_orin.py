#!/usr/bin/env python3

# Script to recover the Orin from being stuck booting recovery, see SER-16806 for details.
# Usage: intended to be run from a NUC that's connected to the Orin debug serial port.

import time
import serial
import glob
import sys

def pick_serial_port(pattern='/dev/tty.usbserial-AU06P*'):
    ports = glob.glob(pattern)
    if not ports:
        print(f"No Orin serial port found matching {pattern}")
        sys.exit(1)

    if len(ports) == 1:
        print(f"Using serial port: {ports[0]}")
        return ports[0]

    print("Multiple serial ports found:")
    for i, port in enumerate(ports):
        print(f"[{i}] {port}")

    while True:
        choice = input(f"Select a port [0-{len(ports)-1}]: ").strip()
        if choice.isdigit() and 0 <= int(choice) < len(ports):
            return ports[int(choice)]
        print("Invalid selection. Try again.")

port = pick_serial_port()

print(f"Using serial port: {port}")

with serial.Serial(port, 115200, timeout=0.5) as ser:
  ser.write(b'\n');
  resp=ser.read(100)
  if b'bash-5.0' in resp:
    print("Yup, we're in recovery, this is likely SER-16806")

  ser.write(b'mount -t efivarfs none /sys/firmware/efi/efivars/\n')
  ser.write(b'cd /sys/firmware/efi/efivars/\n')
  ser.write(b'xxd RootfsStatusSlotA-781e084c-a330-417c-b678-38e696380cb9\n')

  resp=ser.read(500)
  print(resp)
  if b"00000000: 0700 0000 ff00 0000" in resp:
    print("Yup, we're really likely SER-16806")
  else:
    print("unexpected response, something else is up. Please reach out to oncall")
    exit(1)

  print("restoring normal boot")
  ser.write(r'printf "\x07\x00\x00\x00\x00\x00\x00\x00" > /tmp/var_tmp.bin'.encode())
  ser.write(b'\n')
  ser.write(b'chattr -i RootfsStatusSlotA-781e084c-a330-417c-b678-38e696380cb9\n')
  ser.write(b'dd if=/tmp/var_tmp.bin of=RootfsStatusSlotA-781e084c-a330-417c-b678-38e696380cb9 bs=8;sync\n')
  ser.write(b'xxd RootfsStatusSlotA-781e084c-a330-417c-b678-38e696380cb9\n')
  ser.write(b'chattr +i RootfsStatusSlotA-781e084c-a330-417c-b678-38e696380cb9\n')
  ser.write(b'cd /\n')
  ser.write(b'umount /sys/firmware/efi/efivars/\n')
  time.sleep(5)
  ser.write(b'reboot\n')

  print(str(ser.read(500)))
  print("rebooting...")
  time.sleep(30)
  ser.reset_input_buffer()

  ser.write(b'\n')
  expected_login=b's1-7-0'
  resp=ser.read_until(expected=expected_login)
  if expected_login in resp:
    print("Looks like we're back up!")