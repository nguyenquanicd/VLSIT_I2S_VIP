// SPDX-License-Identifier: Apache-2.0
interface i2s_if(input logic clk, rst_n);
  timeunit 1ns; timeprecision 1ps;
  // Only the active agent calls idle and transfer. Wire inputs to external pins.
  logic bclk;
  logic ws;
  logic sd;
  wire sd_in;
  modport peer(input bclk, ws, sd, output sd_in);
  task automatic tick(); @(negedge clk); endtask
  task automatic sample_edge(); @(posedge clk); endtask

  task automatic idle();
    bclk='0; ws='0; sd='0; ws=1;
  endtask
  task automatic transfer(
    input bit [15:0] left,
    input bit [15:0] right,
    output logic [31:0] result);
    result='0;
    if(ws==1) begin ws=0; tick(); bclk=1; tick(); bclk=0; end
    for(int i=31;i>=0;i--) begin
      sd=(i>=16)?left[i-16]:right[i];
      if(i==16) ws=1;
      if(i==0) ws=0;
      tick(); bclk=1; result[i]=sd_in; tick(); bclk=0;
    end
  endtask
  clocking mon @(posedge clk);
    default input #1step;
    input rst_n, bclk, ws, sd, sd_in;
  endclocking
  i2s_checker u_checker (.*);
  `include "i2s_block.svh"
endinterface
