interface i2s_checker(
  input logic clk,
  input logic rst_n,
  input logic bclk,
  input logic ws,
  input logic sd,
  input logic sd_in
);
  timeunit 1ns; timeprecision 1ps;
  a_i2s_001: assert property (@(posedge clk) disable iff (rst_n!==1'b1)
    $rose(bclk) |-> !$isunknown({ws,sd})) else $error(i2s_chk_pkg::CHECK_ID);
  c_i2s_activity: cover property (@(posedge clk) disable iff (rst_n!==1'b1)
    $rose(bclk));
  c_i2s_fault_condition: cover property (@(posedge clk) disable iff (rst_n!==1'b1)
     ($rose(bclk)));

  // Opt in before releasing reset. These checks assume connected pins.
  bit strict_pins=0;
  a_i2s_clock: assert property (@(posedge clk) disable iff (rst_n!==1'b1 || !strict_pins)
    (1) |-> (!$isunknown(bclk))) else $error("I2S_PIN_CLOCK");
  c_i2s_clock_trigger: cover property (@(posedge clk) disable iff (rst_n!==1'b1 || !strict_pins)
    (1));
  a_i2s_select: assert property (@(posedge clk) disable iff (rst_n!==1'b1 || !strict_pins)
    ($fell(bclk)) |-> (!$isunknown(ws))) else $error("I2S_PIN_SELECT");
  c_i2s_select_trigger: cover property (@(posedge clk) disable iff (rst_n!==1'b1 || !strict_pins)
    ($fell(bclk)));
endinterface
