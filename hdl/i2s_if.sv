// SPDX-License-Identifier: Apache-2.0
interface i2s_if(input logic clk, rst_n);
  timeunit 1ns; timeprecision 1ps;
  // Only the active agent calls idle and transfer. Wire inputs to external pins.
  logic bclk;
  logic ws;
  logic sd;
  i2s_codec_clock_if codec_clock(clk,rst_n);
  wire mclk=codec_clock.mclk;
  // Use the output enable when wiring a shared data net.
  bit shared_sd=0,sd_oe=1;
  wire sd_in;
  modport peer(input bclk, ws, sd, mclk, output sd_in);
  task automatic tick(); @(negedge clk); endtask
  task automatic sample_edge(); @(posedge clk); endtask

  // Durations are rational multiples of the reference clock period.
  // One accumulator preserves the fractional remainder across bit cells.
  bit invert_bclk,idle_ws=1;
  int unsigned setup_units=1,hold_units=1,time_divisor=1;
  longint unsigned phase_acc;
  function automatic bit configure_bclk(input bit falling,
      input int unsigned setup_length,hold_length,divisor=1);
    if(!divisor || setup_length<divisor || hold_length<divisor) return 0;
    invert_bclk=falling;
    setup_units=setup_length; hold_units=hold_length; time_divisor=divisor;
    phase_acc=0;
    return 1;
  endfunction
  function automatic bit configure_mclk_for_frame(input int unsigned channels,slot_width,mclk_fs);
    longint unsigned bits_per_frame,units_per_bit,period_num,period_den;
    if(!channels || !slot_width || !mclk_fs || !time_divisor) return 0;
    bits_per_frame=64'(channels)*slot_width;
    units_per_bit=64'(setup_units)+hold_units;
    if(!units_per_bit || bits_per_frame>64'hffffffffffffffff/units_per_bit) return 0;
    period_num=bits_per_frame*units_per_bit;
    period_den=64'(time_divisor)*mclk_fs;
    return codec_clock.configure(period_num,period_den);
  endfunction
  task automatic phase_wait(input int unsigned units);
    longint unsigned cycles;
    if(!time_divisor || units<time_divisor) $fatal(1,"Invalid I2S divider");
    phase_acc+=units;
    cycles=phase_acc/time_divisor;
    phase_acc%=time_divisor;
    repeat(cycles) tick();
  endtask
  task automatic capture_phase();
    phase_wait(setup_units); bclk=!invert_bclk;
  endtask
  task automatic launch_phase();
    phase_wait(hold_units); bclk=invert_bclk;
  endtask

  task automatic idle();
    bclk=invert_bclk; sd=0; sd_oe=!shared_sd; ws=idle_ws; phase_acc=0;
  endtask
  task automatic transfer(
    input bit [15:0] left,
    input bit [15:0] right,
    output logic [31:0] result);
    result='0;
    sd_oe=1;
    if(ws==1) begin ws=0; capture_phase(); launch_phase(); end
    for(int i=31;i>=0;i--) begin
      sd=(i>=16)?left[i-16]:right[i];
      if(i==16) ws=1;
      if(i==0) ws=0;
      capture_phase(); result[i]=sd_in; launch_phase();
    end
  endtask
  clocking mon @(posedge clk);
    default input #1step;
    input rst_n, bclk, ws, sd, sd_in;
  endclocking
  i2s_checker u_checker (.bclk(bclk ^ invert_bclk), .*);
  `include "i2s_block.svh"
endinterface
