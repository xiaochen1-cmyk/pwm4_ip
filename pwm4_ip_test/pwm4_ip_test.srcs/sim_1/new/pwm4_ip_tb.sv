`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Testbench kiem tra IP pwm4_ip qua bus AXI4-Lite bang AXI Verification IP
// Block design "design_1": axi_vip_0 (MASTER, AXI4LITE) -> pwm4_ip_0 (S00_AXI)
// Dia chi IP: 0xC000_0000.  Port ngoai: aclk_0, aresetn_0, pwm_out_0[3:0]
//////////////////////////////////////////////////////////////////////////////////
import axi_vip_pkg::*;
import design_1_axi_vip_0_0_pkg::*;

module pwm4_ip_tb();
    bit  aclk    = 0;
    bit  aresetn = 0;
    wire [3:0] pwm;

    localparam bit [31:0] BASE = 32'hC0000000;
    localparam bit [31:0] CTRL = 32'h00, PRESCALE = 32'h04,
                          DUTY0 = 32'h08, DUTY1 = 32'h0C, DUTY2 = 32'h10, DUTY3 = 32'h14,
                          STATUS = 32'h18, ID = 32'h1C;

    xil_axi_prot_t prot = 0;
    xil_axi_resp_t resp;
    bit [31:0] rd;
    int errors = 0;

    always #5ns aclk = ~aclk;   // clock 100 MHz

    design_1_wrapper DUT (.aclk_0(aclk), .aresetn_0(aresetn), .pwm_out_0(pwm));

    design_1_axi_vip_0_0_mst_t master_agent;

    // ---- Ghi / doc thanh ghi ----
    task automatic wr(input bit [31:0] off, input bit [31:0] data);
        master_agent.AXI4LITE_WRITE_BURST(BASE + off, prot, data, resp);
    endtask

    task automatic rd_reg(input bit [31:0] off, output bit [31:0] data);
        master_agent.AXI4LITE_READ_BURST(BASE + off, prot, data, resp);
    endtask

    task automatic check(input string name, input bit [31:0] off, input bit [31:0] exp);
        rd_reg(off, rd);
        if (rd !== exp) begin
            errors++;
            $display("  %-8s = %h (mong doi %h) -> SAI", name, rd, exp);
        end else
            $display("  %-8s = %h -> OK", name, rd);
    endtask

    // ---- Do so clock muc 1 cua 4 kenh trong 1 chu ky PWM (255 clock khi PRESCALE = 0) ----
    int hi[4];
    task automatic measure(input int exp0, exp1, exp2, exp3);
        int exp[4];
        exp = '{exp0, exp1, exp2, exp3};
        repeat (600) @(posedge aclk);              // cho duty moi co hieu luc
        for (int i = 0; i < 4; i++) hi[i] = 0;
        repeat (255) begin
            @(posedge aclk);
            for (int i = 0; i < 4; i++) if (pwm[i]) hi[i]++;
        end
        for (int i = 0; i < 4; i++) begin
            if (hi[i] == exp[i])
                $display("  kenh %0d: muc 1 = %0d / 255 clock (%0d%%) -> OK", i, hi[i], hi[i]*100/255);
            else begin
                errors++;
                $display("  kenh %0d: muc 1 = %0d (mong doi %0d) -> SAI", i, hi[i], exp[i]);
            end
        end
    endtask

    initial begin
        master_agent = new("master vip agent", DUT.design_1_i.axi_vip_0.inst.IF);
        master_agent.set_agent_tag("Master VIP");
        master_agent.set_verbosity(0);
        master_agent.start_master();

        #50ns aresetn = 1;
        #20ns;

        $display("1. Doc thanh ghi ID:");
        check("ID", ID, 32'h50574D34);

        $display("2. Ghi cau hinh va doc lai:");
        wr(PRESCALE, 0);            // 1 buoc = 1 clock -> chu ky PWM = 255 clock
        wr(DUTY0, 0);               //   0%
        wr(DUTY1, 64);              //  25%
        wr(DUTY2, 128);             //  50%
        wr(DUTY3, 255);             // 100%
        wr(CTRL, 4'b1111);          // bat ca 4 kenh
        check("CTRL",  CTRL,  32'hF);
        check("DUTY0", DUTY0, 0);
        check("DUTY1", DUTY1, 64);
        check("DUTY2", DUTY2, 128);
        check("DUTY3", DUTY3, 255);

        $display("3. Do duty 4 kenh (0 / 64 / 128 / 255):");
        measure(0, 64, 128, 255);

        $display("4. Doi duty, tat kenh 1 (CTRL = 1101):");
        wr(DUTY0, 255);
        wr(DUTY1, 200);
        wr(DUTY2, 10);
        wr(DUTY3, 191);
        wr(CTRL, 4'b1101);
        measure(255, 0, 10, 191);

        if (errors == 0) $display("===== pwm4_ip: TEST SUCCEEDED =====");
        else             $display("===== pwm4_ip: TEST FAILED (%0d loi) =====", errors);
        $finish;
    end
endmodule