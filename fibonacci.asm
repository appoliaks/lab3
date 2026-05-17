section .note.GNU-stack noalloc noexec nowrite progbits  

section .data
    prompt:  db "Enter the Fibonacci number you want to calculate (0-93): ", 0   ; рядок-запит, 0 — нуль-термінатор для printf
    fmt_in:  db "%d", 0                                                          ; формат для scanf: одне ціле
    fmt_out: db "The %dth Fibonacci number is %llu", 10, 0                       ; 10 = '\n'; %llu — для uint64
    fmt_err: db "Please enter a number between 0 and 93.", 10, 0                 ; повідомлення про невалідний ввід

section .bss
    n: resd 1                       ; 4 байти під int: сюди scanf запише введене значення

section .text
    extern printf, scanf            ; беремо з libc (gcc підтягне під час лінкування)
    global main                     ; точку входу CRT шукає за іменем "main"

main:
    push    rbp                     ; зберігаємо rbp викликача — ABI вимагає його незмінним
    mov     rbp, rsp                ; фіксуємо власний кадр стеку
    sub     rsp, 16                 ; вирівнюємо rsp по 16 — ABI вимагає перед call (SSE-інструкції libc)

    lea     rdi, [rel prompt]       ; arg1 printf = адреса рядка; rel = RIP-relative (для PIE)
    xor     eax, eax                ; al = 0 xmm-аргументів — variadic-протокол printf
    call    printf                  ; запитуємо число у користувача

    lea     rdi, [rel fmt_in]       ; arg1 scanf = "%d"
    lea     rsi, [rel n]            ; arg2 = &n — scanf пише за вказівником
    xor     eax, eax                ; 0 xmm-аргументів
    call    scanf                   ; читаємо ціле з stdin у n

    mov     eax, [rel n]            ; піднімаємо n у регістр для порівняння
    cmp     eax, 0                  ; перевіряємо нижню межу
    jl      .err                    ; n < 0 — недопустимо (від'ємні Фібоначчі не визначені)
    cmp     eax, 93                 ; перевіряємо верхню межу
    jg      .err                    ; n > 93 переповнить uint64 → невірний результат

    mov     edi, [rel n]            ; arg1 функції fibonacci = n (за SysV ABI у rdi)
    call    fibonacci               ; результат повертається в rax

    mov     rdx, rax                ; arg3 printf = fib(n)
    mov     esi, [rel n]            ; arg2 printf = саме n
    lea     rdi, [rel fmt_out]      ; arg1 printf = рядок формату
    xor     eax, eax                ; 0 xmm-аргументів
    call    printf                  ; виводимо результат

    xor     eax, eax                ; return 0 — успіх
    leave                           ; mov rsp,rbp + pop rbp одним махом — згортаємо кадр
    ret                             ; повертаємось у CRT за адресою з вершини стеку

.err:
    lea     rdi, [rel fmt_err]      ; arg1 = текст помилки
    xor     eax, eax
    call    printf
    mov     eax, 1                  ; return 1 — exit code != 0 сигналізує оболонці про помилку
    leave
    ret

fibonacci:
    push    rbp                     ; пролог: зберігаємо базу викликача
    mov     rbp, rsp                ; нова база власного кадру
    sub     rsp, 16                 ; локалі + вирівнювання перед вкладеним call

    test    edi, edi                ; n == 0 ?  (test коротший за cmp edi,0 і не пише результат)
    jnz     .check_one              ; не нуль — переходимо до перевірки 1
    xor     eax, eax                ; F(0) = 0
    leave                           ; розгортаємо власний кадр перед поверненням
    ret

.check_one:
    cmp     edi, 1                  ; n == 1 ?
    jne     .recurse                ; не одиниця — переходимо до рекурсивної гілки
    mov     eax, 1                  ; F(1) = 1
    leave
    ret

.recurse:
    mov     [rbp-4], edi            ; ПАРКУЄМО n у власному кадрі: edi не пережив би call

    dec     edi                     ; готуємо arg = n-1
    call    fibonacci               ; рекурсія: rax = fib(n-1); створюється новий кадр
    mov     [rbp-16], rax           ; ПАРКУЄМО fib(n-1) у кадрі: другий call затре rax

    mov     edi, [rbp-4]            ; піднімаємо n з кадру (edi було затерто першим call)
    sub     edi, 2                  ; arg = n-2
    call    fibonacci               ; рекурсія: rax = fib(n-2)

    add     rax, [rbp-16]           ; rax = fib(n-2) + fib(n-1) = fib(n)
    leave                           ; згортаємо власний кадр
    ret                             ; повертаємось у вищий рівень рекурсії або в main
