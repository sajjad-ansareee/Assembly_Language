[org 0x0100]
jmp start

;Global variables
current_position: dw 3914 ;Initially the star is in middle of last row
check: db 0 ; To take input after every second timer interrupt
current_direction: db 0x0 ; Showing the current moving direction of star , 0 for right, 1 for left, 2 for up, 3 for down
condition: db 0x0 ;0 for running, 1 for won, 2 for lost
;won: db 'Won', '$'
;lost: db 'Lost', '$'
column: db 37 ;We have 80 columns
old_kb: dd 0x0
old_time: dd 0x0

clrscr:
	push ax
	push es
	push di
	mov ax, 0xb800 ; load video base in ax
	mov es, ax ; point es to video base
	mov di, 0 ; point di to top left column
	nextchar: 
        mov word [es:di], 0x0120 ; clear next char on screen
        add di, 2 ; move to next screen location
        cmp di, 4000 ; has the whole screen cleared
        jne nextchar
        pop di
        pop es
        pop ax
        ret

obstacles:
	push es
	push ax
	push di
	mov ax, 0xb800
	mov es, ax
	mov di, [current_position]
	mov word [es:di], 0x012A ;The position of the star
	mov di, 0
	mov word [es:di], 0x4020 ; red color for finish
	; Obstacle on the last column
	mov di, 158
	last_column:
		mov word [es: di], 0x2020
		add di, 160
		cmp di, 4000
		jb last_column
	push word 1600
	call horizontal_obstacle
	push word 816
	call horizontal_obstacle
	push word 440
	call vertical_obstacle
	push word 1680
	call vertical_obstacle
	push word 3000
	call horizontal_obstacle
	push word 3400
	call horizontal_obstacle
	push word 100
	call vertical_obstacle
	push word 50
	call vertical_obstacle
	push word 450
	call horizontal_obstacle
	push word 320
	call horizontal_obstacle
	push word 2500
	call horizontal_obstacle
	push word 2430
	call horizontal_obstacle
	push word 2100
	call vertical_obstacle
	push word 1968
	call horizontal_obstacle
	pop di
	pop ax
	pop es
	ret

; Horizontal obstacles have 15 length
horizontal_obstacle:
	push bp
	mov bp, sp
	push es
	push ax
	push si
	push di
	mov di, [bp+4] ;There is a return instruction in stack at bp+2
	mov ax, 0xb800
	mov es, ax
	mov si, 0
	print_horizontal:
		mov word [es:di], 0x2020
		add di, 2
		inc si
		cmp si, 15
		jb print_horizontal
		pop di
		pop si
		pop ax
		pop es
		pop bp
		ret 2 ;The starting parameter that was passed through stack

; Vertcal obstacles have height of 8 blocks
vertical_obstacle:
	push bp
	mov bp, sp
	push es
	push ax
	push si
	push di
	mov di, [bp+4] ;There is a return instruction in stack at bp+2
	mov ax, 0xb800
	mov es, ax
	mov si, 0
	print_vertical:
		mov word [es:di], 0x2020
		add di, 160
		inc si
		cmp si, 8
		jb print_vertical
		pop di
		pop si
		pop ax
		pop es
		pop bp
		ret 2 ; The starting parameter that was passed through stack

kbisr:
	push ax
	in al,0x60
	cmp al, 0x4d
	jne check_up
	mov byte [current_direction], 0 ;We have the scan code for right
	jmp end_kbisr
	check_up:
		cmp al, 0x48
		jne check_down
		mov byte [current_direction], 2 ;We have the scan code for up
		jmp end_kbisr
	check_down:
		cmp al, 0x50
		jne check_left
		mov byte [current_direction], 1 ;We have the scan code for left
		jmp end_kbisr
	check_left:
		cmp al, 0x4b
		jne end_kbisr
		mov byte [current_direction], 3 ;We have the scan code for down
	end_kbisr:
		mov al, 0x20
		out 0x20, al
		pop ax
		iret

timer:
	push ax
	push bx
	push cx
	push dx
	cmp byte [check], 0
	je not_this_time
	;in al, 0x60
	cmp byte [current_direction], 0x0
	jne not_right
	call rightward_motion
	not_right:
		cmp byte [current_direction], 0x2
		jne not_up
		call upward_motion
	not_up:
		cmp byte [current_direction], 0x1
		jne not_down
		call downward_motion
	not_down:
		cmp byte [current_direction], 0x3
		jne final_check
		call leftward_motion
	final_check:
		cmp byte [condition], 0x1
		jne check_lost
		call clrscr
		call won_the_game
		jmp not_this_time
	check_lost:
		cmp byte [condition], 0x2
		jne not_this_time
		call clrscr
		call lost_the_game
	not_this_time:
		mov byte [check], 1
		mov al, 0x20
		out 0x20, al ; end of interrupt
		pop dx
		pop cx
		pop bx
		pop ax
		iret

rightward_motion:
	push es
	push ax
	push di
	mov ax, 0xb800
	mov es, ax
	mov di, [current_position] ;Get the current position
	; Check if we have green color on our rightward side
	add di, 2
	cmp word [es:di], 0x2020 ; Green color on right side
	jne valid_right
	mov byte [condition], 0x2
	jmp end_rightward
	valid_right:
		mov di, [current_position]
		mov word [es:di], 0x0720 ;Place blank at previous position
		add di, 2
		inc byte [column] ;We have moved to next column
		mov word [es:di], 0x012A
		add word [current_position], 2 ;Updated the star position
	end_rightward:
		pop di
		pop ax
		pop es
		ret

upward_motion:
	push es
	push ax
	push di
	cmp word [current_position], 160 ;Check if we are in first row
	jb end_upward
	mov ax, 0xb800
	mov es, ax
	mov di, [current_position] ;Get the current position
	; Check if we have green or red color on our upward side
	sub di, 160
	cmp word [es:di], 0x4020 ; Red color on up
	jne check_green_up
	mov byte [condition], 0x1
	jmp end_upward
	check_green_up:
		cmp word [es:di], 0x2020
		jne valid_up
		mov byte [condition], 0x2
		jmp end_upward
	valid_up:
		mov di, [current_position]
		mov word [es:di], 0x0720 ;Place blank at previous position
		sub di, 160
		mov word [es:di], 0x012A
		sub word [current_position], 160 ;Updated the star position
	end_upward:
		pop di
		pop ax
		pop es
		ret

downward_motion:
	push es
	push ax
	push di
	cmp word [current_position], 3838 ;Check if we are in last row
	ja end_downward
	mov ax, 0xb800
	mov es, ax
	mov di, [current_position] ;Get the current position
	; Check if we have green color on our downward side
	add di, 160
	cmp word [es:di], 0x2020
	jne valid_down
	mov byte [condition], 0x2
	jmp end_downward
	valid_down:
		mov di, [current_position]
		mov word [es:di], 0x0720 ;Place blank at previous position
		add di, 160
		mov word [es:di], 0x012A
		add word [current_position], 160 ;Updated the star position
	end_downward:
		pop di
		pop ax
		pop es
		ret

leftward_motion:
	push es
	push ax
	push di
	cmp byte [column], 0 ;Check if we are in first column
	je end_leftward
	mov ax, 0xb800
	mov es, ax
	mov di, [current_position] ;Get the current position
	;Check if we have green color on our leftward side
	sub di, 2
	cmp word [es:di], 0x4020 ;Red on left
	jne check_green_left
	mov byte [condition], 0x1
	jmp end_leftward
	check_green_left:
		cmp word [es:di], 0x2020
		jne valid_left
		mov byte [condition], 0x2
		jmp end_leftward
	valid_left:
		mov di, [current_position]
		mov word [es:di], 0x0720 ;Place blank at previous position
		sub di, 2
		dec byte [column] ;We have moved to previous column
		mov word [es:di], 0x012A
		sub word [current_position], 2 ;Updated the star position
	end_leftward:
		pop di
		pop ax
		pop es
		ret

won_the_game:
	push ax
	push es
	mov ax, 0xb800
	mov es, ax
	mov ah, 0x07
	mov al, 'w'
	mov word [es:160], ax
	mov al, 'o'
	mov word [es:162], ax
	mov al, 'n'
	mov word [es:164], ax
	pop es
	pop ax
	ret

lost_the_game:
	push ax
	push es
	mov ax, 0xb800
	mov es, ax
	mov ah, 0x07
	mov al, 'l'
	mov word [es:160], ax
	mov al, 'o'
	mov word [es:162], ax
	mov al, 's'
	mov word [es:164], ax
	mov al, 't'
	mov word [es:166], ax
	pop es
	pop ax
	ret

start:
	call clrscr
	call obstacles
	; Now have to hook the timer interrupt
	xor ax, ax
	mov es, ax
	mov ax, [es:8*4]
	mov [old_time], ax
	mov ax, [es:8*4 + 2]
	mov [old_time+2], ax
	mov ax, [es:9*4]
	mov [old_kb], ax
	mov ax, [es:9*4 + 2]
	mov [old_kb+2], ax
	cli
	mov word [es: 8*4], timer
	mov [es: 8*4 + 2], cs
	mov word [es: 9*4], kbisr
	mov [es: 9*4 + 2], cs
	sti

	end:
		cmp byte [condition], 0x0
		je end
		safely_terminate:
			mov ax, [old_time]
			mov bx, [old_time+2]
			mov cx, [old_kb]
			mov dx, [old_kb+2]
			cli
			mov [es:8*4], ax
			mov [es:8*4 + 2], bx
			mov [es:9*4], cx
			mov [es:9*4 + 2], dx
			sti
			mov ax, 0x4c00
			int 0x21


;Excited to share my recent assembly language project.
;I made a maze navigation game in which there are obstacles and final destination.
;The key concepts I implemented:
;    1. Real time collision detection
;    2. Keyboard input
;    3. Dynamic obstacle generation
;    4. Added win and loose conditions
;    5. Interrupt hooking and unhooking
;    6. Safely terminating the program

;The key things I learnt:
;    1. We can make our code do anything of our choice.
;    2. After making a small project in assembly language, I have learnt that the each language has it's pros and cons.
;    3. How computer interacts with I/O devices.
