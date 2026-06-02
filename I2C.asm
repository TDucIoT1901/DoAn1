$NOMOD51
$INCLUDE (REG52.INC)

; ===================================================================
; Ð? ÁN 1: ÐO NHI?T Ð? NTC - B?N ASSEMBLY HOÀN CH?NH (CHU?N CÚ PHÁP)
; ===================================================================

; --- KHAI BÁO CHÂN ---
SCL     BIT P2.0
SDA     BIT P2.1
ADC_RD  BIT P3.7
ADC_WR  BIT P3.6
ADC_INT BIT P3.3
PCF_ADDR EQU 40H    

; --- BI?N RAM ---
RAW_VAL EQU 30H     
TEMP_I  EQU 31H     
TEMP_D  EQU 32H     

        ORG 0000H
        JMP MAIN

; ===================================================================
; CHUONG TRÌNH CHÍNH
; ===================================================================
        ORG 0100H
MAIN:
        CALL LCD_INIT       

LOOP:
        MOV P1, #0FFH       

        ; Phát l?nh Start Conversion cho ADC0804
        CLR ADC_WR          
        CALL DELAY_50US
        SETB ADC_WR         

        CALL DELAY_100US    
WAIT_ADC:
        JB ADC_INT, WAIT_ADC 

        CALL DELAY_100MS

        ; Ð?c d? li?u (RD)
        CLR ADC_RD          
        CALL DELAY_500MS    
        MOV A, P1           
        MOV RAW_VAL, A      
        SETB ADC_RD         

        ; N?i suy nhi?t d? t? B?ng tra (LUT)
        MOV DPTR, #LUT_TEMP_INT 
        MOVC A, @A+DPTR         
        MOV TEMP_I, A           

        MOV A, RAW_VAL          
        MOV DPTR, #LUT_TEMP_DEC 
        MOVC A, @A+DPTR         
        MOV TEMP_D, A           

        ; Hi?n th? k?t qu? ra LCD
        CALL DISPLAY_RESULT

        CALL DELAY_500MS    
        JMP LOOP            

; ===================================================================
; CÁC HÀM GIAO TI?P I2C C?P TH?P
; ===================================================================
I2C_START:
        SETB SDA
        SETB SCL
        CALL DELAY_10US
        CLR SDA
        CALL DELAY_10US
        CLR SCL
        RET

I2C_STOP:
        CLR SDA
        SETB SCL
        CALL DELAY_10US
        SETB SDA
        CALL DELAY_10US
        RET

I2C_WRITE:          
        MOV R2, #8
W_LOOP: 
        RLC A
        MOV SDA, C
        SETB SCL
        CALL DELAY_10US
        CLR SCL
        CALL DELAY_10US
        DJNZ R2, W_LOOP
        
        SETB SDA
        SETB SCL
        CALL DELAY_10US
        CLR SCL
        RET 

; ===================================================================
; CÁC HÀM ÐI?U KHI?N LCD
; ===================================================================
LCD_SEND:           
        MOV R4, A
        
        ; G?i n?a byte cao
        ANL A, #0F0H
        ORL A, #08H
        ORL A, R3
        MOV R5, A
        CALL I2C_START
        MOV A, #PCF_ADDR
        CALL I2C_WRITE
        MOV A, R5
        ORL A, #04H
        CALL I2C_WRITE 
        MOV A, R5
        ANL A, #0FBH
        CALL I2C_WRITE 
        CALL I2C_STOP
        
        ; G?i n?a byte th?p
        MOV A, R4
        SWAP A
        ANL A, #0F0H
        ORL A, #08H
        ORL A, R3
        MOV R5, A
        CALL I2C_START
        MOV A, #PCF_ADDR
        CALL I2C_WRITE
        MOV A, R5
        ORL A, #04H
        CALL I2C_WRITE
        MOV A, R5
        ANL A, #0FBH
        CALL I2C_WRITE
        CALL I2C_STOP
        RET

LCD_INIT:
        CALL DELAY_100MS
        MOV R3, #00H
        
        MOV A, #33H
        CALL LCD_SEND
        MOV A, #32H
        CALL LCD_SEND
        MOV A, #28H
        CALL LCD_SEND
        MOV A, #0CH
        CALL LCD_SEND
        MOV A, #01H
        CALL LCD_SEND
        CALL DELAY_100MS
        RET

DISPLAY_RESULT:
        ; Dòng 1: In T: XX.X C
        MOV R3, #00H
        MOV A, #80H
        CALL LCD_SEND 
        
        MOV R3, #01H
        MOV A, #'T'
        CALL LCD_SEND
        MOV A, #':'
        CALL LCD_SEND
        
        ; --- X? LÝ NHI?T Ð? ÂM ---
        MOV A, TEMP_I
        JNB ACC.7, IN_DUONG  
        
        ; N?u là s? âm:
        MOV R3, #01H
        MOV A, #'-'          
        CALL LCD_SEND
        
        MOV A, TEMP_I        
        CPL A                
        INC A                
        MOV TEMP_I, A        
        SJMP CHIA_SO         
        
IN_DUONG:
        MOV R3, #01H
        MOV A, #' '          ; Thêm kho?ng tr?ng d? LCD không b? l?ch
        CALL LCD_SEND

CHIA_SO:
        ; In hàng ch?c
        MOV A, TEMP_I
        MOV B, #10
        DIV AB
        ADD A, #48
        CALL LCD_SEND 
        
        ; In hàng don v?
        MOV A, B
        ADD A, #48
        CALL LCD_SEND 
        
        ; ---> ÐÂY LÀ D?U CH?M B? THI?U <---
        MOV A, #'.'
        CALL LCD_SEND
        
        ; In ph?n th?p phân
        MOV A, TEMP_D
        ADD A, #48
        CALL LCD_SEND 
        
        ; Dòng 2: In BIT: XXX
        MOV R3, #00H
        MOV A, #0C0H
        CALL LCD_SEND 
        
        MOV R3, #01H
        MOV A, #'B'
        CALL LCD_SEND
        MOV A, #'I'
        CALL LCD_SEND
        MOV A, #'T'
        CALL LCD_SEND
        MOV A, #':'
        CALL LCD_SEND
        
        ; Tách và in giá tr? RAW
        MOV A, RAW_VAL
        MOV B, #100
        DIV AB
        ADD A, #48
        CALL LCD_SEND
        MOV A, B
        MOV B, #10
        DIV AB
        ADD A, #48
        CALL LCD_SEND
        MOV A, B
        ADD A, #48
        CALL LCD_SEND
        RET

; --- CÁC HÀM TR? ---
DELAY_10US:  
        MOV R7, #5
DJNZ_10:
        DJNZ R7, DJNZ_10
        RET

DELAY_50US:  
        MOV R7, #25
DJNZ_50:
        DJNZ R7, DJNZ_50
        RET

DELAY_100US: 
        MOV R7, #50
DJNZ_100:
        DJNZ R7, DJNZ_100
        RET

DELAY_100MS: 
        MOV R6, #100 
D1:     
        MOV R7, #250
D2:     
        DJNZ R7, D2
        DJNZ R6, D1
        RET

DELAY_500MS: 
        MOV R5, #5
D500:   
        CALL DELAY_100MS
        DJNZ R5, D500
        RET

; --- B?NG TRA NHI?T Ð? (LUT) ---
        ORG 0800H
LUT_TEMP_INT:
	DB 0, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99
	DB 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99
	DB 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99
	DB 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99
	DB 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99
	DB 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99
	DB 99, 99, 99, 99, 99, 99, 99, 99, 98, 98, 97, 96, 96, 95, 95, 94
	DB 94, 93, 93, 92, 91, 91, 90, 90, 89, 89, 88, 88, 87, 87, 86, 86
	DB 85, 85, 84, 84, 83, 83, 82, 82, 81, 81, 80, 80, 79, 79, 78, 78
	DB 77, 77, 76, 76, 75, 75, 74, 74, 73, 73, 72, 72, 71, 71, 70, 70
	DB 69, 69, 68, 67, 67, 66, 66, 65, 65, 64, 64, 63, 63, 62, 62, 61
	DB 61, 60, 60, 59, 59, 58, 58, 57, 57, 56, 55, 55, 54, 54, 53, 53
	DB 52, 52, 51, 50, 50, 49, 49, 48, 47, 47, 46, 45, 45, 44, 44, 43
	DB 42, 42, 41, 40, 40, 39, 38, 37, 37, 36, 35, 34, 34, 33, 32, 31
	DB 30, 29, 28, 27, 27, 26, 25, 24, 23, 21, 20, 19, 18, 17, 15, 14
	DB 12, 11, 9, 8, 6, 4, 2, 0, -2, -5, -9, -13, -18, -24, -35, 0

LUT_TEMP_DEC:
	DB 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
	DB 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
	DB 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
	DB 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
	DB 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
	DB 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
	DB 0, 0, 0, 0, 0, 0, 0, 0, 6, 0, 5, 9, 3, 8, 2, 7
	DB 1, 6, 0, 5, 9, 4, 9, 3, 8, 3, 7, 2, 7, 2, 6, 1
	DB 6, 1, 6, 1, 6, 0, 5, 0, 5, 0, 5, 0, 5, 0, 5, 0
	DB 5, 0, 5, 0, 5, 0, 5, 0, 5, 0, 5, 0, 5, 0, 5, 0
	DB 5, 0, 5, 9, 4, 9, 4, 9, 4, 9, 4, 9, 3, 8, 3, 8
	DB 3, 7, 2, 7, 1, 6, 1, 5, 0, 4, 9, 3, 8, 2, 7, 1
	DB 5, 0, 4, 8, 2, 6, 0, 4, 8, 2, 6, 9, 3, 7, 0, 4
	DB 7, 0, 3, 7, 0, 3, 5, 8, 1, 3, 6, 8, 0, 2, 3, 5
	DB 6, 8, 9, 9, 0, 0, 0, 0, 0, 9, 7, 6, 3, 1, 8, 4
	DB 9, 4, 8, 1, 2, 3, 1, 1, 7, 7, 0, 0, 0, 7, 3, 0
        END