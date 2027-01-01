# I2S · i2s_vip

**Development preview · NOT_RUN · no approved gates**

Stereo streams with 8–32 bit samples, zero padding and 8–32 bit slots, Philips or left-justified alignment and duplex capture. See [current limits](spec/responder.md).

[Draft contract](spec/i2s_vip_spec.md) · [Interface and transfer task](hdl/i2s_if.sv) · [Active example](examples/quickstart/i2s_quickstart.sv) · [Passive example](examples/passive/i2s_passive.sv)

Compile UVM first and expose its macro headers. From this root use sim/quickstart.f or sim/passive.f. From an external directory use `python /path/to/sim/run.py quickstart vlog -sv +incdir+/path/to/uvm/src` with UVM mapped. Instantiate i2s_if(clk,rst_n) in your top, connect the peer pins, create the example environment in your test and set its virtual interface using the vif key. The active example issues one default request. The passive environment relies on the enclosing test for phase duration.

The sample stream is agent.monitor.samples. The item test checks constructor defaults only. No simulation, interoperability, coverage closure or release claim.

[Checker](hdl/i2s_checker.sv) · [Preview configuration](spec/vip_config.json) · [Parent catalog](https://github.com/nguyenquanicd/VLSIT_OPEN_VIP_CORE)

The preview configuration documents the source interface. It has not been approved as a flow input. The self-test covers item construction only. The shared base snapshot comes from VLSIT_ASIC_VIP_DESIGN_AI_FLOW d27f1da35e6d.

## Extended transfers

[Block API, protocol options and limitations](spec/block_api.md) · Development source, verification deferred.


## Responder extension

External-clock receiver and transmitter with WS alignment, frame sync and configurable TDM slot count. [Integration and limitations](spec/responder.md). Verification deferred.


Call tdm_frame(width,slots,received) with one word per slot. For this framing use tdm=1, one_bit_delay=0 on the peer.

**Current limits** — Supply measured tuning and timing data for a specific oscillator. Set jitter so every edge interval stays positive.


## Extended profile

[Behavioral fractional audio clock tracker and injected jitter](spec/extensions.md). The extended profile documents optional modes beyond the baseline above. Verification is deferred.


## Measured clock time-error replay

See the [profile API and configuration](spec/profiles.md). Runtime qualification is deferred.


## Charge-pump PLL clock synthesis

See the [advanced mode API and configuration](spec/modes.md). Runtime qualification is deferred.


## Closed-loop PLL with measured tuning, jitter and time error

See the [combined mode API](spec/combinations.md). Runtime qualification is deferred.


## Selectable slot alignment and active channel masks

See the [peer and monitor API](spec/peer_modes.md). Runtime qualification is deferred.


## Stereo and TDM frame extraction

See the [decoded transfer API](spec/monitor.md). Clone any published transaction before retaining or modifying it. Runtime qualification is deferred.


## Constrained stimulus and functional coverage

See [sequence classes and monitor coverage](spec/stimulus.md). Runtime qualification remains deferred.


## Sequenced operations

See [multi-step UVM operations](spec/services.md) for command fields and an example.


## Wide stereo and TDM

See [sample packing, frame sync and multiword masks](spec/multislot.md).

## Asymmetric audio streams

See [independent sample formats and full-width frame policies](spec/duplex.md).

## BCLK and slot ownership

See [audio clock and shared return configuration](spec/clock_slots.md) for edge selection, rational phase lengths and high-impedance slots.

## Mixed return formats

See [shared slot decoding](spec/shared_formats.md) for separate peer widths, alignment, bit order and per-slot line diagnostics.

## Base pin checks

See the [property inventory](spec/pin_checks.md) for strict_pins configuration, signal assumptions and runtime status.

## Independent channel buffering

See [slot FIFOs and WS recovery](spec/channel_fifo.md) for playback underruns, capture overflow and optional synchronization checks.

## Continuous mixed formats

See [slot_stream](spec/slot_stream.md) for independent TX and RX formats and enables per frame and slot. Qualification remains NOT_RUN.

## Mixed slot peers

See [Decode and respond to independent I2S and TDM slot formats per frame](spec/mixed_peers.md). Runtime qualification remains NOT_RUN.

## Mixed slot FIFOs

See [Combine variable slot formats with per-channel I2S capture and playback](spec/mixed_fifo.md). Runtime qualification remains NOT_RUN.

## Slot FIFO policies

See [Configure I2S slot FIFO policies and admit playback groups atomically](spec/slot_fifo_policy.md). Runtime qualification remains NOT_RUN.

## Shared data direction

See [Drive shared TDM data only in configured forward bit windows](spec/shared_data.md). Runtime qualification remains NOT_RUN.

## Atomic capture groups

See [Pop I2S capture samples atomically across selected slots](spec/capture_groups.md). Runtime qualification remains NOT_RUN.

## Playback commit on frame completion

See [Commit I2S playback samples only after a completed frame](spec/playback_commit.md). Runtime qualification remains NOT_RUN.

## Split-slot shared returns

See [Receive independent left and right I2S return windows in one slot](spec/split_slot_returns.md). Runtime qualification remains NOT_RUN.

## Slot FIFO fallback samples

See [I2S and TDM slot FIFO fallback samples](spec/stream_fallback.md). Runtime qualification remains NOT_RUN.
