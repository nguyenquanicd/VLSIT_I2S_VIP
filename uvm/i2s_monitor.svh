// SPDX-License-Identifier: Apache-2.0
// New object per observation. No dependency on the driver or sequence item.
class i2s_transfer extends uvm_sequence_item;
  time started,finished;
  bit aborted_by_reset,malformed;
  longint unsigned start_cycle;
  logic [31:0] words[$];
  logic [31:0] returned[$];
  logic [31:0] active_slots;
  string reason;
  `uvm_object_utils(i2s_transfer)
  virtual function void do_copy(uvm_object rhs);
    i2s_transfer source;
    if(!$cast(source,rhs) || source==null) begin
      `uvm_fatal("COPY","Unexpected transaction type")
      return;
    end
    super.do_copy(rhs);
    started=source.started;
    finished=source.finished;
    aborted_by_reset=source.aborted_by_reset;
    malformed=source.malformed;
    start_cycle=source.start_cycle;
    words=source.words;
    returned=source.returned;
    active_slots=source.active_slots;
    reason=source.reason;
  endfunction
  virtual function bit do_compare(uvm_object rhs,uvm_comparer comparer);
    i2s_transfer other;
    if(!$cast(other,rhs) || other==null) return 0;
    if(words!==other.words) return 0;
    if(returned!==other.returned) return 0;
    if(active_slots!==other.active_slots) return 0;
    return 1;
  endfunction
  virtual function string convert2string();
    string text; text="i2s_transfer";
    text={text,$sformatf(" started=%0h",started)};
    text={text,$sformatf(" finished=%0h",finished)};
    text={text,$sformatf(" aborted_by_reset=%0h",aborted_by_reset)};
    text={text,$sformatf(" malformed=%0h",malformed)};
    text={text,$sformatf(" start_cycle=%0h",start_cycle)};
    foreach(words[i]) text={text,$sformatf(" words[%0d]=%0h",i,words[i])};
    foreach(returned[i]) text={text,$sformatf(" returned[%0d]=%0h",i,returned[i])};
    text={text,$sformatf(" active_slots=%0h",active_slots)};
    text={text," ",reason};
    return text;
  endfunction
  virtual function void do_record(uvm_recorder recorder);
    super.do_record(recorder);
    recorder.record_field("started",started,$bits(started),UVM_HEX);
    recorder.record_field("finished",finished,$bits(finished),UVM_HEX);
    recorder.record_field("aborted_by_reset",aborted_by_reset,$bits(aborted_by_reset),UVM_HEX);
    recorder.record_field("malformed",malformed,$bits(malformed),UVM_HEX);
    recorder.record_field("start_cycle",start_cycle,$bits(start_cycle),UVM_HEX);
    foreach(words[i]) recorder.record_field($sformatf("words[%0d]",i),words[i],$bits(words[i]),UVM_HEX);
    foreach(returned[i]) recorder.record_field($sformatf("returned[%0d]",i),returned[i],$bits(returned[i]),UVM_HEX);
    recorder.record_field("active_slots",active_slots,$bits(active_slots),UVM_HEX);
    recorder.record_string("reason",reason);
  endfunction
  function new(string name="i2s_transfer");
    super.new(name); started=$time;
  endfunction
endclass

class i2s_monitor extends uvm_monitor;
  `uvm_component_utils(i2s_monitor)
  i2s_cfg cfg;
  uvm_analysis_port #(i2s_sample) samples;
  typedef i2s_transfer transfer_t;
  uvm_analysis_port #(transfer_t) transfers,internal_ap;
  uvm_analysis_port #(int unsigned) outstanding_ap;
  bit in_reset=1;
  int unsigned outstanding;
  longint unsigned cycle_count;
  protected transfer_t active_items[$];
  protected uvm_phase current_phase;
  function transfer_t begin_transfer(string label);
    transfer_t item;
    item=transfer_t::type_id::create(label);
    item.start_cycle=cycle_count;
    if(!outstanding) current_phase.raise_objection(this,"receiving");
    active_items.push_back(item);
    outstanding=active_items.size(); outstanding_ap.write(outstanding);
    return item;
  endfunction
  virtual function void post_observe(transfer_t item);
  endfunction
  function void publish(transfer_t item);
    int index;
    index=-1;
    foreach(active_items[j]) if(active_items[j]==item) begin index=j; break; end
    if(index<0) return;
    active_items.delete(index);
    item.finished=$time; outstanding=active_items.size();
    if(item.aborted_by_reset) item.reason="reset";
    else if(item.malformed && !item.reason.len()) item.reason="framing";
    internal_ap.write(item);
    post_observe(item);
    if(cfg.trace_en) `uvm_info("OBSERVED",item.convert2string(),UVM_MEDIUM)
    if(cfg.en_monitor_ap) transfers.write(item);
    outstanding_ap.write(outstanding);
    if(!outstanding) current_phase.drop_objection(this,"received");
  endfunction
  function void terminate_partial(bit reset,string reason="framing");
    while(active_items.size()) begin
      transfer_t partial;
      partial=active_items[0]; partial.aborted_by_reset=reset; partial.malformed=!reset; partial.reason=reason;
      publish(partial);
    end
    flush_decoder();
  endfunction
  function new(string name,uvm_component parent);
    super.new(name,parent); transfers=new("transfers",this);
    internal_ap=new("internal_ap",this);
    outstanding_ap=new("outstanding_ap",this); samples=new("samples",this);
  endfunction
  task run_phase(uvm_phase phase);
    i2s_sample pkt;
    current_phase=phase;
    if(cfg.drain_time_ns) phase.phase_done.set_drain_time(this,cfg.drain_time_ns*1ns);
    flush_decoder();
    forever begin
      @(cfg.vif.mon);
      cycle_count++;
      if(cfg.vif.mon.rst_n!==1) begin
        if(!in_reset) terminate_partial(1);
        in_reset=1; continue;
      end
      in_reset=0;
      if(cfg.decode_limit && active_items.size() &&
         cycle_count-active_items[0].start_cycle>=cfg.decode_limit)
        terminate_partial(0,"timeout");
      pkt=i2s_sample::type_id::create("pkt");
      pkt.stamp=$time;
      pkt.bclk=cfg.vif.mon.bclk;
      pkt.ws=cfg.vif.mon.ws;
      pkt.sd=cfg.vif.mon.sd;
      pkt.sd_in=cfg.vif.mon.sd_in;
      decode_step(pkt);
      samples.write(pkt);
    end
  endtask

  transfer_t frame;
  logic prev_bclk,prev_ws;
  int slot,pos;
  function void flush_decoder();
    frame=null; prev_bclk=0; prev_ws=!(cfg.monitor_tdm^cfg.monitor_invert_ws); slot=0; pos=0;
  endfunction

  function void new_frame();
    if(frame!=null) begin frame.malformed=1; publish(frame); end
    frame=begin_transfer("frame");
    frame.active_slots=cfg.monitor_mask & (32'hffffffff>>(32-cfg.monitor_slots));
    slot=0; pos=0;
  endfunction
  function void decode_step(i2s_sample p);

    bit start_frame,rise;
    int at,index;
    rise=prev_bclk===0 && p.bclk===1; prev_bclk=p.bclk;
    if(!rise) return;
    start_frame=(cfg.monitor_tdm^cfg.monitor_invert_ws)?
       prev_ws===0 && p.ws===1:prev_ws===1 && p.ws===0;
    prev_ws=p.ws;
    if(cfg.monitor_slots<1 || cfg.monitor_slots>32 || cfg.monitor_width<1 ||
       cfg.monitor_width>32 || cfg.monitor_width>cfg.monitor_slot_bits) return;
    if(start_frame && !cfg.monitor_delay) new_frame();
    if(frame!=null) begin
      if($isunknown(p.ws)) begin frame.malformed=1; frame.reason="unknown word select"; end
      if(cfg.strict_ws && !cfg.monitor_delay) begin
        bit expected_ws;
        expected_ws=cfg.monitor_tdm?(slot==0 && pos==0):slot[0];
        if(p.ws!==(expected_ws^cfg.monitor_invert_ws)) begin
          frame.malformed=1; frame.reason="word select alignment";
        end
      end
      if(pos==0) begin frame.words.push_back(0); frame.returned.push_back(0); end
      at=pos-(cfg.monitor_right?cfg.monitor_slot_bits-cfg.monitor_width:0);
      index=cfg.monitor_lsb?at:int'(cfg.monitor_width)-1-at;
      if(at>=0 && at<cfg.monitor_width && cfg.monitor_mask[slot]) begin
        frame.words[slot][index]=p.sd; frame.returned[slot][index]=p.sd_in;
      end
      pos++;
      if(pos==cfg.monitor_slot_bits) begin slot++; pos=0; end
      if(slot==cfg.monitor_slots) begin publish(frame); frame=null; end
    end
    if(start_frame && cfg.monitor_delay) new_frame();
  endfunction
endclass
