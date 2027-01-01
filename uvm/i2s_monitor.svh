// SPDX-License-Identifier: Apache-2.0
// New object per observation. No dependency on the driver or sequence item.
class i2s_transfer extends uvm_sequence_item;
  time started,finished;
  bit aborted_by_reset,malformed;
  longint unsigned start_cycle;
  i2s_responder_pkg::frame_format_t formats;
  logic [31:0] words[$];
  logic [31:0] returned[$];
  logic [31:0] active_slots;
  bit [31:0] active_masks[$];
  int unsigned chunks_per_sample,return_chunks;
  int unsigned forward_width,return_width;
  bit [31:0] return_masks[$];
  function bit different_masks();
    return active_masks!=return_masks;
  endfunction
  function int unsigned active_count();
    int unsigned n;
    n=0;
    if(!active_masks.size()) return $countones(active_slots);
    foreach(active_masks[i]) n+=$countones(active_masks[i]);
    return n;
  endfunction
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
    formats=source.formats;
    words=source.words;
    returned=source.returned;
    active_slots=source.active_slots;
    forward_width=source.forward_width; return_width=source.return_width;
    return_chunks=source.return_chunks; return_masks=source.return_masks;
    active_masks=source.active_masks; chunks_per_sample=source.chunks_per_sample;
    reason=source.reason;
  endfunction
  virtual function bit do_compare(uvm_object rhs,uvm_comparer comparer);
    i2s_transfer other;
    if(!$cast(other,rhs) || other==null) return 0;
    if(formats!==other.formats) return 0;
    if(words!==other.words) return 0;
    if(returned!==other.returned) return 0;
    if(forward_width!=other.forward_width || return_width!=other.return_width) return 0;
    if(return_chunks!=other.return_chunks || return_masks!=other.return_masks) return 0;
    if(chunks_per_sample!=other.chunks_per_sample || active_masks!=other.active_masks) return 0;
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
    text={text,$sformatf(" chunks=%0d masks=%p return_chunks=%0d return_masks=%p",
      chunks_per_sample,active_masks,return_chunks,return_masks)};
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
    recorder.record_field("chunks_per_sample",chunks_per_sample,32,UVM_DEC);
    recorder.record_field("return_chunks",return_chunks,32,UVM_DEC);
    recorder.record_field("forward_width",forward_width,32,UVM_DEC);
    recorder.record_field("return_width",return_width,32,UVM_DEC);
    foreach(return_masks[i]) recorder.record_field($sformatf("return_masks[%0d]",i),return_masks[i],32,UVM_HEX);
    foreach(active_masks[i]) recorder.record_field($sformatf("active_masks[%0d]",i),active_masks[i],32,UVM_HEX);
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
        if(!in_reset) begin
          terminate_partial(1);
          if(cfg.flush_formats_on_reset) cfg.format_queue.delete();
        end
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
  realtime last_capture_ns;
  int slot,pos;
  function void flush_decoder();
    frame=null; prev_bclk=0; prev_ws=!(cfg.monitor_tdm^cfg.monitor_invert_ws); slot=0; pos=0;
  endfunction

  function void new_frame();
    if(frame!=null) begin frame.malformed=1; publish(frame); end
    frame=begin_transfer("frame"); last_capture_ns=$realtime;
    frame.forward_width=cfg.monitor_width;
    frame.return_width=cfg.separate_return?cfg.return_bits:cfg.monitor_width;
    frame.chunks_per_sample=(cfg.monitor_width-1)/32+1;
    frame.return_chunks=cfg.separate_return?(cfg.return_bits-1)/32+1:frame.chunks_per_sample;
    for(int i=0;i<(cfg.monitor_slots-1)/32+1;i++) begin
      bit [31:0] m;
      m=cfg.monitor_masks.size()?cfg.monitor_masks[i]:(i==0?cfg.monitor_mask:'1);
      if(cfg.monitor_slots-i*32<32) m&=32'hffffffff>>(32-(cfg.monitor_slots-i*32));
      frame.active_masks.push_back(m);
      if(cfg.separate_return) begin
        m=cfg.return_masks.size()?cfg.return_masks[i]:'1;
        if(cfg.monitor_slots-i*32<32) m&=32'hffffffff>>(32-(cfg.monitor_slots-i*32));
      end
      frame.return_masks.push_back(m);
    end
    if(cfg.format_queue.size()) begin
      frame.formats=cfg.format_queue.pop_front();
      if(!i2s_responder_pkg::valid_frame(cfg.monitor_slots,cfg.monitor_slot_bits,frame.formats))
        `uvm_fatal("I2S_FORMAT","Frame geometry changed after queuing")
      frame.forward_width=0; frame.return_width=0;
      frame.chunks_per_sample=(cfg.monitor_slot_bits-1)/32+1;
      frame.return_chunks=frame.chunks_per_sample;
      foreach(frame.active_masks[i]) begin frame.active_masks[i]=0; frame.return_masks[i]=0; end
      foreach(frame.formats[i]) begin
        frame.active_masks[i/32][i%32]=frame.formats[i].forward_bits!=0;
        frame.return_masks[i/32][i%32]=frame.formats[i].reverse_bits!=0;
      end
    end
    frame.active_slots=frame.active_masks[0];
    slot=0; pos=0;
  endfunction
  function void decode_step(i2s_sample p);

    bit start_frame,rise;
    int at,index,fw,rw;
    bit fr,fl,rr,rl;
    logic normalized;
    normalized=p.bclk ^ cfg.vif.invert_bclk;
    rise=prev_bclk===0 && normalized===1;
    prev_bclk=normalized;
    if(frame!=null && cfg.monitor_bclk_gap_timeout &&
       ($realtime-last_capture_ns>cfg.monitor_bclk_gap_timeout ||
        (!rise && $realtime-last_capture_ns>=cfg.monitor_bclk_gap_timeout))) begin
      frame.malformed=1; frame.reason="BCLK gap timeout";
      publish(frame); frame=null;
    end
    if(!rise) return;
    last_capture_ns=$realtime;
    start_frame=(cfg.monitor_tdm^cfg.monitor_invert_ws)?
       prev_ws===0 && p.ws===1:prev_ws===1 && p.ws===0;
    prev_ws=p.ws;
    if(cfg.monitor_slots<1 || cfg.monitor_width<1 ||
       cfg.monitor_width>cfg.monitor_slot_bits) return;
    if(start_frame && !cfg.monitor_delay) new_frame();
    if(frame!=null) begin
      if($isunknown(p.ws)) begin frame.malformed=1; frame.reason="unknown word select"; end
      if(cfg.strict_ws) begin
        bit expected_ws;
        expected_ws=cfg.monitor_tdm?
          (64'(slot)*cfg.monitor_slot_bits+pos+cfg.monitor_delay<cfg.monitor_sync_bits):slot[0];
        if(!cfg.monitor_tdm && cfg.monitor_delay && pos+1==cfg.monitor_slot_bits)
          expected_ws=!slot[0];
        if(cfg.monitor_delay && slot+1==cfg.monitor_slots &&
           pos+1==cfg.monitor_slot_bits) expected_ws=cfg.monitor_tdm?start_frame:!start_frame;
        if(p.ws!==(expected_ws^cfg.monitor_invert_ws)) begin
          frame.malformed=1; frame.reason="word select alignment";
        end
      end
      if(pos==0) begin
        repeat(frame.chunks_per_sample) frame.words.push_back(0);
        repeat(frame.return_chunks) frame.returned.push_back(0);
      end
      fw=cfg.monitor_width; fr=cfg.monitor_right; fl=cfg.monitor_lsb;
      rw=cfg.separate_return?cfg.return_bits:fw;
      rr=cfg.separate_return?cfg.return_right:fr;
      rl=cfg.separate_return?cfg.return_lsb:fl;
      if(frame.formats.size()) begin
        fw=frame.formats[slot].forward_bits; rw=frame.formats[slot].reverse_bits;
        fr=frame.formats[slot].forward_right; fl=frame.formats[slot].forward_lsb;
        rr=frame.formats[slot].reverse_right; rl=frame.formats[slot].reverse_lsb;
      end
      at=pos-(fr?cfg.monitor_slot_bits-fw:0);
      index=fl?at:fw-1-at;
      if(at>=0 && at<fw && frame.active_masks[slot/32][slot%32]) begin
        int word_no;
        word_no=slot*frame.chunks_per_sample+index/32;
        frame.words[word_no][index%32]=p.sd;
      end
      if(frame.return_masks[slot/32][slot%32]) begin
        at=pos-(rr?cfg.monitor_slot_bits-rw:0);
        if(at>=0 && at<rw) begin
          index=rl?at:rw-1-at;
          frame.returned[slot*frame.return_chunks+index/32][index%32]=p.sd_in;
        end
      end
      pos++;
      if(pos==cfg.monitor_slot_bits) begin slot++; pos=0; end
      if(slot==cfg.monitor_slots) begin publish(frame); frame=null; end
    end
    if(start_frame && cfg.monitor_delay) new_frame();
  endfunction
endclass
