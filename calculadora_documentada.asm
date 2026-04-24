; ================================================================
; calculadora.asm
; Calculadora en lenguaje ensamblador x86 (32 bits) para Windows
; ================================================================

; Declaracion de funciones externas de la libreria de C (CRT de Windows)
extern _printf      ; Imprime texto en consola
extern _scanf       ; Lee texto del teclado
extern _strcmp      ; Compara dos cadenas de texto
extern _strncpy     ; Copia una cadena a otra con limite de caracteres
extern _atof        ; Convierte texto a numero decimal (double)
extern _pow         ; Calcula base elevada a exponente
extern _exit        ; Termina el programa

; Definicion de constantes
MAX_HIST    equ 20          ; El historial guarda hasta 20 expresiones
HIST_STRIDE equ 256         ; Cada expresion ocupa 256 bytes en memoria

; ================================================================
; SECCION .data
; Aqui se guardan todos los textos del programa que ya tienen valor
; ================================================================
section .data

    msg_bienvenida  db "Calculadora | usa 'x' para definir funciones, ej: x**2 + 3*x - 5", 13,10
                    db "Comandos: 'historial', 'grafica', 'salir'", 13,10,13,10, 0
                    ; Mensaje que se muestra al iniciar el programa
                    ; 13,10 = salto de linea en Windows  |  0 = fin de cadena

    msg_prompt      db "Ingresa una operacion: ", 0
                    ; Texto que se muestra antes de cada lectura del teclado

    msg_resultado   db "f(0) = %g", 13,10,13,10, 0
                    ; Formato para mostrar el resultado
                    ; %g elige automaticamente entre notacion normal o cientifica

    msg_invalida    db "Expresion invalida", 13,10,13,10, 0
                    ; Error cuando el usuario escribe algo que no se puede calcular

    msg_divzero     db "Error: division entre cero", 13,10,13,10, 0
                    ; Error cuando se intenta dividir entre cero

    msg_hist_lleno  db "Historial lleno (max 20 entradas)", 13,10, 0
                    ; Aviso cuando el historial ya tiene 20 expresiones guardadas

    msg_sin_ops     db "Sin operaciones aun", 13,10,13,10, 0
                    ; Mensaje cuando se pide historial pero no hay nada guardado

    msg_hist_item   db "%s", 13,10, 0
                    ; Formato para imprimir cada linea del historial

    msg_hist_sep    db 13,10, 0
                    ; Linea vacia que se imprime al terminar el historial

    msg_grafica     db "(grafico: requiere extension Win32 GDI)", 13,10,13,10, 0
                    ; Mensaje cuando el usuario escribe "grafica"
                    ; En Python abre una ventana; aqui solo se avisa la limitacion

    msg_sin_graf    db "Sin operaciones para graficar", 13,10,13,10, 0
                    ; Mensaje cuando se pide grafica pero el historial esta vacio 

    str_salir       db "salir",     0
                    ; Cadena para comparar si el usuario escribio "salir"

    str_historial   db "historial", 0
                    ; Cadena para comparar si el usuario escribio "historial"

    str_grafica     db "grafica",   0
                    ; Cadena para comparar si el usuario escribio "grafica"

    fmt_leer        db " %255[^\n]", 0
                    ; Formato de lectura para scanf
                    ; El espacio inicial descarta enters anteriores
                    ; %255[^\n] lee hasta 255 caracteres sin incluir el Enter

; ================================================================
; SECCION .bss
; Aqui se reserva espacio para variables que empiezan en cero
; ================================================================
section .bss

    buf_entrada     resb 256
                    ; Buffer donde se guarda lo que escribe el usuario (256 bytes)

    historial       resb (MAX_HIST * HIST_STRIDE)
                    ; Bloque de memoria para guardar 20 expresiones de 256 bytes cada una
                    ; Total: 20 x 256 = 5120 bytes

    num_entradas    resd 1
                    ; Contador de cuantas expresiones hay en el historial (1 entero de 32 bits)

    parse_pos       resd 1
                    ; Puntero que indica en que caracter va el parser al leer la expresion

    parse_error     resd 1
                    ; Codigo de error del parser: 0=sin error, 1=sintaxis, 2=division entre cero

    buf_num         resb 64
                    ; Buffer temporal para construir numeros antes de convertirlos con atof

; ================================================================
; SECCION .text
; Aqui esta el codigo ejecutable del programa
; ================================================================
section .text
global _main        ; _main es el punto de entrada del programa (como main() en C)

; ================================================================
; _main: funcion principal, contiene el bucle del programa
; ================================================================
_main:
    push    ebp             ; Guardar el registro base del caller en el stack
    mov     ebp, esp        ; Establecer nuevo marco de pila (stack frame)
    sub     esp, 8          ; Reservar 8 bytes en el stack para guardar un numero double
    push    ebx             ; Guardar EBX (se usa para el indice del historial)
    push    esi             ; Guardar ESI (se usa como puntero de texto)
    push    edi             ; Guardar EDI (se usa como puntero de escritura)

    mov     dword [num_entradas], 0
                            ; Inicializar el contador del historial en cero

    push    msg_bienvenida  ; Poner la direccion del mensaje en el stack
    call    _printf         ; Llamar a printf para imprimir el mensaje de bienvenida
    add     esp, 4          ; Limpiar el stack (cdecl: el que llama limpia los argumentos)

.loop:
    push    msg_prompt      ; Poner el prompt en el stack
    call    _printf         ; Imprimir "Ingresa una operacion: "
    add     esp, 4          ; Limpiar el stack

    push    buf_entrada     ; Segundo argumento de scanf: donde guardar lo leido
    push    fmt_leer        ; Primer argumento de scanf: el formato de lectura
    call    _scanf          ; Leer lo que escribe el usuario
    add     esp, 8          ; Limpiar los 2 argumentos del stack (2 x 4 bytes)

    cmp     eax, 1          ; scanf devuelve cuantos items leyo; comparar con 1
    jl      .salir_prog     ; Si leyo menos de 1 (EOF o error), salir del programa

    push    str_salir       ; Segundo argumento: cadena "salir"
    push    buf_entrada     ; Primer argumento: lo que escribio el usuario
    call    _strcmp         ; Comparar las dos cadenas
    add     esp, 8          ; Limpiar el stack
    test    eax, eax        ; Si strcmp devuelve 0, las cadenas son iguales
    jz      .salir_prog     ; Si son iguales, ir a salir

    push    str_historial   ; Segundo argumento: cadena "historial"
    push    buf_entrada     ; Primer argumento: lo que escribio el usuario
    call    _strcmp         ; Comparar
    add     esp, 8          ; Limpiar el stack
    test    eax, eax        ; Verificar si son iguales
    jz      .cmd_historial  ; Si son iguales, ir al comando historial

    push    str_grafica     ; Segundo argumento: cadena "grafica"
    push    buf_entrada     ; Primer argumento: lo que escribio el usuario
    call    _strcmp         ; Comparar
    add     esp, 8          ; Limpiar el stack
    test    eax, eax        ; Verificar si son iguales
    jz      .cmd_grafica    ; Si son iguales, ir al comando grafica

    mov     dword [parse_error], 0
                            ; Limpiar el codigo de error antes de parsear

    mov     dword [parse_pos], buf_entrada
                            ; Apuntar parse_pos al inicio del buffer de entrada

    call    _parse_expr     ; Llamar al parser; el resultado queda en ST(0) de la FPU

    cmp     dword [parse_error], 1
    je      .show_invalida  ; Si hay error de sintaxis, mostrar mensaje

    cmp     dword [parse_error], 2
    je      .show_divzero   ; Si hay division entre cero, mostrar mensaje

    fstp    qword [ebp-8]   ; Sacar el resultado de ST(0) y guardarlo en memoria local (8 bytes)

    push    dword [ebp-4]   ; Empujar la parte alta del double al stack (bytes 4 al 7)
    push    dword [ebp-8]   ; Empujar la parte baja del double al stack (bytes 0 al 3)
    push    msg_resultado   ; Empujar el formato "f(0) = %g"
    call    _printf         ; Imprimir el resultado
    add     esp, 12         ; Limpiar 3 argumentos del stack (3 x 4 bytes)

    mov     eax, [num_entradas]
                            ; Cargar en EAX cuantas entradas hay en el historial
    cmp     eax, MAX_HIST   ; Comparar con el maximo (20)
    jge     .hist_lleno     ; Si ya hay 20, no guardar mas

    imul    edx, eax, HIST_STRIDE
                            ; EDX = indice * 256 (calcular el desplazamiento en memoria)
    add     edx, historial  ; EDX = direccion exacta de la ranura en el historial

    push    255             ; Tercer argumento: maximo de caracteres a copiar
    push    buf_entrada     ; Segundo argumento: origen (lo que escribio el usuario)
    push    edx             ; Primer argumento: destino (ranura del historial)
    call    _strncpy        ; Copiar la expresion al historial
    add     esp, 12         ; Limpiar el stack

    inc     dword [num_entradas]
                            ; Incrementar el contador de entradas del historial
    jmp     .loop           ; Volver al inicio del bucle

.show_invalida:
    call    _fpu_clear      ; Resetear la FPU porque puede tener valores a medias
    push    msg_invalida    ; Poner el mensaje de error en el stack
    call    _printf         ; Imprimir "Expresion invalida"
    add     esp, 4          ; Limpiar el stack
    jmp     .loop           ; Volver al bucle

.show_divzero:
    call    _fpu_clear      ; Resetear la FPU
    push    msg_divzero     ; Poner el mensaje de error en el stack
    call    _printf         ; Imprimir "Error: division entre cero"
    add     esp, 4          ; Limpiar el stack
    jmp     .loop           ; Volver al bucle

.hist_lleno:
    push    msg_hist_lleno  ; Poner el aviso en el stack
    call    _printf         ; Imprimir "Historial lleno"
    add     esp, 4          ; Limpiar el stack
    jmp     .loop           ; Volver al bucle

.cmd_historial:
    cmp     dword [num_entradas], 0
                            ; Verificar si el historial esta vacio
    jz      .hist_vacio     ; Si esta vacio, saltar al mensaje correspondiente

    xor     ebx, ebx        ; EBX = 0 (inicio del indice i del bucle)

.hist_loop:
    cmp     ebx, [num_entradas]
                            ; Comparar i con la cantidad de entradas
    jge     .hist_fin       ; Si i >= num_entradas, terminar el bucle

    imul    eax, ebx, HIST_STRIDE
                            ; EAX = i * 256 (desplazamiento en memoria)
    add     eax, historial  ; EAX = direccion de historial[i]

    push    eax             ; Segundo argumento: puntero al texto de la entrada
    push    msg_hist_item   ; Primer argumento: formato "%s\n"
    call    _printf         ; Imprimir la entrada del historial
    add     esp, 8          ; Limpiar el stack

    inc     ebx             ; i++ (siguiente entrada)
    jmp     .hist_loop      ; Repetir el bucle

.hist_vacio:
    push    msg_sin_ops     ; Poner el mensaje en el stack
    call    _printf         ; Imprimir "Sin operaciones aun"
    add     esp, 4          ; Limpiar el stack
    jmp     .loop           ; Volver al bucle principal

.hist_fin:
    push    msg_hist_sep    ; Poner linea vacia en el stack
    call    _printf         ; Imprimir linea vacia al final del historial
    add     esp, 4          ; Limpiar el stack
    jmp     .loop           ; Volver al bucle principal

.cmd_grafica:
    cmp     dword [num_entradas], 0
                            ; Verificar si hay expresiones para graficar
    jz      .graf_vacio     ; Si no hay, mostrar mensaje de historial vacio

    push    msg_grafica     ; Poner el mensaje en el stack
    call    _printf         ; Imprimir aviso de limitacion de grafica
    add     esp, 4          ; Limpiar el stack
    jmp     .loop           ; Volver al bucle

.graf_vacio:
    push    msg_sin_graf    ; Poner el mensaje en el stack
    call    _printf         ; Imprimir "Sin operaciones para graficar"
    add     esp, 4          ; Limpiar el stack
    jmp     .loop           ; Volver al bucle

.salir_prog:
    pop     edi             ; Restaurar EDI desde el stack
    pop     esi             ; Restaurar ESI desde el stack
    pop     ebx             ; Restaurar EBX desde el stack
    mov     esp, ebp        ; Restaurar el stack pointer al valor original
    pop     ebp             ; Restaurar el registro base del caller
    push    0               ; Argumento para exit: codigo 0 = exito
    call    _exit           ; Terminar el programa limpiamente


; ================================================================
; _fpu_clear: resetea la unidad de punto flotante (FPU)
; Se llama cuando el parser encuentra un error y puede haber
; dejado valores incompletos en los registros ST0..ST7
; ================================================================
_fpu_clear:
    fninit                  ; Reiniciar la FPU a su estado inicial sin verificar excepciones
    ret                     ; Regresar al punto donde fue llamada esta funcion


; ================================================================
; PARSER RECURSIVO DE DESCENSO
;
; Convierte una cadena de texto como "2 + 3*x" en un numero.
; Sigue esta gramatica (de menor a mayor precedencia):
;
;   expr   → term   { ('+' | '-') term   }    suma y resta
;   term   → power  { ('*' | '/') power  }    multiplicacion y division
;   power  → factor [ '**' power ]            potencia (asocia a la derecha)
;   factor → NUMBER | 'x' | '(' expr ')' | '-' factor
;
; El resultado siempre queda en ST(0) del stack de la FPU x87
; ================================================================

; ================================================================
; _skip_spaces: avanza el puntero saltando espacios y tabulaciones
; ================================================================
_skip_spaces:
    push    esi                     ; Guardar ESI en el stack
    mov     esi, [parse_pos]        ; Cargar la posicion actual del parser en ESI

.ss_loop:
    movzx   eax, byte [esi]         ; Leer el caracter actual (extendido a 32 bits)
    cmp     al, ' '                 ; Comparar con espacio
    je      .ss_next                ; Si es espacio, saltar al siguiente caracter
    cmp     al, 9                   ; Comparar con tabulacion (ASCII 9)
    jne     .ss_done                ; Si no es ni espacio ni tab, terminar

.ss_next:
    inc     esi                     ; Avanzar al siguiente caracter
    jmp     .ss_loop                ; Repetir la verificacion

.ss_done:
    mov     [parse_pos], esi        ; Guardar la nueva posicion (ya sin espacios)
    pop     esi                     ; Restaurar ESI
    ret                             ; Regresar


; ================================================================
; _parse_factor: parsea el nivel mas basico de la expresion
; Puede ser: un numero, la variable x, una expresion entre
; parentesis, o un numero negativo
; ================================================================
_parse_factor:
    push    ebp                     ; Guardar EBP
    mov     ebp, esp                ; Nuevo marco de pila
    push    esi                     ; Guardar ESI (puntero al caracter actual)
    push    edi                     ; Guardar EDI (puntero de escritura en buf_num)

    call    _skip_spaces            ; Saltar espacios antes del factor
    mov     esi, [parse_pos]        ; Cargar posicion actual
    movzx   eax, byte [esi]         ; Leer el primer caracter significativo

    cmp     al, '-'                 ; Verificar si es signo negativo
    jne     .pf_no_neg              ; Si no es '-', saltar

    inc     esi                     ; Avanzar pasando el '-'
    mov     [parse_pos], esi        ; Actualizar posicion
    call    _parse_factor           ; Parsear el numero que sigue al '-'
    cmp     dword [parse_error], 0  ; Verificar si hubo error
    jne     .pf_done                ; Si hubo error, terminar sin tocar FPU
    fchs                            ; Cambiar el signo de ST(0): positivo↔negativo
    jmp     .pf_done                ; Ir al final

.pf_no_neg:
    cmp     al, '('                 ; Verificar si es parentesis de apertura
    jne     .pf_no_paren            ; Si no es '(', saltar

    inc     esi                     ; Avanzar pasando el '('
    mov     [parse_pos], esi        ; Actualizar posicion
    call    _parse_expr             ; Evaluar la expresion dentro del parentesis
    cmp     dword [parse_error], 0  ; Verificar si hubo error
    jne     .pf_done                ; Si hubo error, terminar

    call    _skip_spaces            ; Saltar espacios antes del ')'
    mov     esi, [parse_pos]        ; Cargar posicion actual
    movzx   eax, byte [esi]         ; Leer caracter
    cmp     al, ')'                 ; Verificar si es parentesis de cierre
    jne     .pf_err_sint            ; Si no hay ')', es error de sintaxis

    inc     esi                     ; Avanzar pasando el ')'
    mov     [parse_pos], esi        ; Actualizar posicion
    jmp     .pf_done                ; Ir al final

.pf_no_paren:
    cmp     al, 'x'                 ; Verificar si es la variable x
    jne     .pf_no_x               ; Si no es 'x', saltar

    inc     esi                     ; Avanzar pasando la 'x'
    mov     [parse_pos], esi        ; Actualizar posicion
    fldz                            ; Cargar 0.0 en ST(0) (x siempre vale 0)
    jmp     .pf_done                ; Ir al final

.pf_no_x:
    cmp     al, '0'                 ; Verificar si el caracter es un digito (minimo '0')
    jl      .pf_err_sint            ; Si es menor que '0', no es un numero valido
    cmp     al, '9'                 ; Verificar si es maximo '9'
    jg      .pf_err_sint            ; Si es mayor que '9', no es un numero valido

    mov     edi, buf_num            ; Apuntar EDI al buffer temporal de numeros

.pf_num_loop:
    movzx   eax, byte [esi]         ; Leer caracter actual

    cmp     al, '0'                 ; Comparar con '0'
    jl      .pf_check_dot           ; Si es menor, verificar si es punto decimal
    cmp     al, '9'                 ; Comparar con '9'
    jle     .pf_num_copy            ; Si esta entre '0' y '9', copiar al buffer

.pf_check_dot:
    cmp     al, '.'                 ; Verificar si es punto decimal
    je      .pf_num_copy            ; Si es '.', copiar al buffer

    cmp     al, 'e'                 ; Verificar si es 'e' de notacion cientifica
    je      .pf_num_copy            ; Si es 'e', copiar al buffer

    cmp     al, 'E'                 ; Verificar si es 'E' de notacion cientifica
    je      .pf_num_copy            ; Si es 'E', copiar al buffer

    jmp     .pf_num_done            ; Cualquier otro caracter indica fin del numero

.pf_num_copy:
    mov     [edi], al               ; Copiar el caracter al buffer temporal
    inc     esi                     ; Avanzar al siguiente caracter de la entrada
    inc     edi                     ; Avanzar al siguiente byte del buffer
    jmp     .pf_num_loop            ; Repetir para el siguiente caracter

.pf_num_done:
    mov     byte [edi], 0           ; Agregar caracter nulo al final del numero (fin de cadena)
    mov     [parse_pos], esi        ; Actualizar la posicion global del parser

    push    buf_num                 ; Argumento para atof: el numero como texto
    call    _atof                   ; Convertir el texto a double; resultado en ST(0)
    add     esp, 4                  ; Limpiar el stack
    jmp     .pf_done                ; Ir al final

.pf_err_sint:
    mov     dword [parse_error], 1  ; Marcar error de sintaxis (codigo 1)
    fldz                            ; Cargar 0.0 en ST(0) como valor de relleno

.pf_done:
    pop     edi                     ; Restaurar EDI
    pop     esi                     ; Restaurar ESI
    pop     ebp                     ; Restaurar EBP
    ret                             ; Regresar con el resultado en ST(0)


; ================================================================
; _parse_power: parsea potencias con el operador **
; La potencia asocia a la DERECHA: 2**3**2 = 2**(3**2) = 512
; ================================================================
_parse_power:
    push    ebp                     ; Guardar EBP
    mov     ebp, esp                ; Nuevo marco de pila
    sub     esp, 16                 ; Reservar 16 bytes: 8 para base y 8 para exponente
    push    esi                     ; Guardar ESI

    call    _parse_factor           ; Parsear la base; resultado en ST(0)
    cmp     dword [parse_error], 0  ; Verificar si hubo error
    jne     .pp_done                ; Si hubo error, terminar

    call    _skip_spaces            ; Saltar espacios antes del operador
    mov     esi, [parse_pos]        ; Cargar posicion actual
    movzx   eax, byte [esi]         ; Leer caracter actual
    cmp     al, '*'                 ; Verificar si es el primer '*' del operador **
    jne     .pp_done                ; Si no es '*', no hay potencia, terminar

    movzx   ecx, byte [esi+1]       ; Leer el siguiente caracter
    cmp     cl, '*'                 ; Verificar si el segundo caracter tambien es '*'
    jne     .pp_done                ; Si no, es solo multiplicacion, no potencia

    add     esi, 2                  ; Avanzar 2 posiciones para consumir el '**'
    mov     [parse_pos], esi        ; Actualizar posicion

    fstp    qword [ebp-8]           ; Sacar la base de ST(0) y guardarla en [ebp-8]

    call    _parse_power            ; Parsear el exponente (recursivo para asociar a la derecha)
    cmp     dword [parse_error], 0  ; Verificar si hubo error
    jne     .pp_done                ; Si hubo error, terminar

    fstp    qword [ebp-16]          ; Sacar el exponente de ST(0) y guardarlo en [ebp-16]

    push    dword [ebp-12]          ; Empujar parte alta del exponente
    push    dword [ebp-16]          ; Empujar parte baja del exponente
    push    dword [ebp-4]           ; Empujar parte alta de la base
    push    dword [ebp-8]           ; Empujar parte baja de la base
    call    _pow                    ; Calcular base**exponente; resultado en ST(0)
    add     esp, 16                 ; Limpiar los 4 argumentos del stack

.pp_done:
    pop     esi                     ; Restaurar ESI
    mov     esp, ebp                ; Restaurar stack pointer
    pop     ebp                     ; Restaurar EBP
    ret                             ; Regresar con el resultado en ST(0)


; ================================================================
; _parse_term: parsea multiplicaciones y divisiones
; Detecta division entre cero antes de realizarla
; ================================================================
_parse_term:
    push    ebp                     ; Guardar EBP
    mov     ebp, esp                ; Nuevo marco de pila
    push    esi                     ; Guardar ESI

    call    _parse_power            ; Parsear el primer factor; resultado en ST(0)
    cmp     dword [parse_error], 0  ; Verificar si hubo error
    jne     .pt_done                ; Si hubo error, terminar

.pt_loop:
    call    _skip_spaces            ; Saltar espacios antes del operador
    mov     esi, [parse_pos]        ; Cargar posicion actual
    movzx   eax, byte [esi]         ; Leer el operador

    cmp     al, '*'                 ; Verificar si es '*'
    jne     .pt_check_div           ; Si no, verificar si es '/'

    movzx   ecx, byte [esi+1]       ; Leer el siguiente caracter
    cmp     cl, '*'                 ; Verificar si es '**' (potencia)
    je      .pt_done                ; Si es '**', no es multiplicacion; salir del bucle

    inc     esi                     ; Avanzar pasando el '*'
    mov     [parse_pos], esi        ; Actualizar posicion
    call    _parse_power            ; Parsear el operando derecho; ST(0)=derecho, ST(1)=acumulado
    cmp     dword [parse_error], 0  ; Verificar si hubo error
    jne     .pt_done                ; Si hubo error, terminar
    fmulp   st1, st0                ; ST(1) = ST(1) * ST(0), luego sacar ST(0)
    jmp     .pt_loop                ; Continuar buscando mas multiplicaciones

.pt_check_div:
    cmp     al, '/'                 ; Verificar si es division
    jne     .pt_done                ; Si no es '/', terminar el bucle

    inc     esi                     ; Avanzar pasando el '/'
    mov     [parse_pos], esi        ; Actualizar posicion
    call    _parse_power            ; Parsear el divisor; ST(0)=divisor, ST(1)=dividendo
    cmp     dword [parse_error], 0  ; Verificar si hubo error
    jne     .pt_done                ; Si hubo error, terminar

    fldz                            ; Cargar 0.0 en ST(0); ahora ST(0)=0, ST(1)=divisor, ST(2)=dividendo
    fucomp  st1                     ; Comparar 0.0 con el divisor y sacar el 0.0
                                    ; Despues: ST(0)=divisor, ST(1)=dividendo
    fnstsw  ax                      ; Copiar los flags de la FPU al registro AX
    sahf                            ; Transferir los bits de AH a los flags del CPU (SF, ZF, CF)
    je      .pt_div_cero            ; Si ZF=1, el divisor es cero; error

    fdivp   st1, st0                ; ST(1) = ST(1) / ST(0), luego sacar ST(0)
    jmp     .pt_loop                ; Continuar buscando mas divisiones

.pt_div_cero:
    mov     dword [parse_error], 2  ; Marcar error de division entre cero (codigo 2)
    jmp     .pt_done                ; Ir al final (fpu_clear limpiara el stack FPU)

.pt_done:
    pop     esi                     ; Restaurar ESI
    pop     ebp                     ; Restaurar EBP
    ret                             ; Regresar con el resultado en ST(0)


; ================================================================
; _parse_expr: parsea sumas y restas
; Es el punto de entrada principal del parser
; ================================================================
_parse_expr:
    push    ebp                     ; Guardar EBP
    mov     ebp, esp                ; Nuevo marco de pila
    push    esi                     ; Guardar ESI

    call    _parse_term             ; Parsear el primer termino; resultado en ST(0)
    cmp     dword [parse_error], 0  ; Verificar si hubo error
    jne     .pe_done                ; Si hubo error, terminar

.pe_loop:
    call    _skip_spaces            ; Saltar espacios antes del operador
    mov     esi, [parse_pos]        ; Cargar posicion actual
    movzx   eax, byte [esi]         ; Leer el operador

    cmp     al, '+'                 ; Verificar si es suma
    je      .pe_add                 ; Si es '+', ir a la suma

    cmp     al, '-'                 ; Verificar si es resta
    je      .pe_sub                 ; Si es '-', ir a la resta

    jmp     .pe_done                ; Cualquier otro caracter indica fin de la expresion

.pe_add:
    inc     esi                     ; Avanzar pasando el '+'
    mov     [parse_pos], esi        ; Actualizar posicion
    call    _parse_term             ; Parsear el termino derecho; ST(0)=nuevo, ST(1)=acumulado
    cmp     dword [parse_error], 0  ; Verificar si hubo error
    jne     .pe_done                ; Si hubo error, terminar
    faddp   st1, st0                ; ST(1) = ST(1) + ST(0), luego sacar ST(0)
    jmp     .pe_loop                ; Continuar buscando mas sumas o restas

.pe_sub:
    inc     esi                     ; Avanzar pasando el '-'
    mov     [parse_pos], esi        ; Actualizar posicion
    call    _parse_term             ; Parsear el termino derecho
    cmp     dword [parse_error], 0  ; Verificar si hubo error
    jne     .pe_done                ; Si hubo error, terminar
    fsubp   st1, st0                ; ST(1) = ST(1) - ST(0), luego sacar ST(0)
    jmp     .pe_loop                ; Continuar buscando mas sumas o restas

.pe_done:
    pop     esi                     ; Restaurar ESI
    pop     ebp                     ; Restaurar EBP
    ret                             ; Regresar con el resultado final en ST(0)
