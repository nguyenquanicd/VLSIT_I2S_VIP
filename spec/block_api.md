# I2S block API

Stereo streams with 8–32 bit samples, zero padding and 8–32 bit slots, Philips or left-justified alignment and duplex capture. Reference profile — NXP UM11732.

Create a i2s_seq and assign transaction = i2s_item::type_id::create("request") on that sequence. Set transaction.extended_mode to 1. Fill transaction.words and optional masks using push_back before starting on the active sequencer. Each entry is a 32-bit four-state value. Set the scalar options explicitly as needed. These options are independent of the original single-request fields.

Supply pairs of right-aligned left and right samples. Bit depth cannot exceed slot width. The serial receiver returns one value per slot. Keep alignment unchanged between adjacent requests.

| Transaction field | Initial value |
|---|---|
| opt_bits_per_word | 16 |
| opt_slot_bits | 16 |
| opt_left_justified | 0 |

Status 0 indicates task completion, 1 rejects an invalid option or length, 2 reports a bus or frame error, 3 reports busy or arbitration loss, and 4 reports reset or watchdog expiry. Inspect responses and words after the sequence finishes. A partial result following reset is invalid. Increase cfg.max_cycles for long transfers.

The initial single-role scope is extended below. This is an unqualified source extension. Pin samples are available through monitor.samples. They do not constitute a protocol decoder or compliance evidence.


## Updated scope

External clock role and multi-slot TDM. Call tdm_frame(width,slots,received) with one word per slot. For this framing use tdm=1, one_bit_delay=0 on the peer.

Supply measured tuning and timing data for a specific oscillator. Set jitter so every edge interval stays positive. See [responder usage](responder.md).


## Extended profile

[Behavioral fractional audio clock tracker and injected jitter](extensions.md). The extended profile documents optional modes beyond the baseline above. Verification is deferred.


## Measured clock time-error replay

See the [profile API and configuration](profiles.md). Runtime qualification is deferred.


## Charge-pump PLL clock synthesis

See the [advanced mode API and configuration](modes.md). Runtime qualification is deferred.


## Closed-loop PLL with measured tuning, jitter and time error

See the [combined mode API](combinations.md). Runtime qualification is deferred.


## Selectable slot alignment and active channel masks

See the [peer and monitor API](peer_modes.md). Runtime qualification is deferred.


## Wide stereo and TDM

See [sample packing, frame sync and multiword masks](multislot.md).

## Asymmetric audio streams

See [independent sample formats and full-width frame policies](duplex.md).
