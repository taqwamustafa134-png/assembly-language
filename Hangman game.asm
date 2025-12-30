; Hangman - EMU8086 / MASM-TASM (16-bit)
.MODEL SMALL
.STACK 100H
.DATA
WORD_LEN    EQU 5

; Secret word and guess buffer
word1       DB 'APPLE$'
guess       DB WORD_LEN DUP('_'), '$'

; Messages
msg_welcome  DB 0Dh,0Ah,'Welcome to Hangman!',0Dh,0Ah,'$'
msg_word     DB 0Dh,0Ah,'Word: $'
msg_prompt   DB 0Dh,0Ah,'Enter a letter: $'
msg_already  DB 0Dh,0Ah,'You already guessed that letter!$'
msg_good     DB 0Dh,0Ah,'Good guess!$'
msg_bad      DB 0Dh,0Ah,'Wrong guess!$'
msg_win      DB 0Dh,0Ah,'You win! The word was: $'
msg_lose     DB 0Dh,0Ah,'Game Over! The word was: $'
msg_playagin DB 0Dh,0Ah,'Press ENTER to play again, ESC to quit.$'

; Blank line for spacing
blank_line   DB 0Dh,0Ah,'$'

; Used letters & tries
used_letters DB 26 DUP(0)
max_tries    DB 5
tries        DB 5

; Hangman stages
hangman0 DB 0Dh,0Ah,' +---+',0Dh,0Ah,' |   |',0Dh,0Ah,'     |',0Dh,0Ah,'     |',0Dh,0Ah,'     |',0Dh,0Ah,'=======$'
hangman1 DB 0Dh,0Ah,' +---+',0Dh,0Ah,' |   |',0Dh,0Ah,' O   |',0Dh,0Ah,'     |',0Dh,0Ah,'     |',0Dh,0Ah,'=======$'
hangman2 DB 0Dh,0Ah,' +---+',0Dh,0Ah,' |   |',0Dh,0Ah,' O   |',0Dh,0Ah,' |   |',0Dh,0Ah,'     |',0Dh,0Ah,'=======$'
hangman3 DB 0Dh,0Ah,' +---+',0Dh,0Ah,' |   |',0Dh,0Ah,' O   |',0Dh,0Ah,'/|   |',0Dh,0Ah,'     |',0Dh,0Ah,'=======$'
hangman4 DB 0Dh,0Ah,' +---+',0Dh,0Ah,' |   |',0Dh,0Ah,' O   |',0Dh,0Ah,'/|\  |',0Dh,0Ah,'     |',0Dh,0Ah,'=======$'
hangman5 DB 0Dh,0Ah,' +---+',0Dh,0Ah,' |   |',0Dh,0Ah,' O   |',0Dh,0Ah,'/|\  |',0Dh,0Ah,'/    |',0Dh,0Ah,'=======$'
hangman6 DB 0Dh,0Ah,' +---+',0Dh,0Ah,' |   |',0Dh,0Ah,' O   |',0Dh,0Ah,'/|\  |',0Dh,0Ah,'/ \  |',0Dh,0Ah,'=======$'

.CODE
MAIN PROC
    mov ax,@data
    mov ds,ax

    ; Welcome message
    mov dx, OFFSET msg_welcome
    mov ah,09h
    int 21h

game_start:
    ; Reset tries
    mov al,5
    mov [tries],al

    ; Clear used letters
    lea di, used_letters
    mov cx,26
    mov al,0
    rep stosb

    ; Reset guess buffer
    lea si, guess
    mov cx, WORD_LEN
reset_guess:
    mov byte ptr [si],'_'
    inc si
    loop reset_guess

    ; Print initial empty hangman and blank line
    mov dx, OFFSET blank_line
    mov ah,09h
    int 21h
    call print_hangman

main_loop:
    ; Blank line for spacing
    mov dx, OFFSET blank_line
    mov ah,09h
    int 21h

    ; Print current word
    mov dx, OFFSET msg_word
    mov ah,09h
    int 21h

    ; Print guess buffer
    lea si, guess
    mov cx, WORD_LEN
print_guess:
    mov dl,[si]
    mov ah,02h
    int 21h
    inc si
    loop print_guess

    ; Blank line before prompt
    mov dx, OFFSET blank_line
    mov ah,09h
    int 21h

    ; Prompt letter
    mov dx, OFFSET msg_prompt
    mov ah,09h
    int 21h

    ; Read input char
    mov ah,01h
    int 21h
    mov bl, al

    ; Convert lowercase to uppercase
    cmp bl,'a'
    jb skip_upper
    cmp bl,'z'
    ja skip_upper
    sub bl,20h
skip_upper:

    ; Only accept A..Z
    cmp bl,'A'
    jb main_loop
    cmp bl,'Z'
    ja main_loop

    ; Check already guessed
    lea si, used_letters
    mov cx,26
check_used:
    cmp byte ptr [si], bl
    je already_msg
    inc si
    loop check_used

    ; Store guessed letter
    lea di, used_letters
    mov cx,26
store_letter:
    cmp byte ptr [di], 0
    jne next_slot
    mov [di], bl
    jmp check_in_word
next_slot:
    inc di
    loop store_letter

check_in_word:
    lea si, word1
    lea di, guess
    mov cx, WORD_LEN
    xor bh, bh
find_loop:
    mov al, [si]
    cmp al, '$'
    je find_done
    cmp al, bl
    jne f_next
    mov [di], bl
    inc bh
f_next:
    inc si
    inc di
    loop find_loop
find_done:
    cmp bh,0
    jne good_guess

    ; Wrong guess
    mov dx, OFFSET blank_line
    mov ah,09h
    int 21h

    mov dx, OFFSET msg_bad
    mov ah,09h
    int 21h

    dec byte ptr [tries]
    call print_hangman

    mov al, [tries]
    cmp al,0
    jne main_loop

    ; Out of tries -> lose
    mov dx, OFFSET blank_line
    mov ah,09h
    int 21h

    mov dx, OFFSET msg_lose
    mov ah,09h
    int 21h

    lea si, word1
print_answer:
    mov al, [si]
    cmp al,'$'
    je after_answer
    mov dl, al
    mov ah,02h
    int 21h
    inc si
    jmp print_answer
after_answer:
    call ask_replay

good_guess:
    mov dx, OFFSET blank_line
    mov ah,09h
    int 21h

    mov dx, OFFSET msg_good
    mov ah,09h
    int 21h

    ; Check if complete
    lea si, guess
    mov cx, WORD_LEN
check_complete:
    mov al, [si]
    cmp al,'_'
    je continue_play
    inc si
    loop check_complete

    ; Win
    mov dx, OFFSET blank_line
    mov ah,09h
    int 21h

    mov dx, OFFSET msg_win
    mov ah,09h
    int 21h

    lea si, word1
print_answer2:
    mov al, [si]
    cmp al,'$'
    je after_answer2
    mov dl, al
    mov ah,02h
    int 21h
    inc si
    jmp print_answer2
after_answer2:
    call ask_replay

continue_play:
    jmp main_loop

already_msg:
    mov dx, OFFSET blank_line
    mov ah,09h
    int 21h

    mov dx, OFFSET msg_already
    mov ah,09h
    int 21h
    jmp main_loop

; Print Hangman procedure
print_hangman proc
    mov al, [tries]
    mov ah,0
    mov cl, al
    mov al,5
    sub al,cl
    cmp al,0
    je stage0
    cmp al,1
    je stage1
    cmp al,2
    je stage2
    cmp al,3
    je stage3
    cmp al,4
    je stage4
    cmp al,5
    je stage5
    jmp stage6
stage0: mov dx, OFFSET hangman0
       jmp print_done
stage1: mov dx, OFFSET hangman1
       jmp print_done
stage2: mov dx, OFFSET hangman2
       jmp print_done
stage3: mov dx, OFFSET hangman3
       jmp print_done
stage4: mov dx, OFFSET hangman4
       jmp print_done
stage5: mov dx, OFFSET hangman5
       jmp print_done
stage6: mov dx, OFFSET hangman6
print_done:
    mov ah,09h
    int 21h
    ret
print_hangman endp

; Ask replay procedure
ask_replay proc
    mov dx, OFFSET blank_line
    mov ah,09h
    int 21h

    mov dx, OFFSET msg_playagin
    mov ah,09h
    int 21h

wait_key:
    mov ah,08h
    int 21h
    cmp al,13
    je game_start
    cmp al,27
    je do_exit
    jmp wait_key
    ret
ask_replay endp

do_exit:
    mov ah,4Ch
    xor al,al
    int 21h

END MAIN
