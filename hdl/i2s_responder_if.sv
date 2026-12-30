// SPDX-License-Identifier: Apache-2.0
package i2s_responder_pkg;
  timeunit 1ns; timeprecision 1ps;
  class packet;
    longint unsigned ticket;
    int unsigned epoch;
    bit needs_reply;
    bit [63:0] address;
    bit [31:0] id,meta,code;
    bit write;
    int unsigned delay_cycles,count;
    logic [31:0] data[$],mask[$],side[$];
    function logic [31:0] word(int unsigned i);
      return i<data.size()?data[i]:0;
    endfunction
    function logic [31:0] strobe(int unsigned i);
      return i<mask.size()?mask[i]:'1;
    endfunction
    function logic [31:0] aux(int unsigned i);
      return i<side.size()?side[i]:0;
    endfunction
  endclass
endpackage

interface i2s_responder_if  (
  input logic clk,rst_n,
  input logic bclk,ws,sd,output logic sd_return
);
  timeunit 1ns; timeprecision 1ps;
  import i2s_responder_pkg::*;
  mailbox #(packet) requests=new();
  mailbox #(packet) replies=new();
  bit blocking_reply=0;
  bit running=0;
  typedef bit [63:0] policy_key_t;
  packet by_key[policy_key_t][$];
  function automatic void post_key(input policy_key_t k,input packet response);
    packet snapshot;
    if(response==null) $fatal(1,"Null response policy");
    snapshot=new response;
    by_key[k].push_back(snapshot);
  endfunction
  function automatic bit take_key(input policy_key_t k,output packet response);
    if(!by_key.exists(k)) return 0;
    response=by_key[k].pop_front();
    if(!by_key[k].size()) by_key.delete(k);
    return 1;
  endfunction
  bit flush_on_reset=0;
  int unsigned reset_epoch=0;
  task automatic next_reply(output packet p);
    if(blocking_reply) replies.get(p);
    else if(!replies.try_get(p)) p=new();
  endtask

  bit tdm=0,one_bit_delay=1; int unsigned slots=2,slot_bits=32,sample_bits=24;

  bit pending_sync;
  task automatic idle();
    sd_return=0; pending_sync=0;
  endtask

  bit right_justified,lsb_first,invert_ws;
  int unsigned active_slot_mask='1;
  bit [31:0] slot_masks[$];
  task automatic respond();
    packet q,r;
    int unsigned chunks;
    if(!slots || !sample_bits || slot_bits<sample_bits || slot_bits>32'h7fffffff ||
       64'(slots)*((sample_bits-1)/32+1)>32'h7fffffff ||
       (slot_masks.size() && slot_masks.size()!=(slots-1)/32+1))
      $fatal(1,"Audio frame format");
    chunks=(sample_bits-1)/32+1;
    if(!pending_sync) begin
      if(tdm^invert_ws) @(posedge ws); else @(negedge ws);
    end
    pending_sync=0;
    if(one_bit_delay) @(negedge bclk);
    q=new();
    for(int i=0;i<(slots-1)/32+1;i++)
      q.mask.push_back(slot_masks.size()?slot_masks[i]:(i==0?active_slot_mask:'1));
    // Larger masks use FIFO replies to avoid ambiguous truncated keys.
    if(slots>32) next_reply(r);
    else if(!take_key(q.mask[0],r)) next_reply(r);
    for(int slot=0;slot<slots;slot++) begin
      bit enabled;
      enabled=q.mask[slot/32][slot%32];
      repeat(chunks) q.data.push_back(0);
      for(int j=0;j<slot_bits;j++) begin
        int pos,index,word_no;
        pos=j-(right_justified?slot_bits-sample_bits:0);
        index=lsb_first?pos:int'(sample_bits)-pos-1;
        word_no=slot*chunks+index/32;
        sd_return=0;
        if(enabled && pos>=0 && pos<sample_bits)
          sd_return=(r.word(word_no)>>(index%32))&1;
        @(posedge bclk);
        if(enabled && pos>=0 && pos<sample_bits) q.data[word_no][index%32]=sd;
        if(j+1<slot_bits || slot+1<slots) @(negedge bclk);
        else if(one_bit_delay) pending_sync=(ws===(tdm^invert_ws));
      end
    end
    q.count=slots; notify_request(q);
  endtask

  task automatic serve();
    if(running) $fatal(1,"Responder already active");
    running=1;
    idle();
    forever begin
      wait(rst_n===1);
      fork
        begin forever respond(); end
        wait(rst_n!==1);
      join_any
      disable fork;
      idle();
      reset_epoch++;
      if(flush_on_reset) discard_queued();
    end
  endtask

  longint unsigned last_ticket=0;
  task automatic notify_request(input packet q,input bit reactive=0);
    packet snapshot;
    last_ticket++;
    q.ticket=last_ticket; q.epoch=reset_epoch;
    q.needs_reply=reactive;
    snapshot=new q;

    requests.put(snapshot);
  endtask
  function automatic void discard_queued();
    packet old;
    by_key.delete();
    while(requests.try_get(old)) begin end
    while(replies.try_get(old)) begin end

  endfunction
endinterface
