// SPDX-License-Identifier: Apache-2.0
// Commands execute in the active driver under its reset and timeout policy.
virtual class i2s_service_item extends i2s_item;
  function new(string name="i2s_service_item");
    super.new(name);
    extended_mode=1;
  endfunction
  pure virtual task execute(virtual i2s_if bus);
endclass

class i2s_service_seq #(type CMD=i2s_item) extends uvm_sequence #(i2s_item);
  typedef i2s_service_seq #(CMD) self_t;
  `uvm_object_param_utils(self_t)
  CMD command;
  function new(string name="i2s_service_seq");
    super.new(name);
    command=CMD::type_id::create("command");
  endfunction
  virtual task body();
    if(command==null) `uvm_fatal("SERVICE","Missing command")
    start_item(command);
    finish_item(command);
  endtask
endclass

class i2s_tdm_frame_cmd extends i2s_service_item;
  `uvm_object_utils(i2s_tdm_frame_cmd)
  int unsigned p_width; // input
  logic [31:0] p_slots[$]; // input
  logic [31:0] p_received[$]; // output
  function new(string name="i2s_tdm_frame_cmd");
    super.new(name);
  endfunction
  virtual function void do_copy(uvm_object rhs);
    i2s_tdm_frame_cmd src;
    if(!$cast(src,rhs) || src==null) `uvm_fatal("COPY","Unexpected service item")
    super.do_copy(rhs);
    p_width=src.p_width;
    p_slots=src.p_slots;
    p_received=src.p_received;
  endfunction
  virtual function bit do_compare(uvm_object rhs,uvm_comparer comparer);
    i2s_tdm_frame_cmd other;
    if(!$cast(other,rhs) || other==null) return 0;
    if(p_width!==other.p_width) return 0;
    if(p_slots!==other.p_slots) return 0;
    if(p_received!==other.p_received) return 0;
    return super.do_compare(rhs,comparer);
  endfunction
  virtual task execute(virtual i2s_if bus);
    if(p_width<1 || p_width>32 || !p_slots.size()) begin status=1; return; end
    bus.tdm_frame(p_width,
      p_slots,
      p_received);
  endtask
endclass
typedef i2s_service_seq #(i2s_tdm_frame_cmd) i2s_tdm_frame_seq;

// Keep a dependent series on one sequencer. Results are independent copies.
class i2s_chain_seq extends uvm_sequence #(i2s_item);
  `uvm_object_utils(i2s_chain_seq)
  i2s_item requests[$],results[$];
  bit stop_on_error=1;
  int first_error;
  function new(string name="i2s_chain_seq");
    super.new(name);
  endfunction
  virtual function void prepare_step(int unsigned index_in_chain,i2s_item q);
  endfunction
  virtual task body();
    i2s_item q;
    first_error=-1;
    results.delete();
    foreach(requests[i]) if(requests[i]==null) `uvm_fatal("CHAIN","Null request")
    if(!requests.size()) return;
    lock();
    foreach(requests[i]) begin
      if(!$cast(q,requests[i].clone()) || q==null)
        `uvm_fatal("CHAIN","Clone failed")
      prepare_step(i,q);
      start_item(q);
      finish_item(q);
      results.push_back(q);
      if(q.completion!=i2s_item::OK) begin
        if(first_error<0) first_error=i;
        if(stop_on_error || q.aborted) break;
      end
    end
    unlock();
  endtask
endclass
