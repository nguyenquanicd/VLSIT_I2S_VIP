// SPDX-License-Identifier: Apache-2.0
interface i2s_codec_clock_if(input logic clk, rst_n);
  timeunit 1ns; timeprecision 1ps;
  bit mclk, running;
  bit enabled, configured, long_high;
  longint unsigned period_ticks, numerator_rem, denominator;
  longint unsigned error_rem, remaining, high_ticks;

  function automatic bit configure(input longint unsigned period_num,period_den);
    if(enabled || running || !period_den) return 0;
    if(period_num/period_den<2) return 0;
    period_ticks=period_num/period_den;
    numerator_rem=period_num%period_den;
    denominator=period_den;
    configured=1;
    return 1;
  endfunction

  function automatic bit enable(input bit on);
    if(on && !configured) return 0;
    enabled=on;
    return 1;
  endfunction

  function automatic void start_period();
    longint unsigned span;
    span=period_ticks;
    if(numerator_rem && error_rem>=denominator-numerator_rem) begin
      error_rem-=denominator-numerator_rem;
      span++;
    end else error_rem+=numerator_rem;
    high_ticks=span/2;
    if(span[0]) begin
      if(long_high) high_ticks++;
      long_high=!long_high;
    end
    remaining=span-high_ticks;
  endfunction

  always @(negedge clk or negedge rst_n) begin
    if(rst_n!==1'b1 || (!mclk && !enabled)) begin
      mclk=0;
      running=0;
      error_rem=0;
      remaining=0;
      long_high=0;
    end else if(!running) begin
      running=1;
      start_period();
    end else begin
      remaining--;
      if(!remaining) begin
        if(mclk) begin
          mclk=0;
          if(enabled) start_period();
          else begin
            running=0;
            error_rem=0;
            long_high=0;
          end
        end else begin
          mclk=1;
          remaining=high_ticks;
        end
      end
    end
  end
endinterface

module i2s_clock_ratio_monitor #(
    parameter int unsigned FRAME_BITS=64,
    parameter int unsigned MCLK_FS=256,
    parameter int unsigned MCLK_TOLERANCE=0,
    parameter longint unsigned FRAME_TIMEOUT_TICKS=0,
    parameter bit FRAME_LEVEL=0,
    parameter bit FALLING_BCLK=0
) (
    input  logic clk, rst_n, enable, mclk, bclk, ws,
    output logic report_valid,
    output logic [3:0] flags,
    output longint unsigned bclk_edges, mclk_edges
);
  timeunit 1ns; timeprecision 1ps;
  logic last_mclk,last_bclk,last_sampled_ws;
  bit observing,unknown_sample;
  longint unsigned bclk_count,mclk_count,age;

  initial begin
    if(!FRAME_BITS || !MCLK_FS) $fatal(1,"I2S clock ratios must be positive");
  end

  task automatic report(input bit timed_out);
    longint unsigned mclk_error;
    mclk_error=mclk_count>=MCLK_FS ? mclk_count-MCLK_FS : MCLK_FS-mclk_count;
    bclk_edges<=bclk_count;
    mclk_edges<=mclk_count;
    flags<={timed_out,unknown_sample,bclk_count!=FRAME_BITS,mclk_error>MCLK_TOLERANCE};
    report_valid<=1;
  endtask

  always @(posedge clk or negedge rst_n) begin
    bit bclk_sample,mclk_rise,frame_edge;
    report_valid<=0;
    if(rst_n!==1'b1 || enable!==1'b1) begin
      last_mclk=1'bx; last_bclk=1'bx; last_sampled_ws=1'bx;
      observing=0; unknown_sample=0; age=0;
      bclk_count=0; mclk_count=0;
      flags<=0; bclk_edges<=0; mclk_edges<=0;
    end else begin
      bclk_sample=last_bclk===FALLING_BCLK && bclk===!FALLING_BCLK;
      mclk_rise=last_mclk===1'b0 && mclk===1'b1;
      frame_edge=bclk_sample && last_sampled_ws===!FRAME_LEVEL && ws===FRAME_LEVEL;
      if(frame_edge) begin
        if(observing) report(0);
        observing=1; unknown_sample=0; age=0;
        bclk_count=0; mclk_count=0;
      end else if(observing) age++;

      if(observing) begin
        unknown_sample|=$isunknown({bclk,mclk,ws});
        if(bclk_sample) bclk_count++;
        if(mclk_rise) mclk_count++;
        if(FRAME_TIMEOUT_TICKS && age>=FRAME_TIMEOUT_TICKS) begin
          report(1);
          observing=0;
        end
      end
      if(bclk_sample) last_sampled_ws=ws;
      last_bclk=bclk; last_mclk=mclk;
    end
  end
endmodule
