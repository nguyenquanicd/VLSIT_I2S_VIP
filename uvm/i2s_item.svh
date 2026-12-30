class i2s_item extends uvm_sequence_item;
  `uvm_object_utils(i2s_item)
  rand bit [15:0] left;
  rand bit [15:0] right;
  logic [31:0] result;
  bit aborted;
  bit extended_mode;
  logic [31:0] words[$], masks[$], responses[$];
  int unsigned status;
  int unsigned opt_bits_per_word = 16;
  int unsigned opt_slot_bits = 16;
  int unsigned opt_left_justified = 0;
  function new(string name="i2s_item");
    super.new(name);
    left=1; right=2;
  endfunction
endclass

class i2s_sample extends uvm_sequence_item;
  `uvm_object_utils(i2s_sample)
  logic bclk;
  logic ws;
  logic sd;
  logic sd_in;
  time stamp;
  function new(string name="i2s_sample"); super.new(name); endfunction
endclass
