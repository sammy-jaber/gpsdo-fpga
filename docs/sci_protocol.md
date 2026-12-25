# SCI protocol

Serial Command Interface for reading status and writing settings in the GPSDO FPGA.

## Line settings

| Setting   | Value          |
|-----------|----------------|
| Baud rate | 115200         |
| Format    | 8 data bits, no parity, 1 stop bit (8N1) |
| Bit order | Least significant bit first (standard UART) |

## Registers

- Address is 1 byte, so up to 256 registers (0x00 to 0xFF).
- Every register is 32 bits (4 bytes).
- Multi-byte values are sent most significant byte first.

## Commands

### Peek (read a register)

| Byte | Value | Meaning        |
|------|-------|----------------|
| 0    | 0x52  | `R`            |
| 1    | addr  | Register address |

Reply on success:

| Byte | Value | Meaning        |
|------|-------|----------------|
| 0    | 0x4B  | `K`            |
| 1    | addr  | Address echoed |
| 2-5  | data  | Register value, MSB first |

### Poke (write a register)

| Byte | Value | Meaning        |
|------|-------|----------------|
| 0    | 0x57  | `W`            |
| 1    | addr  | Register address |
| 2-5  | data  | New value, MSB first |

Reply on success:

| Byte | Value | Meaning |
|------|-------|---------|
| 0    | 0x4B  | `K`     |

### Error reply

Any failed command gets a single byte:

| Byte | Value | Meaning |
|------|-------|---------|
| 0    | 0x45  | `E`     |

Every reply starts with `K` or `E`, so the script always reads one status byte
first. This avoids confusing an error with a peek of address 0x45.

## Errors

The decoder replies `E` and returns to waiting for a command when:

1. The first byte is not `R` or `W` (unknown command).
2. The address does not exist.
3. A poke targets a read-only register.
4. A command stalls part way through (timeout, see below).

A byte with a bad stop bit is dropped by `uart_rx`, so the decoder sees it as a
short command, which the timeout catches.

## Timeout

If the next byte of a command does not arrive within 10 ms, the decoder
abandons the command, replies `E` and waits for a new command.

The timeout is fixed, not a setting. At 115200 baud one byte takes about
87 µs, so a whole six-byte poke takes about 0.5 ms and 10 ms leaves plenty of
headroom.

## Register map

To be filled in as blocks are built.

| Address | Name         | Access | Reset value | Description |
|---------|--------------|--------|-------------|-------------|
| 0x00    | id           | R      | 0x47505344  | Fixed ID, "GPSD" in ASCII, to check the link works |
| 0x01    | pps_width_us | R/W    | 100000      | PPS output width in µs (0 turns it off) |

## Status

There is no status stream. The FPGA only transmits in reply to a command, so
replies never clash with anything else on the TX line. The Python script polls
the registers it needs, for example once a second.

A stream sent after each PPS could be added later for long logging runs.