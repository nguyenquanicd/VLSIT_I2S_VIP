class i2s_seq extends uvm_sequence #(i2s_item);
  `uvm_object_utils(i2s_seq)
  i2s_item transaction;
  function new(string name="i2s_seq"); super.new(name); endfunction
  task body();
    if(transaction==null) transaction=i2s_item::type_id::create("transaction");
    start_item(transaction); finish_item(transaction);
  endtask
endclass
