## pwm4_ip - 4 ngo ra PWM -> 4 LED LD4..LD7 tren Arty A7-35
set_property -dict { PACKAGE_PIN H5  IOSTANDARD LVCMOS33 } [get_ports {pwm_out_0[0]}]
set_property -dict { PACKAGE_PIN J5  IOSTANDARD LVCMOS33 } [get_ports {pwm_out_0[1]}]
set_property -dict { PACKAGE_PIN T9  IOSTANDARD LVCMOS33 } [get_ports {pwm_out_0[2]}]
set_property -dict { PACKAGE_PIN T10 IOSTANDARD LVCMOS33 } [get_ports {pwm_out_0[3]}]