Khối IP 4 kênh PWM 8 bit độc lập điều khiển 4 LED


![Sơ đồ khối hệ thống](docs/images/sodo_khoi_he_thong.png)



## Thiết kế khối IP

![Sơ đồ nội bộ IP](docs/images/sodo_noibo_ip.png)

- Một bộ chia tần dùng chung 16 bit và một bộ đếm 8 bit đếm từ 0 đến 254 (chu kỳ gồm N = 255 bước).
- Mỗi kênh có thanh ghi đệm `duty_sh`, chỉ cập nhật khi bộ đếm đạt 254, nên đổi duty không gây xung lỗi (glitch).
- Có 4 bộ so sánh: `pwm[i] = en[i] AND (cnt < duty_sh[i])`.
- Tần số PWM: `f_PWM = f_clk / ((PRESCALE + 1) · 255)`. Với `PRESCALE = 391` thì f_PWM ≈ **1000,4 Hz**.


## Mô phỏng



![Dạng sóng mô phỏng](docs/images/mophong_core_tongquan.png)

## Hệ thống trên Vivado

MicroBlaze dùng 64 KB local memory. Hệ thống gồm AXI GPIO (4 nút BTN và 4 công tắc SW), AXI UART Lite 9600 baud, `pwm4_ip` và Clocking Wizard 100 MHz.

![Block design](docs/images/block_design.png)

### Kết quả timing và tài nguyên (100 MHz)

| Thông số | Giá trị |
|---|---|
| WNS / TNS | 1,694 ns / 0 ns |
| WHS / THS | 0,030 ns / 0 ns |
| f<sub>max</sub> ước tính | ≈ 120,4 MHz |
| Slice LUT | 1563 / 20800 (7,5 %) |
| Slice Register | 1714 / 41600 (4,1 %) |
| Block RAM Tile | 16 / 50 (32 %) |
| Riêng `pwm4_ip` | ~134 LUT, ~297 FF |

## Phần mềm (Vitis)

Mã nguồn trong thư mục `vitis_src/`:

- **SW0 = 0, chế độ tay:** nhấn BTNi để tăng độ sáng LED i qua 6 mức, rồi quay vòng.
- **SW0 = 1, chế độ tự động:** 4 LED sáng dần rồi tối dần ("thở"), lệch pha nhau tạo hiệu ứng sóng.
- **SW1 = 1:** tắt cả 4 kênh bằng cách ghi CTRL = 0.


![Kết quả UART](docs/images/uart_chedo_tay.png)

## Kết quả trên kit

![LED trên kit](docs/images/board_khoidong.png)

Khi chạy trên kit, đọc ID cho kết quả đúng, PRESCALE = 391, cả hai chế độ tay và tự động đều hoạt động, và bật SW1 thì tắt được toàn bộ LED.

## Báo cáo

Toàn văn báo cáo: [`docs/Bao_cao_pwm4_ip.pdf`](docs/Bao_cao_pwm4_ip.pdf).



https://github.com/user-attachments/assets/ecec5e27-dca2-4375-85e3-ffa3fd50949f


