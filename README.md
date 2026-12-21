# SecureVM

A bank-style ATM simulator built on a small **stack-based virtual machine**, written in 8086 assembly (EMU8086). Every transaction runs through the VM, which blocks unsafe actions and logs attacks.

## Features

- **Secure login**: password is masked on screen and stored XOR-encrypted, never in plain text. Backspace is supported.
- **Persistent lockout**: 3 wrong passwords block the account, even after restarting the program. The block is stored in `lock.dat`.
- **Admin unlock**: a valid admin code unlocks the account and issues new login credentials, which are shown once.
- **Stack VM**: balance, deposit and withdraw run as VM programs (`LOAD`, `INPUT`, `ADD`, `SUB`, `STORE`, `PRINT`, `HALT`) and each instruction is shown as it runs.
- **Attack detection**: the VM blocks invalid amounts, insufficient balance, withdrawals over Rs 3000, more than 3 withdrawals (fraud alert), balances over Rs 60000, and unauthorized balance changes.
- **Transaction history**: each transaction is saved to `receipt.txt` with its date and time (from the DOS clock).
- **File integrity**: a checksum of `receipt.txt` is verified before each transaction and before showing history. If the file was edited, the program shows a red tamper alert and blocks the action.
- **Security log**: failed logins, tamper events and VM blocks are recorded and can be viewed from the menu.

## Run it

1. Open `securevm.asm` in [EMU8086](https://emu8086-microprocessor-emulator.en.softonic.com/).
2. Click **compile**, then **run**.
3. Default login: username `user`, password `1234`.

## Files created at runtime

| File | Purpose |
|------|---------|
| `receipt.txt` | Transaction history (recreated on each run) |
| `wdchk.dat` | Hidden checksum of `receipt.txt` |
| `lock.dat` | Lock state plus current username and password |

These are listed in `.gitignore` and should not be committed.

## Known limitations

- Lockout and checksum files can be deleted by hand, because DOS has no real file protection.
- New credentials are generated from the system clock, so they are not truly random.
- The XOR scheme hides data from casual viewing, not from a determined attacker. This is a lab project, not production security.
