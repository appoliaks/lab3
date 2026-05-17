global _start

section .text
_start:
    mov rax, 1              
    mov rdi, 1             
    mov rsi, message      
    mov rdx, msg_len        
    syscall                 

    mov rax, 60             
    xor rdi, rdi            
    syscall                 

section .data
message: db "KI-242 Markov Oleksii", 10   
msg_len equ $ - message            
