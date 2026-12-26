----------------------------------------------------------------------------------
-- Testbench cho pwm4_core (tu kiem tra)
-- Clock 100 MHz. Do so chu ky muc 1 cua tung kenh trong 1 chu ky PWM
-- va so sanh voi gia tri mong doi = duty * (prescale + 1)
----------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity pwm4_core_tb is
end pwm4_core_tb;

architecture sim of pwm4_core_tb is
    constant T : time := 10 ns;

    signal clk      : std_logic := '0';
    signal rst_n    : std_logic := '0';
    signal enable   : std_logic_vector(3 downto 0) := "0000";
    signal prescale : std_logic_vector(15 downto 0) := (others => '0');
    signal duty0, duty1, duty2, duty3 : std_logic_vector(7 downto 0) := (others => '0');
    signal cnt_out  : std_logic_vector(7 downto 0);
    signal pwm_out  : std_logic_vector(3 downto 0);
    signal done     : boolean := false;

    type int_array is array (0 to 3) of integer;
begin

    uut: entity work.pwm4_core
        port map (clk => clk, rst_n => rst_n, enable => enable, prescale => prescale,
                  duty0 => duty0, duty1 => duty1, duty2 => duty2, duty3 => duty3,
                  cnt_out => cnt_out, pwm_out => pwm_out);

    clk_gen: process
    begin
        while not done loop
            clk <= '0'; wait for T/2;
            clk <= '1'; wait for T/2;
        end loop;
        wait;
    end process;

    stim: process
        variable hi     : int_array;
        variable errors : integer := 0;

        -- Do 1 chu ky PWM (255 * (pre+1) clock) roi so sanh voi mong doi
        procedure measure(pre : integer; exp : int_array; name : string) is
        begin
            -- cho 2 chu ky PWM de duty moi duoc nap vao thanh ghi dem
            wait for 2 * 255 * (pre + 1) * T;
            -- dong bo voi dau chu ky (cnt = 0)
            wait until rising_edge(clk) and unsigned(cnt_out) = 0;
            wait until rising_edge(clk);   -- ngo ra tre 1 clock so voi bo dem
            hi := (others => 0);
            for k in 1 to 255 * (pre + 1) loop
                for i in 0 to 3 loop
                    if pwm_out(i) = '1' then hi(i) := hi(i) + 1; end if;
                end loop;
                wait until rising_edge(clk);
            end loop;
            for i in 0 to 3 loop
                if hi(i) = exp(i) then
                    report name & " kenh " & integer'image(i) & ": muc 1 = " & integer'image(hi(i))
                           & " / " & integer'image(255 * (pre + 1)) & " clock -> OK";
                else
                    report name & " kenh " & integer'image(i) & ": muc 1 = " & integer'image(hi(i))
                           & " (mong doi " & integer'image(exp(i)) & ") -> SAI" severity error;
                    errors := errors + 1;
                end if;
            end loop;
        end procedure;
    begin
        wait for 50 ns;
        rst_n <= '1';

        -- TH1: prescale = 0 (1 buoc = 1 clock), 4 kenh 4 muc khac nhau
        enable   <= "1111";
        prescale <= std_logic_vector(to_unsigned(0, 16));
        duty0 <= std_logic_vector(to_unsigned(32,  8));   -- 12.5%
        duty1 <= std_logic_vector(to_unsigned(96,  8));   -- 37.6%
        duty2 <= std_logic_vector(to_unsigned(160, 8));   -- 62.7%
        duty3 <= std_logic_vector(to_unsigned(224, 8));   -- 87.8%
        measure(0, (32, 96, 160, 224), "TH1");

        -- TH2: truong hop bien (0% va 100%), tat kenh 1 (enable = 1101)
        enable <= "1101";
        duty0 <= std_logic_vector(to_unsigned(255, 8));   -- 100%
        duty1 <= std_logic_vector(to_unsigned(200, 8));   -- kenh bi tat -> 0
        duty2 <= std_logic_vector(to_unsigned(0,   8));   -- 0%
        duty3 <= std_logic_vector(to_unsigned(128, 8));   -- 50%
        measure(0, (255, 0, 0, 128), "TH2");

        -- TH3: prescale = 3 (1 buoc = 4 clock) -> chu ky PWM dai gap 4
        enable   <= "1111";
        prescale <= std_logic_vector(to_unsigned(3, 16));
        duty0 <= std_logic_vector(to_unsigned(32,  8));
        duty1 <= std_logic_vector(to_unsigned(96,  8));
        duty2 <= std_logic_vector(to_unsigned(160, 8));
        duty3 <= std_logic_vector(to_unsigned(224, 8));
        measure(3, (128, 384, 640, 896), "TH3");

        if errors = 0 then
            report "===== pwm4_core: TAT CA DUNG =====";
        else
            report "===== pwm4_core: CO " & integer'image(errors) & " LOI =====" severity error;
        end if;
        done <= true;
        wait;
    end process;
end sim;