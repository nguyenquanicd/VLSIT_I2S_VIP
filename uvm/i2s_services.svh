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

class i2s_tdm_stream_cmd extends i2s_service_item;
  `uvm_object_utils(i2s_tdm_stream_cmd)
  int unsigned p_channels; // input
  int unsigned p_width; // input
  int unsigned p_slot_width; // input
  int unsigned p_sync_bits; // input
  bit p_delayed; // input
  bit p_inverted; // input
  bit p_right_align; // input
  bit p_lsb; // input
  bit [31:0] p_masks[$]; // input
  logic [31:0] p_samples[$]; // input
  logic [31:0] p_captured[$]; // output
  int unsigned p_status; // output
  function new(string name="i2s_tdm_stream_cmd");
    super.new(name);
  endfunction
  virtual function void do_copy(uvm_object rhs);
    i2s_tdm_stream_cmd src;
    if(!$cast(src,rhs) || src==null) `uvm_fatal("COPY","Unexpected service item")
    super.do_copy(rhs);
    p_channels=src.p_channels;
    p_width=src.p_width;
    p_slot_width=src.p_slot_width;
    p_sync_bits=src.p_sync_bits;
    p_delayed=src.p_delayed;
    p_inverted=src.p_inverted;
    p_right_align=src.p_right_align;
    p_lsb=src.p_lsb;
    p_masks=src.p_masks;
    p_samples=src.p_samples;
    p_captured=src.p_captured;
    p_status=src.p_status;
  endfunction
  virtual function bit do_compare(uvm_object rhs,uvm_comparer comparer);
    i2s_tdm_stream_cmd other;
    if(!$cast(other,rhs) || other==null) return 0;
    if(p_channels!==other.p_channels) return 0;
    if(p_width!==other.p_width) return 0;
    if(p_slot_width!==other.p_slot_width) return 0;
    if(p_sync_bits!==other.p_sync_bits) return 0;
    if(p_delayed!==other.p_delayed) return 0;
    if(p_inverted!==other.p_inverted) return 0;
    if(p_right_align!==other.p_right_align) return 0;
    if(p_lsb!==other.p_lsb) return 0;
    if(p_masks!==other.p_masks) return 0;
    if(p_samples!==other.p_samples) return 0;
    if(p_captured!==other.p_captured) return 0;
    if(p_status!==other.p_status) return 0;
    return super.do_compare(rhs,comparer);
  endfunction
  virtual task execute(virtual i2s_if bus);
    bus.tdm_stream(p_channels,
      p_width,
      p_slot_width,
      p_sync_bits,
      p_delayed,
      p_inverted,
      p_right_align,
      p_lsb,
      p_masks,
      p_samples,
      p_captured,
      p_status);
    status=p_status;
  endtask
endclass
typedef i2s_service_seq #(i2s_tdm_stream_cmd) i2s_tdm_stream_seq;

class i2s_tdm_duplex_cmd extends i2s_service_item;
  `uvm_object_utils(i2s_tdm_duplex_cmd)
  int unsigned p_channels; // input
  int unsigned p_width; // input
  int unsigned p_slot_width; // input
  int unsigned p_sync_bits; // input
  bit p_delayed; // input
  bit p_inverted; // input
  bit p_right_align; // input
  bit p_lsb; // input
  bit [31:0] p_masks[$]; // input
  logic [31:0] p_samples[$]; // input
  int unsigned p_return_width; // input
  bit p_return_right; // input
  bit p_return_lsb; // input
  bit [31:0] p_return_masks[$]; // input
  logic [31:0] p_captured[$]; // output
  int unsigned p_status; // output
  function new(string name="i2s_tdm_duplex_cmd");
    super.new(name);
  endfunction
  virtual function void do_copy(uvm_object rhs);
    i2s_tdm_duplex_cmd src;
    if(!$cast(src,rhs) || src==null) `uvm_fatal("COPY","Unexpected service item")
    super.do_copy(rhs);
    p_channels=src.p_channels;
    p_width=src.p_width;
    p_slot_width=src.p_slot_width;
    p_sync_bits=src.p_sync_bits;
    p_delayed=src.p_delayed;
    p_inverted=src.p_inverted;
    p_right_align=src.p_right_align;
    p_lsb=src.p_lsb;
    p_masks=src.p_masks;
    p_samples=src.p_samples;
    p_return_width=src.p_return_width;
    p_return_right=src.p_return_right;
    p_return_lsb=src.p_return_lsb;
    p_return_masks=src.p_return_masks;
    p_captured=src.p_captured;
    p_status=src.p_status;
  endfunction
  virtual function bit do_compare(uvm_object rhs,uvm_comparer comparer);
    i2s_tdm_duplex_cmd other;
    if(!$cast(other,rhs) || other==null) return 0;
    if(p_channels!==other.p_channels) return 0;
    if(p_width!==other.p_width) return 0;
    if(p_slot_width!==other.p_slot_width) return 0;
    if(p_sync_bits!==other.p_sync_bits) return 0;
    if(p_delayed!==other.p_delayed) return 0;
    if(p_inverted!==other.p_inverted) return 0;
    if(p_right_align!==other.p_right_align) return 0;
    if(p_lsb!==other.p_lsb) return 0;
    if(p_masks!==other.p_masks) return 0;
    if(p_samples!==other.p_samples) return 0;
    if(p_return_width!==other.p_return_width) return 0;
    if(p_return_right!==other.p_return_right) return 0;
    if(p_return_lsb!==other.p_return_lsb) return 0;
    if(p_return_masks!==other.p_return_masks) return 0;
    if(p_captured!==other.p_captured) return 0;
    if(p_status!==other.p_status) return 0;
    return super.do_compare(rhs,comparer);
  endfunction
  virtual task execute(virtual i2s_if bus);
    bus.tdm_duplex(p_channels,
      p_width,
      p_slot_width,
      p_sync_bits,
      p_delayed,
      p_inverted,
      p_right_align,
      p_lsb,
      p_masks,
      p_samples,
      p_return_width,
      p_return_right,
      p_return_lsb,
      p_return_masks,
      p_captured,
      p_status);
    status=p_status;
  endtask
endclass
typedef i2s_service_seq #(i2s_tdm_duplex_cmd) i2s_tdm_duplex_seq;


class i2s_tdm_shared_cmd extends i2s_service_item;
  `uvm_object_utils(i2s_tdm_shared_cmd)
  int unsigned p_channels; // input
  int unsigned p_width; // input
  int unsigned p_slot_width; // input
  int unsigned p_sync_bits; // input
  bit p_delayed; // input
  bit p_inverted; // input
  bit p_right_align; // input
  bit p_lsb; // input
  bit [31:0] p_masks[$]; // input
  logic [31:0] p_samples[$]; // input
  int unsigned p_widths[$]; // input
  bit p_rights[$]; // input
  bit p_lsbs[$]; // input
  bit [31:0] p_routes[$]; // input
  bit p_check_release; // input
  bit p_allow_split_slots;
  int unsigned p_return_bit_offsets[$];
  int unsigned p_result_slots[$];
  int p_owners[$]; // output
  int unsigned p_offsets[$]; // output
  logic [31:0] p_captured[$]; // output
  bit [2:0] p_flags[$]; // output
  int unsigned p_status; // output
  function new(string name="i2s_tdm_shared_cmd");
    super.new(name);
  endfunction
  virtual function void do_copy(uvm_object rhs);
    i2s_tdm_shared_cmd src;
    if(!$cast(src,rhs) || src==null) `uvm_fatal("COPY","Unexpected service item")
    super.do_copy(rhs);
    p_channels=src.p_channels;
    p_width=src.p_width;
    p_slot_width=src.p_slot_width;
    p_sync_bits=src.p_sync_bits;
    p_delayed=src.p_delayed;
    p_inverted=src.p_inverted;
    p_right_align=src.p_right_align;
    p_lsb=src.p_lsb;
    p_masks=src.p_masks;
    p_samples=src.p_samples;
    p_widths=src.p_widths;
    p_rights=src.p_rights;
    p_lsbs=src.p_lsbs;
    p_routes=src.p_routes;
    p_check_release=src.p_check_release;
    p_allow_split_slots=src.p_allow_split_slots;
    p_return_bit_offsets=src.p_return_bit_offsets;
    p_result_slots=src.p_result_slots;
    p_owners=src.p_owners;
    p_offsets=src.p_offsets;
    p_captured=src.p_captured;
    p_flags=src.p_flags;
    p_status=src.p_status;
  endfunction
  virtual function bit do_compare(uvm_object rhs,uvm_comparer comparer);
    i2s_tdm_shared_cmd other;
    if(!$cast(other,rhs) || other==null) return 0;
    if(p_channels!==other.p_channels) return 0;
    if(p_width!==other.p_width) return 0;
    if(p_slot_width!==other.p_slot_width) return 0;
    if(p_sync_bits!==other.p_sync_bits) return 0;
    if(p_delayed!==other.p_delayed) return 0;
    if(p_inverted!==other.p_inverted) return 0;
    if(p_right_align!==other.p_right_align) return 0;
    if(p_lsb!==other.p_lsb) return 0;
    if(p_masks!==other.p_masks) return 0;
    if(p_samples!==other.p_samples) return 0;
    if(p_widths!==other.p_widths) return 0;
    if(p_rights!==other.p_rights) return 0;
    if(p_lsbs!==other.p_lsbs) return 0;
    if(p_routes!==other.p_routes) return 0;
    if(p_check_release!==other.p_check_release || p_allow_split_slots!==other.p_allow_split_slots ||
       p_return_bit_offsets!==other.p_return_bit_offsets ||
       p_result_slots!==other.p_result_slots) return 0;
    if(p_owners!==other.p_owners) return 0;
    if(p_offsets!==other.p_offsets) return 0;
    if(p_captured!==other.p_captured) return 0;
    if(p_flags!==other.p_flags) return 0;
    if(p_status!==other.p_status) return 0;
    return super.do_compare(rhs,comparer);
  endfunction
  virtual task execute(virtual i2s_if bus);
    bus.tdm_shared(p_channels,
      p_width,
      p_slot_width,
      p_sync_bits,
      p_delayed,
      p_inverted,
      p_right_align,
      p_lsb,
      p_masks,
      p_samples,
      p_widths,
      p_rights,
      p_lsbs,
      p_routes,
      p_check_release,
      p_owners,
      p_offsets,
      p_captured,
      p_flags,
      p_status,p_allow_split_slots,p_return_bit_offsets);
    p_result_slots=bus.shared_result_slots;
    status=p_status;
  endtask
endclass
typedef i2s_service_seq #(i2s_tdm_shared_cmd) i2s_tdm_shared_seq;


class i2s_slot_stream_cmd extends i2s_service_item;
  `uvm_object_utils(i2s_slot_stream_cmd)
  int unsigned p_channels; // input
  int unsigned p_slot_width; // input
  int unsigned p_sync_bits; // input
  bit p_delayed; // input
  bit p_inverted; // input
  int unsigned p_tx_widths[$]; // input
  bit p_tx_rights[$]; // input
  bit p_tx_lsbs[$]; // input
  logic [31:0] p_samples[$]; // input
  int unsigned p_rx_widths[$]; // input
  bit p_rx_rights[$]; // input
  bit p_rx_lsbs[$]; // input
  bit p_check_release; // input
  int unsigned p_offsets[$]; // output
  logic [31:0] p_captured[$]; // output
  bit [2:0] p_flags[$]; // output
  int unsigned p_status; // output
  function new(string name="i2s_slot_stream_cmd");
    super.new(name);
  endfunction
  virtual function void do_copy(uvm_object rhs);
    i2s_slot_stream_cmd src;
    if(!$cast(src,rhs) || src==null) `uvm_fatal("COPY","Unexpected service item")
    super.do_copy(rhs);
    p_channels=src.p_channels;
    p_slot_width=src.p_slot_width;
    p_sync_bits=src.p_sync_bits;
    p_delayed=src.p_delayed;
    p_inverted=src.p_inverted;
    p_tx_widths=src.p_tx_widths;
    p_tx_rights=src.p_tx_rights;
    p_tx_lsbs=src.p_tx_lsbs;
    p_samples=src.p_samples;
    p_rx_widths=src.p_rx_widths;
    p_rx_rights=src.p_rx_rights;
    p_rx_lsbs=src.p_rx_lsbs;
    p_check_release=src.p_check_release;
    p_offsets=src.p_offsets;
    p_captured=src.p_captured;
    p_flags=src.p_flags;
    p_status=src.p_status;
  endfunction
  virtual function bit do_compare(uvm_object rhs,uvm_comparer comparer);
    i2s_slot_stream_cmd other;
    if(!$cast(other,rhs) || other==null) return 0;
    if(p_channels!==other.p_channels) return 0;
    if(p_slot_width!==other.p_slot_width) return 0;
    if(p_sync_bits!==other.p_sync_bits) return 0;
    if(p_delayed!==other.p_delayed) return 0;
    if(p_inverted!==other.p_inverted) return 0;
    if(p_tx_widths!==other.p_tx_widths) return 0;
    if(p_tx_rights!==other.p_tx_rights) return 0;
    if(p_tx_lsbs!==other.p_tx_lsbs) return 0;
    if(p_samples!==other.p_samples) return 0;
    if(p_rx_widths!==other.p_rx_widths) return 0;
    if(p_rx_rights!==other.p_rx_rights) return 0;
    if(p_rx_lsbs!==other.p_rx_lsbs) return 0;
    if(p_check_release!==other.p_check_release) return 0;
    if(p_offsets!==other.p_offsets) return 0;
    if(p_captured!==other.p_captured) return 0;
    if(p_flags!==other.p_flags) return 0;
    if(p_status!==other.p_status) return 0;
    return super.do_compare(rhs,comparer);
  endfunction
  virtual task execute(virtual i2s_if bus);
    bus.slot_stream(p_channels,
      p_slot_width,
      p_sync_bits,
      p_delayed,
      p_inverted,
      p_tx_widths,
      p_tx_rights,
      p_tx_lsbs,
      p_samples,
      p_rx_widths,
      p_rx_rights,
      p_rx_lsbs,
      p_check_release,
      p_offsets,
      p_captured,
      p_flags,
      p_status);
    status=p_status;
  endtask
endclass
typedef i2s_service_seq #(i2s_slot_stream_cmd) i2s_slot_stream_seq;
