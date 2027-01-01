class i2s_cfg extends uvm_object;
  `uvm_object_utils(i2s_cfg)
  virtual i2s_if vif;
  uvm_active_passive_enum mode=UVM_PASSIVE;
  int unsigned max_cycles=200000;

  int unsigned monitor_slots=2,monitor_width=16,monitor_slot_bits=16;
  bit strict_ws=0;
  bit separate_return,return_right,return_lsb;
  int unsigned return_bits=24;
  bit [31:0] return_masks[$];
  bit monitor_tdm,monitor_invert_ws,monitor_right,monitor_lsb,monitor_delay=1;
  bit [31:0] monitor_mask='1;
  bit [31:0] monitor_masks[$];
  int unsigned monitor_sync_bits=1;
  int unsigned drain_time_ns=0,decode_limit=200000;
  time monitor_bclk_gap_timeout=0;
  bit trace_en=0,en_monitor_ap=1,en_cov=1;
  i2s_responder_pkg::frame_format_t format_queue[$];
  bit flush_formats_on_reset;
  function bit queue_formats(input i2s_responder_pkg::frame_format_t formats);
    if(!i2s_responder_pkg::valid_frame(monitor_slots,monitor_slot_bits,formats)) return 0;
    format_queue.push_back(formats);
    return 1;
  endfunction
  virtual function void validate();
    if(separate_return && (!return_bits || return_bits>monitor_slot_bits ||
       64'(monitor_slots)*((return_bits-1)/32+1)>32'h7fffffff ||
       (return_masks.size() && return_masks.size()!=(monitor_slots-1)/32+1)))
      `uvm_fatal("I2S_RETURN","Invalid return format")
    if(vif==null || !max_cycles || !(mode inside {UVM_ACTIVE,UVM_PASSIVE})
       || !monitor_width || monitor_slot_bits<monitor_width || monitor_slot_bits>32'h7fffffff ||
          !monitor_slots || 64'(monitor_slots)*((monitor_width-1)/32+1)>32'h7fffffff ||
          (monitor_masks.size() && monitor_masks.size()!=(monitor_slots-1)/32+1) ||
          (monitor_tdm && (!monitor_sync_bits || monitor_sync_bits>=64'(monitor_slots)*monitor_slot_bits)))
      `uvm_fatal("I2S_VIP_CFG","Invalid interface, mode, watchdog or decoder format")
  endfunction
  function new(string name="i2s_cfg"); super.new(name); endfunction
endclass
