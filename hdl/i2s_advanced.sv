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
// Continuous oscillator with independent reference and feedback dividers.
  real pump_ua=10,filter_pf=100,filter_ohm=1000,control_v=0.5;
  real free_mhz=1,gain_mhz_v=5,supply_v=1.8;
  real frequency_mhz;
  real tuning_volts[$],tuning_mhz[$];
  function automatic int load_tuning(string path);
    real volts[$],freqs[$],v,f;
    int fd,n;
    fd=$fopen(path,"r"); if(!fd) return 0;
    forever begin
      n=$fscanf(fd,"%f %f",v,f);
      if(n==-1) break;
      if(n!=2 || f<=0 || (volts.size() && v<=volts[$])) begin $fclose(fd); return 0; end
      volts.push_back(v); freqs.push_back(f);
    end
    $fclose(fd);
    if(volts.size()<2) return 0;
    tuning_volts=volts; tuning_mhz=freqs; return volts.size();
  endfunction
  function automatic real vco_mhz(real v);
    if(!tuning_volts.size()) return free_mhz+gain_mhz_v*v;
    if(v<=tuning_volts[0]) return tuning_mhz[0];
    for(int j=1;j<tuning_volts.size();j++) if(v<=tuning_volts[j])
      return tuning_mhz[j-1]+(v-tuning_volts[j-1])*(tuning_mhz[j]-tuning_mhz[j-1])/
             (tuning_volts[j]-tuning_volts[j-1]);
    return tuning_mhz[$];
  endfunction
  task automatic run_pll();
    bit up,dn;
    int divided;
    realtime last_update;
    event feedback;
    if(!ratio || filter_pf<=0 || free_mhz<=0 || gain_mhz_v<0) $fatal(1,"PLL settings");
    frequency_mhz=vco_mhz(control_v);
    last_update=$realtime;
    fork
      forever begin
        realtime delay_ns;
        delay_ns=500.0/frequency_mhz+jitter_peak_ns*$itor($dist_uniform(seed,-10000,10000))/10000.0;
        if(tie_ns.size()) begin
          int following;
          following=(cursor+1)%tie_ns.size();
          delay_ns+=tie_ns[following]-tie_ns[cursor]; cursor=following;
        end
        if(delay_ns<0.001) $fatal(1,"Nonpositive PLL interval");
        #(delay_ns);
        if(!rst_n) begin divided=0; bclk=0; end
        else begin
          bclk=!bclk;
          if(bclk) begin
            last_rise=$realtime; divided++;
            if(divided>=ratio) begin divided=0; ->feedback; end
          end
        end
      end
      begin
        forever begin
          real current,tune;
          bit ref_seen,fb_seen;
          ref_seen=0; fb_seen=0;
          fork
            begin @(posedge reference); ref_seen=1; end
            begin @feedback; fb_seen=1; end
            @(negedge rst_n);
          join_any
          #0;
          disable fork;
          current=pump_ua*(int'(up)-int'(dn));
          control_v+=0.001*current*($realtime-last_update)/filter_pf;
          last_update=$realtime;
          up|=ref_seen; dn|=fb_seen;
          if((up && dn) || !rst_n) begin up=0; dn=0; end
          if(!rst_n) control_v=0;
          if(control_v<0) control_v=0;
          if(control_v>supply_v) control_v=supply_v;
          tune=control_v+1e-6*pump_ua*filter_ohm*(int'(up)-int'(dn));
          if(tune<0) tune=0;
          if(tune>supply_v) tune=supply_v;
          frequency_mhz=vco_mhz(tune);
        end
      end
    join
  endtask
endinterface
