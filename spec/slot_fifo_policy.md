# Slot FIFO policies

Configure the slot geometry and call configure_streams before using configure_channel. Before serve, override playback depth, capture depth and overwrite behavior by slot. Both depths must be positive. The on_empty argument selects silence (0), repeat (1) or release (2). Slots without an override use the stream defaults.

With hold_width set, a playback sample at the head of a slot queue stays there until an enabled frame requests its width. A mismatch still marks width_errors and starved and applies the empty policy. Later entries cannot bypass that sample. By default the mismatch consumes the sample. A different slot still makes progress.

Use push_group to submit one sample per listed slot. Supply matching slot and width queues and concatenate each sample in low-first 32-bit words. Slots must be unique within a group. If any width, length, slot or capacity check fails, the function returns false and all queues retain their previous contents. Successful admission adds one sample to each listed queue. Playback consumption still depends on each frame's enabled slots and widths.

The pin and UVM responder expose the same methods. The example assumes four configured slots of at least 40 bits. Each slot retains its own capture-full and playback-empty behavior. Reset clears sample queues and repeat history, while the slot policies persist.

~~~systemverilog
  import i2s_vip_pkg::*;
  task automatic preload(i2s_responder peer);
    peer.vif.configure_streams(8,8,0);
    if(!peer.configure_channel(0,2,4,1,1,1)) $fatal(1,"Slot 0");
    if(!peer.configure_channel(2,4,2,0,2,0)) $fatal(1,"Slot 2");
    if(!peer.push_group('{0,2},'{16,40},'{32'h1234,32'h89abcdef,32'h12}))
      $fatal(1,"Playback group rejected");
  endtask
~~~


Runtime qualification remains NOT_RUN.

## Atomic capture groups

See [Pop I2S capture samples atomically across selected slots](capture_groups.md). Runtime qualification remains NOT_RUN.

## Playback commit on frame completion

See [Commit I2S playback samples only after a completed frame](playback_commit.md). Runtime qualification remains NOT_RUN.
