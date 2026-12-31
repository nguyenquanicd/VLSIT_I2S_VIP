# Mixed return formats on one I2S data line

Use tdm_shared or i2s_tdm_shared_seq for an ordinary forward stream and a shared return line. The forward fields follow [tdm_duplex](duplex.md). Stereo and TDM use the same return decoder. Wire all responder returns to the same resolved tri net driving sd_in. Match clock edge, word-select polarity, delay and slot duration across all participants. Configure [clock and idle levels](clock_slots.md) before starting the agents. Each shared peer must release unused bits.

## Route table

Specify one entry per peer in widths, rights and lsbs. Widths range from one bit through the slot width. A set rights bit aligns samples to the end of the slot. A set lsbs bit sends the least significant bit first. Append each peer's return_masks to routes in peer order. Each contributes exactly ceil(channels / 32) words, starting with slot zero at bit zero. Bits above the last slot are ignored. By default every slot has at most one owner. Split-slot reception can assign nonoverlapping left and right windows to different peers.

An empty forward mask enables all forward slots. The shared decoder records entire return slots in chronological order and unpacks them with the selected peer formats. The intermediate capture requires frames × channels × ceil(slot_width / 32) words. Keep queue lengths within signed 32-bit indexing.

## Returned data

* owners[ch] is the zero-based peer index or minus one for an unused slot. offsets is a prefix sum in 32-bit words with one final entry for the frame stride.
* In frame f, slot ch starts at f × offsets[$] + offsets[ch] and uses offsets[ch+1] minus offsets[ch] words. An unowned slot consumes no words. The first word always contains the least significant bits. Unused upper bits are zero. The responder still posts full frames in its own slot format.
* flags[f × channels + ch] bit 0 indicates X within a sample. Bit 1 indicates Z within a sample. With check_release enabled, bit 2 indicates a value other than Z in padding or an unowned slot. Disable this check for pulled nets. The raw digital value cannot identify two simultaneous drivers that agree.
* Status 1 rejects invalid geometry. Status 2 rejects overlapping declared masks before any BCLK activity. Status 3 retains the captured data and diagnostics after a line fault. The driver reports ERROR for a nonzero status. Disregard outputs after a driver abort. Status zero indicates no detected fault.

## Passive use

Configure the passive monitor with separate_return enabled, return_bits equal to monitor_slot_bits, return_right clear, return_lsb set and all return slots enabled. Pass the frame's returned queue as raw to the zero-time interface function decode_slot_returns(channels,slot_width,widths,rights,lsbs,routes,check_release,raw,owners,offsets,captured,flags). Passing an empty raw queue computes the layout without traffic. Check the monitor's own framing diagnostics separately.

## Example

Set idle_ws low for active-high sync. Call once with two distinct, idle responder interfaces and a running controller agent. The responder processes continue after this task returns. Peer zero owns slots zero and two with left-aligned MSB-first data. Peer one returns a right-aligned 40-bit LSB-first value in slot one. Slot three is released. The resulting offsets are 0, 1, 3, 4 and 4.

~~~systemverilog
  import i2s_vip_pkg::*;
  task automatic exchange(i2s_agent agent,virtual i2s_responder_if peers[2]);
    i2s_tdm_shared_seq s=new();
    s.command.p_channels=4; s.command.p_width=24; s.command.p_slot_width=64;
    s.command.p_sync_bits=1; s.command.p_delayed=1;
    s.command.p_widths='{16,40}; s.command.p_rights='{0,1};
    s.command.p_lsbs='{0,1}; s.command.p_routes='{32'h5,32'h2};
    s.command.p_check_release=1;
    s.command.p_samples='{1,2,3,4};
    foreach(peers[i]) begin
      i2s_responder_pkg::packet r=new();
      peers[i].tdm=1; peers[i].slots=4; peers[i].slot_bits=64;
      peers[i].sample_bits=24; peers[i].one_bit_delay=1;
      peers[i].slot_masks='{32'hf};
      peers[i].release_unused=1; peers[i].separate_return=1;
      peers[i].return_bits=s.command.p_widths[i];
      peers[i].return_right=s.command.p_rights[i];
      peers[i].return_lsb=s.command.p_lsbs[i];
      peers[i].return_masks='{s.command.p_routes[i]};
      if(i==0) r.data='{32'h1234,0,32'h5678,0};
      else r.data='{0,0,32'h89abcdef,32'h55,0,0,0,0};
      if(!peers[i].post_route(4,peers[i].slot_masks,peers[i].return_masks,r))
        $fatal(1,"Missing return route");
    end
    fork
      peers[0].serve();
      peers[1].serve();
    join_none
    s.start(agent.sequencer);
    if(!s.command.aborted) $display("Status %0d flags %p",s.command.p_status,s.command.p_flags);
  endtask
~~~

Runtime qualification remains deferred.

## Continuous mixed formats

See [slot_stream](slot_stream.md) for independent TX and RX formats and enables per frame and slot. Qualification remains NOT_RUN.

## Split-slot shared returns

See [Receive independent left and right I2S return windows in one slot](split_slot_returns.md). Runtime qualification remains NOT_RUN.
