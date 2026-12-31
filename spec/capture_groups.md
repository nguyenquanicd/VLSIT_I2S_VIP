# Atomic capture groups

Call `pop_group(channels,widths,words,frames,same_frame)` on the responder interface or the UVM responder. Supply a nonempty list of unique slot indices. The function consumes the oldest sample from every listed slot in one operation. A missing sample, duplicate slot, or requested same-frame mismatch returns false, clears the outputs and leaves all FIFO entries queued.

On success, `widths` and `frames` contain one entry per selected slot in request order. A frame number identifies the completed streaming frame that supplied the sample. The flat `words` queue concatenates samples in the same order, low 32-bit word first for each sample. Slice it using the returned widths rounded up to words.

Set `same_frame` when the data consumer needs aligned slots. Alignment is checked at the FIFO heads. Disabled slots and independent overflow policies can cause frame numbers to diverge. With the default `same_frame=0`, callers can consume and inspect groups with different frame numbers. Reset clears pending samples and their associated frame numbers. Capture frame numbering continues for the interface instance.


~~~systemverilog

  import i2s_vip_pkg::*;
  task automatic read_aligned(i2s_responder peer);
    int unsigned widths[$];
    longint unsigned frames[$];
    logic [31:0] words[$];
    if(peer.pop_group('{0,2},widths,words,frames,1))
      $display("frame=%0d widths=%p words=%p",frames[0],widths,words);
  endtask

~~~


Runtime qualification remains NOT_RUN.

## Playback commit on frame completion

See [Commit I2S playback samples only after a completed frame](playback_commit.md). Runtime qualification remains NOT_RUN.
