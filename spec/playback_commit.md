# Playback commit on frame completion

Set the final `commit_on_frame_end` argument of `configure_streams` to one. The responder prepares each enabled slot from the current FIFO head at frame start. It holds those entries in their queues until it captures the last scheduled bit and completes the frame. The option applies to fixed and queued slot layouts, including separate capture and return formats.

If WS validation or the BCLK gap timeout aborts a frame, the reserved playback entries and the queued layout remain available to the next frame. Repeat history changes only for successfully completed playback. On a completed frame, width-mismatched entries follow the slot's existing hold-width policy. Starvation, width diagnostics and capture overflow retain their existing reporting. While reserved, an entry still occupies playback FIFO capacity.

The default consumes reservations at frame start. In both modes a hardware reset clears the pending playback and capture queues. An aborted frame can already have driven part of its sample on the wire. The deferred mode preserves the sample so the application can present it again after resynchronizing.


~~~systemverilog

  import i2s_vip_pkg::*;
  import i2s_responder_pkg::*;
  task automatic configure(i2s_responder peer);
    slot_format_t formats[$];
    peer.vif.tdm=1; peer.vif.slots=2;
    peer.vif.sample_bits=16; peer.vif.slot_bits=32;
    peer.vif.configure_streams(8,8,0,1,1,1);
    if(!peer.configure_channel(0,4,8,0,1,1)) $fatal(1,"Invalid slot");
    formats='{ '{16,16,0,0,0,0}, '{0,16,0,0,0,0} };
    if(!peer.vif.queue_formats(formats)) $fatal(1,"Invalid frame");
    if(!peer.push_group('{0,1},'{16,16},'{32'h1234,32'h5678}))
      $fatal(1,"Playback admission failed");
  endtask

~~~


Runtime qualification remains NOT_RUN.

## Slot FIFO fallback samples

See [I2S and TDM slot FIFO fallback samples](stream_fallback.md). Runtime qualification remains NOT_RUN.
