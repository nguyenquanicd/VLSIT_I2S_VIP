# Variable-width channel FIFOs

Configure [channel FIFOs](channel_fifo.md) before serve. In this mode call queue_formats on both the responder and the monitor for each frame. Use the same [format fields](mixed_peers.md) as whole-frame playback. If the schedule runs out the fixed formats and masks take effect again. Keep BCLK and WS geometry fixed. The responder consumes each enabled channel independently, including when another FIFO is empty.

* push_sample(channel,width,words) reserves one FIFO entry containing exactly ceil(width / 32) low-first words. Width must fit the slot. The fixed-format push_return method supplies the configured default width.
* At frame start, each enabled return consumes one available entry. If the width differs, the responder discards that entry, sets the corresponding width_errors and starved bits, increments underruns and applies the channel empty policy. Repeat uses a previous sample only when the widths match. Otherwise it sends zero. Disabled slots consume nothing.
* pop_sample(channel,width,words) retrieves a compact captured sample and its width. Empty FIFOs return false, zero width and no words. pop_capture consumes the same entry and omits width. Overflow and overwrite apply to the width and sample together. The observed packet retains full slot strides.
* In stream mode reset clears queued formats with playback, recorded data and history. Set cfg.flush_formats_on_reset for matching monitor behavior. Refill after reset.

Before the example, configure active-high TDM with idle_ws low, two 48-bit slots, one_bit_delay and release_unused enabled. Set peer.vif.tdm before starting the responder and call peer.vif.configure_streams(4,4,0,1,1) before serve. Connect sd_return to sd_in. Supply the live monitor configuration.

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
    // Before serve configure the peer as described above.
    fmt.push_back('{16,24,0,0,1,0});
    fmt.push_back('{40,0,1,1,0,0});
    if(!cfg.queue_formats(fmt) || !peer.queue_formats(fmt)) return;
    fmt.delete();
    fmt.push_back('{0,24,0,0,1,0});
    fmt.push_back('{24,16,0,1,0,1});
    if(!cfg.queue_formats(fmt) || !peer.queue_formats(fmt)) return;
    if(!peer.push_sample(0,24,'{32'habcdef})) return;
    if(!peer.push_sample(0,24,'{32'h123456})) return;
    if(!peer.push_sample(1,16,'{32'h2468})) return;
    s.command.p_check_release=1;
    s.start(agent.sequencer);
  endtask
~~~


Runtime qualification remains NOT_RUN.

## Slot FIFO policies

See [Configure I2S slot FIFO policies and admit playback groups atomically](slot_fifo_policy.md). Runtime qualification remains NOT_RUN.

## Atomic capture groups

See [Pop I2S capture samples atomically across selected slots](capture_groups.md). Runtime qualification remains NOT_RUN.

## Playback commit on frame completion

See [Commit I2S playback samples only after a completed frame](playback_commit.md). Runtime qualification remains NOT_RUN.

## Slot FIFO fallback samples

See [I2S and TDM slot FIFO fallback samples](stream_fallback.md). Runtime qualification remains NOT_RUN.
