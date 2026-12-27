/******************************************************************************
 * De tai: pwm4_ip - 4 kenh PWM 8 bit doc lap dieu khien 4 LED
 * Phan mem chay tren MicroBlaze (Vitis)
 *
 * Bang thanh ghi cua IP:
 *   0x00 CTRL      bit[3:0] = bat/tat kenh 0..3
 *   0x04 PRESCALE  f_pwm = f_clk / ((PRESCALE + 1) * 255)
 *   0x08..0x14     DUTY0..DUTY3 (0..255): 0 = tat, 255 = sang hoan toan
 *   0x18 STATUS    bit[3:0] = trang thai 4 ngo ra PWM
 *   0x1C ID        = 0x50574D34 ("PWM4")
 *
 * Cach dieu khien tren board Arty A7:
 *   SW0 = 0 : che do TAY  - nhan BTNi de tang do sang LED i (6 muc, quay vong)
 *   SW0 = 1 : che do TU DONG - 4 LED "tho" lech pha nhau (hieu ung song)
 *   SW1 = 1 : tat ca 4 kenh (ghi CTRL = 0) - kiem tra chuc nang enable
 ******************************************************************************/
#include "platform.h"
#include "xil_printf.h"
#include "xparameters.h"
#include "xil_io.h"
#include "xgpio.h"
#include "sleep.h"

/* ----- Kiem tra lai cac ten nay trong xparameters.h ----- */
#define PWM4_BASE   XPAR_PWM4_IP_0_S00_AXI_BASEADDR
#define GPIO_ID     XPAR_AXI_GPIO_0_DEVICE_ID
#define CLK_HZ      XPAR_CPU_CORE_CLOCK_FREQ_HZ      /* 100 MHz */

/* ----- Offset thanh ghi ----- */
#define REG_CTRL     0x00
#define REG_PRESCALE 0x04
#define REG_DUTY0    0x08
#define REG_STATUS   0x18
#define REG_ID       0x1C

#define BTN_CH  1          /* GPIO kenh 1: 4 nut nhan  */
#define SW_CH   2          /* GPIO kenh 2: 4 cong tac  */

XGpio gpio;

/* ================= Cac ham dieu khien IP ================= */

/* Dat tan so PWM (Hz) cho ca 4 kenh */
void pwm4_set_freq(u32 freq_hz)
{
    u32 prescale = CLK_HZ / (freq_hz * 255) - 1;
    Xil_Out32(PWM4_BASE + REG_PRESCALE, prescale);
}

/* Bat/tat cac kenh: mask bit i = 1 -> bat kenh i */
void pwm4_enable(u32 mask)
{
    Xil_Out32(PWM4_BASE + REG_CTRL, mask & 0xF);
}

/* Dat duty (0..255) cho 1 kenh (0..3) */
void pwm4_set_duty(int ch, u8 duty)
{
    Xil_Out32(PWM4_BASE + REG_DUTY0 + ch * 4, duty);
}

/* Doc lai duty cua 1 kenh */
u8 pwm4_get_duty(int ch)
{
    return (u8)Xil_In32(PWM4_BASE + REG_DUTY0 + ch * 4);
}

/* In do sang hien tai cua 4 LED */
void print_duty(void)
{
    xil_printf("LD4=%3d  LD5=%3d  LD6=%3d  LD7=%3d\r\n",
               pwm4_get_duty(0), pwm4_get_duty(1),
               pwm4_get_duty(2), pwm4_get_duty(3));
}

/* ================= Chuong trinh chinh ================= */

/* 6 muc do sang (tang theo duong cong de mat thay deu) */
const u8 level[6] = {0, 8, 32, 80, 160, 255};

int main()
{
    int idx[4] = {0, 0, 0, 0};      /* muc do sang hien tai cua tung LED (che do tay) */
    u32 btn, sw, btn_old = 0, sw_old = 0xFF;
    int t = 0;                      /* bien thoi gian cho che do tu dong */

    init_platform();
    xil_printf("\r\n===== pwm4_ip: 4 kenh PWM 8 bit =====\r\n");

    /* 1. Kiem tra IP qua thanh ghi ID */
    u32 id = Xil_In32(PWM4_BASE + REG_ID);
    xil_printf("ID = 0x%08x %s\r\n", id, (id == 0x50574D34) ? "(OK)" : "(SAI!)");

    /* 2. Khoi tao GPIO */
    XGpio_Initialize(&gpio, GPIO_ID);
    XGpio_SetDataDirection(&gpio, BTN_CH, 0xF);
    XGpio_SetDataDirection(&gpio, SW_CH,  0xF);

    /* 3. Cau hinh PWM: 1 kHz, 4 LED 4 muc sang khac nhau, bat ca 4 kenh */
    pwm4_set_freq(1000);
    pwm4_set_duty(0, 8);
    pwm4_set_duty(1, 32);
    pwm4_set_duty(2, 80);
    pwm4_set_duty(3, 255);
    pwm4_enable(0xF);
    xil_printf("PRESCALE = %d -> f_pwm ~ 1 kHz\r\n", Xil_In32(PWM4_BASE + REG_PRESCALE));
    xil_printf("Khoi dong: 4 LED sang 4 muc khac nhau\r\n");
    print_duty();
    sleep(2);

    while (1) {
        btn = XGpio_DiscreteRead(&gpio, BTN_CH) & 0xF;
        sw  = XGpio_DiscreteRead(&gpio, SW_CH)  & 0xF;

        /* Thong bao khi doi che do */
        if (sw != sw_old) {
            if (sw & 0x2)      xil_printf("\r\n[SW1=1] TAT ca 4 kenh (CTRL = 0)\r\n");
            else if (sw & 0x1) xil_printf("\r\n[SW0=1] Che do TU DONG: hieu ung song\r\n");
            else               xil_printf("\r\n[SW0=0] Che do TAY: nhan BTN0..BTN3 de doi do sang LD4..LD7\r\n");
            sw_old = sw;
        }

        /* SW1: kiem tra chuc nang enable */
        if (sw & 0x2) {
            pwm4_enable(0x0);
        } else {
            pwm4_enable(0xF);

            if (sw & 0x1) {
                /* ----- CHE DO TU DONG: 4 LED tho lech pha 1/4 chu ky ----- */
                for (int ch = 0; ch < 4; ch++) {
                    int p = (t + ch * 128) % 512;          /* pha 0..511          */
                    int tri = (p < 256) ? p : 511 - p;     /* song tam giac 0..255 */
                    pwm4_set_duty(ch, (u8)(tri * tri / 255));  /* bu do nhay cua mat */
                }
                t = (t + 4) % 512;
            } else {
                /* ----- CHE DO TAY: moi lan nhan BTNi -> LED i sang them 1 muc ----- */
                u32 pressed = btn & ~btn_old;              /* chi lay canh nhan xuong */
                for (int ch = 0; ch < 4; ch++) {
                    if (pressed & (1 << ch)) {
                        idx[ch] = (idx[ch] + 1) % 6;
                        pwm4_set_duty(ch, level[idx[ch]]);
                        xil_printf("BTN%d -> ", ch);
                        print_duty();
                    }
                }
            }
        }
        btn_old = btn;
        usleep(10000);
    }

    cleanup_platform();
    return 0;
}
