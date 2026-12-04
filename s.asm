; serveur HTTP x86-64, en-tete ELF ecrit a la main
; la page est compressee a la construction (page.gz)
bits 64
org 0x400000
ehdr:   db 0x7f,"ELF",2,1,1,0
        times 8 db 0
        dw 2,62
        dd 1
        dq _start, phdr-$$, 0
        dd 0
        dw 64,56,1,0,0,0
phdr:   dd 1,5
        dq 0,$$,$$,filesize,filesize,0x1000

_start:
        ; SIGTERM -> exit (pour que "docker stop" soit immediat)
        mov al,13
        mov dil,15
        mov esi,act_term
        xor edx,edx
        mov r10b,8
        syscall
        ; SIGCHLD ignore -> pas de zombies
        mov al,13
        mov dil,17
        mov esi,act_chld
        syscall
        mov al,41               ; socket(AF_INET, SOCK_STREAM, 0)
        mov dil,2
        mov esi,1
        xor edx,edx
        syscall
        mov ebx,eax
        mov al,49               ; bind 0.0.0.0:8080
        mov edi,ebx
        mov esi,addr
        mov dl,16
        syscall
        mov al,50               ; listen
        mov edi,ebx
        mov esi,16
        syscall
accept: mov eax,43
        mov edi,ebx
        xor esi,esi
        xor edx,edx
        syscall
        mov ebp,eax
        mov eax,57              ; fork : une connexion muette ne bloque rien
        syscall
        test eax,eax
        jz child
        mov eax,3               ; parent : close
        mov edi,ebp
        syscall
        jmp accept
child:  mov eax,37              ; alarm(10) : coupe les connexions trop lentes
        mov edi,10
        syscall
        xor eax,eax             ; read de la requete
        mov edi,ebp
        mov rsi,rsp
        mov edx,4096
        syscall
        mov r12d,page
        mov r13d,pagelen
send:   mov eax,1               ; write, repete jusqu'au dernier octet
        mov edi,ebp
        mov rsi,r12
        mov rdx,r13
        syscall
        test rax,rax
        jle quit
        add r12,rax
        sub r13,rax
        jnz send
        mov eax,48              ; shutdown(SHUT_WR) : fin de reponse
        mov edi,ebp
        mov esi,1
        syscall
drain:  xor eax,eax             ; vide le reste de la requete avant de fermer
        mov edi,ebp
        mov rsi,rsp
        mov edx,4096
        syscall
        test rax,rax
        jg drain
quit:   mov eax,60
        xor edi,edi
        syscall

act_term: dq quit, 0x04000000, 0, 0
act_chld: dq 1, 0, 0, 0
addr:     dw 2
          db 0x1f,0x90
          dd 0
          dq 0
page:   db "HTTP/1.0 200 OK",13,10,"Content-Type:text/html;charset=utf-8",13,10,"Content-Encoding:gzip",13,10,13,10
        incbin "page.gz"
pagelen equ $-page
filesize equ $-$$
