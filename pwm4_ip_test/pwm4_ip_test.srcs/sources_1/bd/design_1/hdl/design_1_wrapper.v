//Copyright 1986-2019 Xilinx, Inc. All Rights Reserved.
//--------------------------------------------------------------------------------
//Tool Version: Vivado v.2019.2 (win64) Build 2708876 Wed Nov  6 21:40:23 MST 2019
//Date        : Mon Dec 21 01:28:21 2026
//Host        : LAPTOP-2IDNLGH6 running 64-bit major release  (build 9200)
//Command     : generate_target design_1_wrapper.bd
//Design      : design_1_wrapper
//Purpose     : IP block netlist
//--------------------------------------------------------------------------------
`timescale 1 ps / 1 ps

module design_1_wrapper
   (aclk_0,
    aresetn_0,
    pwm_out_0);
  input aclk_0;
  input aresetn_0;
  output [3:0]pwm_out_0;

  wire aclk_0;
  wire aresetn_0;
  wire [3:0]pwm_out_0;

  design_1 design_1_i
       (.aclk_0(aclk_0),
        .aresetn_0(aresetn_0),
        .pwm_out_0(pwm_out_0));
endmodule
