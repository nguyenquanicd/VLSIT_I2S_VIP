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
 endinterface
