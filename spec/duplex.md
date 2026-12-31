# Independent sample formats over shared audio clocks

Use tdm_duplex or i2s_tdm_duplex_seq for stereo or TDM. Both directions share BCLK, slot count, slot length, sync pulse, polarity and frame delay. The forward path uses width, right_align, lsb and masks. The reverse path uses return_width, return_right, return_lsb and return_masks. Either sample width can range from one bit to the slot width. Empty masks enable every slot for that direction. tdm_stream continues to apply its original format to both directions.

## Packing

For each frame allocate channels times ceil(width / 32) forward words and channels times ceil(return_width / 32) reverse words. Each sample starts with its least significant 32-bit chunk regardless of serial bit order. Inactive slots keep their positions. Their captured words are zero. The source infers frame count from samples and sizes captured automatically. Status 1 rejects invalid geometry before driving.

## Example with 40 channels

The controller sends 24-bit samples in slots 0, 1 and 39. The responder returns right-aligned 48-bit samples in slots 2 and 38. The returned value for slot 38 occupies indices 76 and 77. Configure the peer before starting serve and post replies before the frame sync.

~~~systemverilog
  import i2s_vip_pkg::*;
  task automatic exchange_audio(i2s_agent agent,virtual i2s_responder_if peer);
    i2s_tdm_duplex_seq seq=new();
    i2s_responder_pkg::packet r=new();
    peer.tdm=1; peer.slots=40; peer.slot_bits=64; peer.sample_bits=24;
    peer.slot_masks='{32'h3,32'h80};
    peer.separate_return=1; peer.return_bits=48; peer.return_right=1;
    peer.return_masks='{32'h4,32'h40};
    repeat(80) r.data.push_back(0);
    r.data[76]=32'h12345678; r.data[77]=32'h9abc;
    if(!peer.post_route(40,peer.slot_masks,peer.return_masks,r)) $fatal(1,"route");
    seq.command.p_channels=40; seq.command.p_width=24; seq.command.p_slot_width=64;
    seq.command.p_sync_bits=1; seq.command.p_delayed=1;
    seq.command.p_masks=peer.slot_masks;
    seq.command.p_return_width=48; seq.command.p_return_right=1;
    seq.command.p_return_masks=peer.return_masks;
    repeat(40) seq.command.p_samples.push_back(32'h110022);
    seq.start(agent.sequencer);
  endtask
~~~

## Response selection

Enable separate_return on the responder. Use sample_bits and slot_masks for capture. Configure return_bits, return_right, return_lsb and return_masks for transmission. The same settings apply to i2s_cfg with monitor_width and monitor_masks for capture. Configure all geometry before the responder waits for sync.

Call post_route(count,forward,reverse,response) on the responder interface or UVM wrapper. Supply exactly ceil(count / 32) mask words per direction. Unused high bits are ignored. The function snapshots the reply and returns zero for a null handle or invalid dimensions. The full slot count and both masks select a FIFO. Matching full routes precede legacy keys for up to 32 slots and the general FIFO for all widths. flush_on_reset clears queued routes.

The observed packet carries forward words in data, forward mask words in mask and reverse mask words in side. The passive monitor publishes words and returned using chunks_per_sample and return_chunks respectively. It records forward_width, return_width, active_masks and return_masks. The coverage definitions distinguish unequal widths, unequal masks and frames above 32 slots.

The example is a static compilation reference. Runtime qualification is deferred.

## BCLK and slot ownership

See [audio clock and shared return configuration](clock_slots.md) for edge selection, rational phase lengths and high-impedance slots.

## Mixed return formats

See [shared slot decoding](shared_formats.md) for separate peer widths, alignment, bit order and per-slot line diagnostics.

## Independent channel buffering

See [slot FIFOs and WS recovery](channel_fifo.md) for playback underruns, capture overflow and optional synchronization checks.

## Shared data direction

See [Drive shared TDM data only in configured forward bit windows](shared_data.md). Runtime qualification remains NOT_RUN.
