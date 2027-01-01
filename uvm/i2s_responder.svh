// SPDX-License-Identifier: Apache-2.0
class i2s_responder extends uvm_component;
  `uvm_component_utils(i2s_responder)
  virtual i2s_responder_if vif;
  uvm_analysis_port #(i2s_responder_pkg::packet) observed;
  function new(string name,uvm_component parent);
    super.new(name,parent);
    observed=new("observed",this);
  endfunction
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if(!uvm_config_db #(virtual i2s_responder_if)::get(this,"","vif",vif))
      `uvm_fatal("VIF","Missing i2s_responder_if")
  endfunction
  function bit post_slots(input i2s_responder_pkg::frame_format_t formats,
      input logic [31:0] words[$]);
    return vif.post_slots(formats,words);
  endfunction
  task post(i2s_responder_pkg::packet response);
    i2s_responder_pkg::packet snapshot;
    if(response==null) `uvm_fatal("REPLY","Null policy packet")
    snapshot=new response;
    vif.replies.put(snapshot);
  endtask
  function void post_key(input bit [63:0] k,input i2s_responder_pkg::packet response);
    vif.post_key(k,response);
  endfunction
  function bit post_route(input int unsigned count,input bit [31:0] forward[$],reverse[$],
                          input i2s_responder_pkg::packet response);
    return vif.post_route(count,forward,reverse,response);
  endfunction
  function bit queue_formats(input i2s_responder_pkg::frame_format_t formats);
    return vif.queue_formats(formats);
  endfunction
  function bit queue_stream_fallback(input i2s_responder_pkg::frame_format_t formats,
      input bit [31:0] fallback_slots[$],input logic [31:0] words[$]);
    return vif.queue_stream_fallback(formats,fallback_slots,words);
  endfunction
  function bit push_sample(input int unsigned channel,width,input logic [31:0] words[$]);
    return vif.push_sample(channel,width,words);
  endfunction
  function bit pop_sample(input int unsigned channel,output int unsigned width,
                          output logic [31:0] words[$]);
    return vif.pop_sample(channel,width,words);
  endfunction
  function bit configure_channel(input int unsigned channel,play_limit,capture_limit,
      input bit overwrite,input int unsigned on_empty=0,input bit hold_width=0);
    return vif.configure_channel(channel,play_limit,capture_limit,overwrite,on_empty,hold_width);
  endfunction
  function bit push_group(input int unsigned channels[$],widths[$],
                          input logic [31:0] words[$]);
    return vif.push_group(channels,widths,words);
  endfunction
  function bit push_return(int unsigned channel,input logic [31:0] words[$]);
    return vif.push_return(channel,words);
  endfunction
  function bit pop_group(input int unsigned channels[$],output int unsigned widths[$],
      output logic [31:0] words[$],output longint unsigned frames[$],input bit same_frame=0);
    return vif.pop_group(channels,widths,words,frames,same_frame);
  endfunction
  function bit pop_capture(int unsigned channel,output logic [31:0] words[$]);
    return vif.pop_capture(channel,words);
  endfunction
  task run_phase(uvm_phase phase);
    i2s_responder_pkg::packet p;
    fork
      vif.serve();
      forever begin
        vif.requests.get(p);
        observed.write(p);
      end
    join
  endtask
endclass
