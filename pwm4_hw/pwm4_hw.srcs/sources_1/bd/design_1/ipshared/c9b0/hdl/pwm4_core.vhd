----------------------------------------------------------------------------------
-- Module : pwm4_core
-- Chuc nang: 4 kenh PWM 8 bit doc lap, dung chung 1 bo dem
--   - Bo chia tan so (prescaler 16 bit) tao xung "tick"
--   - Bo dem 8 bit dem 0..254 theo tick (1 chu ky PWM = 255 buoc)
--   - Moi kenh so sanh bo dem voi duty rieng: pwm = 1 khi cnt < duty
--       duty = 0   -> LED tat (0%)
--       duty = 255 -> LED sang hoan toan (100%)
--       duty% = duty / 255
--   - Tan so PWM: f_pwm = f_clk / ((prescale + 1) * 255)
--   - Duty duoc cap nhat dau moi chu ky PWM (thanh ghi dem - shadow)
--     de khong bi xung loi khi CPU doi duty giua chu ky
----------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity pwm4_core is
    port (
        clk      : in  std_logic;
        rst_n    : in  std_logic;                       -- reset muc thap
        enable   : in  std_logic_vector(3 downto 0);    -- bat/tat tung kenh
        prescale : in  std_logic_vector(15 downto 0);   -- he so chia tan so
        duty0    : in  std_logic_vector(7 downto 0);    -- duty kenh 0
        duty1    : in  std_logic_vector(7 downto 0);    -- duty kenh 1
        duty2    : in  std_logic_vector(7 downto 0);    -- duty kenh 2
        duty3    : in  std_logic_vector(7 downto 0);    -- duty kenh 3
        cnt_out  : out std_logic_vector(7 downto 0);    -- gia tri bo dem (de doc trang thai)
        pwm_out  : out std_logic_vector(3 downto 0)     -- 4 ngo ra PWM -> 4 LED
    );
end pwm4_core;

architecture rtl of pwm4_core is
    type duty_array is array (0 to 3) of unsigned(7 downto 0);

    signal pre_cnt  : unsigned(15 downto 0) := (others => '0');
    signal tick     : std_logic := '0';
    signal cnt      : unsigned(7 downto 0)  := (others => '0');
    signal duty_in  : duty_array;
    signal duty_sh  : duty_array := (others => (others => '0'));
    signal pwm_r    : std_logic_vector(3 downto 0) := (others => '0');
begin

    duty_in(0) <= unsigned(duty0);
    duty_in(1) <= unsigned(duty1);
    duty_in(2) <= unsigned(duty2);
    duty_in(3) <= unsigned(duty3);

    -- 1. Bo chia tan so: tick = 1 trong 1 chu ky clock, moi (prescale + 1) chu ky
    prescaler: process (clk)
    begin
        if rising_edge(clk) then
            if rst_n = '0' then
                pre_cnt <= (others => '0');
                tick    <= '0';
            elsif pre_cnt >= unsigned(prescale) then
                pre_cnt <= (others => '0');
                tick    <= '1';
            else
                pre_cnt <= pre_cnt + 1;
                tick    <= '0';
            end if;
        end if;
    end process;

    -- 2. Bo dem 8 bit chung: 0, 1, ..., 254, 0, ...
    --    Cuoi moi chu ky (cnt = 254) chep duty moi vao thanh ghi dem
    counter: process (clk)
    begin
        if rising_edge(clk) then
            if rst_n = '0' then
                cnt     <= (others => '0');
                duty_sh <= (others => (others => '0'));
            elsif tick = '1' then
                if cnt = 254 then
                    cnt     <= (others => '0');
                    duty_sh <= duty_in;
                else
                    cnt <= cnt + 1;
                end if;
            end if;
        end if;
    end process;

    -- 3. Bo so sanh cho tung kenh (4 kenh doc lap)
    gen_ch: for i in 0 to 3 generate
        compare: process (clk)
        begin
            if rising_edge(clk) then
                if rst_n = '0' or enable(i) = '0' then
                    pwm_r(i) <= '0';
                elsif cnt < duty_sh(i) then
                    pwm_r(i) <= '1';
                else
                    pwm_r(i) <= '0';
                end if;
            end if;
        end process;
    end generate;

    pwm_out <= pwm_r;
    cnt_out <= std_logic_vector(cnt);

end rtl;