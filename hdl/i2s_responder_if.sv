// SPDX-License-Identifier: Apache-2.0
package i2s_responder_pkg;
  timeunit 1ns; timeprecision 1ps;
  class packet;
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
  int unsigned reset_epoch=0;
  task automatic next_reply(output packet p);
    if(blocking_reply) replies.get(p);
    else if(!replies.try_get(p)) p=new();
  endtask

  bit tdm=0,one_bit_delay=1; int unsigned slots=2,slot_bits=32,sample_bits=24;

  task automatic idle();
    sd_return=0;
  endtask

  bit right_justified,lsb_first,invert_ws;
  int unsigned active_slot_mask='1;
  task automatic respond();
    packet q,r;
    if(!slots || slots>32 || !sample_bits || sample_bits>32 || slot_bits<sample_bits)
      $fatal(1,"Audio frame format");
    if(tdm^invert_ws) @(posedge ws); else @(negedge ws);
    if(one_bit_delay) @(negedge bclk);
    q=new(); next_reply(r);
    for(int slot=0;slot<slots;slot++) begin
      logic [31:0] v;
      v=0;
      for(int j=0;j<slot_bits;j++) begin
        int pos,index;
        pos=j-(right_justified?slot_bits-sample_bits:0);
        index=lsb_first?pos:int'(sample_bits)-pos-1;
        sd_return=0;
        if(active_slot_mask[slot] && pos>=0 && pos<sample_bits)
          sd_return=(r.word(slot)>>index)&1;
        @(posedge bclk);
        if(active_slot_mask[slot] && pos>=0 && pos<sample_bits) v[index]=sd;
        if(j+1<slot_bits || slot+1<slots) @(negedge bclk);
      end
      q.data.push_back(v);
    end
    q.mask.push_back(active_slot_mask); q.count=slots; requests.put(q);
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
    end
  endtask
endinterface
