class i2s_coverage extends uvm_subscriber #(i2s_sample);
  `uvm_component_utils(i2s_coverage)
  covergroup pin_cg with function sample(logic drive_bit, logic sense_bit);
    option.per_instance=1;
    drive_cp: coverpoint drive_bit;
    sense_cp: coverpoint sense_bit;
    pair: cross drive_cp,sense_cp;
  endgroup
  function new(string name,uvm_component parent);
    super.new(name,parent); pin_cg=new;
  endfunction
  function void write(i2s_sample t);
    pin_cg.sample(t.bclk,t.sd_in);
  endfunction
endclass

class i2s_transfer_coverage extends uvm_subscriber #(i2s_transfer);
  `uvm_component_utils(i2s_transfer_coverage)
  typedef i2s_transfer item_t;
  // COV-I2S-OUTCOME
  covergroup outcomes with function sample(bit aborted,bit malformed);
    option.per_instance=1;
    reset_abort: coverpoint aborted;
    invalid_frame: coverpoint malformed;
  endgroup
  // COV-I2S-MODES
  covergroup modes with function sample(item_t x,int unsigned n);
    option.per_instance=1;
    span: coverpoint n {
      bins zero={0}; bins single={1}; bins short_block={[2:4]};
      bins medium_block={[5:16]}; bins long_block={[17:$]};
    }
    cp_active_slots: coverpoint x.active_count() { option.auto_bin_max=16; }
    packing: coverpoint x.chunks_per_sample {
      bins one={1}; bins two={2}; bins many={[3:$]};
    }
    by_length: cross cp_active_slots,span;
    by_packing: cross packing,span;
    return_packing: coverpoint x.return_chunks {
      bins one={1}; bins two={2}; bins many={[3:$]};
    }
    directions: coverpoint (x.forward_width!=x.return_width);
    masks_differ: coverpoint x.different_masks();
    wide_route: coverpoint (n>32);
    by_duplex_format: cross packing,return_packing,directions;
    by_duplex_route: cross masks_differ,wide_route,directions;
  endgroup
  function new(string name,uvm_component parent);
    super.new(name,parent);
    outcomes=new();
    modes=new();
  endfunction
  virtual function void write(item_t t);
    outcomes.sample(t.aborted_by_reset,t.malformed);
    if(t.aborted_by_reset || t.malformed) return;
    modes.sample(t,t.chunks_per_sample?t.words.size()/t.chunks_per_sample:t.words.size());
  endfunction
endclass
