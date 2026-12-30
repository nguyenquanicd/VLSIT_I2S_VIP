// SPDX-License-Identifier: Apache-2.0

interface i2s_clock_if(input logic reference,rst_n);
  timeunit 1ns; timeprecision 1ps;
  realtime period_ns=0.0,previous=0.0;
  real alpha=0.125,tolerance=0.01,jitter_peak_ns=0.0,phase_gain=0.2;
  int unsigned ratio=64,stable=0,seed=33;
  bit locked=0,bclk=0;
  realtime last_rise=0.0,phase_adjust=0.0;
  always @(posedge reference or negedge rst_n) begin
    realtime delta,err,bit_period;
    if(!rst_n) begin previous=0; period_ns=0; locked=0; stable=0; phase_adjust=0; end
    else begin
      if(previous!=0) begin
        delta=$realtime-previous;
        if(period_ns==0) period_ns=delta;
        err=delta-period_ns;
        stable=((err<0?-err:err)<=tolerance*period_ns)?stable+1:0;
        period_ns+=alpha*err;
        locked=stable>=8;
        bit_period=period_ns/ratio;
        phase_adjust=$realtime-last_rise;
        phase_adjust-=$floor(phase_adjust/bit_period+0.5)*bit_period;
      end
      previous=$realtime;
    end
  end
  realtime tie_ns[$];
  int cursor=0;
  function automatic bit load_tie(string filename);
    int fd;
    realtime value,series[$];
    fd=$fopen(filename,"r"); if(!fd) return 0;
    while($fscanf(fd,"%f",value)==1) series.push_back(value);
    if(!$feof(fd) || !series.size()) begin $fclose(fd); return 0; end
    $fclose(fd); tie_ns=series; cursor=0; return 1;
  endfunction
  task automatic run_clock();
    realtime half_period;
    forever begin
      wait(rst_n && period_ns>0 && ratio>0);
      half_period=period_ns/(2.0*ratio)+phase_gain*phase_adjust/(2.0*ratio)
                 +jitter_peak_ns*$itor($dist_uniform(seed,-10000,10000))/10000.0;
      if(tie_ns.size()) begin
        int following;
        following=(cursor+1)%tie_ns.size();
        half_period+=tie_ns[following]-tie_ns[cursor]; cursor=following;
      end
      if(half_period<0.001) $fatal(1,"I2S clock delay");
      #(half_period);
      bclk=rst_n?!bclk:0; if(bclk) last_rise=$realtime;
    end
  endtask
// Alternative to run_clock. Linear interpolation at a chosen voltage.
  task automatic replay_vco(input string path,input real threshold,output int status);
    int fd,rc;
    real t,v,prev_v,prev_t,edge_t,elapsed;
    bit started;
    fd=$fopen(path,"r"); status=1;
    if(!fd) return;
    elapsed=0;
    forever begin
      rc=$fscanf(fd,"%f %f",t,v);
      if(rc==-1) begin status=started?0:1; break; end
      if(rc!=2 || t<0 || (started && t<=prev_t)) begin status=2; break; end
      if(!started) begin
        #(t); elapsed=t; bclk=v>=threshold;
      end else if((v>=threshold)!=(prev_v>=threshold)) begin
        edge_t=prev_t+(threshold-prev_v)*(t-prev_t)/(v-prev_v);
        #(edge_t-elapsed); elapsed=edge_t;
        bclk=rst_n && v>=threshold;
        if(bclk) last_rise=$realtime;
      end
      started=1; prev_t=t; prev_v=v;
    end
    $fclose(fd);
  endtask
endinterface
