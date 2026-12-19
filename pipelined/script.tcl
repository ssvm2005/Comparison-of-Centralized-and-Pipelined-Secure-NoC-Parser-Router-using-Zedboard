# 1) VIO: 5 inputs, 8 outputs (reconfigures existing vio_0, or creates it)
if {[llength [get_ips vio_0]] == 0} {
  create_ip -name vio -vendor xilinx.com -library ip -module_name vio_0
}
set_property -dict [list \
  CONFIG.C_NUM_PROBE_IN {5} \
  CONFIG.C_NUM_PROBE_OUT {8} \
  CONFIG.C_PROBE_IN0_WIDTH {16} \
  CONFIG.C_PROBE_IN1_WIDTH {16} \
  CONFIG.C_PROBE_IN2_WIDTH {16} \
  CONFIG.C_PROBE_IN3_WIDTH {32} \
  CONFIG.C_PROBE_IN4_WIDTH {8} \
  CONFIG.C_PROBE_OUT0_WIDTH {1} \
  CONFIG.C_PROBE_OUT1_WIDTH {2} \
  CONFIG.C_PROBE_OUT2_WIDTH {2} \
  CONFIG.C_PROBE_OUT3_WIDTH {2} \
  CONFIG.C_PROBE_OUT4_WIDTH {4} \
  CONFIG.C_PROBE_OUT5_WIDTH {1} \
  CONFIG.C_PROBE_OUT6_WIDTH {1} \
  CONFIG.C_PROBE_OUT7_WIDTH {1} \
] [get_ips vio_0]

# 2) ILA: 7 probes
if {[llength [get_ips ila_0]] == 0} {
  create_ip -name ila -vendor xilinx.com -library ip -module_name ila_0
}
set_property -dict [list \
  CONFIG.C_NUM_OF_PROBES {7} \
  CONFIG.C_DATA_DEPTH {1024} \
  CONFIG.C_PROBE0_WIDTH {4} \
  CONFIG.C_PROBE1_WIDTH {4} \
  CONFIG.C_PROBE2_WIDTH {64} \
  CONFIG.C_PROBE3_WIDTH {4} \
  CONFIG.C_PROBE4_WIDTH {64} \
  CONFIG.C_PROBE5_WIDTH {8} \
  CONFIG.C_PROBE6_WIDTH {3} \
] [get_ips ila_0]

generate_target all [get_ips {vio_0 ila_0}]
