; serveur HTTP x86-64, en-tete ELF ecrit a la main
; la page est compressee a la construction (page.zz)
bits 64
org 0x400000
ehdr:   db 0x7f,"ELF",2,1,1,0
        times 8 db 0
        dw 2,62
        dd 1
        dq _start, phdr-$$, 0
        dd 0
        dw 64,56                ; phdr chevauche les 8 derniers octets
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
        push 1
        pop rsi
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
        push 16
        pop rsi
        syscall
accept: push 43
        pop rax
        mov edi,ebx
        xor esi,esi
        xor edx,edx
        syscall
        mov ebp,eax
        push 57                 ; fork : une connexion muette ne bloque rien
        pop rax
        syscall
        test eax,eax
        jz child
        push 3                  ; parent : close
        pop rax
        mov edi,ebp
        syscall
        jmp accept
child:  push 37                 ; alarm(10) : coupe les connexions trop lentes
        pop rax
        push 10
        pop rdi
        syscall                 ; renvoie 0
        mov edi,ebp             ; read de la requete (eax=0)
        push rsp
        pop rsi
        mov dh,16               ; 4096
        syscall
        mov esi,page
        mov edx,pagelen
send:   push 1                  ; write, repete jusqu'au dernier octet
        pop rax
        mov edi,ebp
        syscall
        test eax,eax
        jle quit
        add esi,eax
        sub edx,eax
        jnz send
        push 48                 ; shutdown(SHUT_WR) : fin de reponse
        pop rax
        mov edi,ebp
        push 1
        pop rsi
        syscall
        mov dh,16               ; edx valait 0
drain:  xor eax,eax             ; vide le reste de la requete avant de fermer
        mov edi,ebp
        push rsp
        pop rsi
        syscall
        test eax,eax
        jg drain
quit:   push 60
        pop rax
        xor edi,edi
        syscall

; structures qui se chevauchent (les champs partages sont sans effet)
act_term: dq quit, 0x04000000, 0
act_chld: dq 1, 0, 0
addr:     dw 2
          db 0x1f,0x90
          dd 0
page:   db "HTTP/1.0 200",13,10,"Content-Type:text/html",13,10,"Content-Encoding:deflate",13,10,13,10
        incbin "page.zz"
pagelen equ $-page
filesize equ $-$$
