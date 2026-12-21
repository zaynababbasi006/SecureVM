.model small                    
.stack 100h                     

KEYX  equ 5Ah                   ; password chupane ki XOR key
CKKEY equ 5A5Ah                 ; checksum chupane ki XOR key

.data                           
lockb   db '0'                  ; '1' = account block, '0' = theek (lock.dat ka pehla byte)
user    db 'user'              
pass    db 6Bh,68h,69h,6Eh      ; password "1234" XOR 5Ah karke chupa hua
bad     db 0                    ; ghalat input ka flag (1 = ghalat)
tries   db 3                    ; login ki baqi koshishein
balance dw 5000                 ; account balance (shuru mein Rs 5000)
amount  dw 0                    ; user ki likhi hui raqam
wcount  db 0                    ; ab tak kitni withdrawals hui
checked db 0                    ; 1 jab ADD/SUB safe tareeqe se hua
changed db 0                    ; 1 jab STORE kamyab hua
blocked dw 0                    ; block hone wale hamlon ki ginti
stk     dw 4 dup(0)             ; VM ka stack (4 jagah)

; VM instructions: 1=LOAD 2=INPUT 3=ADD 4=SUB 5=STORE 6=PRINT 0=HALT
pbal  db 1,6,0                  ; balance program: LOAD, PRINT, HALT
pdep  db 1,2,3,5,1,6,0          ; deposit program: LOAD,INPUT,ADD,STORE,LOAD,PRINT
pwd   db 1,2,4,5,1,6,0          ; withdraw program: LOAD,INPUT,SUB,STORE,LOAD,PRINT

;file integrity ka data 
f_rec    db 'receipt.txt',0     ; Transaction History file ka naam
f_chk    db 'wdchk.dat',0       ; checksum file ka naam
f_lock   db 'lock.dat',0        ; file: block ki halat + username + password (9 bytes)
admpass  db 6Dh,62h,63h,6Ah     ; admin unlock code XOR 5Ah karke chupa hua (code: 7890)
inbuf    db 16 dup(0)           ; login mein likhe huay haruf yahan jama hote hain
handle   dw 0                   ; khuli file ka DOS handle
hash     dw 0                   ; checksum ka hisaab yahan banta hai
sumw     dw 0                   ; checksum file se parha hua number
file_buf db 128 dup(0)          ; file parhne ka buffer

rhead    db 'TRANSACTION HISTORY ',13,10 ; file ki heading
RHLEN    equ 22                 ; heading ki lambai (bytes)

r_dep    db 'DEPOSIT  Rs '      ; receipt ka lafz: deposit
r_wd     db 'WITHDRAW Rs '      ; receipt ka lafz: withdraw
rline    db 'DEPOSIT  Rs '      ; receipt ki line (type yahan badalti hai)
r_amt    db '00000'             ; raqam ke 5 digit
         db '   BALANCE Rs '    ; "balance" ka lafz
r_bal    db '00000'             ; naye balance ke 5 digit
         db '  '                ; gap
r_date   db 'DD/MM/YYYY'        ; date yahan likhi jayegi
         db ' '                 ; gap
r_time   db 'HH:MM'             ; time yahan likha jayega
         db 13,10               ; nayi line
RLEN     equ 56                 ; ek receipt line ki lambai (pehle 38 thi)

;security log 
log_arr db 8 dup(0)             ; events: 1=galat login 2=file tampered 3=VM ne roka
log_cnt db 0                    ; ab tak kitne events likhe gaye

mtitle db 13,10,'===== SECURE VIRTUAL MACHINE =====',13,10,'           LOGIN$' ; login heading
muser db 13,10,'Username: $'    ; username puchne ka lafz
mpass db 13,10,'Password: $'    ; password puchne ka lafz
mok   db 13,10,'Access granted.$' ; login kamyab
mno   db 13,10,'Wrong username or password.$' ; login nakam
mlock db 13,10,'ALERT: Too many attempts. System locked.',13,10,'Contact admin for new login credentials.$' ; 3 koshishon ke baad lock
mblock db 13,10,'ACCOUNT BLOCKED: too many wrong attempts.',13,10,'Contact admin for new login credentials.$' ; pehle se block
madm  db 13,10,13,10,'Admin unlock code: $'  ; admin se code mango
madeny db 13,10,'Wrong admin code. Access denied.$' ; ghalat admin code
munlk db 13,10,13,10,'Admin code verified. Account unlocked.$' ; admin ne unlock kar diya
mnew  db 13,10,13,10,'Your new login credentials:',13,10,'Username: $' ; naya username
mnew2 db 13,10,'Password: $'      ; naya password
mnew3 db 13,10,13,10,'Please login again with these credentials.$' ; dobara login karo
plainpw db 4 dup(0)               ; naya password (saaf haruf) sirf dikhane ke liye
mkey  db 13,10,13,10,'Press any key to continue...$' ; koi key dabayein
menu  db 13,10,'         SECURE VIRTUAL MACHINE        ' ; menu ki heading
      db 13,10,'1 Check balance'       ; balance dekhna
      db 13,10,'2 Deposit'             ; paisay jama karna
      db 13,10,'3 Withdraw'            ; paisay nikalna
      db 13,10,'4 Transaction History' ; tamam transactions dekhna
      db 13,10,'5 Security log'        ; security events dekhna
      db 13,10,'0 Exit'                ; bahar nikalna
      db 13,10,'Choice: $'             ; choice puchna
mamt  db 13,10,'Amount (1-9999): $'    ; raqam puchna
iload db 13,10,' > LOAD balance$'      ; VM: balance stack par rakho
iin   db 13,10,' > INPUT amount$'      ; VM: raqam stack par rakho
iadd  db 13,10,' > ADD$'               ; VM: jama karo
isub  db 13,10,' > SUB$'               ; VM: minus karo
istor db 13,10,' > STORE balance$'     ; VM: naya balance save karo
mbal  db 13,10,'Balance: Rs $'         ; balance ka lafz
mrep  db 13,10,'Attacks and unsafe actions blocked: $' ; exit par block hui cheezein
eamt  db 13,10,'BLOCKED: Invalid amount$'              ; ghalat raqam
efund db 13,10,'BLOCKED: Insufficient balance$'        ; balance kam hai
elim  db 13,10,'BLOCKED: Limit is Rs 3000 per withdrawal$' ; 3000 se zyada nahi
efrd  db 13,10,'BLOCKED: Fraud alert, only 3 withdrawals allowed$' ; sirf 3 withdrawals
emax  db 13,10,'BLOCKED: Balance limit is Rs 60000$'   ; balance 60000 se zyada nahi
etmp  db 13,10,'BLOCKED: Unauthorized balance change$' ; be-ijazat balance tabdeeli
einv  db 13,10,'Invalid choice.$'                      ; ghalat choice

mrcpt db 13,10,13,10,'TRANSACTION SAVED SUCCESSFULLY :',13,10,'$'   ; transaction save ho gayi
mrall db 13,10,13,10,'       TRANSACTION HISTORY      ',13,10,'$' ; history ki heading
mtamp db 'ALERT: FILE TAMPERED receipt.txt was changed!  INTEGRITY COMPROMISED  ' ; file badli gayi (LAAL rang mein)
TAMPLEN equ 70                  ; upar wali line ke haruf
mcrlf db 13,10,'$'              ; nayi line
mtamp2 db 13,10,'BLOCKED: Request not allowed$'       ; is liye request band
mferr db 13,10,'ALERT: File error$'                   ; file ka masla

mlogt db 13,10,13,10,'      SECURITY LOG       $'      ; log ki heading
mlog0 db 13,10,'No security events recorded yet.$'    ; abhi koi event nahi
mlog1 db 13,10,'[LOG] Failed login attempt$'          ; galat login hua
mlog2 db 13,10,'[LOG] FILE TAMPERED - receipt.txt was changed$' ; file mein cheda-chhaar
mlog3 db 13,10,'[LOG] LOGIN FAILED , System Blocked $'      ; VM ne ghalat kaam roka

.code                           ; yahan se program (code) shuru
main proc                       ; mukhya program
    mov ax,@data                ; data segment ka pata lo
    mov ds,ax                   ; DS ko data segment par set karo
    call login                  ; pehle login karwao
    call init_files             ; naye receipt.txt aur checksum banao
again:                          ; menu yahan se baar baar dikhta hai
    call cls                    ; screen saaf (green on black)
    lea dx,menu                 ; menu ka pata
    call show                   ; menu dikhao
    call key                    ; user ki choice parho
    cmp al,'1'                  ; kya choice 1 hai?
    jne c2                      ; nahi to agli choice dekho
    lea si,pbal                 ; balance wala VM program chuno
    call runvm                  ; VM chalao
    jmp done                    ; kaam khatam, pause par jao

c2: cmp al,'2'                  ; kya choice 2 (deposit) hai?
    jne c3                      ; nahi to agli choice
    call getamt                 ; raqam lo
    jnc d_ok1                   ; raqam theek ho to aage
    jmp wrongamt                ; warna ghalat raqam wala hissa
d_ok1:
    call guard                  ; deposit se PEHLE file verify karo
    jnc d_ok2                   ; file theek ho to aage
    jmp done                    ; tampered ho to rok do
d_ok2:
    lea si,r_dep                ; receipt ka lafz "DEPOSIT"
    call set_type               ; receipt line mein likho
    lea si,pdep                 ; deposit VM program chuno
    call runvm                  ; VM chalao
    call commit                 ; kamyab ho to receipt save karo
    jmp done                    ; pause par jao

c3: cmp al,'3'                  ; kya choice 3 (withdraw) hai?
    jne c4                      ; nahi to agli choice
    call getamt                 ; raqam lo
    jnc w_ok1                   ; raqam theek ho to aage
    jmp wrongamt                ; warna ghalat raqam wala hissa
w_ok1:
    call guard                  ; withdrawal se PEHLE file verify karo
    jnc w_ok2                   ; file theek ho to aage
    jmp done                    ; tampered ho to rok do
w_ok2:
    lea si,r_wd                 ; receipt ka lafz "WITHDRAW"
    call set_type               ; receipt line mein likho
    lea si,pwd                  ; withdraw VM program chuno
    call runvm                  ; VM chalao
    call commit                 ; kamyab ho to receipt save karo
    jmp done                    ; pause par jao

c4: cmp al,'4'                  ; kya choice 4 (Transaction History) hai?
    jne c5                      ; nahi to agli choice
    call guard                  ; history dikhane se pehle file verify
    jnc h_ok                    ; file theek ho to aage
    jmp done                    ; tampered ho to rok do
h_ok:
    call show_history           ; poori Transaction History dikhao
    jmp done                    ; pause par jao

c5: cmp al,'5'                  ; kya choice 5 (Security log) hai?
    jne c0                      ; nahi to agli choice
    call show_log               ; security log dikhao
    jmp done                    ; pause par jao

c0: cmp al,'0'                  ; kya choice 0 (exit) hai?
    je quit                     ; haan to bahar niklo
    lea dx,einv                 ; warna "Invalid choice"
    call show                   ; message dikhao
    jmp done                    ; pause par jao

wrongamt:                       ; ghalat raqam ka hissa
    lea dx,eamt                 ; "Invalid amount" message
    call show                   ; dikhao
    inc blocked                 ; blocked ginti barhao
done:
    call pause                  ; koi key dabane tak ruko
    jmp again                   ; wapas menu par

quit:                           ; program band karne ka hissa
    lea dx,mrep                 ; "blocked" ginti ka lafz
    call show                   ; dikhao
    mov ax,blocked              ; ginti AX mein
    call number                 ; ginti print karo
    mov ax,4C00h                ; DOS exit ka hukm
    int 21h                     ; program khatam
main endp

; ========== Module 1: Secure Login ==========
login proc                      ; login ka hissa
    call is_locked              ; kya account pehle se block hai?
    jc l_blk                    ; block hai to aage
    jmp l_start                 ; nahi to normal login par jao
l_blk:
    call cls                    ; screen saaf
    lea dx,mblock               ; "ACCOUNT BLOCKED" message
    call show                   ; dikhao
    lea dx,madm                 ; "Admin unlock code:"
    call show                   ; dikhao
    lea si,admpass              ; chupa hua admin code
    mov cx,4                    ; admin code ke 4 haruf
    mov bl,1                    ; sirf * dikhao
    mov bad,0                   ; ghalat flag zero
    call check                  ; admin code compare karo
    cmp bad,0                   ; code sahi tha?
    je l_unlock                 ; haan to unlock karo
    lea dx,madeny               ; "Wrong admin code"
    call show                   ; dikhao
    mov ax,4C00h                ; DOS exit ka hukm
    int 21h                     ; program khatam
l_unlock:
    call newcred                ; naya username + password banao
    call clear_lock             ; lock.dat mein '0' + naye credentials save
    lea dx,munlk                ; "Account unlocked"
    call show                   ; dikhao
    lea dx,mnew                 ; "Your new login credentials: Username:"
    call show                   ; dikhao
    lea si,user                 ; naya username
    mov cx,4                    ; 4 haruf
    call print_chars            ; dikhao
    lea dx,mnew2                ; "Password:"
    call show                   ; dikhao
    lea si,plainpw              ; naya password (saaf)
    mov cx,4                    ; 4 haruf
    call print_chars            ; dikhao
    lea dx,mnew3                ; "Please login again"
    call show                   ; dikhao
    call pause                  ; key dabane tak ruko
l_start:
try:                            ; har koshish yahan se shuru
    call cls                    ; screen saaf
    mov bad,0                   ; ghalat flag zero karo
    lea dx,mtitle               ; login heading
    call show                   ; dikhao
    lea dx,muser                ; "Username:"
    call show                   ; dikhao
    lea si,user                 ; sahi username ka pata
    mov cx,4                    ; username ke 4 haruf
    mov bl,0                    ; 0 = haruf nazar aayen
    call check                  ; typed text ko compare karo
    lea dx,mpass                ; "Password:"
    call show                   ; dikhao
    lea si,pass                 ; chupa hua password
    mov cx,4                    ; password ke 4 haruf
    mov bl,1                    ; 1 = sirf * dikhao
    call check                  ; compare karo
    cmp bad,0                   ; koi ghalti hui?
    jne wrong                   ; haan to wrong par jao
    lea dx,mok                  ; "Access granted"
    call show                   ; dikhao
    call pause                  ; key dabane tak ruko
    ret                         ; login kamyab, wapas
wrong:                          ; login ghalat hua
    mov al,1                    ; event code 1 = galat login
    call log_evt                ; security log mein likho
    lea dx,mno                  ; "Wrong username or password"
    call show                   ; dikhao
    dec tries                   ; koshish kam karo
    jz locked                   ; zero ho gayi to lock
    call pause                  ; key dabane tak ruko
    jmp try                     ; dobara koshish
locked:                         ; system lock
    call set_lock               ; lock.dat banao: dobara run karne par bhi block rahega
    lea dx,mlock                ; lock ka message
    call show                   ; dikhao
    mov ax,4C00h                ; DOS exit ka hukm
    int 21h                     ; program khatam
login endp

check proc                      ; typed text ko SI ke CX bytes se compare karta hai (Backspace chalta hai)
    mov di,0                    ; kitne haruf likhe gaye
ch1:
    mov ah,07h                  ; key parho (screen par nahi dikhti)
    int 21h                     ; key AL mein aati hai
    cmp al,13                   ; Enter dabaya?
    je ch5                      ; haan to compare karo
    cmp al,8                    ; Backspace dabaya?
    je chbs                     ; haan to aakhri haruf hatao
    cmp di,16                   ; buffer bhar gaya?
    jae ch1                     ; haan to extra haruf ignore
    mov dl,al                   ; screen ke liye haruf
    cmp bl,1                    ; password mode hai?
    jne ch2                     ; nahi to seedha aage
    mov dl,'*'                  ; screen par * dikhao
ch2:
    mov inbuf[di],al            ; asli haruf buffer mein rakho
    inc di                      ; haruf ginti barhao
    mov ah,02h                  ; haruf screen par likho
    int 21h                     ; DL wala haruf dikhao
    jmp ch1                     ; agla haruf parho
chbs:
    cmp di,0                    ; kuch likha hi nahi?
    je ch1                      ; to kuch na karo
    dec di                      ; aakhri haruf hatao
    mov dl,8                    ; cursor ek peeche
    mov ah,02h                  ; DOS: haruf likho
    int 21h                     ; dikhao
    mov dl,' '                  ; purana haruf mitao
    int 21h                     ; dikhao
    mov dl,8                    ; cursor phir peeche
    int 21h                     ; dikhao
    jmp ch1                     ; agla haruf parho
ch5:
    cmp di,cx                   ; lambai poori hai?
    jne ch_bad                  ; nahi to ghalat
    mov di,0                    ; compare buffer ki shuruaat se
ch6:
    mov al,inbuf[di]            ; likha hua haruf
    cmp bl,1                    ; password mode hai?
    jne ch7                     ; nahi to seedha compare
    xor al,KEYX                 ; password mode: haruf ko XOR karo
ch7:
    cmp al,[si]                 ; sahi haruf se milao
    jne ch_bad                  ; na mile to ghalat
    inc si                      ; agla sahi haruf
    inc di                      ; agla likha hua haruf
    loop ch6                    ; sab haruf ke liye dohrao
    ret                         ; sab theek, wapas
ch_bad:
    mov bad,1                   ; ghalat flag laga do
    ret                         ; wapas
check endp

;Module 2: ATM 
runvm proc                      ; SI = VM program, DI = stack ki position
    mov di,0                    ; stack khali se shuru
    mov checked,0               ; "safe check" abhi nahi hua
    mov changed,0               ; balance abhi nahi badla
next:                           ; agla instruction
    mov al,[si]                 ; instruction uthao (fetch)
    inc si                      ; agle instruction par
    cmp al,0                    ; HALT hai?
    jne o1                      ; nahi to aage
    ret                         ; HALT: VM khatam
o1: cmp al,1                    ; LOAD hai?
    jne o2                      ; nahi to agla
    lea dx,iload                ; "LOAD balance" dikhao
    call show                   ; dikhao
    mov ax,balance              ; balance AX mein
    jmp push1                   ; stack par rakho
o2: cmp al,2                    ; INPUT hai?
    jne o4                      ; nahi to agla
    lea dx,iin                  ; "INPUT amount" dikhao
    call show                   ; dikhao
    mov ax,amount               ; raqam AX mein
push1:
    mov stk[di],ax              ; AX ko stack par rakho
    add di,2                    ; stack position aage
    jmp next                    ; agla instruction
o4: cmp al,3                    ; ADD (deposit) hai?
    jne o5                      ; nahi to agla
    lea dx,iadd                 ; "ADD" dikhao
    call show                   ; dikhao
    sub di,2                    ; upar wali value ki position
    mov ax,60000                ; balance ki hadd
    sub ax,stk[di-2]            ; abhi kitni jagah baqi hai
    lea dx,emax                 ; agar block ho to yeh message
    cmp stk[di],ax              ; raqam jagah se zyada to nahi?
    jbe a1                      ; theek ho to jama karo
    jmp block                   ; warna block
a1: mov ax,stk[di]              ; raqam AX mein
    add stk[di-2],ax            ; balance mein jama
    mov checked,1               ; safe check ho gaya
    jmp next                    ; agla instruction
o5: cmp al,4                    ; SUB (withdraw) hai?
    jne o6                      ; nahi to agla
    lea dx,isub                 ; "SUB" dikhao
    call show                   ; dikhao
    sub di,2                    ; upar wali value ki position
    mov ax,stk[di]              ; nikalne wali raqam AX mein
    lea dx,efrd                 ; block ho to "fraud alert"
    cmp wcount,3                ; 3 withdrawals ho chuki?
    jb w1                       ; kam hon to aage
    jmp block                   ; warna block
w1: lea dx,elim                 ; block ho to "limit" message
    cmp ax,3000                 ; raqam 3000 se zyada?
    jbe w2                      ; theek ho to aage
    jmp block                   ; warna block
w2: lea dx,efund                ; block ho to "insufficient"
    cmp ax,stk[di-2]            ; raqam balance se zyada?
    jbe w3                      ; theek ho to nikalo
    jmp block                   ; warna block
w3: sub stk[di-2],ax            ; balance se minus
    inc wcount                  ; withdrawal ginti barhao
    mov checked,1               ; safe check ho gaya
    jmp next                    ; agla instruction
o6: cmp al,5                    ; STORE hai?
    jne o7                      ; nahi to agla
    lea dx,istor                ; "STORE balance" dikhao
    call show                   ; dikhao
    lea dx,etmp                 ; block ho to "unauthorized"
    cmp checked,1               ; kya value safe check se guzri?
    je t1                       ; haan to save karo
    jmp block                   ; warna block
t1: sub di,2                    ; upar wali value ki position
    mov ax,stk[di]              ; naya balance AX mein
    mov balance,ax              ; balance save
    mov changed,1               ; STORE kamyab (receipt banegi)
    jmp next                    ; agla instruction
o7: lea dx,mbal                 ; PRINT: "Balance: Rs"
    call show                   ; dikhao
    sub di,2                    ; upar wali value ki position
    mov ax,stk[di]              ; balance AX mein
    call number                 ; number print karo
    jmp next                    ; agla instruction
block:                          ; DX mein block ka message hota hai
    call show                   ; message dikhao
    inc blocked                 ; blocked ginti barhao
    mov al,3                    ; event code 3 = VM ne roka
    call log_evt                ; security log mein likho
    ret                         ; VM khatam
runvm endp

;  Module 3: File Integrity (Transaction History) 

init_files proc                 ; har run par naya receipt.txt aur checksum
    lea dx,f_rec                ; receipt.txt ka naam
    call create                 ; nayi (khali) file banao
    jc if_end                   ; error ho to bahar
    lea dx,rhead                ; heading ka pata
    mov cx,RHLEN                ; heading ki lambai
    call write_close            ; heading likho aur file band karo
    call save_sum               ; is file ka checksum save karo
if_end:
    ret                         ; wapas
init_files endp

create proc                     ; DX = file ka naam, CF=1 agar error
    mov ah,3Ch                  ; DOS: file banao
    mov cx,0                    ; normal file
    int 21h                     ; DOS ko bulao
    jc cr_end                   ; error ho to bahar
    mov handle,ax               ; handle yaad rakho
cr_end:
    ret                         ; wapas
create endp

write_close proc                ; DX se CX bytes likho phir file band
    mov bx,handle               ; file ka handle
    mov ah,40h                  ; DOS: file mein likho
    int 21h                     ; DOS ko bulao
    mov bx,handle               ; handle dobara
    mov ah,3Eh                  ; DOS: file band karo
    int 21h                     ; DOS ko bulao
    ret                         ; wapas
write_close endp

; file DX ka checksum AX mein deta hai, CF=1 agar file na khule
; hisaab: sum = sum*31 + byte (tarteeb bhi matter karti hai)
checksum proc
    mov hash,0                  ; hisaab zero se shuru
    mov ax,3D00h                ; DOS: file kholo (sirf parhne ke liye)
    int 21h                     ; DOS ko bulao
    jc ck_end                   ; na khule to bahar
    mov handle,ax               ; handle yaad rakho
ck_read:
    mov bx,handle               ; file ka handle
    mov cx,128                  ; 128 bytes tak parho
    lea dx,file_buf             ; buffer ka pata
    mov ah,3Fh                  ; DOS: file parho
    int 21h                     ; DOS ko bulao
    cmp ax,0                    ; kuch parha gaya?
    je ck_close                 ; nahi to file khatam
    mov cx,ax                   ; parhe gaye bytes ki ginti
    mov si,0                    ; buffer ki shuruaat
ck_byte:
    mov ax,hash                 ; ab tak ka hisaab
    mov dx,31                   ; 31 se zarb dene ke liye
    mul dx                      ; hisaab * 31
    mov dl,file_buf[si]         ; agla byte
    mov dh,0                    ; upar ka hissa zero
    add ax,dx                   ; byte jama karo
    mov hash,ax                 ; naya hisaab save
    inc si                      ; agla byte
    loop ck_byte                ; sab bytes ke liye dohrao
    jmp ck_read                 ; agle 128 bytes parho
ck_close:
    mov bx,handle               ; file ka handle
    mov ah,3Eh                  ; DOS: file band karo
    int 21h                     ; DOS ko bulao
    mov ax,hash                 ; nateeja AX mein
    clc                         ; CF=0: sab theek
ck_end:
    ret                         ; wapas
checksum endp

save_sum proc                   ; receipt.txt ka bharosay wala checksum save karo
    lea dx,f_rec                ; receipt.txt ka naam
    call checksum               ; checksum nikalo
    jc ss_err                   ; error ho to bahar
    xor ax,CKKEY                ; checksum ko XOR se chupao
    mov sumw,ax                 ; save karne ke liye rakho
    lea dx,f_chk                ; checksum file ka naam
    call create                 ; checksum file banao
    jc ss_err                   ; error ho to bahar
    lea dx,sumw                 ; likhne wali cheez
    mov cx,2                    ; 2 bytes
    call write_close            ; likho aur band karo
    ret                         ; wapas
ss_err:
    lea dx,mferr                ; "File error" message
    call show                   ; dikhao
    ret                         ; wapas
save_sum endp

verify proc                     ; CF=1 agar receipt.txt badli gayi ho
    lea dx,f_chk                ; checksum file ka naam
    mov ax,3D00h                ; DOS: file kholo
    int 21h                     ; DOS ko bulao
    jc vf_bad                   ; na khule to ghalat
    mov handle,ax               ; handle yaad rakho
    mov sumw,0                  ; purana number saaf
    mov bx,ax                   ; handle BX mein
    lea dx,sumw                 ; parhne ki jagah
    mov cx,2                    ; 2 bytes parho
    mov ah,3Fh                  ; DOS: file parho
    int 21h                     ; DOS ko bulao
    push ax                     ; parhe gaye bytes yaad rakho
    mov bx,handle               ; handle dobara
    mov ah,3Eh                  ; DOS: file band karo
    int 21h                     ; DOS ko bulao
    pop ax                      ; parhe gaye bytes wapas
    cmp ax,2                    ; poore 2 bytes mile?
    jne vf_bad                  ; nahi to ghalat
    lea dx,f_rec                ; receipt.txt ka naam
    call checksum               ; abhi ka checksum nikalo
    jc vf_bad                   ; na khule to ghalat
    xor ax,CKKEY                ; usi tarah XOR karo
    cmp ax,sumw                 ; purane se milao
    jne vf_bad                  ; na mile to file badli gayi
    clc                         ; CF=0: file theek hai
    ret                         ; wapas
vf_bad:
    stc                         ; CF=1: file tampered
    ret                         ; wapas
verify endp

guard proc                      ; CF=1 agar tampered (alert + log + ginti)
    call verify                 ; file verify karo
    jc gd_bad                   ; badli hui ho to gd_bad
    ret                         ; theek hai, wapas
gd_bad:
    lea dx,mtamp                ; "FILE TAMPERED" message
    call show_red               ; LAAL rang mein dikhao
    lea dx,mtamp2               ; "BLOCKED" message
    call show                   ; normal (hare) rang mein dikhao
    inc blocked                 ; blocked ginti barhao
    mov al,2                    ; event code 2 = file tampered
    call log_evt                ; security log mein likho
    stc                         ; CF=1 wapas bhejo
    ret                         ; wapas
guard endp

set_type proc                   ; SI = 12 haruf ka lafz (DEPOSIT/WITHDRAW)
    mov di,0                    ; receipt line ki shuruaat
    mov cx,12                   ; 12 haruf copy karne hain
st1:
    mov al,[si]                 ; ek haruf uthao
    mov rline[di],al            ; receipt line mein rakho
    inc si                      ; agla haruf (source)
    inc di                      ; agli jagah (destination)
    loop st1                    ; 12 baar dohrao
    ret                         ; wapas
set_type endp

commit proc                     ; kamyab transaction ki receipt save karo
    cmp changed,1               ; kya balance badla?
    jne cm_end                  ; nahi to kuch nahi likhna
    mov ax,amount               ; raqam AX mein
    lea di,r_amt                ; raqam ki jagah receipt mein
    call to5                    ; 5 digit text banao
    mov ax,balance              ; naya balance AX mein
    lea di,r_bal                ; balance ki jagah receipt mein
    call to5                    ; 5 digit text banao
    call stamp                  ; date + time receipt line mein likho
    lea dx,f_rec                ; receipt.txt ka naam
    mov ax,3D02h                ; DOS: parhne+likhne ke liye kholo
    int 21h                     ; DOS ko bulao
    jc cm_err                   ; na khule to error
    mov handle,ax               ; handle yaad rakho
    mov bx,ax                   ; handle BX mein
    mov cx,0                    ; offset ka upar wala hissa 0
    mov dx,0                    ; offset ka neeche wala hissa 0
    mov ax,4202h                ; DOS: file ke aakhir par jao
    int 21h                     ; DOS ko bulao
    lea dx,rline                ; receipt line ka pata
    mov cx,RLEN                 ; receipt line ki lambai
    call write_close            ; likho aur file band karo
    call save_sum               ; naya bharosay wala checksum save
    lea dx,mrcpt                ; "TRANSACTION SAVED:"
    call show                   ; dikhao
    lea si,rline                ; receipt line ka pata
    mov cx,RLEN                 ; lambai
    call print_chars            ; receipt screen par dikhao
cm_end:
    ret                         ; wapas
cm_err:
    lea dx,mferr                ; "File error" message
    call show                   ; dikhao
    ret                         ; wapas
commit endp

show_history proc               ; poori Transaction History file dikhao
    lea dx,mrall                ; history ki heading
    call show                   ; dikhao
    lea dx,f_rec                ; receipt.txt ka naam
    mov ax,3D00h                ; DOS: file kholo
    int 21h                     ; DOS ko bulao
    jc sr_end                   ; na khule to bahar
    mov handle,ax               ; handle yaad rakho
sr1:
    mov bx,handle               ; file ka handle
    mov cx,128                  ; 128 bytes tak parho
    lea dx,file_buf             ; buffer ka pata
    mov ah,3Fh                  ; DOS: file parho
    int 21h                     ; DOS ko bulao
    cmp ax,0                    ; kuch parha gaya?
    je sr2                      ; nahi to file khatam
    mov cx,ax                   ; parhe gaye bytes ki ginti
    lea si,file_buf             ; buffer ka pata
    call print_chars            ; screen par dikhao
    jmp sr1                     ; agla hissa parho
sr2:
    mov bx,handle               ; file ka handle
    mov ah,3Eh                  ; DOS: file band karo
    int 21h                     ; DOS ko bulao
sr_end:
    ret                         ; wapas
show_history endp

log_evt proc                    ; AL = event code, pehle 8 events yaad rakhta hai
    push bx                     ; BX mehfooz karo
    cmp log_cnt,8               ; log bhar gaya?
    jae le_end                  ; haan to kuch na likho
    mov bl,log_cnt              ; agli khali jagah
    mov bh,0                    ; BH zero
    mov log_arr[bx],al          ; event likho
    inc log_cnt                 ; ginti barhao
le_end:
    pop bx                      ; BX wapas
    ret                         ; wapas
log_evt endp

show_log proc                   ; Security log dikhao
    lea dx,mlogt                ; log ki heading
    call show                   ; dikhao
    cmp log_cnt,0               ; koi event hai?
    jne sl0                     ; haan to dikhao
    lea dx,mlog0                ; "No security events"
    call show                   ; dikhao
    ret                         ; wapas
sl0:
    mov si,0                    ; pehle event se shuru
sl1:
    mov al,log_arr[si]          ; event code uthao
    lea dx,mlog1                ; pehle maan lo: galat login
    cmp al,1                    ; code 1 hai?
    je sl2                      ; haan to yehi dikhao
    lea dx,mlog2                ; phir maan lo: file tampered
    cmp al,2                    ; code 2 hai?
    je sl2                      ; haan to yehi dikhao
    lea dx,mlog3                ; warna: VM ne roka
sl2:
    call show                   ; event ka message dikhao
    inc si                      ; agla event
    mov ax,si                   ; ginti AX mein
    cmp al,log_cnt              ; sab dikha diye?
    jb sl1                      ; nahi to agla dikhao
    ret                         ; wapas
show_log endp

;  Helpers (functions) 
stamp proc                      ; r_date aur r_time bharta hai (DOS date/time se)
    mov ah,2Ah                  ; DOS: date lo (CX=saal, DH=mahina, DL=din)
    int 21h                     ; DOS ko bulao
    push cx                     ; saal bacha lo
    push dx                     ; mahina/din bacha lo
    mov al,dl                   ; din
    lea di,r_date               ; date ki shuruaat (DD)
    call put2                   ; 2 digit likho
    pop dx                      ; mahina/din wapas
    mov al,dh                   ; mahina
    lea di,r_date+3             ; MM ki jagah
    call put2                   ; 2 digit likho
    pop ax                      ; saal (e.g. 2026)
    mov bl,100                  ; 100 se taqseem
    div bl                      ; AL=20, AH=26
    push ax                     ; dono hisse bacha lo
    lea di,r_date+6             ; YYYY ka pehla hissa
    call put2                   ; "20" likho
    pop ax                      ; wapas
    mov al,ah                   ; "26" AL mein
    lea di,r_date+8             ; YYYY ka doosra hissa
    call put2                   ; "26" likho
    mov ah,2Ch                  ; DOS: time lo (CH=ghanta, CL=minute)
    int 21h                     ; DOS ko bulao
    push cx                     ; ghanta/minute bacha lo
    mov al,ch                   ; ghanta
    lea di,r_time               ; HH ki jagah
    call put2                   ; 2 digit likho
    pop cx                      ; wapas
    mov al,cl                   ; minute
    lea di,r_time+3             ; MM ki jagah
    call put2                   ; 2 digit likho
    ret                         ; wapas
stamp endp

put2 proc                       ; AL (0-99) ko 2 digit text mein badlo, DI par likho
    mov ah,0                    ; AH zero
    aam                         ; AH = dahai, AL = ikai
    add ax,3030h                ; dono ko ASCII banao
    mov [di],ah                 ; dahai likho
    mov [di+1],al               ; ikai likho
    ret                         ; wapas
put2 endp

is_locked proc                  ; CF=1 agar account block hai (lock.dat mein '1' likha ho)
    lea dx,f_lock               ; lock.dat ka naam
    mov ax,3D00h                ; DOS: file kholo (sirf parhne ke liye)
    int 21h                     ; DOS ko bulao
    jc il_new                   ; file nahi mili: pehli baar run
    mov handle,ax               ; handle yaad rakho
    mov bx,ax                   ; handle BX mein
    mov cx,9                    ; 9 byte parho (halat + username + password)
    lea dx,lockb                ; parhne ki jagah
    mov ah,3Fh                  ; DOS: file parho
    int 21h                     ; DOS ko bulao
    mov bx,handle               ; handle dobara
    mov ah,3Eh                  ; DOS: file band karo
    int 21h                     ; DOS ko bulao
    cmp lockb,'1'               ; kya '1' likha hai?
    je il_yes                   ; haan to block hai
    clc                         ; CF=0: block nahi
    ret                         ; wapas
il_yes:
    stc                         ; CF=1: block hai
    ret                         ; wapas
il_new:
    call clear_lock             ; lock.dat banao, andar '0' (block nahi)
    clc                         ; CF=0: block nahi
    ret                         ; wapas
is_locked endp

newcred proc                    ; admin unlock par naya username + password banao (time se)
    mov ah,2Ch                  ; DOS: time lo (CH=ghanta CL=minute DH=second DL=sau-wan)
    int 21h                     ; DOS ko bulao
    lea di,user                 ; username ki jagah
    mov al,'u'                  ; username "usNN"
    mov [di],al                 ; u
    mov al,'s'                  ; s
    mov [di+1],al               ; s likho
    mov al,cl                   ; minute se pehla digit
    call dig                    ; AL = digit
    mov [di+2],al               ; likho
    mov al,dh                   ; second se doosra digit
    call dig                    ; AL = digit
    mov [di+3],al               ; likho
    lea di,pass                 ; password ki jagah (XOR wala)
    lea si,plainpw              ; password ki jagah (saaf, dikhane ke liye)
    mov al,dl                   ; pehla digit
    call dig                    ; AL = digit
    mov [si],al                 ; saaf haruf rakho
    xor al,KEYX                 ; chupao
    mov [di],al                 ; password mein rakho
    mov al,dh                   ; doosra digit
    add al,dl                   ; mix
    call dig                    ; AL = digit
    mov [si+1],al               ; saaf haruf
    xor al,KEYX                 ; chupao
    mov [di+1],al               ; rakho
    mov al,cl                   ; teesra digit
    add al,dl                   ; mix
    call dig                    ; AL = digit
    mov [si+2],al               ; saaf haruf
    xor al,KEYX                 ; chupao
    mov [di+2],al               ; rakho
    mov al,ch                   ; chautha digit
    add al,dh                   ; mix
    add al,cl                   ; mix
    call dig                    ; AL = digit
    mov [si+3],al               ; saaf haruf
    xor al,KEYX                 ; chupao
    mov [di+3],al               ; rakho
    ret                         ; wapas
newcred endp

dig proc                        ; AL ko 0-9 ke digit haruf mein badlo (AL mod 10)
    mov ah,0                    ; AH zero
    mov bl,10                   ; 10 se taqseem
    div bl                      ; AH = baqi
    mov al,ah                   ; baqi AL mein
    add al,'0'                  ; haruf banao
    ret                         ; wapas
dig endp

write_lock proc                 ; lockb se 9 bytes lock.dat mein likho
    lea dx,f_lock               ; lock.dat ka naam
    call create                 ; file banao (purani saaf)
    jc wl_end                   ; error ho to bahar
    lea dx,lockb                ; halat + username + password
    mov cx,9                    ; 9 bytes
    call write_close            ; likho aur band karo
wl_end:
    ret                         ; wapas
write_lock endp

set_lock proc                   ; account block karo: lock.dat mein '1'
    mov lockb,'1'               ; block ka nishan
    call write_lock             ; file mein likho
    ret                         ; wapas
set_lock endp

clear_lock proc                 ; admin unlock: lock.dat mein '0'
    mov lockb,'0'               ; theek ka nishan
    call write_lock             ; file mein likho
    ret                         ; wapas
clear_lock endp

getamt proc                     ; raqam parhta hai, CF=1 agar ghalat
    lea dx,mamt                 ; "Amount (1-9999):"
    call show                   ; dikhao
    mov amount,0                ; raqam zero se shuru
    mov cx,0                    ; kitne digit likhe gaye
    mov bad,0                   ; ghalat flag zero
g1: call key                    ; ek key parho
    cmp al,13                   ; Enter dabaya?
    jne g_n1                    ; nahi to aage
    jmp g4                      ; haan to khatam
g_n1:
    cmp al,8                    ; Backspace dabaya?
    jne g_chr                   ; nahi to normal haruf
    jmp g_bs                    ; haan to aakhri haruf hatao
g_chr:
    inc cx                      ; digit ginti barhao
    cmp al,'0'                  ; '0' se chhota?
    jb g2                       ; haan to ghalat
    cmp al,'9'                  ; '9' se bara?
    ja g2                       ; haan to ghalat
    cmp cx,4                    ; 4 se zyada digit?
    ja g2                       ; haan to ghalat
    sub al,'0'                  ; haruf ko number banao
    mov ah,0                    ; AH zero
    mov bx,ax                   ; digit BX mein
    mov ax,amount               ; ab tak ki raqam
    mov dx,10                   ; 10 se zarb ke liye
    mul dx                      ; raqam * 10
    add ax,bx                   ; naya digit jama
    mov amount,ax               ; raqam save
    jmp g1                      ; agli key parho
g2: mov bad,1                   ; ghalat flag laga do
    jmp g1                      ; Enter tak parhte raho
g_bs:                           ; Backspace: aakhri haruf hatao
    cmp cx,0                    ; kuch likha hi nahi?
    je g_bs0                    ; to kuch na hatao
    dec cx                      ; ginti ek kam
    mov dl,' '                  ; purana haruf mitao
    mov ah,02h                  ; DOS: haruf likho
    int 21h                     ; dikhao
    mov dl,8                    ; cursor ek peeche
    int 21h                     ; dikhao
    cmp bad,0                   ; ab tak sab theek tha?
    jne g_bs1                   ; nahi to raqam na chhedo
    mov ax,amount               ; raqam AX mein
    mov dx,0                    ; DX zero
    mov bx,10                   ; 10 se taqseem
    div bx                      ; aakhri digit hata do
    mov amount,ax               ; raqam save
g_bs1:
    cmp cx,0                    ; sab mit gaya?
    je g_bs2                    ; haan to flag saaf karo
    jmp g1                      ; agli key parho
g_bs2:
    mov bad,0                   ; ghalat flag saaf
    mov amount,0                ; raqam zero
    jmp g1                      ; agli key parho
g_bs0:
    mov dl,' '                  ; cursor prompt par chala gaya tha, wapas karo
    mov ah,02h                  ; DOS: haruf likho
    int 21h                     ; dikhao
    jmp g1                      ; agli key parho
g4: cmp bad,0                   ; koi ghalti hui?
    jne g5                      ; haan to nakam
    cmp amount,0                ; raqam zero to nahi?
    je g5                       ; zero ho to nakam
    clc                         ; CF=0: raqam theek
    ret                         ; wapas
g5: stc                         ; CF=1: raqam ghalat
    ret                         ; wapas
getamt endp

show proc                       ; DX wali '$' tak ki text dikhao
    mov ah,09h                  ; DOS: string dikhao
    int 21h                     ; DOS ko bulao
    ret                         ; wapas
show endp

show_red proc                   ; tamper wali line poori ek saath LAAL rang mein
    push es                     ; ES mehfooz karo
    push bp                     ; BP mehfooz karo
    lea dx,mcrlf                ; nayi line ka text
    call show                   ; nayi line par jao
    mov ah,03h                  ; BIOS: cursor ki jagah maloom karo
    mov bh,0                    ; page 0
    int 10h                     ; DH = row, DL = column
    push ds                     ; DS ko
    pop es                      ; ES mein copy karo (string yahan se parhi jati hai)
    lea bp,mtamp                ; text ka pata ES:BP mein
    mov cx,TAMPLEN              ; text ke kitne haruf
    mov dl,0                    ; column zero se shuru
    mov bl,0Ch                  ; rang: kala background, LAAL text
    mov bh,0                    ; page 0
    mov al,1                    ; likhne ke baad cursor aage barhe
    mov ah,13h                  ; BIOS: poori string rang ke saath likho
    int 10h                     ; BIOS ko bulao (sari line ek saath)
    pop bp                      ; BP wapas
    pop es                      ; ES wapas
    ret                         ; wapas
show_red endp

key proc                        ; ek key parho (screen par dikhti hai)
    mov ah,01h                  ; DOS: key parho
    int 21h                     ; key AL mein
    ret                         ; wapas
key endp

pause proc                      ; koi key dabane tak ruko
    lea dx,mkey                 ; "Press any key..."
    call show                   ; dikhao
    mov ah,07h                  ; DOS: key parho (bina dikhaye)
    int 21h                     ; key ka intezar
    ret                         ; wapas
pause endp

cls proc                        ; screen saaf: green text, black background
    mov ax,0600h                ; BIOS: poori screen scroll/saaf
    mov bh,0Ah                  ; rang: kala background, hara text
    mov cx,0                    ; upar-bayen kone se
    mov dx,184Fh                ; neeche-dayen kone tak
    int 10h                     ; BIOS ko bulao
    mov ah,02h                  ; BIOS: cursor rakho
    mov bh,0                    ; page 0
    mov dx,0                    ; sab se upar-bayen
    int 10h                     ; BIOS ko bulao
    ret                         ; wapas
cls endp

print_chars proc                ; SI se CX haruf screen par dikhao
pc1:
    mov dl,[si]                 ; ek haruf uthao
    mov ah,02h                  ; DOS: ek haruf likho
    int 21h                     ; dikhao
    inc si                      ; agla haruf
    loop pc1                    ; CX baar dohrao
    ret                         ; wapas
print_chars endp

to5 proc                        ; AX ko 5 digit ke text mein badlo (DI par)
    mov bx,10                   ; 10 se taqseem
    mov cx,5                    ; 5 digit banane hain
    add di,4                    ; aakhri digit se shuru
t5: mov dx,0                    ; DX zero (taqseem ke liye)
    div bx                      ; AX / 10: bacha hua = digit
    add dl,'0'                  ; digit ko haruf banao
    mov [di],dl                 ; jagah par rakho
    dec di                      ; pichli jagah
    loop t5                     ; 5 baar dohrao
    ret                         ; wapas
to5 endp

number proc                     ; AX ka number screen par dikhao
    mov bx,10                   ; 10 se taqseem
    mov cx,0                    ; digit ginti zero
n1: mov dx,0                    ; DX zero
    div bx                      ; AX / 10: bacha hua = digit
    push dx                     ; digit stack par rakho
    inc cx                      ; ginti barhao
    cmp ax,0                    ; aur digit baqi?
    jne n1                      ; haan to dohrao
n2: pop dx                      ; digit wapas nikalo
    add dl,'0'                  ; haruf banao
    mov ah,02h                  ; DOS: ek haruf likho
    int 21h                     ; dikhao
    loop n2                     ; sab digit dikhao
    ret                         ; wapas
number endp
end main                        ; program ka aakhir