# Unreleased

Added optional BCLK gap detection and mid-frame recovery for I²S and TDM responders and passive decoding.

Initial unverified initiator and pin monitor preview.

## Unreleased block API

Stereo streams with 8–32 bit samples, zero padding and 8–32 bit slots, Philips or left-justified alignment and duplex capture. Verification deferred.


## Responder extension

External-clock receiver and transmitter with WS alignment, frame sync and configurable TDM slot count. [Integration and limitations](spec/responder.md). Verification deferred.


## Unreleased extended profile

Behavioral fractional audio clock tracker and injected jitter. See [integration notes](spec/extensions.md).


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


## Word-select alignment

The active slot mask is clipped to monitor_slots. Set strict_ws to check stereo or TDM framing. In stereo the level alternates by slot. In TDM monitor_sync_bits sets the sync pulse length and defaults to one clock. Both honor monitor_invert_ws. Delayed framing uses the existing edge decoder.

Runtime qualification remains deferred.


## Slot-mask-specific frames

Key by active_slot_mask. A matching packet provides one return frame indexed by physical slot. A miss consumes the regular policy. Preload before the frame sync edge.

See [response policy and reset behavior](spec/responder.md).


## Wide stereo and TDM

See [sample packing, frame sync and multiword masks](spec/multislot.md).

## Asymmetric audio streams

See [independent sample formats and full-width frame policies](spec/duplex.md).

## BCLK and slot ownership

See [audio clock and shared return configuration](spec/clock_slots.md) for edge selection, rational phase lengths and high-impedance slots.

## Mixed return formats

See [shared slot decoding](spec/shared_formats.md) for separate peer widths, alignment, bit order and per-slot line diagnostics.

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

## Explicit shared-slot return windows

Configure independent bit offsets for disjoint return windows and diagnose driven gaps. See [return windows](spec/return_windows.md).
