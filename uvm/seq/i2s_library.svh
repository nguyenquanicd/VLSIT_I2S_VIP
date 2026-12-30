// SPDX-License-Identifier: Apache-2.0
class i2s_block_seq extends uvm_sequence #(i2s_item);
  `uvm_object_utils(i2s_block_seq)
  i2s_cfg cfg;
  i2s_item last_item;
  rand int unsigned count;
  rand bit [31:0] payload[];
  constraint shape { payload.size()==count; }
  bit prepared;

  rand bit left_justified;
  rand int unsigned slot_width,sample_width;
  constraint legal {
    count inside {[2:32]}; count%2==0; sample_width inside {[8:32]};
    slot_width inside {[8:32]}; slot_width>=sample_width;
  }

  function new(string name="i2s_block_seq");
    super.new(name);
  endfunction
  function void post_randomize();
    prepared=1;
  endfunction
  virtual function void configure_item(i2s_item q);
    q.opt_bits_per_word=sample_width; q.opt_slot_bits=slot_width;
    q.opt_left_justified=left_justified;
  endfunction
  virtual task body();
    i2s_item q;
    if(!uvm_config_db #(i2s_cfg)::get(get_sequencer(),"","cfg",cfg))
      `uvm_fatal("I2S_SEQ","Missing sequencer configuration")
    if(!prepared) begin
      if(!this.randomize()) `uvm_fatal("I2S_SEQ","Inconsistent constraints")
    end
    prepared=0;
    q=i2s_item::type_id::create("block");
    start_item(q);
    q.extended_mode=1;
    foreach(payload[k]) q.words.push_back(payload[k]);
    configure_item(q);
    finish_item(q);
    last_item=q;
  endtask
endclass

class i2s_stereo_seq extends i2s_block_seq;
  `uvm_object_utils(i2s_stereo_seq)
  constraint variant { count==2; }
  function new(string name="i2s_stereo_seq");
    super.new(name);
  endfunction
endclass

class i2s_delayed_seq extends i2s_block_seq;
  `uvm_object_utils(i2s_delayed_seq)
  constraint variant { left_justified==0; }
  function new(string name="i2s_delayed_seq");
    super.new(name);
  endfunction
endclass

class i2s_left_justified_seq extends i2s_block_seq;
  `uvm_object_utils(i2s_left_justified_seq)
  constraint variant { left_justified==1; }
  function new(string name="i2s_left_justified_seq");
    super.new(name);
  endfunction
endclass

class i2s_padded_seq extends i2s_block_seq;
  `uvm_object_utils(i2s_padded_seq)
  constraint variant { slot_width>sample_width; }
  function new(string name="i2s_padded_seq");
    super.new(name);
  endfunction
endclass

class i2s_error_seq extends uvm_sequence #(i2s_item);
  `uvm_object_utils(i2s_error_seq)
  i2s_item last_item;
  function new(string name="i2s_error_seq");
    super.new(name);
  endfunction
  virtual task body();
    last_item=i2s_item::type_id::create("fault");
    start_item(last_item);
    last_item.inj=i2s_item::UNKNOWN_DATA;
    last_item.exp_chk_id=i2s_chk_pkg::CHECK_ID;
    finish_item(last_item);
  endtask
endclass
