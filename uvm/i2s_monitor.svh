class i2s_monitor extends uvm_monitor;
  `uvm_component_utils(i2s_monitor)
  i2s_cfg cfg;
  uvm_analysis_port #(i2s_sample) samples;
  function new(string name,uvm_component parent);
    super.new(name,parent); samples=new("samples",this);
  endfunction
  task run_phase(uvm_phase phase);
    i2s_sample pkt;
    forever begin
      @(cfg.vif.mon);
      if(cfg.vif.mon.rst_n!==1) continue;
      pkt=i2s_sample::type_id::create("pkt");
      pkt.stamp=$time;
      pkt.bclk=cfg.vif.mon.bclk;
      pkt.ws=cfg.vif.mon.ws;
      pkt.sd=cfg.vif.mon.sd;
      pkt.sd_in=cfg.vif.mon.sd_in;
      samples.write(pkt);
    end
  endtask
endclass
