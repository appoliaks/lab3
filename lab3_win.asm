global Start
extern GetStdHandle
extern WriteFile
extern ExitProcess

section .data
    message db "KI-242", 13, 10      
    msg_len equ $ - message

section .bss
    written resq 1                   

section .text
Start:
    sub rsp, 40                      

    mov ecx, -11                     
    call GetStdHandle

    ; WriteFile(handle, message, msg_len, &written, NULL)
    mov rcx, rax                     
    lea rdx, [rel message]          
    mov r8d, msg_len             
    lea r9, [rel written]           
    mov qword [rsp+32], 0          
    call WriteFile

    ; ExitProcess(0)
    xor ecx, ecx
    call ExitProcess
