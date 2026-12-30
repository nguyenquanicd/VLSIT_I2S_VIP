# Wide stereo and TDM

Call tdm_stream or use i2s_tdm_stream_seq. The existing transfer_block and tdm_frame retain their original single-word formats. The new service drives BCLK, WS and SD and captures SD input. The external-clock peer drives sd_return and observes SD. Configure both endpoints before enabling clocks.

## Frame format

* channels is the slot count. width counts data bits. slot_width includes padding and must be at least width. Choose sync_bits from 1 through frame length minus one for TDM. For stereo, use two channels and zero sync_bits for alternating WS.
* delayed advances sync by one bit clock relative to data. inverted reverses WS polarity. right_align pads before the data, otherwise padding follows. lsb selects least significant bit first. Inactive slots and padding drive zero.
* Each call starts with one inactive bit clock and an optional sync lead clock. Consecutive frames inside the call have no idle clocks between them. The final clock does not announce another frame.
* Pack samples in frame order, then slot order, then least significant 32-bit word first. Allocate ceil(width / 32) words per slot including inactive slots. Unused high bits are ignored on transmit and zero on capture. Include at least one complete frame. The same layout applies to packet.data, words and returned. Configure simulator memory, decode_limit and max_cycles for the stream size. Queue sizes and slot widths must fit positive signed 32-bit indices.
* Pass an empty masks queue to enable every slot or one mask word per group of 32 channels. Set bit k of word j for slot 32*j+k. Set matching slot_masks in the responder and monitor_masks in the monitor. With empty mask queues, the original active_slot_mask and monitor_mask control the first 32 channels. Later channels default to enabled.
* Prequeue a reply for each frame when using blocking replies. Full post_route matches take priority at every width. Without a match, the responder uses legacy mask keys up to 32 slots and falls back to FIFO replies. packet.count is the slot count.
* For passive decoding, configure monitor_slots, monitor_width, monitor_slot_bits, monitor_tdm, monitor_sync_bits, monitor_delay, monitor_invert_ws, monitor_right and monitor_lsb to match. With strict_ws enabled the monitor checks the expected sync level including delayed frames. active_slots retains the low mask word. active_masks contains all clipped words. chunks_per_sample gives the stride of each slot.

## Two frames with 40 channels

Each sample occupies 48 bits of a 64-bit slot. Channels 0 through 31, 32 and 39 are enabled. The pulse is eight clocks long. Wire sd_return to sd_in. Set the peer format before starting serve and allow it to wait for the first sync edge.

~~~systemverilog
task automatic tdm_example(virtual i2s_if bus,virtual i2s_responder_if peer);
  logic [31:0] samples[$],captured[$];
  bit [31:0] masks[$]='{32'hffff_ffff,32'h0000_0081};
  int unsigned status;
  i2s_responder_pkg::packet r;
  peer.tdm=1; peer.one_bit_delay=1; peer.slots=40;
  peer.sample_bits=48; peer.slot_bits=64; peer.slot_masks=masks;
  peer.right_justified=1; peer.invert_ws=0; peer.lsb_first=0;
  for(int f=0;f<2;f++) begin
    r=new();
    for(int i=0;i<40;i++) begin
      samples.push_back(i); samples.push_back(f);
      r.data.push_back(40-i); r.data.push_back(f);
    end
    peer.replies.put(r);
  end
  bus.tdm_stream(40,48,64,8,1,0,1,0,masks,samples,captured,status);
endtask
~~~

This is a configurable digital audio transport profile. The connected device determines supported frame formats and clock rates. Functional qualification remains pending.

## Asymmetric audio streams

See [independent sample formats and full-width frame policies](duplex.md).
