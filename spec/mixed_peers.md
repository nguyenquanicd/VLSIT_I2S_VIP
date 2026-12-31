# Mixed-format audio peers

For [slot_stream](slot_stream.md), prequeue one format per frame on each participant. Keep physical [clock, sync, delay and slot geometry](clock_slots.md) fixed. Set these parameters before starting serve and the monitor. In particular set idle_ws to zero for active-high TDM sync and configure the fixed fallback widths to fit the slots. The assignments in the example repeat the required settings. Pass the live monitor configuration and attach the return wire to sd_in.

Each slot_format_t contains forward_bits, reverse_bits, forward_right, forward_lsb, reverse_right and reverse_lsb in that order. Forward is controller to responder. Zero width disables the direction. Format entries override fixed widths and mask settings for one frame. An invalid plan returns zero without enqueuing it. Check each participant separately before starting the clock.

* post_slots accepts one frame and a compact reverse payload of ceil(reverse_bits / 32) low-first words per slot. It is available on the responder interface and UVM component. It takes priority over ordinary whole-frame policies and supplies complete frames. For [per-channel playback](mixed_fifo.md) use queue_formats instead. Use release_unused for floating padding and shared returns. Assign each return slot to at most one responder.
* queue_formats on i2s_cfg supplies only the wire layout for the passive monitor. Its decoded samples come from sd and sd_in. For multiple peers supply the combined layout to the monitor. Empty queues resume fixed-format operation.
* The responder packet carries formats, slot_stride, mask, side and forward data. The passive transfer carries formats, words and returned. Both observations reserve ceil(slot_bits / 32) low-first words for every slot including disabled slots. Unused bits are zero. The monitor sets both scalar sample widths to zero and records the stride in chunks_per_sample and return_chunks. Controller results remain compact.
* A consumed plan is not replayed on a reset. Set flush_on_reset on the responder and flush_formats_on_reset on the monitor to discard remaining plans on reset during service. Requeue the schedule after reset before restarting traffic.

The example uses a 40-bit right-aligned forward sample and changes the second slot to a 24-bit forward and 16-bit reverse exchange in frame two.

~~~systemverilog
  import i2s_vip_pkg::*;
  task automatic example(i2s_agent agent,i2s_cfg cfg,i2s_responder peer);
    i2s_responder_pkg::slot_format_t fmt[$];
    i2s_slot_stream_seq s;
    s=new();
    s.command.p_channels=2;
    s.command.p_slot_width=48;
    s.command.p_sync_bits=1;
    s.command.p_delayed=1;
    s.command.p_tx_widths='{16,40,0,24};
    s.command.p_tx_rights='{0,1,0,0};
    s.command.p_tx_lsbs='{0,1,0,1};
    s.command.p_samples='{32'h1234,32'hdeadbeef,32'h55,32'habcdef};
    s.command.p_rx_widths='{24,0,24,16};
    s.command.p_rx_rights='{1,0,1,0};
    s.command.p_rx_lsbs='{0,0,0,1};
    cfg.monitor_tdm=1; cfg.monitor_slots=2; cfg.monitor_slot_bits=48;
    cfg.monitor_delay=1; cfg.monitor_sync_bits=1; cfg.strict_ws=1;
    peer.vif.tdm=1; peer.vif.slots=2; peer.vif.slot_bits=48;
    peer.vif.one_bit_delay=1; peer.vif.release_unused=1;
    fmt.push_back('{16,24,0,0,1,0});
    fmt.push_back('{40,0,1,1,0,0});
    if(!cfg.queue_formats(fmt) || !peer.post_slots(fmt,'{32'habcdef})) return;
    fmt.delete();
    fmt.push_back('{0,24,0,0,1,0});
    fmt.push_back('{24,16,0,1,0,1});
    if(!cfg.queue_formats(fmt) || !peer.post_slots(fmt,'{32'h123456,32'h2468})) return;
    s.command.p_check_release=1;
    s.start(agent.sequencer);
  endtask
~~~


Runtime qualification remains NOT_RUN.

## Shared data direction

See [Drive shared TDM data only in configured forward bit windows](shared_data.md). Runtime qualification remains NOT_RUN.

## Split-slot shared returns

See [Receive independent left and right I2S return windows in one slot](split_slot_returns.md). Runtime qualification remains NOT_RUN.
