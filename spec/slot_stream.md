# Continuous mixed-format I2S and TDM

Use slot_stream or i2s_slot_stream_seq for one uninterrupted exchange under one driver grant. Clock and WS follow [tdm_duplex](duplex.md), including delayed WS across frames. Keep channels, slot_width, sync_bits and polarities fixed during a command. Set sync_bits to zero for stereo or a positive pulse shorter than a frame for TDM.

Supply six equally sized nonempty format queues in frame-major order. Index f × channels + ch selects one slot. Widths range from zero to slot_width. Set rights for end alignment and lsbs for least significant bit first, independently in each direction. Zero TX width drives zeros. Zero RX width excludes that slot from captured data. Coordinate format changes with the peer externally. A fixed-format responder needs a compatible schedule.

Concatenate ceil(width / 32) low-word-first sample words for each enabled TX slot. Padding is zero. For RX slot i read captured from offsets[i] up to but excluding offsets[i+1] in the same packing. Flags bits 0 and 1 identify X and Z in data respectively. When check_release is set, bit 2 reports non-Z padding or an unreleased disabled RX slot. Leave it clear for pulled nets.

Status 1 rejects inconsistent layouts before driving. Each intermediate direction uses slot count × ceil(slot_width / 32) words, strictly below 2147483647. Status 3 preserves data after line faults. Status 0 indicates no detected fault. Discard outputs after driver abort.

The example sends two frames. The 40-bit slot consumes two words. RX offsets are 0, 1, 1, 2, 3.

```systemverilog
  import i2s_vip_pkg::*;
  task automatic example(i2s_agent agent);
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
    s.start(agent.sequencer);
  endtask
```

Runtime qualification remains NOT_RUN.

## Mixed slot peers

See [Decode and respond to independent I2S and TDM slot formats per frame](mixed_peers.md). Runtime qualification remains NOT_RUN.

## Mixed slot FIFOs

See [Combine variable slot formats with per-channel I2S capture and playback](mixed_fifo.md). Runtime qualification remains NOT_RUN.

## Shared data direction

See [Drive shared TDM data only in configured forward bit windows](shared_data.md). Runtime qualification remains NOT_RUN.
