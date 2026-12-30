class i2s_cfg extends uvm_object;
  `uvm_object_utils(i2s_cfg)
  virtual i2s_if vif;
  uvm_active_passive_enum mode=UVM_PASSIVE;
  int unsigned max_cycles=200000;

  int unsigned monitor_slots=2,monitor_width=16,monitor_slot_bits=16;
  bit strict_ws=0;
  bit monitor_tdm,monitor_invert_ws,monitor_right,monitor_lsb,monitor_delay=1;
  bit [31:0] monitor_mask='1;
  int unsigned drain_time_ns=0,decode_limit=200000;
  bit trace_en=0,en_monitor_ap=1,en_cov=1;
  virtual function void validate();
    if(vif==null || !max_cycles || !(mode inside {UVM_ACTIVE,UVM_PASSIVE})
       || !monitor_width || monitor_width>32 || monitor_slot_bits<monitor_width || !monitor_slots || monitor_slots>32)
      `uvm_fatal("I2S_VIP_CFG","Invalid interface, mode, watchdog or decoder format")
  endfunction
  function new(string name="i2s_cfg"); super.new(name); endfunction
endclass
