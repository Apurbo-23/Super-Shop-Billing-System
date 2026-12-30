.MODEL SMALL
.STACK 100H

.DATA
    ITEM_COUNT      DW 4
    
    MSG_HEADER      DB 0DH, 0AH, '=== SUPERSHOP BILLING SYSTEM ===  $'

    PRICE           DW 100, 200, 50, 150
    CUR_ITEM        DW 0
    CUR_IDX         DW 0
    CUR_QTY         DW 0
    ITEM1           DB 0DH, 0AH, '1. Sugar (1kg) - BDT $'
    ITEM2           DB 0DH, 0AH, '2. Oil   (1L)  - BDT $'
    ITEM3           DB 0DH, 0AH, '3. Salt  (1kg) - BDT $'
    ITEM4           DB 0DH, 0AH, '4. Milk  (1L)  - BDT $'
    MSG_MENU_HDR    DB 0DH, 0AH, 'Available Items: $'
    MSG_STK_OPEN    DB ' [Stock: $'
    MSG_STK_CLOSE   DB ']$'
    MSG_SEL_ITEM    DB 0DH, 0AH, 'Select item (1-4, 0 to checkout): $'
    MSG_BAD_ITEM    DB 0DH, 0AH, 'Invalid item! Enter 0-4. $'
    MSG_RUN_TOT     DB 0DH, 0AH, 'Running Total  : BDT $'

    TOTAL           DW 0
    THRESHOLD       DW 500
    DISCOUNT        DW 0
    MSG_BILL_HDR    DB 0DH, 0AH, '=== FINAL BILL === $'
    MSG_SUBTOTAL    DB 0DH, 0AH, 'Subtotal       : BDT $'
    MSG_PROMO_YES   DB 0DH, 0AH, 'Promo Applied  : AUTO10 (10% off)$'
    MSG_DISCOUNT    DB 0DH, 0AH, 'Discount       : -BDT $'
    MSG_PROMO_NO    DB 0DH, 0AH, 'Promo Applied  : None (need > BDT 500)$'
    MSG_FINAL       DB 0DH, 0AH, 'Final Bill     : BDT $'

    STOCK           DW 10, 5, 2, 8
    CUST_NO         DW 1
    MSG_CUST_HDR    DB 0DH, 0AH, 'Customer #$'
    MSG_SEL_QTY     DB 0DH, 0AH, 'Enter quantity (1-9, 0 to cancel): $'
    MSG_BAD_QTY     DB 0DH, 0AH, 'Invalid quantity! Enter 0-9.', 0DH, 0AH, '$'
    MSG_CANCELLED   DB 0DH, 0AH, 'Item cancelled.', 0DH, 0AH, '$'
    MSG_OUT_STOCK   DB 0DH, 0AH, 'Out of stock! Choose another item.', 0DH, 0AH, '$'
    MSG_LOW_AVAIL   DB 0DH, 0AH, 'Not enough stock! Available: $'
    MSG_UPDATED     DB 0DH, 0AH, 'Stock updated! Remaining: $'
    MSG_NEXT        DB 0DH, 0AH, '1. Next Customer   2. Exit', 0DH, 0AH 
    DB 'Select option: $'
    MSG_INVALID_OPT DB 0DH, 0AH, 'Invalid option! Enter 1 or 2.$'
    MSG_NEXT_CUST   DB 0DH, 0AH, 'Ready for next customer.', 0DH, 0AH, '$'

    LOW_LIMIT       DW 3
    MSG_STOCK_LOW   DB ' [LOW STOCK]$'
    MSG_STOCK_OUT   DB ' [OUT OF STOCK]$'
    MSG_WARN_LOW1   DB 0DH, 0AH, 'WARNING: Low stock for Item $'
    MSG_WARN_LOW2   DB '! Only $'
    MSG_WARN_LOW3   DB ' left.', 0DH, 0AH, '$'
    MSG_WARN_OUT1   DB 0DH, 0AH, 'WARNING: Item $'
    MSG_WARN_OUT2   DB ' is now OUT OF STOCK!', 0DH, 0AH, '$'

PRINT MACRO MSG
    PUSH AX
    PUSH DX
    LEA DX, MSG
    MOV AH, 09H
    INT 21H
    POP DX
    POP AX
ENDM

.CODE
MAIN PROC
    MOV AX, @DATA
    MOV DS, AX

    PRINT MSG_HEADER

CUSTOMER_LOOP:
    PRINT MSG_CUST_HDR
    
    MOV AX, CUST_NO
    CALL PRINT_NUM
    

    CALL SELECT_ITEMS

    PRINT MSG_BILL_HDR
    PRINT MSG_SUBTOTAL
    MOV AX, TOTAL
    CALL PRINT_NUM

    CALL APPLY_DISCOUNT

    PRINT MSG_FINAL
    MOV AX, TOTAL
    CALL PRINT_NUM
    

NEXT_PROMPT:
    PRINT MSG_NEXT
    MOV AH, 01H
    INT 21H

    CMP AL, '1'
    JNE CHK_EXIT
    
    CALL RESET_CUSTOMER
    JMP CUSTOMER_LOOP

CHK_EXIT:
    CMP AL, '2'
    JNE BAD_NEXT
    JMP EXIT_PROG

BAD_NEXT:
    PRINT MSG_INVALID_OPT
    JMP NEXT_PROMPT

EXIT_PROG:
    MOV AH, 4CH
    INT 21H
MAIN ENDP

SHOW_ITEM_LIST PROC
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI

    PRINT MSG_MENU_HDR
    MOV CX, ITEM_COUNT
    MOV SI, 0
    MOV BX, 1

SIL_LOOP:
    CMP BX, 1
    JE SIL_I1
    CMP BX, 2
    JE SIL_I2
    CMP BX, 3
    JE SIL_I3
    JMP SIL_I4

SIL_I1:
    PRINT ITEM1
    JMP SIL_PRINT_VAL
SIL_I2:
    PRINT ITEM2
    JMP SIL_PRINT_VAL
SIL_I3:
    PRINT ITEM3
    JMP SIL_PRINT_VAL
SIL_I4:
    PRINT ITEM4

SIL_PRINT_VAL:
    MOV AX, PRICE[SI]
    CALL PRINT_NUM
    PRINT MSG_STK_OPEN
    MOV AX, STOCK[SI]
    CALL PRINT_NUM
    PRINT MSG_STK_CLOSE
    CALL SHOW_LOW_STOCK
    

    ADD SI, 2
    INC BX
    DEC CX
    JZ SIL_DONE
    JMP SIL_LOOP

SIL_DONE:
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET
SHOW_ITEM_LIST ENDP

SELECT_ITEMS PROC
    PUSH AX
    PUSH BX
    PUSH DX
    PUSH SI

SI_LOOP:
    CALL SHOW_ITEM_LIST

SI_PROMPT:
    PRINT MSG_SEL_ITEM
    MOV AH, 01H
    INT 21H

    CMP AL, '0'
    JNE SI_CHK_LOW
    
    JMP SI_DONE

SI_CHK_LOW:
    CMP AL, '1'
    JAE SI_CHK_HIGH
    PRINT MSG_BAD_ITEM
    JMP SI_PROMPT

SI_CHK_HIGH:
    CMP AL, '4'
    JBE SI_VALID
    PRINT MSG_BAD_ITEM
    JMP SI_PROMPT

SI_VALID:
    SUB AL, '0'
    MOV AH, 0
    MOV CUR_ITEM, AX

    DEC AX
    MOV SI, AX
    ADD SI, SI
    MOV CUR_IDX, SI

    MOV CUR_QTY, 0
    CALL UPDATE_STOCK

    CMP CUR_QTY, 0
    JNE SI_CALC
    JMP SI_PROMPT

SI_CALC:
    MOV SI, CUR_IDX
    MOV AX, PRICE[SI]
    MOV BX, CUR_QTY
    MUL BX
    ADD TOTAL, AX
    

    PRINT MSG_RUN_TOT
    MOV AX, TOTAL
    CALL PRINT_NUM
    
    JMP SI_LOOP

SI_DONE:
    POP SI
    POP DX
    POP BX
    POP AX
    RET
SELECT_ITEMS ENDP

APPLY_DISCOUNT PROC
    PUSH AX
    PUSH BX
    PUSH DX

    MOV DISCOUNT, 0

    MOV AX, TOTAL
    CMP AX, THRESHOLD
    JBE AD_NO_DISCOUNT

    MOV DX, 0
    MOV BX, 10
    DIV BX
    MOV DISCOUNT, AX
    SUB TOTAL, AX

    PRINT MSG_PROMO_YES
    PRINT MSG_DISCOUNT
    MOV AX, DISCOUNT
    CALL PRINT_NUM
    JMP AD_DONE

AD_NO_DISCOUNT:
    PRINT MSG_PROMO_NO

AD_DONE:
    POP DX
    POP BX
    POP AX
    RET
APPLY_DISCOUNT ENDP

UPDATE_STOCK PROC
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI

    MOV SI, CUR_IDX
    CMP WORD PTR STOCK[SI], 0
    JNE US_QTY
    PRINT MSG_OUT_STOCK
    MOV CUR_QTY, 0
    JMP US_DONE

US_QTY:
    PRINT MSG_SEL_QTY
    MOV AH, 01H
    INT 21H

    CMP AL, '0'
    JNE US_CHK_LOW
    PRINT MSG_CANCELLED
    MOV CUR_QTY, 0
    JMP US_DONE

US_CHK_LOW:
    CMP AL, '1'
    JAE US_CHK_HIGH
    PRINT MSG_BAD_QTY
    JMP US_QTY

US_CHK_HIGH:
    CMP AL, '9'
    JBE US_QTY_OK
    PRINT MSG_BAD_QTY
    JMP US_QTY

US_QTY_OK:
    SUB AL, '0'
    MOV AH, 0
    MOV CX, AX

    CMP CX, STOCK[SI]
    JBE US_DO_SUB
    PRINT MSG_LOW_AVAIL
    MOV AX, STOCK[SI]
    CALL PRINT_NUM
    
    JMP US_QTY

US_DO_SUB:
    SUB STOCK[SI], CX
    MOV CUR_QTY, CX

    PRINT MSG_UPDATED
    MOV AX, STOCK[SI]
    CALL PRINT_NUM
    

    CALL CHECK_LOW_STOCK

US_DONE:
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET
UPDATE_STOCK ENDP

RESET_CUSTOMER PROC
    MOV TOTAL, 0
    MOV DISCOUNT, 0
    MOV CUR_QTY, 0
    INC CUST_NO
    PRINT MSG_NEXT_CUST
    RET
RESET_CUSTOMER ENDP

SHOW_LOW_STOCK PROC
    PUSH AX
    PUSH DX

    MOV AX, STOCK[SI]
    CMP AX, 0
    JNE SLT_CHK_LOW
    PRINT MSG_STOCK_OUT
    JMP SLT_DONE

SLT_CHK_LOW:
    CMP AX, LOW_LIMIT
    JA SLT_DONE
    PRINT MSG_STOCK_LOW

SLT_DONE:
    POP DX
    POP AX
    RET
SHOW_LOW_STOCK ENDP

CHECK_LOW_STOCK PROC
    PUSH AX
    PUSH BX
    PUSH DX
    PUSH SI

    MOV SI, CUR_IDX
    MOV BX, CUR_ITEM
    MOV AX, STOCK[SI]

    CMP AX, 0
    JNE CLS_CHK_LOW
    PRINT MSG_WARN_OUT1
    MOV AX, BX
    CALL PRINT_NUM
    PRINT MSG_WARN_OUT2
    JMP CLS_DONE

CLS_CHK_LOW:
    CMP AX, LOW_LIMIT
    JA CLS_DONE
    PRINT MSG_WARN_LOW1
    MOV AX, BX
    CALL PRINT_NUM
    PRINT MSG_WARN_LOW2
    MOV AX, STOCK[SI]
    CALL PRINT_NUM
    PRINT MSG_WARN_LOW3

CLS_DONE:
    POP SI
    POP DX
    POP BX
    POP AX
    RET
CHECK_LOW_STOCK ENDP

PRINT_NUM PROC
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX

    MOV BX, 10
    MOV CX, 0

PN_DIVIDE:
    MOV DX, 0
    DIV BX
    PUSH DX
    INC CX
    CMP AX, 0
    JNZ PN_DIVIDE

PN_PRINT:
    POP DX
    ADD DL, '0'
    MOV AH, 02H
    INT 21H
    LOOP PN_PRINT

    POP DX
    POP CX
    POP BX
    POP AX
    RET
PRINT_NUM ENDP

END MAIN

