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
