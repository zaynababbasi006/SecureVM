# SecureVM: Instructions

Complete guide to setting up, running and using SecureVM, a bank-style ATM simulator built on a stack-based virtual machine in 8086 assembly.

## 1. Requirements

- Windows PC
- [EMU8086](https://emu8086-microprocessor-emulator.en.softonic.com/) (8086 emulator and assembler)
- The project file `SecureVMproject.asm`

## 2. Setup and run

1. Download `SecureVMproject.asm` from this repository.
2. Open EMU8086 and choose **File → Open**, then select the file.
3. Click **compile**. It should report no errors.
4. Click **emulate**, then **run**. The program opens in the emulator window.

## 3. Logging in

| Field | Default value |
|-------|---------------|
| Username | `user` |
| Password | `1234` |

- The password shows as `*` while you type. Backspace works if you mistype.
- You get **3 attempts**. Each wrong attempt is recorded in the security log.
- After 3 wrong attempts the account is **blocked**, even if you close and reopen the program.

### Unblocking (admin recovery)

1. Run the program. The "ACCOUNT BLOCKED" screen asks for an **admin unlock code**.
2. The administrator enters the code. It is provided separately and is not listed in this public repository.
3. The program shows **new login credentials** (a new username and password). Note them down.
4. Press any key, then log in again with the new credentials. The old ones no longer work.

A wrong admin code closes the program and the account stays blocked.

## 4. Main menu

| Key | Option | What it does |
|-----|--------|--------------|
| 1 | Check balance | Shows the current balance |
| 2 | Deposit | Adds money (Rs 1 to 9999) |
| 3 | Withdraw | Takes money out (Rs 1 to 9999, subject to the rules below) |
| 4 | Transaction History | Shows all saved transactions with date and time |
| 5 | Security log | Shows failed logins, tamper alerts and blocked actions |
| 0 | Exit | Closes the program and shows how many attacks were blocked |

The starting balance is **Rs 5000**.

## 5. How the virtual machine works

Every balance, deposit and withdrawal runs as a small program on a stack-based virtual machine. Each instruction is printed on screen as it runs.

| Instruction | Meaning |
|-------------|---------|
| `LOAD` | Put the balance on the stack |
| `INPUT` | Put the entered amount on the stack |
| `ADD` | Add the amount to the balance (deposit) |
| `SUB` | Subtract the amount from the balance (withdraw) |
| `STORE` | Save the new balance |
| `PRINT` | Show the balance |
| `HALT` | Stop the program |

`STORE` only works if the value passed through a safe `ADD` or `SUB` first. This stops unauthorized balance changes.

## 6. Security rules (attack detection)

The VM blocks the action and records it when:

| Situation | Message |
|-----------|---------|
| Amount is empty, zero, non-numeric or more than 4 digits | Invalid amount |
| Withdrawal is larger than the balance | Insufficient balance |
| Withdrawal is more than Rs 3000 | Limit is Rs 3000 per withdrawal |
| More than 3 withdrawals in one run | Fraud alert, only 3 withdrawals allowed |
| A deposit would push the balance above Rs 60000 | Balance limit is Rs 60000 |
| The balance is stored without passing the safe checks | Unauthorized balance change |

The total number of blocked actions is shown when you exit.

## 7. Transaction history and file integrity

- Each successful deposit or withdrawal is saved to `receipt.txt`, for example:
  `DEPOSIT  Rs 00500   BALANCE Rs 05500  21/12/2026 09:56`
- The date and time come from the PC clock.
- After every save, a hidden **checksum** of the file is stored in `wdchk.dat`.
- Before each deposit, withdrawal and history view, the checksum is checked again.
- If `receipt.txt` was edited outside the program, a **red tamper alert** appears, the action is blocked and the event is logged.
- `receipt.txt` starts fresh every time the program is run.

## 8. Files created while running

| File | Purpose |
|------|---------|
| `receipt.txt` | Transaction history |
| `wdchk.dat` | Hidden checksum of `receipt.txt` |
| `lock.dat` | Account lock state, plus the current username and password |

These files are created in the emulator's working folder (usually `C:\emu8086\MyBuild\`).

## 9. Troubleshooting

- **"file does not exist: lock.dat" popup on the first run:** click OK. The program creates the file and the message does not appear again.
- **Account blocked and no admin code:** contact the administrator.
- **Reset to default login (`user` / `1234`):** delete `lock.dat` from the emulator's working folder.
- **Compile errors:** make sure the whole file was copied and that the `.asm` file was not changed.

## 10. Known limitations

- Files such as `lock.dat` can be deleted by hand, because DOS has no real file protection.
- New credentials come from the system clock, so they are not truly random.
- The XOR scheme hides data from casual viewing, not from a determined attacker. This is a lab project, not production security.
