// SPDX-License-Identifier: Apache-2.0
package i2s_responder_pkg;
  timeunit 1ns; timeprecision 1ps;
  typedef struct packed {
    int unsigned forward_bits,reverse_bits;
    bit forward_right,forward_lsb,reverse_right,reverse_lsb;
  } slot_format_t;
  typedef slot_format_t frame_format_t[$];

  function automatic bit valid_frame(input int unsigned channels,width,
      input frame_format_t formats);
    if(!channels || !width || width>32'h7fffffff || channels!=formats.size() ||
       64'(channels)*((width-1)/32+1)>32'h7fffffff) return 0;
    foreach(formats[i])
      if(formats[i].forward_bits>width || formats[i].reverse_bits>width) return 0;
    return 1;
  endfunction

  class packet;
    frame_format_t formats;
    int unsigned slot_stride;
    longint unsigned ticket;
    int unsigned epoch;
    bit needs_reply;
    bit [63:0] address;
    bit [31:0] id,meta,code;
    bit write;
    int unsigned delay_cycles,count;
    logic [31:0] data[$],mask[$],side[$];
    bit [31:0] starved[$],overflowed[$],width_errors[$],fallback_mask[$],fallback_used[$];
    int unsigned sync_slot,sync_bit;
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

  bit invert_bclk;
  bit release_unused;
  bit launch_consumed;
  time bclk_edge_timeout=0;
  longint unsigned bclk_timeouts=0;

  task automatic wait_capture();
    if(invert_bclk) @(negedge bclk); else @(posedge bclk);
  endtask
  task automatic wait_launch();
    if(invert_bclk) @(posedge bclk); else @(negedge bclk);
  endtask
  task automatic wait_serial_edge(input bit capture,output bit stalled);
    bit seen;
    stalled=0;
    if(!bclk_edge_timeout) begin
      if(capture) wait_capture();
      else wait_launch();
      return;
    end
    seen=0;
    fork begin
      fork
        begin
          if(capture) wait_capture();
          else wait_launch();
          seen=1;
        end
        begin
          #(bclk_edge_timeout);
          #0;
        end
      join_any
      disable fork;
    end join
    stalled=!seen;
  endtask

  bit pending_sync;
  task automatic idle();
    sd_return=release_unused?1'bz:1'b0;
    pending_sync=0; launch_consumed=0;
  endtask

  task automatic report_bclk_timeout(input packet frame,input int unsigned slot,position);
    frame.code=3; frame.count=slot;
    frame.sync_slot=slot; frame.sync_bit=position;
    bclk_timeouts++;
    idle();
    notify_request(frame);
  endtask

  bit right_justified,lsb_first,invert_ws;
  int unsigned active_slot_mask='1;
  bit [31:0] slot_masks[$];
  bit separate_return,return_right,return_lsb;
  int unsigned return_bits=24;
  int return_bit_offset=-1;
  bit [31:0] return_masks[$];
  packet by_route[string][$];

  function automatic string route_key(input int unsigned count,
      input bit [31:0] forward[$],reverse[$]);
    string key;
    key=$sformatf("%0d",count);
    foreach(forward[i]) begin
      bit [31:0] valid;
      valid='1;
      if(count-32*i<32) valid>>=32-(count-32*i);
      key={key,$sformatf("/%08h.%08h",forward[i]&valid,reverse[i]&valid)};
    end
    return key;
  endfunction
  function automatic bit post_route(input int unsigned count,
      input bit [31:0] forward[$],reverse[$],input packet response);
    packet snapshot;
    string key;
    if(!count || forward.size()!=(count-1)/32+1 ||
       reverse.size()!=forward.size() || response==null) return 0;
    key=route_key(count,forward,reverse);
    snapshot=new response;
    by_route[key].push_back(snapshot);
    return 1;
  endfunction
  // Optional, independently buffered channels. No waiting on an audio edge.
  typedef logic [31:0] sample_t[$];
  typedef sample_t sample_queue_t[$];
  sample_queue_t playback[int unsigned],recorded[int unsigned];
  sample_t previous[int unsigned];
  typedef int unsigned widths_t[$];
  widths_t playback_width[int unsigned],record_width[int unsigned];
  typedef longint unsigned frame_queue_t[$];
  frame_queue_t record_frame[int unsigned];
  longint unsigned capture_frame=0;
  int unsigned previous_width[int unsigned];
  longint unsigned underruns[int unsigned],overruns[int unsigned],sync_errors;
  int unsigned playback_depth,record_depth,sync_width;
  bit commit_playback_on_frame_end;
  typedef struct packed {
    int unsigned channel;
    bit remember;
  } playback_retirement_t;
  bit stream_mode,overwrite_oldest,check_sync;
  int unsigned empty_policy[int unsigned];
  typedef struct packed {
    int unsigned play_limit,capture_limit;
    bit overwrite,hold_width;
  } channel_policy_t;
  channel_policy_t channel_policy[int unsigned];

  function automatic bit configure_channel(input int unsigned channel,play_limit,capture_limit,
      input bit overwrite,input int unsigned on_empty=0,input bit hold_width=0);
    if(running || !stream_mode || channel>=slots || !play_limit || !capture_limit ||
       on_empty>2 || (playback.exists(channel) && playback[channel].size()>play_limit))
      return 0;
    channel_policy[channel]='{play_limit,capture_limit,overwrite,hold_width};
    empty_policy[channel]=on_empty;
    return 1;
  endfunction

  function automatic int unsigned play_capacity(input int unsigned channel);
    return channel_policy.exists(channel)?channel_policy[channel].play_limit:playback_depth;
  endfunction

  function automatic bit push_group(input int unsigned channels[$],widths[$],input sample_t words);
    bit seen[int unsigned];
    longint unsigned required_words;
    int offset;
    if(!stream_mode || !channels.size() || widths.size()!=channels.size()) return 0;
    required_words=0;
    foreach(channels[i]) begin
      int unsigned ch;
      ch=channels[i];
      if(ch>=slots || seen.exists(ch) || !widths[i] || widths[i]>slot_bits) return 0;
      if(playback.exists(ch) && playback[ch].size()>=play_capacity(ch)) return 0;
      seen[ch]=1;
      required_words+=(widths[i]-1)/32+1;
      if(required_words>words.size()) return 0;
    end
    if(required_words!=words.size()) return 0;
    offset=0;
    foreach(channels[i]) begin
      int n;
      n=(widths[i]-1)/32+1;
      void'(push_sample(channels[i],widths[i],words[offset:offset+n-1]));
      offset+=n;
    end
    return 1;
  endfunction

  function automatic void configure_streams(input int unsigned play_limit,record_limit,
      input bit overwrite=0,validate_sync=0,input int unsigned pulse_width=1,
      input bit commit_on_frame_end=0);
    if(running || slot_plans.size() || !play_limit || !record_limit || !slots || !slot_bits ||
       (validate_sync && (tdm?(!pulse_width || pulse_width>=64'(slots)*slot_bits):slots!=2)))
      $fatal(1,"Invalid I2S stream configuration");
    playback_depth=play_limit; record_depth=record_limit;
    overwrite_oldest=overwrite; check_sync=validate_sync;
    sync_width=pulse_width; commit_playback_on_frame_end=commit_on_frame_end; stream_mode=1;
  endfunction

  function automatic bit push_sample(input int unsigned channel,width,input sample_t words);
    if(!stream_mode || channel>=slots || !width || width>slot_bits ||
       words.size()!=(width-1)/32+1) return 0;
    if(!playback.exists(channel)) begin
      playback[channel]={}; playback_width[channel]={};
    end
    if(playback[channel].size()>=play_capacity(channel)) return 0;
    playback[channel].push_back(words);
    playback_width[channel].push_back(width);
    return 1;
  endfunction

  function automatic bit push_return(input int unsigned channel,input sample_t words);
    return push_sample(channel,separate_return?return_bits:sample_bits,words);
  endfunction

  function automatic bit pop_sample(input int unsigned channel,output int unsigned width,
      output sample_t words);
    width=0; words.delete();
    if(!recorded.exists(channel) || !recorded[channel].size()) return 0;
    words=recorded[channel].pop_front();
    width=record_width[channel].pop_front();
    void'(record_frame[channel].pop_front());
    return 1;
  endfunction

  function automatic bit pop_group(input int unsigned channels[$],
      output int unsigned widths[$],output sample_t words,
      output longint unsigned frames[$],input bit same_frame=0);
    bit seen[int unsigned];
    longint unsigned first_frame;
    widths.delete(); words.delete(); frames.delete();
    if(!channels.size()) return 0;
    foreach(channels[i]) begin
      int unsigned channel;
      channel=channels[i];
      if($isunknown(channel) || seen.exists(channel) ||
         !recorded.exists(channel) || !recorded[channel].size()) return 0;
      seen[channel]=1;
      if(i==0) first_frame=record_frame[channel][0];
      else if(same_frame && record_frame[channel][0]!=first_frame) return 0;
    end
    foreach(channels[i]) begin
      sample_t one;
      int unsigned width;
      frames.push_back(record_frame[channels[i]][0]);
      void'(pop_sample(channels[i],width,one));
      widths.push_back(width);
      foreach(one[j]) words.push_back(one[j]);
    end
    return 1;
  endfunction

  function automatic bit pop_capture(input int unsigned channel,output sample_t words);
    int unsigned width;
    return pop_sample(channel,width,words);
  endfunction

  function automatic void retire_playback(input playback_retirement_t entry);
    sample_t words;
    int unsigned width;
    words=playback[entry.channel].pop_front();
    width=playback_width[entry.channel].pop_front();
    if(entry.remember) begin
      previous[entry.channel]=words;
      previous_width[entry.channel]=width;
    end
  endfunction

  function automatic packet prepare_stream(input packet q,input int unsigned stride,
      ref bit [31:0] drive[$],ref playback_retirement_t deferred[$],input packet plan=null);
    packet r;
    r=new();
    repeat(q.mask.size()) begin
      q.starved.push_back(0); q.overflowed.push_back(0);
      q.width_errors.push_back(0); q.fallback_used.push_back(0);
    end
    for(int i=0;i<slots;i++) begin
      sample_t words;
      words.delete();
      if(drive[i/32][i%32]) begin
        int unsigned width;
        width=q.formats.size()?q.formats[i].reverse_bits:(separate_return?return_bits:sample_bits);
        if(playback.exists(i) && playback[i].size()) begin
          playback_retirement_t entry;
          entry='{i,playback_width[i][0]==width};
          if(entry.remember) words=playback[i][0];
          else q.width_errors[i/32][i%32]=1;
          if(entry.remember || !channel_policy.exists(i) || !channel_policy[i].hold_width) begin
            if(commit_playback_on_frame_end) deferred.push_back(entry);
            else retire_playback(entry);
          end
        end
        if(!words.size()) begin
          q.starved[i/32][i%32]=1; underruns[i]++;
          if(plan!=null && plan.fallback_mask.size() && plan.fallback_mask[i/32][i%32]) begin
            q.fallback_used[i/32][i%32]=1;
            for(int k=0;k<(width-1)/32+1;k++) words.push_back(plan.data[i*stride+k]);
          end else if(empty_policy.exists(i)) case(empty_policy[i])
            1: if(previous.exists(i) && previous_width[i]==width) words=previous[i];
            2: drive[i/32][i%32]=0;
            default: ;
          endcase
        end
      end
      for(int j=0;j<stride;j++) r.data.push_back(j<words.size()?words[j]:0);
    end
    return r;
  endfunction

  function automatic void store_stream(input packet q,input int unsigned stride);
    capture_frame++;
    for(int i=0;i<slots;i++) if(q.mask[i/32][i%32]) begin
      sample_t words;
      int unsigned width,capacity;
      bit overwrite;
      capacity=channel_policy.exists(i)?channel_policy[i].capture_limit:record_depth;
      overwrite=channel_policy.exists(i)?channel_policy[i].overwrite:overwrite_oldest;
      width=q.formats.size()?q.formats[i].forward_bits:sample_bits;
      if(!recorded.exists(i)) begin
        recorded[i]={}; record_width[i]={}; record_frame[i]={};
      end
      if(recorded[i].size()>=capacity) begin
        q.overflowed[i/32][i%32]=1; overruns[i]++;
        if(!overwrite) continue;
        void'(recorded[i].pop_front()); void'(record_width[i].pop_front());
        void'(record_frame[i].pop_front());
      end
      words.delete();
      for(int j=0;j<(width+31)/32;j++) words.push_back(q.data[i*stride+j]);
      record_width[i].push_back(width);
      record_frame[i].push_back(capture_frame);
      recorded[i].push_back(words);
    end
  endfunction

  function automatic bit sync_valid(input int unsigned channel,position);
    longint unsigned phase_no;
    bit level;
    phase_no=64'(channel)*slot_bits+position+one_bit_delay;
    // At the delayed final bit WS may announce another frame or idle.
    if(phase_no==64'(slots)*slot_bits) return !$isunknown(ws);
    level=tdm?(phase_no<sync_width):(phase_no>=slot_bits);
    return ws===(level^invert_ws);
  endfunction

  function automatic bit return_window_fits(input int unsigned width);
    if ($isunknown(return_bit_offset) || return_bit_offset < -1 || width > slot_bits) return 0;
    return width==0 || return_bit_offset<0 || unsigned'(return_bit_offset)<=slot_bits-width;
  endfunction

  function automatic bit valid_slot_plan(input frame_format_t formats);
    if (!valid_frame(slots,slot_bits,formats)) return 0;
    foreach (formats[i])
      if (!return_window_fits(formats[i].reverse_bits)) return 0;
    return 1;
  endfunction

  packet slot_plans[$];
  function automatic bit queue_formats(input frame_format_t formats);
    packet plan;
    if(!stream_mode || !valid_slot_plan(formats)) return 0;
    plan=new(); plan.formats=formats; plan.slot_stride=(slot_bits-1)/32+1;
    slot_plans.push_back(plan);
    return 1;
  endfunction
  // Expand compact playback into constant-stride storage outside BCLK activity.
  function automatic packet build_slot_plan(input frame_format_t formats,input sample_t words,
                                             input bit [31:0] fallback_slots[$]={});
    packet plan;
    int unsigned cursor,stride;
    if(!valid_slot_plan(formats)) return null;
    if(fallback_slots.size() && fallback_slots.size()!=(slots-1)/32+1) return null;
    if(fallback_slots.size() && slots%32 && (fallback_slots[$]>>(slots%32))) return null;
    plan=new(); plan.formats=formats; plan.fallback_mask=fallback_slots;
    cursor=0; stride=(slot_bits-1)/32+1;
    plan.slot_stride=stride;
    foreach(formats[i]) begin
      int unsigned chunks;
      chunks=(formats[i].reverse_bits+31)/32;
      if(fallback_slots.size()) begin
        if(!fallback_slots[i/32][i%32]) chunks=0;
        else if(!chunks) return null;
      end
      if(cursor+chunks>words.size()) return null;
      for(int k=0;k<stride;k++) plan.data.push_back(k<chunks?words[cursor+k]:0);
      cursor+=chunks;
    end
    if(cursor!=words.size()) return null;
    return plan;
  endfunction

  function automatic bit post_slots(input frame_format_t formats,input sample_t words);
    packet plan;
    if(stream_mode) return 0;
    plan=build_slot_plan(formats,words);
    if(plan==null) return 0;
    slot_plans.push_back(plan);
    return 1;
  endfunction

  function automatic bit queue_stream_fallback(input frame_format_t formats,
      input bit [31:0] fallback_slots[$],input sample_t words);
    packet plan;
    if(!stream_mode || !fallback_slots.size()) return 0;
    plan=build_slot_plan(formats,words,fallback_slots);
    if(plan==null) return 0;
    slot_plans.push_back(plan);
    return 1;
  endfunction

  task automatic respond();
    packet q,r;
    int unsigned chunks,tx_bits,tx_chunks;
    bit [31:0] forward[$],reverse[$];
    playback_retirement_t deferred[$];
    bit deferred_layout,stalled;
    string key;
    tx_bits=separate_return?return_bits:sample_bits;
    if(!tx_bits || tx_bits>slot_bits || 64'(slots)*((tx_bits-1)/32+1)>32'h7fffffff ||
       (separate_return && return_masks.size() && return_masks.size()!=(slots-1)/32+1))
      $fatal(1,"Invalid audio return geometry");
    tx_chunks=(tx_bits-1)/32+1;
    if(!slots || !sample_bits || slot_bits<sample_bits || slot_bits>32'h7fffffff ||
       64'(slots)*((sample_bits-1)/32+1)>32'h7fffffff ||
       (slot_masks.size() && slot_masks.size()!=(slots-1)/32+1))
      $fatal(1,"Audio frame format");
    chunks=(sample_bits-1)/32+1;
    if(!pending_sync) begin
      if(tdm^invert_ws) @(posedge ws); else @(negedge ws);
    end
    pending_sync=0;
    q=new();
    if(one_bit_delay && !launch_consumed) begin
      wait_serial_edge(0,stalled);
      if(stalled) begin report_bclk_timeout(q,0,0); return; end
    end
    launch_consumed=0;
    for(int i=0;i<(slots-1)/32+1;i++)
      q.mask.push_back(slot_masks.size()?slot_masks[i]:(i==0?active_slot_mask:'1));
    foreach(q.mask[i]) begin
      forward.push_back(q.mask[i]);
      reverse.push_back(separate_return?(return_masks.size()?return_masks[i]:'1):q.mask[i]);
      q.side.push_back(reverse[i]);
    end
    key=route_key(slots,forward,reverse);
    if(!slot_plans.size() && !return_window_fits(tx_bits))
      $fatal(1,"Invalid audio return window");
    if(slot_plans.size()) begin
      deferred_layout=stream_mode && commit_playback_on_frame_end;
      if(deferred_layout) r=slot_plans[0];
      else r=slot_plans.pop_front();
      if(!valid_slot_plan(r.formats) || r.slot_stride!=(slot_bits-1)/32+1)
        $fatal(1,"I2S geometry changed after posting");
      q.formats=r.formats; q.slot_stride=r.slot_stride;
      chunks=r.slot_stride; tx_chunks=chunks;
      foreach(q.mask[i]) begin q.mask[i]=0; q.side[i]=0; reverse[i]=0; end
      foreach(q.formats[i]) begin
        q.mask[i/32][i%32]=q.formats[i].forward_bits!=0;
        reverse[i/32][i%32]=q.formats[i].reverse_bits!=0;
        q.side[i/32]=reverse[i/32];
      end
      if(stream_mode) r=prepare_stream(q,tx_chunks,reverse,deferred,r);
    end else if(stream_mode) r=prepare_stream(q,tx_chunks,reverse,deferred);
    else if(by_route.exists(key)) begin
      r=by_route[key].pop_front();
      if(!by_route[key].size()) by_route.delete(key);
    end else if(slots>32) next_reply(r);
    else if(!take_key(q.mask[0],r)) next_reply(r);
    for(int slot=0;slot<slots;slot++) begin
      bit enabled,rx_right,rx_lsb,tx_right,tx_lsb;
      int unsigned rx_bits;
      rx_bits=sample_bits; rx_right=right_justified; rx_lsb=lsb_first;
      tx_right=separate_return?return_right:right_justified;
      tx_lsb=separate_return?return_lsb:lsb_first;
      if(q.formats.size()) begin
        rx_bits=q.formats[slot].forward_bits;
        tx_bits=q.formats[slot].reverse_bits;
        rx_right=q.formats[slot].forward_right; rx_lsb=q.formats[slot].forward_lsb;
        tx_right=q.formats[slot].reverse_right; tx_lsb=q.formats[slot].reverse_lsb;
      end
      enabled=q.mask[slot/32][slot%32];
      repeat(chunks) q.data.push_back(0);
      for(int j=0;j<slot_bits;j++) begin
        int pos,index,word_no;
        pos=j-(rx_right?slot_bits-rx_bits:0);
        index=rx_lsb?pos:int'(rx_bits)-pos-1;
        word_no=slot*chunks+index/32;
        sd_return=release_unused?1'bz:1'b0;
        if(stream_mode && q.side[slot/32][slot%32] && !reverse[slot/32][slot%32])
          sd_return=1'bz;
        if(reverse[slot/32][slot%32]) begin
          int tx_pos,tx_index;
          if (return_bit_offset>=0) tx_pos=j-return_bit_offset;
          else tx_pos=j-(tx_right?slot_bits-tx_bits:0);
          if(tx_pos>=0 && tx_pos<tx_bits) begin
            tx_index=tx_lsb?tx_pos:int'(tx_bits)-tx_pos-1;
            sd_return=(r.word(slot*tx_chunks+tx_index/32)>>(tx_index%32))&1;
          end
        end
        wait_serial_edge(1,stalled);
        if(stalled) begin report_bclk_timeout(q,slot,j); return; end
        if(stream_mode && check_sync && !sync_valid(slot,j)) begin
          q.code=2; q.sync_slot=slot; q.sync_bit=j; q.count=slot;
          sync_errors++; notify_request(q);
          pending_sync=0; launch_consumed=0;
          sd_return=release_unused?1'bz:1'b0;
          return;
        end
        if(enabled && pos>=0 && pos<rx_bits) q.data[word_no][index%32]=sd;
        if(j+1<slot_bits || slot+1<slots) begin
          wait_serial_edge(0,stalled);
          if(stalled) begin
            report_bclk_timeout(q,slot+(j+1==slot_bits),(j+1)%slot_bits);
            return;
          end
        end else if(one_bit_delay) pending_sync=(ws===(tdm^invert_ws));
      end
    end
    q.count=slots;
    if(stream_mode) begin
      if(deferred_layout) void'(slot_plans.pop_front());
      foreach(deferred[i]) retire_playback(deferred[i]);
      store_stream(q,chunks);
    end
    notify_request(q);
    if(release_unused) begin
      // Hold the final bit through capture, then release on the next
      // launch edge even if the responder blocks waiting for a reply.
      wait_serial_edge(0,stalled);
      if(stalled) begin idle(); return; end
      sd_return=1'bz;
      if(one_bit_delay) launch_consumed=pending_sync;
      else pending_sync=(ws===(tdm^invert_ws));
    end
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
      previous.delete(); recorded.delete(); playback.delete();
      previous_width.delete(); record_width.delete(); playback_width.delete(); record_frame.delete();
      if(stream_mode) slot_plans.delete();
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
    by_key.delete(); by_route.delete(); slot_plans.delete();
    while(requests.try_get(old)) begin end
    while(replies.try_get(old)) begin end

  endfunction
endinterface
